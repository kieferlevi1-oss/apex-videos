--!strict
-- Laufzeit-Zustand pro Spieler (nicht gespeichert) + Hilfen für Geld, Glück, Sync.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local AlienLogic = require(ReplicatedStorage.Shared.AlienLogic)
local Data = require(script.Parent.Data)
local Remotes = require(script.Parent.Remotes)

export type Runtime = {
	Passes: { [string]: boolean },
	FriendBoost: number,
	SessionStart: number,
	PlaytimeClaimed: { [string]: boolean },
	PlotIndex: number?,
	Income: number,
	Dirty: boolean,
	Carrying: boolean,
	Flying: boolean,
	ShieldUntil: number, -- Neue-Spieler-Schild / Instant Shield
	LastThief: Player?,
	StunReady: number,
}

local State = {}

local runtimes: { [Player]: Runtime } = {}

function State.Init(player: Player): Runtime
	local rt: Runtime = {
		Passes = {},
		FriendBoost = 0,
		SessionStart = os.time(),
		PlaytimeClaimed = {},
		PlotIndex = nil,
		Income = 0,
		Dirty = true,
		Carrying = false,
		Flying = false,
		ShieldUntil = 0,
		LastThief = nil,
		StunReady = 0,
	}
	runtimes[player] = rt
	return rt
end

function State.Get(player: Player): Runtime?
	return runtimes[player]
end

function State.Remove(player: Player)
	runtimes[player] = nil
end

function State.HasPass(player: Player, key: string): boolean
	local rt = runtimes[player]
	return rt ~= nil and rt.Passes[key] == true
end

function State.IndexCount(profile: Data.Profile): number
	local n = 0
	for _ in profile.Index do
		n += 1
	end
	return n
end

-- Gesamt-Multiplikator für Einkommen
function State.CashMult(player: Player, profile: Data.Profile): number
	local rt = runtimes[player]
	local mult = 1 + Config.Rebirth.CashBonus * profile.Rebirths
	mult *= 1 + Config.IndexBonusPerAlien * State.IndexCount(profile)
	if rt then
		if rt.Passes.DoubleCash then
			mult *= 2
		end
		if rt.Passes.VIP then
			mult *= Config.Luck.VIPCash
		end
		mult *= 1 + rt.FriendBoost
	end
	return mult
end

function State.ActiveEvent(): any
	local id = Workspace:GetAttribute("EventId")
	local ends = Workspace:GetAttribute("EventEnds")
	if type(id) == "string" and id ~= "" and type(ends) == "number" and os.time() < ends then
		for _, e in Config.Events.List do
			if e.Id == id then
				return e
			end
		end
	end
	return nil
end

-- Gesamt-Glück (ohne Zone)
function State.Luck(player: Player, profile: Data.Profile): number
	local rt = runtimes[player]
	local rocket = Config.RocketById[profile.Rocket] or Config.RocketById.starter
	local luck = rocket.Luck * (1 + AlienLogic.PartLevel(profile.Parts, "Beam") * Config.BeamLuckPerLevel)
	luck *= 1 + Config.Rebirth.LuckBonus * profile.Rebirths
	if rt then
		if rt.Passes.VIP then
			luck *= Config.Luck.VIP
		end
		if rt.Passes.DoubleLuck then
			luck *= Config.Luck.DoubleLuck
		end
		luck *= 1 + rt.FriendBoost
	end
	if os.time() < profile.LuckUntil then
		luck *= Config.Luck.PersonalPotion
	end
	local serverLuckEnds = Workspace:GetAttribute("ServerLuckEnds")
	if type(serverLuckEnds) == "number" and os.time() < serverLuckEnds then
		luck *= Config.Luck.ServerLuck
	end
	local event = State.ActiveEvent()
	if event then
		luck *= event.Luck
	end
	return luck
end

function State.AddCash(player: Player, amount: number, earned: boolean?)
	local profile = Data.Get(player)
	if not profile then
		return
	end
	profile.Cash += amount
	if earned and amount > 0 then
		profile.TotalEarned += amount
	end
	State.MarkDirty(player)
end

function State.AddLuckMinutes(profile: Data.Profile, minutes: number)
	local now = os.time()
	profile.LuckUntil = math.max(profile.LuckUntil, now) + minutes * 60
