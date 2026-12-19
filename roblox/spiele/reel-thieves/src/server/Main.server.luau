--!strict
-- Startpunkt des Servers: Karte bauen, Dienste starten, Spieler verwalten.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local FishLogic = require(ReplicatedStorage.Shared.FishLogic)

local Remotes = require(script.Parent.Remotes)
local Data = require(script.Parent.Data)
local State = require(script.Parent.State)
local MapBuilder = require(script.Parent.MapBuilder)
local BaseService = require(script.Parent.BaseService)
local FishingService = require(script.Parent.FishingService)
local ShopService = require(script.Parent.ShopService)
local RewardService = require(script.Parent.RewardService)
local MonetizationService = require(script.Parent.MonetizationService)
local EventService = require(script.Parent.EventService)
local ProgressService = require(script.Parent.ProgressService)
local LeaderboardService = require(script.Parent.LeaderboardService)
local WinterService = require(script.Parent.WinterService)

local map = MapBuilder.Build()
BaseService.Init(map)
FishingService.Init()
ShopService.Init()
RewardService.Init()
MonetizationService.Init()
EventService.Init()
ProgressService.Init()
LeaderboardService.Init(map.Leaderboards)
WinterService.Init()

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
	local amount = math.floor(income * seconds * (Config.OfflineEarnings.Rate + FishLogic.UpgradeBonus(profile.Upgrades, "Night")))
	if amount > 0 then
		profile.Stored += amount
		Remotes.NotifyPlayer(player, "🌙 While you were away your fish earned " .. Format.Cash(amount) .. "! Collect it at your base.", Color3.fromRGB(150, 200, 255))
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

	MonetizationService.LoadPasses(player)
	ShopService.GiveRodTool(player)
	offlineEarnings(player, profile)
	RewardService.OnJoin(player)

	player.CharacterAdded:Connect(function(character)
		BaseService.OnCharacter(player, character)
		task.defer(ShopService.GiveRodTool, player)
	end)
	if player.Character then
		BaseService.OnCharacter(player, player.Character)
		task.defer(ShopService.GiveRodTool, player)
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
	Data.Release(player)
	State.Remove(player)
end)

-- Damit FishLogic beim Start einmal geladen und geprüft wird
assert(FishLogic.RebirthCost(0) == Config.Rebirth.BaseCost, "Konfiguration fehlerhaft")
