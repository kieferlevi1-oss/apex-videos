--!strict
-- Client: HUD, Frachtraum, Hangar, Werkbank, Atlas, Belohnungen, Rebirth, Store,
-- LAUNCH-Knopf, Alarm beim Klauen, passende Robux-Angebote und Professor Zorp.
-- Controller zuerst: Steuerkreuz öffnet Fenster, B schließt, Y startet die Rakete.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local MarketplaceService = game:GetService("MarketplaceService")
local SocialService = game:GetService("SocialService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local AlienLogic = require(ReplicatedStorage.Shared.AlienLogic)
local Ui = require(script.Parent.Ui)
local Flight = require(script.Parent.Flight)
local Atlas = require(script.Parent.Atlas)
local Progress = require(script.Parent.Progress)
local Zorp = require(script.Parent.Zorp)
local FactoryFx = require(script.Parent.FactoryFx)

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local function remote(name: string): any
	return Remotes:WaitForChild(name)
end

local C = Ui.Colors

------------------------------------------------------------------------
-- Zustand vom Server
------------------------------------------------------------------------
local S: any = nil
local stateChanged = Instance.new("BindableEvent")

remote("Sync").OnClientEvent:Connect(function(snapshot)
	S = snapshot
	S.ClockOffset = os.time() - snapshot.ServerTime
	stateChanged:Fire()
end)

local function serverNow(): number
	return os.time() - (if S then S.ClockOffset else 0)
end

------------------------------------------------------------------------
-- Bildschirm
------------------------------------------------------------------------
local screen = Ui.new("ScreenGui", {
	Name = "RocketCatchUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

------------------------------------------------------------------------
-- Benachrichtigungen
------------------------------------------------------------------------
local toastHolder = Ui.new("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -200),
	Size = UDim2.new(0.6, 0, 0, 200),
	BackgroundTransparency = 1,
	Parent = screen,
})
Ui.new("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = toastHolder })
local toastOrder = 0

local function notify(text: string, color: Color3?)
	toastOrder += 1
	local t = Ui.label({
		Text = text,
		TextColor3 = color or C.Text,
		Size = UDim2.new(1, 0, 0, 30),
		LayoutOrder = toastOrder,
		TextTransparency = 1,
		Parent = toastHolder,
	})
	TweenService:Create(t, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()
	task.delay(4, function()
		local tw = TweenService:Create(t, TweenInfo.new(0.4), { TextTransparency = 1 })
		tw:Play()
		tw.Completed:Wait()
		t:Destroy()
	end)
	local labels = {}
	for _, c in toastHolder:GetChildren() do
		if c:IsA("TextLabel") then
			table.insert(labels, c)
		end
	end
	if #labels > 5 then
		table.sort(labels, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		labels[1]:Destroy()
	end
end

remote("Notify").OnClientEvent:Connect(notify)

-- Großer Banner bei seltenen Fängen im Server
local banner = Ui.label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 96), Size = UDim2.new(0.7, 0, 0, 40), Text = "", Visible = false, Parent = screen })
remote("BigCatch").OnClientEvent:Connect(function(name: string, alienName: string, rarity: string)
	local r = Config.RarityById[rarity]
	banner.Text = "🎉 " .. name .. " caught a " .. string.upper(rarity) .. " " .. alienName .. "!"
	banner.TextColor3 = if r then r.Color else C.Gold
	banner.Visible = true
	task.delay(5, function()
		banner.Visible = false
	end)
end)

local function call(remoteName: string, ...: any): (boolean, string)
	local ok, a, b = pcall(function(...)
		return remote(remoteName):InvokeServer(...)
	end, ...)
	if not ok then
		return false, "Something went wrong"
	end
	return a == true, tostring(b or "")
end

-- Wie call, aber das zweite Ergebnis bleibt eine Tabelle (für den Flug)
local function callRaw(remoteName: string, ...: any): (boolean, any)
	local ok, a, b = pcall(function(...)
		return remote(remoteName):InvokeServer(...)
	end, ...)
	if not ok then
		return false, "Something went wrong"
	end
	if remoteName == "Land" then
		return a ~= nil, a
	end
	return a == true, b
end

------------------------------------------------------------------------
-- Robux-Angebote an passenden Orten (nicht als lange Liste).
-- where = Config Where-Feld. Höchstens alle 3 Minuten pro Ort, nur wenn ID > 0.
------------------------------------------------------------------------
local offerCard = Ui.new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 150), Size = UDim2.fromOffset(280, 120), BackgroundColor3 = C.Panel, Visible = false, Parent = screen })
Ui.corner(16).Parent = offerCard
local offerStroke = Ui.stroke(4)
offerStroke.Color = C.Gold
offerStroke.Parent = offerCard
local offerTitle = Ui.label({ Text = "", TextColor3 = C.Gold, Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -50, 0, 28), TextXAlignment = Enum.TextXAlignment.Left, Parent = offerCard })
local offerText = Ui.label({ Text = "", TextColor3 = C.Sub, TextWrapped = true, Position = UDim2.fromOffset(10, 36), Size = UDim2.new(1, -20, 0, 32), TextXAlignment = Enum.TextXAlignment.Left, Parent = offerCard })
local offerBuy: () -> () = function() end
local offerButton = Ui.button({ Text = "", BackgroundColor3 = C.Green, Position = UDim2.new(0, 10, 1, -46), Size = UDim2.new(1, -20, 0, 38), Parent = offerCard }, function()
	offerBuy()
	offerCard.Visible = false
end)
Ui.button({ Text = "X", BackgroundColor3 = C.Red, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(32, 32), Parent = offerCard }, function()
	offerCard.Visible = false
end)
local lastOffer: { [string]: number } = {}