end

function State.MarkDirty(player: Player)
	local rt = runtimes[player]
	if rt then
		rt.Dirty = true
	end
end

function State.PenSlots(player: Player, profile: Data.Profile): number
	return AlienLogic.PenSlots(profile.PensBuilt, State.HasPass(player, "ExtraPens"))
end

-- Schild aktiv? (neue Spieler, Instant Shield)
function State.Shielded(player: Player): boolean
	local rt = runtimes[player]
	return rt ~= nil and os.time() < rt.ShieldUntil
end

function State.Flight(player: Player, profile: Data.Profile): AlienLogic.FlightStats
	return AlienLogic.FlightStats(profile.Parts, profile.Rocket, State.HasPass(player, "TurboEngine"), State.HasPass(player, "AutoCatch"))
end

local function leaderstats(player: Player, profile: Data.Profile)
	local ls = player:FindFirstChild("leaderstats")
	if not ls then
		return
	end
	local cash = ls:FindFirstChild("Cash") :: StringValue?
	if cash then
		cash.Value = Format.Cash(profile.Cash)
	end
	local reb = ls:FindFirstChild("Rebirths") :: IntValue?
	if reb then
		reb.Value = profile.Rebirths
	end
end

function State.CreateLeaderstats(player: Player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local cash = Instance.new("StringValue")
	cash.Name = "Cash"
	cash.Parent = ls
	local reb = Instance.new("IntValue")
	reb.Name = "Rebirths"
	reb.Parent = ls
	ls.Parent = player
end

function State.Snapshot(player: Player): any
	local profile = Data.Get(player)
	local rt = runtimes[player]
	if not profile or not rt then
		return nil
	end
	return {
		Cash = profile.Cash,
		Stored = profile.Stored,
		Income = rt.Income,
		Rebirths = profile.Rebirths,
		Bag = profile.Bag,
		PenSlots = State.PenSlots(player, profile),
		PensUsed = (function()
			local n = 0
			for _ in profile.Pens do
				n += 1
			end
			return n
		end)(),
		Rockets = profile.Rockets,
		Rocket = profile.Rocket,
		Index = profile.Index,
		DailyDay = profile.DailyDay,
		DailyStreak = profile.DailyStreak,
		MysteryCapsule = profile.MysteryCapsule,
		FuelRefill = profile.FuelRefill,
		LuckUntil = profile.LuckUntil,
		Caught = profile.Caught,
		Passes = rt.Passes,
		FriendBoost = rt.FriendBoost,
		SessionStart = rt.SessionStart,
		PlaytimeClaimed = rt.PlaytimeClaimed,
		ReferralsClaimed = profile.ReferralsClaimed,
		Luck = State.Luck(player, profile),
		CashMult = State.CashMult(player, profile),
		CodesUsed = profile.Codes,
		ServerTime = os.time(),
		NoSave = profile.NoSave == true,
		TutorialDone = profile.TutorialDone,
		TotalEarned = profile.TotalEarned,
		Steals = profile.Steals,
		PlaySeconds = profile.PlaySeconds,
		AlienCount = profile.AlienCount,
		AlienBest = profile.AlienBest,
		Awards = profile.Awards,
		Parts = profile.Parts,
		PensBuilt = profile.PensBuilt,
		Factory = profile.Factory,
		FactoryMade = profile.FactoryMade,
		BestAltitude = profile.BestAltitude,
		Flights = profile.Flights,
		StarterSeenAt = profile.StarterSeenAt,
		ShieldUntil = rt.ShieldUntil,
		Flight = State.Flight(player, profile),
	}
end

-- Sammelt Änderungen und schickt höchstens 5x pro Sekunde
local accumulator = 0
RunService.Heartbeat:Connect(function(dt)
	accumulator += dt
	if accumulator < 0.2 then
		return
	end
	accumulator = 0
	for player, rt in runtimes do
		if rt.Dirty and player.Parent == Players then
			rt.Dirty = false
			local profile = Data.Get(player)
			if profile then
				leaderstats(player, profile)
				Remotes.Sync:FireClient(player, State.Snapshot(player))
			end
		end
	end
end)

return State
