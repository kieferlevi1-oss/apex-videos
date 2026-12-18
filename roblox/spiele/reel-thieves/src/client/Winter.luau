--!strict
-- Winter-Menü "Frozen Holidays": Adventskalender, Schneeflocken-Shop, Winter-Fische, Holiday-Angebote.
-- Dazu Schneefall um die Kamera (nur während Config.Season).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local FishLogic = require(ReplicatedStorage.Shared.FishLogic)
local Ui = require(script.Parent.Ui)

local Winter = {}

local C = Ui.Colors
local ICE = Color3.fromRGB(150, 220, 255)
local DARK = Color3.fromRGB(25, 28, 40)

export type Api = {
	Render: (state: any) -> (),
	Tick: (now: number) -> (),
}

-- "3d 4h", "5h 12m" oder "4:05"
function Winter.Countdown(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local d = seconds // 86400
	local h = (seconds % 86400) // 3600
	local m = (seconds % 3600) // 60
	if d > 0 then
		return string.format("%dd %dh", d, h)
	elseif h > 0 then
		return string.format("%dh %dm", h, m)
	end
	return Format.Time(seconds)
end

function Winter.RewardText(r: any, rebirths: number): string
	local parts = {}
	if r.Cash then
		table.insert(parts, Format.Cash(r.Cash * (1 + rebirths)))
	end
	if r.Snowflakes then
		table.insert(parts, r.Snowflakes .. " ❄️")
	end
	if r.FrostBait then
		table.insert(parts, r.FrostBait .. "x 🧊 Frost Bait")
	end
	if r.LuckMinutes then
		table.insert(parts, Config.Luck.PersonalPotion .. "x Luck " .. r.LuckMinutes .. "m")
	end
	if r.MysteryBait then
		table.insert(parts, r.MysteryBait .. "x Mystery Bait")
	end
	if r.Rod and Config.RodById[r.Rod] then
		table.insert(parts, "🎣 " .. Config.RodById[r.Rod].Name)
	end
	return table.concat(parts, " + ")
end

-- Schneefall: unsichtbare Platte über der Kamera mit Partikeln (eingebaute Textur, kein Asset)
function Winter.StartSnow()
	local cloud = Instance.new("Part")
	cloud.Name = "SnowCloud"
	cloud.Anchored = true
	cloud.CanCollide = false
	cloud.CanQuery = false
	cloud.CanTouch = false
	cloud.CastShadow = false
	cloud.Transparency = 1
	cloud.Size = Vector3.new(140, 1, 140)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(Color3.new(1, 1, 1))
	emitter.LightEmission = 0.4
	emitter.Size = NumberSequence.new(0.35)
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.1), NumberSequenceKeypoint.new(0.9, 0.1), NumberSequenceKeypoint.new(1, 1) })
	emitter.Lifetime = NumberRange.new(7, 9)
	emitter.Rate = 160
	emitter.Speed = NumberRange.new(4, 7)
	emitter.SpreadAngle = Vector2.new(15, 15)
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.Acceleration = Vector3.new(1.5, 0, 0.5)
	emitter.RotSpeed = NumberRange.new(-40, 40)
	emitter.Parent = cloud
	cloud.Parent = Workspace
	RunService.RenderStepped:Connect(function()
		local cam = Workspace.CurrentCamera
		if cam then
			local p = cam.CFrame.Position
			cloud.CFrame = CFrame.new(p.X, p.Y + 45, p.Z)
		end
	end)
end