local function offer(where: string, force: boolean?)
	if not S then
		return
	end
	local now = os.clock()
	if not force and now - (lastOffer[where] or -999) < 180 then
		return
	end
	for _, pass in Config.GamePasses do
		local id = Config.ProductIds.GamePasses[pass.Key] or 0
		if pass.Where == where and id > 0 and not S.Passes[pass.Key] then
			lastOffer[where] = now
			offerTitle.Text = pass.Icon .. " " .. pass.Name
			offerText.Text = pass.Description
			offerButton.Text = "R$ " .. pass.Price
			offerBuy = function()
				MarketplaceService:PromptGamePassPurchase(player, id)
			end
			offerCard.Visible = true
			task.delay(12, function()
				if lastOffer[where] == now then
					offerCard.Visible = false
				end
			end)
			return
		end
	end
	for _, product in Config.DevProducts do
		local id = Config.ProductIds.DevProducts[product.Key] or 0
		if product.Where == where and id > 0 then
			lastOffer[where] = now
			offerTitle.Text = product.Icon .. " " .. product.Name
			offerText.Text = product.Description
			offerButton.Text = "R$ " .. product.Price
			offerBuy = function()
				MarketplaceService:PromptProductPurchase(player, id)
			end
			offerCard.Visible = true
			task.delay(12, function()
				if lastOffer[where] == now then
					offerCard.Visible = false
				end
			end)
			return
		end
	end
end

-- Direkter Kauf über einen Stand ("Pass:VIP", "Product:FuelRefill")
local function buyByKey(kind: string, key: string)
	if kind == "Pass" then
		local id = Config.ProductIds.GamePasses[key] or 0
		if S and S.Passes[key] then
			notify("✅ You already own this!", C.Green)
		elseif id > 0 then
			MarketplaceService:PromptGamePassPurchase(player, id)
		else
			notify("Coming soon! 🚧", C.Sub)
		end
	else
		local id = Config.ProductIds.DevProducts[key] or 0
		if id > 0 then
			MarketplaceService:PromptProductPurchase(player, id)
		else
			notify("Coming soon! 🚧", C.Sub)
		end
	end
end

------------------------------------------------------------------------
-- HUD oben: Geld und Einkommen
------------------------------------------------------------------------
local cashPill = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(260, 54), BackgroundColor3 = C.Panel, Parent = screen })
Ui.corner(27).Parent = cashPill
Ui.stroke(4).Parent = cashPill
local cashLabel = Ui.label({ Text = "💰 $0", Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, 2), TextColor3 = Color3.fromRGB(140, 255, 140), Parent = cashPill })
local incomeLabel = Ui.label({ Text = "+$0/s", Size = UDim2.new(1, -20, 0, 18), Position = UDim2.fromOffset(10, 34), TextColor3 = C.Sub, Parent = cashPill })

-- Boosts mittig unter dem Geld (links Knöpfe, rechts Spielerliste – so überlappt nichts)
local boostList = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 66), Size = UDim2.fromOffset(240, 200), BackgroundTransparency = 1, Parent = screen })
Ui.new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = boostList })

local function boostRow(order: number, color: Color3): TextLabel
	return Ui.label({ Text = "", TextColor3 = color, Size = UDim2.new(1, 0, 0, 20), TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = order, Visible = false, Parent = boostList })
end
local luckRow = boostRow(1, Color3.fromRGB(140, 255, 160))
local eventRow = boostRow(2, Color3.fromRGB(80, 220, 255))
local serverLuckRow = boostRow(3, C.Gold)
local potionRow = boostRow(4, Color3.fromRGB(220, 140, 255))
local capsuleRow = boostRow(5, C.Pink)
local friendRow = boostRow(6, Color3.fromRGB(255, 160, 210))
local shieldRow = boostRow(7, Color3.fromRGB(120, 210, 255))
local refillRow = boostRow(8, Color3.fromRGB(255, 170, 60))
local nextEventRow = boostRow(9, C.Sub)

------------------------------------------------------------------------
-- Panels
------------------------------------------------------------------------
local bagPanel = Ui.panel(screen, "📦 Cargo", C.Blue)
local hangarPanel = Ui.panel(screen, "🛠️ Hangar", C.Blue)
local storePanel = Ui.panel(screen, "💎 Store", C.Green)
local indexPanel = Ui.panel(screen, "📖 Alien Atlas", C.Purple)
local awardsPanel = Ui.panel(screen, "🏆 Awards", C.Gold)
local workbenchPanel = Ui.panel(screen, "🔧 Workbench", Color3.fromRGB(255, 150, 40))
local rewardsPanel = Ui.panel(screen, "🎁 Rewards", C.Pink)
local rebirthPanel = Ui.panel(screen, "♻️ Rebirth", Color3.fromRGB(120, 70, 220))

