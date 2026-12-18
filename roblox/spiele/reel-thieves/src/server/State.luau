--!strict
-- Laufzeit-Zustand pro Spieler (nicht gespeichert) + Hilfen für Geld, Glück, Sync.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local FishLogic = require(ReplicatedStorage.Shared.FishLogic)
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
	mult *= 1 + Config.IndexBonusPerFish * State.IndexCount(profile)
	mult *= 1 + FishLogic.UpgradeBonus(profile.Upgrades, "Filter")
	mult *= 1 + FishLogic.UpgradeBonus(profile.Upgrades, "Reef")
	mult *= 1 + FishLogic.UpgradeBonus(profile.Upgrades, "Core")
	if rt then
		if rt.Passes.DoubleCash then
			mult *= 2
		end
		if rt.Passes.VIP then
			mult *= 1.5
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
	local rod = Config.RodById[profile.Rod] or Config.RodById.twig
	local luck = rod.Luck * (1 + FishLogic.UpgradeBonus(profile.Upgrades, "Fountain"))
	if rt then
		if rt.Passes.VIP then
			luck *= Config.Luck.VIP
		end
		if rt.Passes.LuckyAngler then
			luck *= Config.Luck.LuckyAngler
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

function State.TankSlots(player: Player, profile: Data.Profile): number
	return FishLogic.TankSlots(profile.Rebirths, State.HasPass(player, "BigAquarium"), FishLogic.UpgradeLevel(profile.Upgrades, "Tanks"))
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
		TankSlots = State.TankSlots(player, profile),
		TanksUsed = (function()
			local n = 0
			for _ in profile.Tanks do
				n += 1
			end
			return n
		end)(),
		Rods = profile.Rods,
		Rod = profile.Rod,
		Index = profile.Index,
		DailyDay = profile.DailyDay,
		DailyStreak = profile.DailyStreak,
		MysteryBait = profile.MysteryBait,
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
		FishCount = profile.FishCount,
		FishBest = profile.FishBest,
		Awards = profile.Awards,
		Upgrades = profile.Upgrades,
		Snowflakes = profile.Snowflakes,
		FrostBait = profile.FrostBait,
		Calendar = profile.Calendar,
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