function Winter.Init(panel: Ui.Panel, notify: (string, Color3?) -> (), call: (string, ...any) -> (boolean, string)): Api
	local player = Players.LocalPlayer
	local info = Ui.label({ Text = "", TextColor3 = ICE, Size = UDim2.new(1, 0, 0, 30), Parent = panel.Body })
	local list = Ui.scroll(panel.Body, { Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 1, -36) })
	Ui.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	Ui.padding(4).Parent = list

	local state: any = nil
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end
	local function title(text: string)
		Ui.label({ Text = text, Size = UDim2.new(1, -8, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextOrder(), Parent = list })
	end
	local function hint(text: string, height: number?)
		local l = Ui.label({ Text = text, TextColor3 = C.Sub, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -8, 0, height or 24), LayoutOrder = nextOrder(), Parent = list })
		Ui.new("UITextSizeConstraint", { MaxTextSize = 20, Parent = l })
	end
	local function row(name: string, sub: string, color: Color3, buttonText: string, buttonColor: Color3, onClick: () -> ())
		local r = Ui.new("Frame", { Size = UDim2.new(1, -8, 0, 64), BackgroundColor3 = C.PanelLight, LayoutOrder = nextOrder(), Parent = list })
		Ui.corner(12).Parent = r
		local stroke = Ui.stroke(3)
		stroke.Color = color
		stroke.Parent = r
		Ui.label({ Text = name, TextColor3 = color, Position = UDim2.fromOffset(12, 4), Size = UDim2.new(0.62, 0, 0, 28), TextXAlignment = Enum.TextXAlignment.Left, Parent = r })
		local s = Ui.label({ Text = sub, TextColor3 = C.Sub, Position = UDim2.fromOffset(12, 34), Size = UDim2.new(0.62, 0, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, Parent = r })
		Ui.new("UITextSizeConstraint", { MaxTextSize = 18, Parent = s })
		Ui.button({ Text = buttonText, BackgroundColor3 = buttonColor, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0.32, 0, 0, 46), Parent = r }, onClick)
	end

	local function render(newState: any)
		state = newState
		if not state then
			return
		end
		Ui.clear(list)
		order = 0
		local now = os.time() - (state.ClockOffset or 0)
		local active = FishLogic.SeasonActive(now)
		if not active then
			hint("The winter event is over. Thanks for playing – your winter fish and rods stay forever! ❄️", 60)
			return
		end

		-- Adventskalender
		title("🎄 12 Days of Fishmas")
		hint("A new door opens every day. Missed one? You can still open it until the event ends!", 44)
		local grid = Ui.new("Frame", { Size = UDim2.new(1, -8, 0, 2 * 70 + 8), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = list })
		Ui.new("UIGridLayout", { CellSize = UDim2.new(1 / 6, -8, 0, 70), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
		for door, reward in Config.Calendar do
			local claimed = state.Calendar[Config.Season.Id .. "_" .. door] == true
			local open = FishLogic.CalendarOpen(door, now)
			local label = if claimed then "✅" elseif open then "🎁 " .. door else "🔒 " .. door
			local color = if claimed then C.Grey elseif open then C.Green else DARK
			if door == #Config.Calendar and not claimed then
				label = (if open then "🎣 " else "🔒 ") .. door
				color = if open then C.Gold else Color3.fromRGB(70, 55, 20)
			end
			Ui.button({ Text = label, BackgroundColor3 = color, LayoutOrder = door, Parent = grid }, function()
				if claimed then
					notify("Day " .. door .. ": " .. Winter.RewardText(reward, state.Rebirths), C.Sub)
					return
				end
				if not open then
					notify("Day " .. door .. " (" .. Winter.RewardText(reward, state.Rebirths) .. ") opens later ❄️", C.Sub)
					return
				end
				local ok, msg = call("ClaimCalendar", door)
				notify(msg, if ok then C.Gold else C.Red)
			end)
		end
		hint("Day 12: exclusive 🎣 " .. Config.RodById.frostbite.Name .. " (4.5x luck)!")

		-- Schneeflocken-Shop
		title("❄️ Winter Shop")
		hint("Earn Snowflakes with every catch (rarer = more). Winter fish and Frozen fish give double, BLIZZARD doubles again!", 44)
		for _, item in Config.WinterShop do
			local owned = item.Once == true and item.Reward.Rod ~= nil and state.Rods[item.Reward.Rod] == true
			local canPay = state.Snowflakes >= item.Cost
			row(item.Icon .. " " .. item.Name, item.Text, ICE, if owned then "✅ Owned" else "❄️ " .. item.Cost, if owned then C.Grey elseif canPay then C.Green else C.Grey, function()
				if owned then
					return
				end
				local ok, msg = call("WinterBuy", item.Id)
				notify(msg, if ok then C.Gold else C.Red)
			end)
		end

		-- Winter-Fische
		local found = 0
		local names = {}
		for _, def in Config.Fish do
			if def.Season then
				local known = state.Index[def.Id] == true
				if known then
					found += 1
				end
				table.insert(names, if known then def.Name else "???")
			end
		end
		title(string.format("🐟 Winter Fish %d/%d", found, Config.WinterFishCount))
		hint("Only catchable during the event – after that they're LIMITED. Protect them from thieves! " .. table.concat(names, " • "), 92)

		-- Robux-Angebote
		local offers = false
		for _, pass in Config.GamePasses do
			local id = Config.ProductIds.GamePasses[pass.Key] or 0
			if pass.Season == Config.Season.Id and id > 0 then
				if not offers then
					title("💎 Holiday Offers")
					offers = true
				end
				local owned = state.Passes[pass.Key] == true
				row(pass.Icon .. " " .. pass.Name, pass.Description, C.Gold, if owned then "✅ Owned" else "R$ " .. pass.Price, if owned then C.Grey else C.Green, function()
					if not owned then
						MarketplaceService:PromptGamePassPurchase(player, id)
					end
				end)
			end
		end
		for _, product in Config.DevProducts do
			local id = Config.ProductIds.DevProducts[product.Key] or 0
			if product.Season == Config.Season.Id and id > 0 then
				if not offers then
					title("💎 Holiday Offers")
					offers = true
				end
				local sub = product.Description
				if product.Key == "HolidayGift" then
					local parts = {}
					for _, o in Config.HolidayGiftOdds do
						table.insert(parts, string.format("%s %.1f%%", o.Rarity, o.Chance * 100))
					end
					sub = "Odds: " .. table.concat(parts, " • ")
				end
				row(product.Icon .. " " .. product.Name, sub, C.Pink, "R$ " .. product.Price, C.Green, function()
					MarketplaceService:PromptProductPurchase(player, id)
				end)
			end
		end
	end

	local function tick(now: number)
		if not state then
			return
		end
		if FishLogic.SeasonActive(now) then
			local nextDoor = FishLogic.NextDoorIn(now)
			info.Text = string.format(
				"❄️ %s  •  🧊 %d  •  Ends in %s%s",
				Format.Number(state.Snowflakes),
				state.FrostBait,
				Winter.Countdown(Config.Season.Ends - now),
				if nextDoor then "  •  Next door " .. Winter.Countdown(nextDoor) else ""
			)
		else
			info.Text = "❄️ Winter event over"
		end
	end

	return { Render = render, Tick = tick }
end

return Winter