------------------------------------------------------------------------
-- Frachtraum (Cargo)
------------------------------------------------------------------------
local bagTop = Ui.new("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Parent = bagPanel.Body })
local bagCount = Ui.label({ Text = "", Size = UDim2.new(0.5, 0, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, Parent = bagTop })
Ui.button({ Text = "💰 Sell all (not ⭐)", BackgroundColor3 = C.Green, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.42, 0, 1, 0), Parent = bagTop }, function()
	local _, msg = call("BagAction", "SellAll")
	notify(msg, C.Gold)
end)
local bagGrid = Ui.scroll(bagPanel.Body, { Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 1, -110) })
Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(128, 92), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = bagGrid })
Ui.padding(4).Parent = bagGrid
local actionBar = Ui.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 54), BackgroundTransparency = 1, Parent = bagPanel.Body })
local selectedLabel = Ui.label({ Text = "Pick an alien", Size = UDim2.new(0.3, 0, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, Parent = actionBar })
local selectedUid: string? = nil

local function bagActionButton(text: string, color: Color3, x: number, action: string)
	Ui.button({ Text = text, BackgroundColor3 = color, Position = UDim2.new(x, 0, 0, 4), Size = UDim2.new(0.22, 0, 1, -8), Parent = actionBar }, function()
		if not selectedUid then
			notify("Pick an alien first")
			return
		end
		local ok, msg = call("BagAction", action, selectedUid)
		notify(msg, if ok then C.Gold else C.Red)
		if action ~= "Fav" then
			selectedUid = nil
		end
	end)
end
bagActionButton("🏠 To pen", C.Blue, 0.31, "Place")
bagActionButton("💰 Sell", C.Green, 0.545, "Sell")
bagActionButton("⭐ Fav", C.Gold, 0.78, "Fav")

local function sizeText(item: any): string
	local size = AlienLogic.SizeOf(item).Id
	return if size == "" then "Normal" else size
end

local function renderBag()
	if not S then
		return
	end
	Ui.clear(bagGrid)
	bagCount.Text = string.format("📦 %d/%d   🏠 %d/%d", #S.Bag, Config.BagSize, S.PensUsed, S.PenSlots)
	local items = table.clone(S.Bag)
	table.sort(items, function(a, b)
		return AlienLogic.Value(a) > AlienLogic.Value(b)
	end)
	local selectedStillThere = false
	for i, item in items do
		local def = Config.AlienById[item.Id]
		if def then
			local rarity = Config.RarityById[def.Rarity]
			local isSelected = item.Uid == selectedUid
			if isSelected then
				selectedStillThere = true
			end
			local card = Ui.button({ Text = "", LayoutOrder = i, BackgroundColor3 = if isSelected then C.PanelLight:Lerp(rarity.Color, 0.35) else C.PanelLight, Parent = bagGrid }, function()
				selectedUid = item.Uid
				renderBag()
			end)
			local stroke = card:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Color = rarity.Color
			end
			Ui.label({ Text = (if item.Fav then "⭐ " else "") .. AlienLogic.DisplayName(item), Size = UDim2.new(1, 0, 0.4, 0), Parent = card })
			Ui.label({ Text = def.Rarity .. " • " .. sizeText(item), TextColor3 = rarity.Color, Position = UDim2.fromScale(0, 0.42), Size = UDim2.new(1, 0, 0.26, 0), Parent = card })
			Ui.label({ Text = Format.Cash(AlienLogic.Value(item)), TextColor3 = Color3.fromRGB(140, 255, 140), Position = UDim2.fromScale(0, 0.7), Size = UDim2.new(1, 0, 0.28, 0), Parent = card })
		end
	end
	if not selectedStillThere then
		selectedUid = nil
	end
	if selectedUid then
		for _, item in S.Bag do
			if item.Uid == selectedUid then
				selectedLabel.Text = AlienLogic.DisplayName(item)
			end
		end
	else
		selectedLabel.Text = if #S.Bag == 0 then "Launch to catch! 🚀" else "Pick an alien"
	end
end

------------------------------------------------------------------------
-- Listen-Zeilen (Hangar und Store)
------------------------------------------------------------------------
local function listIn(panel: Ui.Panel): ScrollingFrame
	local scroll = Ui.scroll(panel.Body)
	Ui.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
	Ui.padding(4).Parent = scroll
	return scroll
end
local hangarList = listIn(hangarPanel)
local storeList = listIn(storePanel)

local function shopRow(parent: Instance, order: number, title: string, subtitle: string, color: Color3): Frame
	local row = Ui.new("Frame", { Size = UDim2.new(1, -8, 0, 74), BackgroundColor3 = C.PanelLight, LayoutOrder = order, Parent = parent })
	Ui.corner(12).Parent = row
	local stroke = Ui.stroke(3)
	stroke.Color = color
	stroke.Parent = row
	Ui.label({ Text = title, TextColor3 = color, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(0.62, 0, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
	Ui.label({ Text = subtitle, TextColor3 = C.Sub, Position = UDim2.fromOffset(12, 40), Size = UDim2.new(0.62, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
	return row
end

local function rowButton(row: Frame, text: string, color: Color3, onClick: () -> ())
	Ui.button({ Text = text, BackgroundColor3 = color, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0.32, 0, 0, 50), Parent = row }, onClick)
end

local SOURCE_TEXT = {
	Code = "🎟️ Secret code",
	Referral = "💌 Invite " .. Config.Friends.ReferralRocketAt .. " friends",
	GamePass = "💎 Game pass",
	Award = "🏆 Award",
	Starter = "🎁 Starter pack",
	Leaderboard = "👑 Top player",
}

local function renderHangar()
	if not S then
		return
	end
	Ui.clear(hangarList)
	for i, rocket in Config.Rockets do
		local stats = string.format("🍀 x%.2f   🚀 x%.2f", rocket.Luck, rocket.Speed)
		local row = shopRow(hangarList, i, rocket.Name, stats, rocket.Body:Lerp(Color3.new(1, 1, 1), 0.35))
		if S.Rocket == rocket.Id then
			rowButton(row, "✅ Equipped", C.Grey, function() end)
		elseif S.Rockets[rocket.Id] then
			rowButton(row, "Equip", C.Blue, function()
				local ok, msg = call("EquipRocket", rocket.Id)
				notify(msg, if ok then C.Gold else C.Red)
			end)
		elseif rocket.Source == "Shop" and rocket.Price then
			local price = rocket.Price :: number
			rowButton(row, Format.Cash(price), if S.Cash >= price then C.Green else C.Grey, function()
				local ok, msg = call("BuyRocket", rocket.Id)
				notify(msg, if ok then C.Gold else C.Red)
			end)
		else
			rowButton(row, SOURCE_TEXT[rocket.Source] or "", C.Purple, function()
				if rocket.Source == "GamePass" then
					buyByKey("Pass", if rocket.Id == "cosmic" then "CosmicRocket" else "RocketGarage")
				elseif rocket.Source == "Award" then
					awardsPanel.Open()
				elseif rocket.Source == "Starter" then
					buyByKey("Product", "StarterPack")
				else
					rewardsPanel.Open()
				end
			end)
		end
	end
end

local function renderStore()
	if not S then
		return
	end
	Ui.clear(storeList)
	local order = 0
	for _, pass in Config.GamePasses do
		local id = Config.ProductIds.GamePasses[pass.Key] or 0
		if id > 0 then
			order += 1
			local row = shopRow(storeList, order, pass.Icon .. " " .. pass.Name, pass.Description, C.Gold)
			if S.Passes[pass.Key] then
				rowButton(row, "✅ Owned", C.Grey, function() end)
			else
				rowButton(row, "R$ " .. pass.Price, C.Green, function()
					MarketplaceService:PromptGamePassPurchase(player, id)
				end)
			end
		end
	end
	for _, product in Config.DevProducts do
		local id = Config.ProductIds.DevProducts[product.Key] or 0
		if id > 0 then
			order += 1
			local row = shopRow(storeList, order, product.Icon .. " " .. product.Name, product.Description, C.Pink)
			rowButton(row, "R$ " .. product.Price, C.Green, function()
				MarketplaceService:PromptProductPurchase(player, id)
			end)
		end
	end
	if order == 0 then
		shopRow(storeList, 1, "Coming soon!", "The store opens with the next update.", C.Sub)
	end
end

------------------------------------------------------------------------
-- Atlas
------------------------------------------------------------------------
local drawBook = Atlas.Init(indexPanel)
FactoryFx.Init()
local function renderIndex()
	if S then
		drawBook(S)
	end
end

------------------------------------------------------------------------
-- Rewards
------------------------------------------------------------------------
local rewardsList = Ui.scroll(rewardsPanel.Body)
Ui.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = rewardsList })
Ui.padding(4).Parent = rewardsList

local function rewardText(r: any): string
	local parts = {}
	if r.Cash then
		table.insert(parts, Format.Cash(r.Cash * (1 + (if S then S.Rebirths else 0))))
	end
	if r.LuckMinutes then
		table.insert(parts, Config.Luck.PersonalPotion .. "x Luck " .. r.LuckMinutes .. "m")
	end
	if r.MysteryCapsule then
		table.insert(parts, r.MysteryCapsule .. "x 🎁 Capsule")
	end
	if r.FuelRefill then
		table.insert(parts, r.FuelRefill .. "x ⛽ Refill")
	end
	if r.Rocket then
		table.insert(parts, Config.RocketById[r.Rocket].Name)
	end
	return table.concat(parts, " + ")
end

local buildRewards: () -> ()
local playtimeButtons: { [number]: TextButton } = {}
local dailyButton: TextButton? = nil

local function sectionTitle(text: string, order: number)
	Ui.label({ Text = text, Size = UDim2.new(1, -8, 0, 32), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order, Parent = rewardsList })
end

buildRewards = function()
	Ui.clear(rewardsList)
	playtimeButtons = {}
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	-- Codes
	sectionTitle("🎟️ Codes", nextOrder())
	local codeRow = Ui.new("Frame", { Size = UDim2.new(1, -8, 0, 54), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = rewardsList })
	local box = Ui.new("TextBox", { PlaceholderText = "Enter code…", Text = "", Font = Ui.Font, TextScaled = true, ClearTextOnFocus = false, BackgroundColor3 = Color3.fromRGB(240, 240, 250), TextColor3 = Color3.fromRGB(20, 20, 40), Size = UDim2.new(0.64, 0, 1, 0), Parent = codeRow })
	Ui.corner(10).Parent = box
	Ui.stroke(3).Parent = box
	Ui.button({ Text = "Redeem", BackgroundColor3 = C.Green, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.33, 0, 1, 0), Parent = codeRow }, function()
		local ok, msg = call("Redeem", box.Text)
		notify(msg, if ok then C.Gold else C.Red)
		if ok then
			box.Text = ""
		end
	end)

	-- Daily
	sectionTitle("📅 Daily reward", nextOrder())
	local dailyRow = Ui.new("Frame", { Size = UDim2.new(1, -8, 0, 54), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = rewardsList })
	local streak = if S then S.DailyStreak else 0
	local nextDay = ((streak % #Config.DailyRewards) + 1)
	Ui.label({ Text = "Streak: " .. streak .. " 🔥  Next: " .. rewardText(Config.DailyRewards[nextDay]), Size = UDim2.new(0.64, 0, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, Parent = dailyRow })
	dailyButton = Ui.button({ Text = "Claim", BackgroundColor3 = C.Green, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.33, 0, 1, 0), Parent = dailyRow }, function()
		local ok, msg = call("ClaimDaily")
		notify(msg, if ok then C.Gold else C.Red)
	end)

	-- Alien-Kapseln (nur aus Belohnungen und Codes)
	local capsules = if S then S.MysteryCapsule else 0
	if capsules > 0 then
		sectionTitle("🎁 Alien capsules", nextOrder())
		Ui.button({ Text = "Open capsule (" .. capsules .. " left)", BackgroundColor3 = C.Purple, Size = UDim2.new(1, -8, 0, 54), LayoutOrder = nextOrder(), Parent = rewardsList }, function()
			local ok, msg = call("OpenCapsule")
			notify(msg, if ok then C.Gold else C.Red)
			buildRewards()
		end)
		local odds = {}
		for _, o in Config.CapsuleOdds do
			table.insert(odds, string.format("%s %d%%", o.Rarity, math.floor(o.Chance * 100 + 0.5)))
		end
		Ui.label({ Text = "Odds: " .. table.concat(odds, " • "), TextColor3 = C.Sub, Size = UDim2.new(1, -8, 0, 24), LayoutOrder = nextOrder(), Parent = rewardsList })
	end

	-- Spielzeit
	sectionTitle("⏰ Playtime gifts", nextOrder())
	for i, reward in Config.PlaytimeRewards do
		local row = Ui.new("Frame", { Size = UDim2.new(1, -8, 0, 46), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = rewardsList })
		Ui.label({ Text = reward.Minutes .. " min: " .. rewardText(reward), Size = UDim2.new(0.64, 0, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		playtimeButtons[i] = Ui.button({ Text = "", BackgroundColor3 = C.Grey, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.33, 0, 1, 0), Parent = row }, function()
			local ok, msg = call("ClaimPlaytime", i)
			notify(msg, if ok then C.Gold else C.Red)
		end)
	end

	-- Freunde
	sectionTitle("💌 Invite friends", nextOrder())
	Ui.label({
		Text = string.format(
			"Per friend who joins: %s + 2x luck. %d friends = Crew Rocket! Playing together: +%d%% cash & luck per friend.",
			Format.Cash(Config.Friends.ReferralInviterCash),
			Config.Friends.ReferralRocketAt,
			math.floor(Config.Friends.BoostPerFriend * 100)
		),
		TextColor3 = C.Sub,
		TextWrapped = true,
		Size = UDim2.new(1, -8, 0, 48),
		LayoutOrder = nextOrder(),
		Parent = rewardsList,
	})
	Ui.label({ Text = "Friends invited: " .. (if S then S.ReferralsClaimed else 0), Size = UDim2.new(1, -8, 0, 26), LayoutOrder = nextOrder(), Parent = rewardsList })
	Ui.button({ Text = "👫 Invite friends", BackgroundColor3 = C.Pink, Size = UDim2.new(1, -8, 0, 54), LayoutOrder = nextOrder(), Parent = rewardsList }, function()
		local ok, can = pcall(function()
			return SocialService:CanSendGameInviteAsync(player)
		end)
		if ok and can then
			SocialService:PromptGameInvite(player)
		else
			notify("Invites aren't available right now", C.Red)
		end
	end)
end

local function updateRewardTimers(): boolean
	if not S then
		return false
	end
	local anyReady = false
	local elapsed = serverNow() - S.SessionStart
	for i, reward in Config.PlaytimeRewards do
		local b = playtimeButtons[i]
		local claimed = S.PlaytimeClaimed[tostring(i)] == true
		local left = reward.Minutes * 60 - elapsed
		local ready = not claimed and left <= 0
		if ready then
			anyReady = true
		end
		if b then
			if claimed then
				b.Text = "✅"
				b.BackgroundColor3 = C.Grey
			elseif ready then
				b.Text = "Claim!"
				b.BackgroundColor3 = C.Green
			else
				b.Text = Format.Time(left)
				b.BackgroundColor3 = C.Grey
			end
		end
	end
	local today = math.floor(serverNow() / 86400)
	local dailyReady = S.DailyDay ~= today
	if dailyReady then
		anyReady = true
	end
	if dailyButton then
		dailyButton.Text = if dailyReady then "Claim!" else "Tomorrow"
		dailyButton.BackgroundColor3 = if dailyReady then C.Green else C.Grey
	end
	return anyReady
end

------------------------------------------------------------------------
-- Auszeichnungen und Werkbank
------------------------------------------------------------------------
local drawAwards, countAwards = Progress.Awards(awardsPanel, call, notify, rewardText)
local drawWorkbench = Progress.Workbench(workbenchPanel, call, notify)
local function renderAwards()
	if S then
		drawAwards(S)
	end
end
local function renderWorkbench()
	if S then
		drawWorkbench(S)
	end
end

------------------------------------------------------------------------
-- Rebirth
------------------------------------------------------------------------
local rebirthInfo = Ui.label({ Text = "", TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, 0, 0.62, 0), TextScaled = true, Parent = rebirthPanel.Body })
local rebirthBarBack = Ui.new("Frame", { Position = UDim2.fromScale(0, 0.66), Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = Color3.fromRGB(20, 25, 45), Parent = rebirthPanel.Body })
Ui.corner(11).Parent = rebirthBarBack
local rebirthBar = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.Purple, Parent = rebirthBarBack })
Ui.corner(11).Parent = rebirthBar
local rebirthButton = Ui.button({ Text = "♻️ REBIRTH", BackgroundColor3 = C.Purple, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(0.6, 0, 0, 56), Parent = rebirthPanel.Body }, function()
	local ok, msg = call("Rebirth")
	notify(msg, if ok then C.Gold else C.Red)
	if ok then
		rebirthPanel.Close()
	end
end)

local function renderRebirth()
	if not S then
		return
	end
	local cost = AlienLogic.RebirthCost(S.Rebirths)
	rebirthInfo.Text = string.format(
		"Rebirths: %d\nCost: %s\n✨ Cash x%.2f  •  🍀 Luck x%.2f\n⚠️ Resets cash, cargo, pen aliens and rocket parts. Keeps pens, rockets, atlas, awards and passes.",
		S.Rebirths,
		Format.Cash(cost),
		1 + Config.Rebirth.CashBonus * (S.Rebirths + 1),
		1 + Config.Rebirth.LuckBonus * (S.Rebirths + 1)
	)
	rebirthBar.Size = UDim2.fromScale(math.clamp(S.Cash / cost, 0, 1), 1)
	rebirthButton.BackgroundColor3 = if S.Cash >= cost then C.Purple else C.Grey
end

------------------------------------------------------------------------
-- Linke Knopfleiste (große Knöpfe, auch mit Controller gut erreichbar)
------------------------------------------------------------------------
local sideBar = Ui.new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(154, 4 * 80), BackgroundTransparency = 1, Parent = screen })
local sideGrid = Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(72, 72), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sideBar })

-- Großer LAUNCH-Knopf rechts unten (Controller: Y, PC: Q)
local launchButton: TextButton
local flight: any = nil
launchButton = Ui.button({ Text = "🚀 LAUNCH", BackgroundColor3 = Color3.fromRGB(255, 120, 40), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -180), Size = UDim2.fromOffset(170, 76), Parent = screen }, function()
	if flight then
		flight.Launch()
	end
end)
local launchKey = Ui.label({ Text = "", TextColor3 = C.Sub, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.fromOffset(120, 18), Parent = launchButton })

