--!strict
-- Startpunkt des Servers: Karte bauen, Dienste starten, Spieler verwalten.
-- Rocket Catch – Launch a Rocket, Catch Aliens

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local AlienLogic = require(ReplicatedStorage.Shared.AlienLogic)

local Remotes = require(script.Parent.Remotes)
local Data = require(script.Parent.Data)
local State = require(script.Parent.State)
local MapBuilder = require(script.Parent.MapBuilder)
local BaseService = require(script.Parent.BaseService)
local FlightService = require(script.Parent.FlightService)
local ShopService = require(script.Parent.ShopService)
local RewardService = require(script.Parent.RewardService)
local MonetizationService = require(script.Parent.MonetizationService)
local EventService = require(script.Parent.EventService)
local ProgressService = require(script.Parent.ProgressService)
local LeaderboardService = require(script.Parent.LeaderboardService)
local FactoryService = require(script.Parent.FactoryService)

local map = MapBuilder.Build()
BaseService.Init(map)
FactoryService.Init(map)
FlightService.Init()
ShopService.Init()
RewardService.Init()
MonetizationService.Init()
EventService.Init()
ProgressService.Init()
LeaderboardService.Init(map.Leaderboards)

Remotes.TutorialDone.OnServerEvent:Connect(function(player)
	local profile = Data.Get(player)
	if profile then
		profile.TutorialDone = true
	end
end)

local function offlineEarnings(player: Player, profile: Data.Profile)
	if profile.LastSeen <= 0 then
		return
	end
	local seconds = math.clamp(os.time() - profile.LastSeen, 0, Config.OfflineEarnings.MaxHours * 3600)
	if seconds < 60 then
		return
	end
	local income = BaseService.IncomeOf(player, profile)
	local amount = math.floor(income * seconds * Config.OfflineEarnings.Rate)
	if amount > 0 then
		profile.Stored += amount
		Remotes.NotifyPlayer(player, "🌙 While you were away your aliens earned " .. Format.Cash(amount) .. "! Collect it at your station.", Color3.fromRGB(150, 200, 255))
	end
end

local function onPlayerAdded(player: Player)
	State.Init(player)
	State.CreateLeaderstats(player)
	local profile = Data.Load(player)
	if player.Parent ~= Players then
		Data.Release(player)
		State.Remove(player)
		return
	end

	if not BaseService.Assign(player) then
		player:Kick("This server is full. Please join another server!")
		return
	end

	FactoryService.Assign(player)
	MonetizationService.LoadPasses(player)
	offlineEarnings(player, profile)
	RewardService.OnJoin(player)

	player.CharacterAdded:Connect(function(character)
		BaseService.OnCharacter(player, character)
	end)
	if player.Character then
		BaseService.OnCharacter(player, player.Character)
	end

	if profile.NoSave then
		Remotes.NotifyPlayer(player, "⚠️ Your data couldn't load – progress in this server won't be saved. Try rejoining.", Color3.fromRGB(255, 120, 80))
	end
	State.MarkDirty(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end

Players.PlayerRemoving:Connect(function(player)
	BaseService.Release(player)
	FactoryService.Release(player)
	Data.Release(player)
	State.Remove(player)
end)

-- Nur in Roblox Studio: Test-Schalter für Claude/Tests (Geld, Fabrik-Stufen setzen).
-- Im echten Spiel existiert das nicht.
if game:GetService("RunService"):IsStudio() then
	local dev = Instance.new("BindableFunction")
	dev.Name = "RocketCatchDev"
	dev.OnInvoke = function(command: string, arg: any): any
		local player = Players:GetPlayers()[1]
		local profile = if player then Data.Get(player) else nil
		if not player or not profile then
			return "no player"
		end
		if command == "cash" then
			profile.Cash = tonumber(arg) or profile.Cash
		elseif command == "god" then
			-- alles zum Testen: Geld, alle Pässe, Raketen, Bauteile, Glück, Kapseln
			local rt = State.Get(player)
			profile.Cash = tonumber(arg) or 1e12
			if rt then
				for _, pass in Config.GamePasses do
					rt.Passes[pass.Key] = true
				end
			end
			for _, r in Config.Rockets do
				profile.Rockets[r.Id] = true
			end
			profile.Rocket = "cosmic"
			for _, part in Config.Parts do
				profile.Parts[part.Id] = part.Max
			end
			profile.LuckUntil = os.time() + 4 * 3600
			profile.MysteryCapsule += 25
			profile.FuelRefill += 50
			ShopService.RefreshRocket(player)
			BaseService.Refresh(player)
		elseif command == "factory" and type(arg) == "table" then
			for id, level in arg do
				if Config.MachineById[id] then
					profile.Factory[id] = level
				end
			end
			FactoryService.Assign(player)
		end
		State.MarkDirty(player)
		return "ok"
	end
	dev.Parent = game:GetService("ServerStorage")
end

-- Damit AlienLogic beim Start einmal geladen und geprüft wird
assert(AlienLogic.RebirthCost(0) == Config.Rebirth.BaseCost, "Konfiguration fehlerhaft")
