--!strict
-- Auszeichnungen abholen und Spielzeit zählen. Der Server prüft alles selbst.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local AlienLogic = require(ReplicatedStorage.Shared.AlienLogic)
local Data = require(script.Parent.Data)
local State = require(script.Parent.State)
local Remotes = require(script.Parent.Remotes)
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
	if AlienLogic.AwardProgress(profile, award) < award.Goal then
		return false, "Not finished yet"
	end
	profile.Awards[award.Id] = true
	local text = RewardService.Grant(player, award.Reward, true)
	return true, "🏆 " .. award.Name .. ": " .. text
end

function ProgressService.Init()
	Remotes.ClaimAward.OnServerInvoke = claimAward
	-- Spielzeit mitzählen (Neue-Spieler-Schild)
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