local allPanels = { bagPanel, hangarPanel, storePanel, indexPanel, rewardsPanel, awardsPanel, workbenchPanel, rebirthPanel }

-- Kleine Bildschirme (Handy): drei Spalten oben links, damit der Steuerkreis unten frei bleibt
local function layoutHud()
	if screen.AbsoluteSize.Y < 500 then
		sideBar.AnchorPoint = Vector2.zero
		sideBar.Position = UDim2.fromOffset(8, 4)
		sideBar.Size = UDim2.fromOffset(170, 168)
		sideGrid.CellSize = UDim2.fromOffset(52, 52)
		sideGrid.CellPadding = UDim2.fromOffset(6, 6)
		boostList.Position = UDim2.fromOffset(186, 66)
		launchButton.Size = UDim2.fromOffset(130, 60)
		launchButton.Position = UDim2.new(1, -16, 1, -150)
	else
		sideBar.AnchorPoint = Vector2.new(0, 0.5)
		sideBar.Position = UDim2.new(0, 10, 0.5, 0)
		sideBar.Size = UDim2.fromOffset(154, 4 * 80)
		sideGrid.CellSize = UDim2.fromOffset(72, 72)
		sideGrid.CellPadding = UDim2.fromOffset(8, 8)
		boostList.Position = UDim2.fromOffset(174, 66)
		launchButton.Size = UDim2.fromOffset(170, 76)
		launchButton.Position = UDim2.new(1, -20, 1, -180)
	end
	local width = screen.AbsoluteSize.X
	local margin = (width - math.clamp(width * 0.62, 320, 760)) / 2
	local barRight = sideBar.Position.X.Offset + sideBar.Size.X.Offset + 14
	local shift = math.clamp(barRight - margin, 0, math.max(0, margin - 8))
	for _, panel in allPanels do
		panel.Frame.Position = UDim2.new(0.5, shift, 0.52, 0)
	end
	launchKey.Text = if UserInputService.GamepadEnabled then "Ⓨ" elseif UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then "Q" else ""
