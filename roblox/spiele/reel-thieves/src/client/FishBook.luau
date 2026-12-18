--!strict
-- Fischbuch: alle Fische als 3D-Karten. Unentdeckte Fische erscheinen als schwarze Umrisse.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local FishModel = require(ReplicatedStorage.Shared.FishModel)
local Ui = require(script.Parent.Ui)

local FishBook = {}

local C = Ui.Colors
local DARK = Color3.fromRGB(25, 28, 40)

type Card = { Button: TextButton, View: ViewportFrame, Name: TextLabel, Known: boolean? }

-- Zeigt einen Fisch im Fenster, unbekannte nur als Umriss
local function showFish(view: ViewportFrame, fishId: string, known: boolean)
	view:ClearAllChildren()
	local model = FishModel.Build(fishId, "", 1 / Config.FishById[fishId].Size)
	if not known then
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Color = Color3.fromRGB(5, 6, 12)
				d.Material = Enum.Material.SmoothPlastic
			end
		end
	end
	model:PivotTo(CFrame.new())
	model.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 35
	camera.CFrame = CFrame.lookAt(Vector3.new(1.2, 0.9, 6.5), Vector3.new(-0.3, 0.05, 0))
	camera.Parent = view
	view.CurrentCamera = camera
end

local function viewport(props: { [string]: any }): ViewportFrame
	props.BackgroundTransparency = 1
	props.Ambient = Color3.fromRGB(190, 190, 200)
	props.LightColor = Color3.new(1, 1, 1)
	props.LightDirection = Vector3.new(-1, -1.5, -1)
	return Ui.new("ViewportFrame", props)
end

function FishBook.Init(panel: Ui.Panel): (any) -> ()
	local header = Ui.label({ Text = "", Size = UDim2.new(1, 0, 0, 28), Parent = panel.Body })
	local barBack = Ui.new("Frame", { Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 10), BackgroundColor3 = DARK, Parent = panel.Body })
	Ui.corner(5).Parent = barBack
	local bar = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.Purple, Parent = barBack })
	Ui.corner(5).Parent = bar

	local grid = Ui.scroll(panel.Body, { Position = UDim2.fromOffset(0, 50), Size = UDim2.new(0.64, -6, 1, -50) })
	Ui.new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -12, 0, 92), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	Ui.padding(4).Parent = grid

	local detail = Ui.new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 50), Size = UDim2.new(0.36, -6, 1, -50), BackgroundColor3 = C.PanelLight, Parent = panel.Body })
	Ui.corner(12).Parent = detail
	local detailStroke = Ui.stroke(3)
	detailStroke.Parent = detail
	local detailView = viewport({ Size = UDim2.fromScale(1, 0.4), Parent = detail })
	local detailName = Ui.label({ Text = "", Position = UDim2.new(0, 8, 0.4, 0), Size = UDim2.new(1, -16, 0.1, 0), Parent = detail })
	local detailRarity = Ui.label({ Text = "", Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.new(1, -16, 0.07, 0), Parent = detail })
	local detailText = Ui.label({ Text = "", TextColor3 = C.Sub, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.new(0, 10, 0.59, 0), Size = UDim2.new(1, -20, 0.39, 0), Parent = detail })
	Ui.new("UITextSizeConstraint", { MaxTextSize = 18, Parent = detailText })

	local cards: { [string]: Card } = {}
	local selected = Config.Fish[1].Id
	local shownKey = ""
	local state: any = nil

	local function renderDetail()
		if not state then
			return
		end
		local def = Config.FishById[selected]
		local known = state.Index[selected] == true
		local rarity = Config.RarityById[def.Rarity]
		local key = selected .. tostring(known)
		if key ~= shownKey then
			shownKey = key
			showFish(detailView, selected, known)
		end
		detailStroke.Color = rarity.Color
		detailName.Text = if known then def.Name else "???"
		detailRarity.Text = def.Rarity
		detailRarity.TextColor3 = rarity.Color
		local places = {}
		for _, zoneId in def.Zones do
			table.insert(places, Config.Zones[zoneId].Name)
		end
		local lines = { "📍 " .. table.concat(places, ", ") }
		if def.Season then
			table.insert(lines, 1, "❄️ Winter event only – LIMITED")
		end
		if known then
			table.insert(lines, string.format("⚖️ %s-%s kg", Format.Number(def.MinW), Format.Number(def.MaxW)))
			table.insert(lines, "💰 about " .. Format.Cash(def.Value))
			table.insert(lines, "🎣 Caught: " .. Format.Number(state.FishCount[selected] or 0))
			local best = state.FishBest[selected]
			if best then
				table.insert(lines, "🏅 Record: " .. Format.Number(best) .. " kg")
			end
		else
			table.insert(lines, "Catch it to fill this page!")
		end
		detailText.Text = table.concat(lines, "\n")
	end

	local function buildCards()
		for i, def in Config.Fish do
			local button = Ui.button({ Text = "", LayoutOrder = i, BackgroundColor3 = DARK, Parent = grid }, function()
				selected = def.Id
				renderDetail()
			end)
			local view = viewport({ Size = UDim2.fromScale(1, 0.68), Parent = button })
			local name = Ui.label({ Text = "???", Position = UDim2.fromScale(0, 0.7), Size = UDim2.fromScale(1, 0.3), Parent = button })
			cards[def.Id] = { Button = button, View = view, Name = name, Known = nil }
		end
	end

	-- Karten werden nur neu gezeichnet, wenn sich bei ihnen etwas geändert hat
	return function(newState: any)
		state = newState
		if next(cards) == nil then
			buildCards()
		end
		local found = 0
		for _, def in Config.Fish do
			local card = cards[def.Id]
			local known = state.Index[def.Id] == true
			if known then
				found += 1
			end
			if card.Known ~= known then
				card.Known = known
				showFish(card.View, def.Id, known)
				card.Name.Text = if known then def.Name else "???"
				card.Button.BackgroundColor3 = if known then C.PanelLight else DARK
				local stroke = card.Button:FindFirstChildOfClass("UIStroke")
				if stroke then
					stroke.Color = Config.RarityById[def.Rarity].Color
					stroke.Transparency = if known then 0 else 0.6
				end
			end
		end
		header.Text = string.format("Discovered %d/%d  •  +%d%% cash bonus", found, #Config.Fish, math.floor(found * Config.IndexBonusPerFish * 100 + 0.5))
		bar.Size = UDim2.fromScale(found / #Config.Fish, 1)
		renderDetail()
	end
end

return FishBook
