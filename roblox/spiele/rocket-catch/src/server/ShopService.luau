--!strict
-- Hangar (Raketen), Werkbank (Bauteile), Frachtraum-Aktionen (platzieren, verkaufen, favorisieren),
-- Bau-Knopf per Menü, Alien-Kapseln und Rebirth.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local AlienLogic = require(ReplicatedStorage.Shared.AlienLogic)
local Data = require(script.Parent.Data)
local State = require(script.Parent.State)
local Remotes = require(script.Parent.Remotes)
local BaseService = require(script.Parent.BaseService)

local ShopService = {}

-- Rakete auf der Startrampe aktualisieren (früher: Angel-Tool)
function ShopService.RefreshRocket(player: Player)
	BaseService.UpdateRocket(player)
end

local function findBag(profile: Data.Profile, uid: any): (number?, AlienLogic.Item?)
	if type(uid) ~= "string" then
		return nil, nil
	end
	for i, it in profile.Bag do
		if it.Uid == uid then
			return i, it
		end
	end
	return nil, nil
end

local function bagAction(player: Player, action: any, uid: any): (boolean, string)
	local profile = Data.Get(player)
	if not profile then
		return false, "Loading..."
	end
	if action == "Place" then
		return BaseService.PlaceFromBag(player, uid)
	elseif action == "Sell" then
		local i, item = findBag(profile, uid)
		if not i or not item then
			return false, "Alien not found"
		end
		table.remove(profile.Bag, i)
		local value = AlienLogic.Value(item)
		State.AddCash(player, value, true)
		return true, "Sold for " .. Format.Cash(value)
	elseif action == "Fav" then
		local _, item = findBag(profile, uid)
		if not item then
			return false, "Alien not found"
		end
		item.Fav = not item.Fav
		State.MarkDirty(player)
		return true, if item.Fav then "⭐ Favorited (won't be sold by Sell All)" else "Unfavorited"
	elseif action == "SellAll" then
		local total = 0
		local count = 0
		local keep = {}
		for _, item in profile.Bag do
			if item.Fav then
				table.insert(keep, item)
			else
				total += AlienLogic.Value(item)
				count += 1
			end
		end
		if count == 0 then
			return false, "Nothing to sell"
		end
		profile.Bag = keep
		State.AddCash(player, total, true)
		return true, string.format("Sold %d aliens for %s", count, Format.Cash(total))
	end
	return false, "Unknown action"
end

local function buyRocket(player: Player, rocketId: any): (boolean, string)
	local profile = Data.Get(player)
	local rocket = if type(rocketId) == "string" then Config.RocketById[rocketId] else nil
	if not profile or not rocket then
		return false, "Unknown rocket"
	end
	if profile.Rockets[rocket.Id] then
		return false, "You already own this rocket"
	end
	if rocket.Source ~= "Shop" or rocket.Price == nil then
		return false, "This rocket can't be bought with cash"
	end
	local price = rocket.Price :: number
	if profile.Cash < price then
		return false, "Not enough cash!"
	end
	profile.Cash -= price
	profile.Rockets[rocket.Id] = true
	profile.Rocket = rocket.Id
	ShopService.RefreshRocket(player)
	State.MarkDirty(player)
	return true, "Bought " .. rocket.Name .. "! 🚀"
end

local function equipRocket(player: Player, rocketId: any): (boolean, string)
	local profile = Data.Get(player)
	if not profile or type(rocketId) ~= "string" or not profile.Rockets[rocketId] or not Config.RocketById[rocketId] then
		return false, "You don't own this rocket"
	end
	profile.Rocket = rocketId
	ShopService.RefreshRocket(player)
	State.MarkDirty(player)
	return true, "Equipped " .. Config.RocketById[rocketId].Name
end

local function buyPart(player: Player, partId: any): (boolean, string)
	local profile = Data.Get(player)
	local def = if type(partId) == "string" then Config.PartById[partId] else nil
	if not profile or not def then
		return false, "Unknown part"
	end
	local level = AlienLogic.PartLevel(profile.Parts, def.Id)
	if level >= def.Max then
		return false, def.Name .. " is maxed out! ⭐"
	end
	local cost = AlienLogic.PartCost(def.Id, level)
	if profile.Cash < cost then
		return false, "Need " .. Format.Cash(cost) .. " 💰"
	end
	profile.Cash -= cost
	profile.Parts[def.Id] = level + 1
	State.MarkDirty(player)
	return true, def.Icon .. " " .. def.Name .. " level " .. (level + 1) .. "!"
end

-- Alien-Kapsel öffnen (nur aus Belohnungen/Codes, nie für Robux)
local capsuleRng = Random.new()
local function openCapsule(player: Player): (boolean, string)
	local profile = Data.Get(player)
	if not profile then
		return false, "Loading..."
	end
	if profile.MysteryCapsule <= 0 then
		return false, "No capsules – earn them with rewards and codes!"
	end
	local id, size = AlienLogic.RollCapsule(function()
		return capsuleRng:NextNumber()
	end)
	local item: AlienLogic.Item = { Uid = Data.NewUid(profile), Id = id, W = size, M = "", Fav = false }
	local where = BaseService.Store(player, item)
	if not where then
		return false, "No space! Build pens or sell aliens first."
	end
	profile.MysteryCapsule -= 1
	profile.Index[id] = true
	profile.AlienCount[id] = (profile.AlienCount[id] or 0) + 1
	State.MarkDirty(player)
	return true, "🎁 Capsule: " .. AlienLogic.DisplayName(item) .. " (" .. Config.AlienById[id].Rarity .. ")!"
end

local function rebirth(player: Player): (boolean, string)
	local profile = Data.Get(player)
	if not profile then
		return false, "Loading..."
	end
	local cost = AlienLogic.RebirthCost(profile.Rebirths)
	if profile.Cash < cost then
		return false, "You need " .. Format.Cash(cost) .. " to rebirth"
	end
	profile.Rebirths += 1
	profile.Cash = Config.StartCash
	profile.Stored = 0
	profile.Bag = {}
	profile.Parts = {} -- Bauteile beginnen neu, Gehege und Raketen bleiben
	BaseService.ClearPens(player)
	State.MarkDirty(player)
	Remotes.NotifyAll("♻️ " .. player.DisplayName .. " reached Rebirth " .. profile.Rebirths .. "!", Color3.fromRGB(200, 140, 255))
	return true, "Rebirth complete! Your cash multiplier is now x" .. string.format("%.1f", 1 + Config.Rebirth.CashBonus * profile.Rebirths)
end

function ShopService.Init()
	Remotes.BagAction.OnServerInvoke = bagAction
	Remotes.BuyRocket.OnServerInvoke = buyRocket
	Remotes.EquipRocket.OnServerInvoke = equipRocket
	Remotes.BuyPart.OnServerInvoke = buyPart
	Remotes.OpenCapsule.OnServerInvoke = openCapsule
	Remotes.BuildPen.OnServerInvoke = function(player: Player)
		return BaseService.BuildPen(player)
	end
	Remotes.Stun.OnServerInvoke = function(player: Player)
		return BaseService.Stun(player)
	end
	Remotes.Rebirth.OnServerInvoke = rebirth
end

return ShopService