end
layoutHud()
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutHud)

local function sideButton(order: number, icon: string, text: string, color: Color3, onClick: () -> (), key: string?): TextButton
	local b = Ui.button({ Text = "", BackgroundColor3 = color, Size = UDim2.fromOffset(72, 72), LayoutOrder = order, Parent = sideBar }, onClick)
	Ui.label({ Text = icon, Size = UDim2.fromScale(1, 0.62), Parent = b })
	Ui.label({ Text = text, Position = UDim2.fromScale(0, 0.62), Size = UDim2.fromScale(1, 0.36), Parent = b })
	if key and UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then
		Ui.label({ Text = key, TextColor3 = C.Sub, Size = UDim2.fromOffset(16, 16), Parent = b })
	end
	return b
end
sideButton(1, "📦", "Cargo", C.Blue, bagPanel.Toggle, "B")
sideButton(2, "🔧", "Parts", Color3.fromRGB(255, 150, 40), workbenchPanel.Toggle, "J")
sideButton(3, "🛠️", "Hangar", C.Blue, hangarPanel.Toggle, "H")
sideButton(4, "📖", "Atlas", C.Purple, indexPanel.Toggle, "N")
local rewardsButton = sideButton(5, "🎁", "Rewards", C.Pink, rewardsPanel.Toggle, "R")
local awardsButton = sideButton(6, "🏆", "Awards", C.Gold, awardsPanel.Toggle, "G")
sideButton(7, "♻️", "Rebirth", Color3.fromRGB(120, 70, 220), rebirthPanel.Toggle, "T")
sideButton(8, "💎", "Store", C.Green, storePanel.Toggle, "V")
local rewardsBadge = Ui.label({ Text = "!", TextColor3 = C.Red, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 6, 0, -6), Size = UDim2.fromOffset(26, 26), Visible = false, Parent = rewardsButton })
local awardsBadge = Ui.label({ Text = "!", TextColor3 = C.Red, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 6, 0, -6), Size = UDim2.fromOffset(26, 26), Visible = false, Parent = awardsButton })

