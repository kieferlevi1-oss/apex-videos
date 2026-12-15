--!strict
-- Auszeichnungen abholen und Basis-Verbesserungen kaufen. Der Server prüft alles selbst.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local FishLogic = require(ReplicatedStorage.Shared.FishLogic)
local Data = require(script.Parent.Data)
local State = require(script.Parent.State)
local Remotes = require(script.Parent.Remotes)
local BaseService = require(script.Parent.BaseService)
local RewardService = require(script.Parent.RewardService)

local ProgressService = {}

local function claimAward(player: Player, awardId: any): (boolean, string)
	local profile = Data.Get(player)
	local award = if type(awardId) == "string" then Config.AwardById[awardId] else nil
	if not profile or not award then
		return false, "Unknown award"
	end
	if profile.Awards[award.Id] then
		return false, "Already claimed"
	end
	if FishLogic.AwardProgress(profile, award) < award.Goal then
		return false, "Not finished yet"
	end
	profile.Awards[award.Id] = true
	local text = RewardService.Grant(player, award.Reward, true)
	return true, "🏆 " .. award.Name .. ": " .. text
end

local function buyUpgrade(player: Player, upgradeId: any): (boolean, string)
	local profile = Data.Get(player)
	local upgrade = if type(upgradeId) == "string" then Config.UpgradeById[upgradeId] else nil
	if not profile or not upgrade then
		return false, "Unknown upgrade"
	end
	local level = FishLogic.UpgradeLevel(profile.Upgrades, upgrade.Id)
	if level >= upgrade.Max then
		return false, "Already at max level"
	end
	local hours = FishLogic.UpgradeHours(upgrade, level)
	if profile.PlaySeconds < hours * 3600 then
		return false, string.format("Needs %dh of playtime (you have %.1fh)", hours, math.floor(profile.PlaySeconds / 360) / 10)
	end
	local cost = FishLogic.UpgradeCost(upgrade, level)
	if profile.Cash < cost then
		return false, "You need " .. Format.Cash(cost)
	end
	profile.Cash -= cost
	profile.Upgrades[upgrade.Id] = level + 1
	BaseService.Refresh(player)
	State.MarkDirty(player)
	return true, string.format("%s %s is now level %d!", upgrade.Icon, upgrade.Name, level + 1)
end

function ProgressService.Init()
	Remotes.ClaimAward.OnServerInvoke = claimAward
	Remotes.BuyUpgrade.OnServerInvoke = buyUpgrade
	-- Spielzeit mitzählen (für die Elite-Upgrades)
	task.spawn(function()
		while true do
			local dt = task.wait(10)
			for _, player in Players:GetPlayers() do
				local profile = Data.Get(player)
				if profile then
					profile.PlaySeconds += dt
					State.MarkDirty(player)
				end
			end
		end
	end)
end

return ProgressService
