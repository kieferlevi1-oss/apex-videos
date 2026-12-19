--!strict
-- Weihnachts-Event "Frozen Holidays": Schneeflocken pro Fang, Adventskalender,
-- Schneeflocken-Shop, Holiday Gift (Robux) und Blizzard Totem (Robux).
-- Alles ist an Config.Season gebunden und schaltet sich nach dem Event von selbst ab.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local FishLogic = require(ReplicatedStorage.Shared.FishLogic)
local Data = require(script.Parent.Data)
local State = require(script.Parent.State)
local Remotes = require(script.Parent.Remotes)
local RewardService = require(script.Parent.RewardService)
local EventService = require(script.Parent.EventService)

local WinterService = {}

local ICE = Color3.fromRGB(170, 230, 255)
local rng = Random.new()

function WinterService.Active(): boolean
	return FishLogic.SeasonActive(os.time())
end

-- Schneeflocken-Multiplikator aus Blizzard und Gamepass
local function snowMult(player: Player): number
	local mult = 1
	local event = State.ActiveEvent()
	if event and event.Snowflakes then
		mult *= event.Snowflakes
	end
	if State.HasPass(player, "SnowCollector") then
		mult *= 2
	end
	return mult
end

-- Wird nach jedem Fang aufgerufen. Gibt die erhaltenen Schneeflocken zurück.
function WinterService.OnCatch(player: Player, item: FishLogic.Item): number
	local profile = Data.Get(player)
	if not profile or not WinterService.Active() then
		return 0
	end
	local amount = FishLogic.SnowflakesFor(item, snowMult(player))
	profile.Snowflakes += amount
	State.MarkDirty(player)
	return amount
end

local function claimCalendar(player: Player, door: any): (boolean, string)
	local profile = Data.Get(player)
	if not profile or type(door) ~= "number" or door % 1 ~= 0 then
		return false, "Invalid"
	end
	local reward = Config.Calendar[door]
	if not reward then
		return false, "Invalid"
	end
	local key = Config.Season.Id .. "_" .. door
	if profile.Calendar[key] then
		return false, "Already opened"
	end
	if not FishLogic.CalendarOpen(door, os.time()) then
		return false, "This door opens on day " .. door .. " ❄️"
	end
	profile.Calendar[key] = true
	local text = RewardService.Grant(player, reward, true)
	return true, "🎄 Door " .. door .. ": " .. text
end

local function buy(player: Player, itemId: any): (boolean, string)
	local profile = Data.Get(player)
	if not profile or type(itemId) ~= "string" then
		return false, "Invalid"
	end
	if not WinterService.Active() then
		return false, "The winter event is over ❄️"
	end
	local item = Config.WinterItemById[itemId]
	if not item then
		return false, "Invalid"
	end
	if item.Once and item.Reward.Rod and profile.Rods[item.Reward.Rod] then
		return false, "You already own this"
	end
	if profile.Snowflakes < item.Cost then
		return false, "Not enough Snowflakes ❄️ – catch more fish!"
	end
	profile.Snowflakes -= item.Cost
	local text = RewardService.Grant(player, item.Reward, true)
	return true, "❄️ Bought: " .. text
end

-- Holiday Gift (Robux): Winter-Fisch direkt in die Tasche. Darf die Tasche überfüllen,
-- damit ein bezahlter Fisch nie verloren geht.
function WinterService.GiveGift(player: Player): boolean
	local profile = Data.Get(player)
	if not profile then
		return false
	end
	local fishId, weight = FishLogic.RollGift(function()
		return rng:NextNumber()
	end)
	local item: FishLogic.Item = { Uid = Data.NewUid(profile), Id = fishId, W = weight, M = "", Fav = false }
	table.insert(profile.Bag, item)
	profile.Index[fishId] = true
	profile.FishCount[fishId] = (profile.FishCount[fishId] or 0) + 1
	profile.FishBest[fishId] = math.max(profile.FishBest[fishId] or 0, weight)
	State.MarkDirty(player)
	local def = Config.FishById[fishId]
	Remotes.NotifyPlayer(player, "🎁 Your Holiday Gift: " .. def.Rarity .. " " .. def.Name .. "! It's in your bag.", ICE)
	if Config.RarityRank[def.Rarity] >= 5 then
		Remotes.BigCatch:FireAllClients(player.DisplayName, def.Name, def.Rarity)
	end
	return true
end

-- Blizzard Totem (Robux): Blizzard für alle im Server, sofort
function WinterService.StartBlizzard(player: Player)
	EventService.Start("Blizzard", Config.Season.BlizzardMinutes * 60)
	Remotes.NotifyAll("🌨️ " .. player.DisplayName .. " summoned a BLIZZARD for everyone!", ICE)
end

function WinterService.Init()
	Remotes.ClaimCalendar.OnServerInvoke = claimCalendar
	Remotes.WinterBuy.OnServerInvoke = buy
	-- Neue Kalendertür: alle im Server erinnern
	task.spawn(function()
		while true do
			local wait = FishLogic.NextDoorIn(os.time())
			if not wait then
				return
			end
			task.wait(wait + 1)
			Remotes.NotifyAll("🎄 A new calendar door is open! Check the ❄️ Winter menu.", ICE)
			for _, p in Players:GetPlayers() do
				State.MarkDirty(p)
			end
		end
	end)
end

return WinterService