bagPanel.OnOpen.Event:Connect(renderBag)
hangarPanel.OnOpen.Event:Connect(function()
	renderHangar()
	offer("Hangar")
end)
storePanel.OnOpen.Event:Connect(renderStore)
indexPanel.OnOpen.Event:Connect(renderIndex)
rewardsPanel.OnOpen.Event:Connect(function()
	buildRewards()
	updateRewardTimers()
end)
rebirthPanel.OnOpen.Event:Connect(renderRebirth)
awardsPanel.OnOpen.Event:Connect(renderAwards)
workbenchPanel.OnOpen.Event:Connect(function()
	renderWorkbench()
	offer("Workbench")
end)

-- Tasten: PC-Buchstaben und Controller-Steuerkreuz öffnen Fenster, B schließt, Y startet
local panelKeys = {
	[Enum.KeyCode.B] = bagPanel,
	[Enum.KeyCode.V] = storePanel,
	[Enum.KeyCode.N] = indexPanel,
	[Enum.KeyCode.R] = rewardsPanel,
	[Enum.KeyCode.T] = rebirthPanel,
	[Enum.KeyCode.G] = awardsPanel,
	[Enum.KeyCode.H] = hangarPanel,
	[Enum.KeyCode.J] = workbenchPanel,
	[Enum.KeyCode.DPadLeft] = bagPanel,
	[Enum.KeyCode.DPadUp] = workbenchPanel,
	[Enum.KeyCode.DPadRight] = rewardsPanel,
	[Enum.KeyCode.DPadDown] = indexPanel,
}
UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.ButtonB then
		Ui.CloseOpen()
		return
	end
	if UserInputService:GetFocusedTextBox() then
		return
	end
	if (input.KeyCode == Enum.KeyCode.ButtonY or (input.KeyCode == Enum.KeyCode.Q and not processed)) and flight then
		Ui.CloseOpen()
		flight.Launch()
		return
	end
	local panel = panelKeys[input.KeyCode]
	if processed or not panel then
		return
	end
	if flight and flight.IsFlying() then
		return
	end
	panel.Toggle()
end)

