--!strict
-- Ruten-Shop, Angel-Werkzeug, Inventar-Aktionen (platzieren, verkaufen, favorisieren) und Rebirth.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local FishLogic = require(ReplicatedStorage.Shared.FishLogic)
local Data = require(script.Parent.Data)
local State = require(script.Parent.State)
local Remotes = require(script.Parent.Remotes)
local BaseService = require(script.Parent.BaseService)

local ShopService = {}

local TOOL_NAME = "Fishing Rod"

-- Baut die Angel als Tool aus Parts
function ShopService.GiveRodTool(player: Player)
	local profile = Data.Get(player)
	if not profile then
		return
	end
	local rod = Config.RodById[profile.Rod] or Config.RodById.twig
	for _, container in { player:FindFirstChild("Backpack"), player.Character, player:FindFirstChild("StarterGear") } do
		if container then
			local old = container:FindFirstChild(TOOL_NAME)
			if old then
				old:Destroy()
			end
		end
	end
	local tool = Instance.new("Tool")
	tool.Name = TOOL_NAME
	tool.ToolTip = rod.Name
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("RodId", rod.Id)
	-- Hand hält das hintere Ende, die Rute zeigt nach vorn und leicht nach oben
	tool.Grip = CFrame.new(0, 0, 3.2) * CFrame.Angles(math.rad(-20), 0, 0)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.3, 0.3, 7)
	handle.Color = rod.Color
	handle.Material = if rod.Id == "golden" or rod.Id == "mythic" then Enum.Material.Foil else Enum.Material.SmoothPlastic
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	local reel = Instance.new("Part")
	reel.Name = "Reel"
	reel.Shape = Enum.PartType.Cylinder
	reel.Size = Vector3.new(0.4, 0.8, 0.8)
	reel.Color = Color3.fromRGB(60, 60, 70)
	reel.Material = Enum.Material.Metal
	reel.CanCollide = false
	reel.Massless = true
	reel.CFrame = handle.CFrame * CFrame.new(0.4, -0.2, 2.4)
	local w = Instance.new("WeldConstraint")
	w.Part0 = handle
	w.Part1 = reel
	w.Parent = reel
	reel.Parent = tool

	-- Korkgriff am hinteren Ende
	local cork = Instance.new("Part")
	cork.Name = "Cork"
	cork.Size = Vector3.new(0.45, 0.45, 1.5)
	cork.Color = Color3.fromRGB(205, 165, 115)
	cork.Material = Enum.Material.Wood
	cork.CanCollide = false
	cork.Massless = true
	cork.CFrame = handle.CFrame * CFrame.new(0, 0, 2.8)
	local corkWeld = Instance.new("WeldConstraint")
	corkWeld.Part0 = handle
	corkWeld.Part1 = cork
	corkWeld.Parent = cork
	cork.Parent = tool

	local tip = Instance.new("Attachment")
	tip.Name = "Tip"
	tip.Position = Vector3.new(0, 0, -3.45)
	tip.Parent = handle

	tool.Parent = player:FindFirstChild("Backpack")
end

local function findBag(profile: Data.Profile, uid: any): (number?, FishLogic.Item?)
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
			return false, "Fish not found"
		end
		table.remove(profile.Bag, i)
		local value = FishLogic.Value(item)
		State.AddCash(player, value, true)
		return true, "Sold for " .. Format.Cash(value)
	elseif action == "Fav" then
		local _, item = findBag(profile, uid)
		if not item then
			return false, "Fish not found"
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
				total += FishLogic.Value(item)
				count += 1
			end
		end
		if count == 0 then
			return false, "Nothing to sell"
		end
		profile.Bag = keep
		State.AddCash(player, total, true)
		return true, string.format("Sold %d fish for %s", count, Format.Cash(total))
	end
	return false, "Unknown action"
end

local function buyRod(player: Player, rodId: any): (boolean, string)
	local profile = Data.Get(player)
	local rod = if type(rodId) == "string" then Config.RodById[rodId] else nil
	if not profile or not rod then
		return false, "Unknown rod"
	end
	if profile.Rods[rod.Id] then
		return false, "You already own this rod"
	end
	if rod.Source ~= "Shop" or rod.Price == nil then
		return false, "This rod can't be bought with cash"
	end
	local price = rod.Price :: number
	if profile.Cash < price then
		return false, "Not enough cash!"
	end
	profile.Cash -= price
	profile.Rods[rod.Id] = true
	profile.Rod = rod.Id
	ShopService.GiveRodTool(player)
	State.MarkDirty(player)
	return true, "Bought " .. rod.Name .. "! 🎣"
end

local function equipRod(player: Player, rodId: any): (boolean, string)
	local profile = Data.Get(player)
	if not profile or type(rodId) ~= "string" or not profile.Rods[rodId] then
		return false, "You don't own this rod"
	end
	profile.Rod = rodId
	ShopService.GiveRodTool(player)
	State.MarkDirty(player)
	return true, "Equipped " .. Config.RodById[rodId].Name
end

local function rebirth(player: Player): (boolean, string)
	local profile = Data.Get(player)
	if not profile then
		return false, "Loading..."
	end
	local cost = FishLogic.RebirthCost(profile.Rebirths)
	if profile.Cash < cost then
		return false, "You need " .. Format.Cash(cost) .. " to rebirth"
	end
	profile.Rebirths += 1
	profile.Cash = Config.StartCash
	profile.Stored = 0
	profile.Bag = {}
	BaseService.ClearTanks(player)
	State.MarkDirty(player)
	Remotes.NotifyAll("♻️ " .. player.DisplayName .. " reached Rebirth " .. profile.Rebirths .. "!", Color3.fromRGB(200, 140, 255))
	return true, "Rebirth complete! Your cash multiplier is now x" .. string.format("%.1f", 1 + Config.Rebirth.CashBonus * profile.Rebirths)
end

function ShopService.Init()
	Remotes.BagAction.OnServerInvoke = bagAction
	Remotes.BuyRod.OnServerInvoke = buyRod
	Remotes.EquipRod.OnServerInvoke = equipRod
	Remotes.Rebirth.OnServerInvoke = rebirth
end

return ShopService
