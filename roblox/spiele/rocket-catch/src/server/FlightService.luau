--!strict
-- Raketenflug. Der Server würfelt beim Start ALLE Aliens des Flugs vorab
-- (Liste mit Höhe und Position). Der Client fliegt und meldet nur, welches
-- Alien er gefangen hat. Der Server prüft, ob das plausibel ist.

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local AlienLogic = require(ReplicatedStorage.Shared.AlienLogic)
local Data = require(script.Parent.Data)
local State = require(script.Parent.State)
local Remotes = require(script.Parent.Remotes)
local BaseService = require(script.Parent.BaseService)

type Flight = {
	Token: string,
	Plan: { AlienLogic.Spawn },
	Stats: AlienLogic.FlightStats,
	Start: number,
	Caught: { [number]: boolean },
	Count: number,
	Value: number,
	Cash: number,
}

local FlightService = {}

local flights: { [Player]: Flight } = {}
local lastLaunch: { [Player]: number } = {}
local rng = Random.new()

local function rand(): number
	return rng:NextNumber()
end

local function finish(player: Player, flight: Flight, altitude: number): any
	flights[player] = nil
	local rt = State.Get(player)
	if rt then
		rt.Flying = false
	end
	local profile = Data.Get(player)
	if not profile then
		return nil
	end
	local elapsed = os.clock() - flight.Start
	local alt = math.clamp(altitude, 0, AlienLogic.ReachableAltitude(flight.Stats, elapsed))
	alt = math.floor(alt)
	local record = alt > profile.BestAltitude
	if record then
		profile.BestAltitude = alt
	end
	profile.Flights += 1
	State.MarkDirty(player)
	return {
		Count = flight.Count,
		Value = flight.Value,
		Cash = flight.Cash,
		Altitude = alt,
		Record = record,
		Best = profile.BestAltitude,
	}
end

local function launch(player: Player): (boolean, any)
	local profile = Data.Get(player)
	local rt = State.Get(player)
	if not profile or not rt then
		return false, "Loading..."
	end
	if flights[player] then
		return false, "You are already flying!"
	end
	if rt.Carrying then
		return false, "Drop the alien first!"
	end
	local now = os.clock()
	if now - (lastLaunch[player] or 0) < Config.Flight.LaunchCooldown then
		return false, "Refueling..."
	end
	if #profile.Bag >= Config.BagSize then
		return false, "Your cargo is full! Put aliens in pens or sell them. 📦"
	end
	lastLaunch[player] = now

	local stats = State.Flight(player, profile)
	local refill = profile.FuelRefill > 0
	if refill then
		profile.FuelRefill -= 1
		stats.Fuel = Config.Flight.MaxFuel
		stats.Climb *= Config.Flight.RefillBoost
	end
	local baseLuck = State.Luck(player, profile)
	local event = State.ActiveEvent()
	local season = AlienLogic.ActiveSeason(os.time())
	local function ctxFor(zoneId: string): AlienLogic.RollContext
		local zone = Config.ZoneById[zoneId]
		local forced: string? = nil
		if event and event.ForcedMutation and event.ForcedMutation.Zone == zoneId then
			forced = event.ForcedMutation.Mutation
		end
		return {
			Zone = zoneId,
			Luck = baseLuck * zone.Luck,
			EventMutation = if event then event.Mutation else nil,
			EventMutationChance = if event then event.MutationChance else nil,
			ForcedMutation = forced,
			SeasonMutation = if season then season.Mutation else nil,
			SeasonMutationChance = if season then season.MutationChance else nil,
			TomBoost = if event then event.TomBoost else nil,
		}
	end
	local plan = AlienLogic.PlanFlight(ctxFor, stats.MaxAlt, profile.Caught == 0, rand)
	local flight: Flight = {
		Token = HttpService:GenerateGUID(false),
		Plan = plan,
		Stats = stats,
		Start = now,
		Caught = {},
		Count = 0,
		Value = 0,
		Cash = 0,
	}
	flights[player] = flight
	rt.Flying = true
	State.MarkDirty(player)

	-- Notbremse: wer nie landet, landet automatisch
	local token = flight.Token
	task.delay(stats.Fuel + 90, function()
		local f = flights[player]
		if f and f.Token == token then
			finish(player, f, 0)
		end
	end)

	return true,
		{
			Token = flight.Token,
			Seed = rng:NextInteger(1, 2 ^ 30),
			Plan = plan,
			Stats = stats,
			Refill = refill,
			Auto = State.HasPass(player, "AutoCatch"),
			MeteorShower = event ~= nil and event.Id == "MeteorShower",
		}
end

local function catch(player: Player, token: any, index: any, minigameOk: any): (boolean, any)
	local flight = flights[player]
	local profile = Data.Get(player)
	if not flight or not profile or flight.Token ~= token or type(index) ~= "number" then
		return false, nil
	end
	local spawn = flight.Plan[index]
	if not spawn or flight.Caught[index] then
		return false, nil
	end
	if flight.Count >= Config.Flight.MaxCatchesPerFlight then
		return false, "Cargo hold full for this flight!"
	end
	local elapsed = os.clock() - flight.Start
	if spawn.Alt > AlienLogic.ReachableAltitude(flight.Stats, elapsed) then
		return false, nil -- zu schnell: unmöglich
	end
	flight.Caught[index] = true
	if AlienLogic.NeedsMinigame(spawn.Id) and minigameOk ~= true and not State.HasPass(player, "AutoCatch") then
		return false, "escaped"
	end

	local item: AlienLogic.Item = { Uid = Data.NewUid(profile), Id = spawn.Id, W = spawn.W, M = spawn.M, Fav = false }
	local where = BaseService.Store(player, item)
	if not where then
		return false, "No space! Build more pens or sell aliens. 📦"
	end
	local isNew = not profile.Index[item.Id]
	profile.Index[item.Id] = true
	profile.Caught += 1
	profile.AlienCount[item.Id] = (profile.AlienCount[item.Id] or 0) + 1
	profile.AlienBest[item.Id] = math.max(profile.AlienBest[item.Id] or 0, item.W)

	local value = AlienLogic.Value(item)
	local event = State.ActiveEvent()
	local cash = math.floor(value * Config.Flight.CatchCash * (if event and event.CashMult then event.CashMult else 1) * State.CashMult(player, profile))
	State.AddCash(player, cash, true)
	flight.Count += 1
	flight.Value += value
	flight.Cash += cash

	local def = Config.AlienById[item.Id]
	local rank = Config.RarityRank[def.Rarity]
	if rank >= 5 or item.W >= 5 or item.M == "Rainbow" or item.M == "Galaxy" then
		Remotes.BigCatch:FireAllClients(player.DisplayName, AlienLogic.DisplayName(item), def.Rarity)
	end
	return true,
		{
			Item = item,
			Value = value,
			ValueText = Format.Cash(value),
			Cash = cash,
			New = isNew,
			Where = where,
		}
end

local function land(player: Player, token: any, altitude: any): any
	local flight = flights[player]
	if not flight or flight.Token ~= token then
		return nil
	end
	return finish(player, flight, if type(altitude) == "number" and altitude == altitude then altitude else 0)
end

function FlightService.IsFlying(player: Player): boolean
	return flights[player] ~= nil
end

function FlightService.Init()
	Remotes.Launch.OnServerInvoke = launch
	Remotes.Catch.OnServerInvoke = catch
	Remotes.Land.OnServerInvoke = land
	Players.PlayerRemoving:Connect(function(player)
		flights[player] = nil
		lastLaunch[player] = nil
	end)
end

return FlightService