-- Stände und Prompts auf der Karte
local panelByKey = { Bag = bagPanel, Rewards = rewardsPanel, Hangar = hangarPanel, Workbench = workbenchPanel, Atlas = indexPanel }
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local key = prompt:GetAttribute("OpensUi")
	if type(key) ~= "string" then
		return
	end
	if key == "Launch" then
		if flight then
			flight.Launch()
		end
		return
	end
	local kind, name = string.match(key, "^(%a+):(%w+)$")
	if kind and name then
		buyByKey(kind, name)
		return
	end
	local panel = panelByKey[key]
	if panel then
		panel.Open()
	end
end)

------------------------------------------------------------------------
-- Prompts filtern: Besitzer sieht "Take", andere "STEAL"; Stationsgeräte nur für den Besitzer
------------------------------------------------------------------------
local function plotOwnerOf(inst: Instance): any
	local node: Instance? = inst
	while node do
		if node:GetAttribute("PlotIndex") ~= nil then
			return node:GetAttribute("OwnerUserId")
		end
		node = node.Parent
	end
	return nil
end

local function filterPrompt(prompt: ProximityPrompt)
	local kind = prompt:GetAttribute("PromptKind")
	local ownerOnly = prompt:GetAttribute("OwnerOnly") == true
	if not kind and not ownerOnly then
		return
	end
	local pad = prompt.Parent
	local normal = prompt.MaxActivationDistance
	local function apply()
		if kind then
			local owner = if pad then pad:GetAttribute("OwnerUserId") else nil
			local mine = owner == player.UserId
			local visible = (kind == "Take" and mine) or (kind == "Steal" and not mine)
			prompt.MaxActivationDistance = if visible then normal else 0
		else
			prompt.MaxActivationDistance = if plotOwnerOf(prompt) == player.UserId then normal else 0
		end
	end
	apply()
	if pad then
		pad:GetAttributeChangedSignal("OwnerUserId"):Connect(apply)
	end
	if ownerOnly then
		task.spawn(function()
			while prompt.Parent do
				task.wait(2)
				apply()
			end
		end)
	end
end
for _, d in Workspace:GetDescendants() do
	if d:IsA("ProximityPrompt") then
		filterPrompt(d)
	end
end
Workspace.DescendantAdded:Connect(function(d)
	if d:IsA("ProximityPrompt") then
		filterPrompt(d)
	end
end)

------------------------------------------------------------------------
-- Regenbogen-Aliens und schwebende Aliens in den Gehegen
------------------------------------------------------------------------
RunService.RenderStepped:Connect(function()
	local hue = (os.clock() * 0.25) % 1
	for _, model in CollectionService:GetTagged("RainbowAlien") do
		if model:IsA("Model") and model.PrimaryPart then
			local color = Color3.fromHSV(hue, 0.8, 1)
			for _, p in model:GetChildren() do
				if p:IsA("BasePart") and (p.Name == "Body" or p.Name == "Skin" or p.Name == "Puff" or p.Name == "Segment") then
					p.Color = color
				end
			end
		end
	end
end)

------------------------------------------------------------------------
-- VIP-Chat-Tag
------------------------------------------------------------------------
TextChatService.OnIncomingMessage = function(message: TextChatMessage)
	local props = Instance.new("TextChatMessageProperties")
	if message.TextSource then
		local p = Players:GetPlayerByUserId(message.TextSource.UserId)
		if p and p:GetAttribute("VIP") then
			props.PrefixText = "<font color='#FFD24A'>[VIP]</font> " .. message.PrefixText
		end
	end
	return props
end

------------------------------------------------------------------------
-- Professor Zorp (Einstieg ohne Text-Tutorial)
------------------------------------------------------------------------
local zorp = Zorp.Init(screen, function()
	remote("TutorialDone"):FireServer()
end)
local zorpStarted = false

------------------------------------------------------------------------
-- Alarm: jemand klaut gerade aus meiner Station
------------------------------------------------------------------------
local alarm = Ui.label({ Text = "", TextColor3 = C.Red, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.new(0.8, 0, 0, 60), Visible = false, Parent = screen })
remote("Alarm").OnClientEvent:Connect(function(thiefName: string, alienName: string)
	alarm.Text = "🚨 " .. thiefName .. " is stealing your " .. alienName .. "! 🚨"
	alarm.Visible = true
	task.spawn(function()
		for i = 1, 10 do
			alarm.TextTransparency = if i % 2 == 0 then 0 else 0.5
			task.wait(0.25)
		end
		alarm.Visible = false
	end)
	offer("Stolen", true)
end)

------------------------------------------------------------------------
-- Landung: kurze Zusammenfassung
------------------------------------------------------------------------
local summary = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(380, 210), BackgroundColor3 = C.Panel, Visible = false, Parent = screen })
Ui.corner(18).Parent = summary
Ui.stroke(5).Parent = summary
local summaryTitle = Ui.label({ Text = "🪂 LANDED!", Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 40), Parent = summary })
local summaryText = Ui.label({ Text = "", TextWrapped = true, Position = UDim2.fromOffset(16, 54), Size = UDim2.new(1, -32, 0, 90), Parent = summary })
Ui.button({ Text = "🚀 FLY AGAIN", BackgroundColor3 = Color3.fromRGB(255, 120, 40), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(0.7, 0, 0, 48), Parent = summary }, function()
	summary.Visible = false
	if flight then
		flight.Launch()
	end
end)

-- Starter-Angebot: nach dem ersten Flug 24 Stunden sichtbar (nur wenn angelegt)
local starterButton = Ui.button({ Text = "🎁 STARTER PACK", BackgroundColor3 = C.Pink, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -268), Size = UDim2.fromOffset(170, 44), Visible = false, Parent = screen }, function()
	buyByKey("Product", "StarterPack")
end)
local firstFlightAt = 0

flight = Flight.Init(screen, callRaw, {
	Notify = notify,
	GetState = function()
		return S
	end,
	OnStart = function()
		Ui.CloseOpen()
		sideBar.Visible = false
		launchButton.Visible = false
		summary.Visible = false
		starterButton.Visible = false
		zorp.Step("Steer")
	end,
	OnEnd = function(result: any)
		sideBar.Visible = true
		launchButton.Visible = true
		if firstFlightAt == 0 then
			firstFlightAt = os.time()
		end
		if result then
			summaryTitle.Text = if result.Record then "🏆 NEW RECORD!" else "🪂 LANDED!"
			summaryText.Text = string.format("🛸 %d aliens caught (worth %s)\n💰 +%s\n🚀 %s m  •  best %s m", result.Count, Format.Cash(result.Value), Format.Cash(result.Cash), Format.Number(result.Altitude), Format.Number(result.Best))
			summary.Visible = true
			task.delay(6, function()
				summary.Visible = false
			end)
			if result.Count == 0 then
				offer("Launch")
			else
				offer("Collect")
			end
		end
		zorp.Step("Back")
	end,
	OnCatch = function(result: any)
		local def = Config.AlienById[result.Item.Id]
		local rarity = Config.RarityById[def.Rarity]
		local newText = if result.New then "  ✨NEW✨" else ""
		notify("🛸 " .. AlienLogic.DisplayName(result.Item) .. " (" .. def.Rarity .. ") +" .. Format.Cash(result.Cash) .. newText, rarity.Color)
	end,
	OnEscape = function(_alienId: string)
		offer("NearMiss")
	end,
	OnZone = function(_zoneId: string) end,
})

------------------------------------------------------------------------
-- Aktualisieren
------------------------------------------------------------------------
stateChanged.Event:Connect(function()
	if not S then
		return
	end
	cashLabel.Text = "💰 " .. Format.Cash(S.Cash)
	incomeLabel.Text = "+" .. Format.Cash(S.Income) .. "/s  •  station: " .. Format.Cash(S.Stored)
	if bagPanel.IsOpen() then
		renderBag()
	end
	if indexPanel.IsOpen() then
		renderIndex()
	end
	if awardsPanel.IsOpen() then
		renderAwards()
	end
	if workbenchPanel.IsOpen() then
		renderWorkbench()
	end
	awardsBadge.Visible = countAwards(S) > 0
	if rebirthPanel.IsOpen() then
		renderRebirth()
	end
	if hangarPanel.IsOpen() then
		renderHangar()
	end
	if storePanel.IsOpen() then
		renderStore()
	end
	if not S.TutorialDone and not zorpStarted then
		zorpStarted = true
		zorp.Step("Start")
		task.delay(3, function()
			zorp.Step("Launch")
			-- LAUNCH-Knopf pulsiert, bis der erste Flug startet
			while not (flight and flight.IsFlying()) and not zorp.Done() do
				TweenService:Create(launchButton, TweenInfo.new(0.4), { Rotation = 4 }):Play()
				task.wait(0.4)
				TweenService:Create(launchButton, TweenInfo.new(0.4), { Rotation = -4 }):Play()
				task.wait(0.4)
			end
			launchButton.Rotation = 0
		end)
	end
	-- Nach der ersten Landung: sobald ein Gehege bezahlbar ist, zeigt Zorp den Bau-Knopf
	if zorpStarted and not zorp.Done() and S.Caught > 0 and S.Cash >= AlienLogic.PenCost(S.PensBuilt) then
		zorp.Step("Build")
	end
end)

-- Timer jede halbe Sekunde
task.spawn(function()
	while true do
		task.wait(0.5)
		if S then
			local now = serverNow()
			luckRow.Visible = true
			luckRow.Text = string.format("🍀 Luck x%.2f", S.Luck)
			local eventId = Workspace:GetAttribute("EventId")
			local eventEnds = Workspace:GetAttribute("EventEnds")
			if type(eventId) == "string" and eventId ~= "" and type(eventEnds) == "number" and eventEnds > now then
				local name = eventId
				local icon = "✨"
				for _, e in Config.Events.List do
					if e.Id == eventId then
						name = e.Name
						icon = e.Icon
						eventRow.TextColor3 = e.Color
					end
				end
				eventRow.Text = icon .. " " .. name .. " " .. Format.Time(eventEnds - now)
				eventRow.Visible = true
				nextEventRow.Visible = false
			else
				eventRow.Visible = false
				local nextAt = Workspace:GetAttribute("NextEventAt")
				if type(nextAt) == "number" and nextAt > now then
					nextEventRow.Text = "Next event in " .. Format.Time(nextAt - now)
					nextEventRow.Visible = true
				end
			end
			local serverLuck = Workspace:GetAttribute("ServerLuckEnds")
			serverLuckRow.Visible = type(serverLuck) == "number" and serverLuck > now
			if serverLuckRow.Visible then
				serverLuckRow.Text = "🌟 2x Server Luck " .. Format.Time((serverLuck :: number) - now)
			end
			potionRow.Visible = S.LuckUntil > now
			if potionRow.Visible then
				potionRow.Text = "🧪 " .. Config.Luck.PersonalPotion .. "x Luck " .. Format.Time(S.LuckUntil - now)
			end
			capsuleRow.Visible = S.MysteryCapsule > 0
			capsuleRow.Text = "🎁 Capsules x" .. S.MysteryCapsule
			friendRow.Visible = S.FriendBoost > 0
			friendRow.Text = string.format("👫 Friends +%d%%", math.floor(S.FriendBoost * 100 + 0.5))
			shieldRow.Visible = S.ShieldUntil > now
			if shieldRow.Visible then
				shieldRow.Text = "🛡️ Protected " .. Format.Time(S.ShieldUntil - now)
			end
			refillRow.Visible = S.FuelRefill > 0
			refillRow.Text = "⛽ Refill ready x" .. S.FuelRefill
			rewardsBadge.Visible = updateRewardTimers()
			local starterOn = Config.ProductIds.DevProducts.StarterPack > 0 and firstFlightAt > 0 and os.time() - firstFlightAt < Config.StarterPack.Hours * 3600
			starterButton.Visible = starterOn and not (flight and flight.IsFlying())
		end
	end
end)
