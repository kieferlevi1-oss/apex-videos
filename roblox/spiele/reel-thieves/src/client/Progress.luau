--!strict
-- Fenster für Auszeichnungen (mit Belohnungen) und Basis-Verbesserungen.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local FishLogic = require(ReplicatedStorage.Shared.FishLogic)
local Ui = require(script.Parent.Ui)

local Progress = {}

local C = Ui.Colors

type Notify = (string, Color3?) -> ()
type Call = (string, ...any) -> (boolean, string)
type Row = { Frame: Frame, Title: TextLabel, Info: TextLabel, Bar: Frame, Button: TextButton }

local function list(panel: Ui.Panel): ScrollingFrame
	local scroll = Ui.scroll(panel.Body)
	Ui.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
	Ui.padding(4).Parent = scroll
	return scroll
end

local function makeRow(parent: Instance, order: number, onClick: () -> ()): Row
	local frame = Ui.new("Frame", { Size = UDim2.new(1, -8, 0, 84), BackgroundColor3 = C.PanelLight, LayoutOrder = order, Parent = parent })
	Ui.corner(12).Parent = frame
	Ui.stroke(3).Parent = frame
	local title = Ui.label({ Text = "", Position = UDim2.fromOffset(12, 6), Size = UDim2.new(0.66, -12, 0, 28), TextXAlignment = Enum.TextXAlignment.Left, Parent = frame })
	local info = Ui.label({ Text = "", TextColor3 = C.Sub, Position = UDim2.fromOffset(12, 36), Size = UDim2.new(0.66, -12, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, Parent = frame })
	local back = Ui.new("Frame", { Position = UDim2.fromOffset(12, 64), Size = UDim2.new(0.66, -12, 0, 10), BackgroundColor3 = Color3.fromRGB(20, 25, 45), Parent = frame })
	Ui.corner(5).Parent = back
	local bar = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.Gold, Parent = back })
	Ui.corner(5).Parent = bar
	local button = Ui.button({ Text = "", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0.31, 0, 0, 52), Parent = frame }, onClick)
	return { Frame = frame, Title = title, Info = info, Bar = bar, Button = button }
end

-- Liefert render(state) und check(state) -> Anzahl abholbarer Auszeichnungen
function Progress.Awards(panel: Ui.Panel, call: Call, notify: Notify, rewardText: (any) -> string): ((any) -> (), (any) -> number)
	local rows: { [string]: Row } = {}
	local scroll = list(panel)

	local function render(state: any)
		for i, award in Config.Awards do
			local row = rows[award.Id]
			if not row then
				row = makeRow(scroll, i, function()
					local ok, msg = call("ClaimAward", award.Id)
					notify(msg, if ok then C.Gold else C.Red)
				end)
				row.Title.Text = award.Icon .. " " .. award.Name
				rows[award.Id] = row
			end
			local have = math.min(FishLogic.AwardProgress(state, award), award.Goal)
			local claimed = state.Awards[award.Id] == true
			local ready = not claimed and have >= award.Goal
			row.Info.Text = award.Text .. "  →  " .. rewardText(award.Reward)
			row.Bar.Size = UDim2.fromScale(have / award.Goal, 1)
			row.Bar.BackgroundColor3 = if have >= award.Goal then C.Green else C.Gold
			row.Button.Text = if claimed then "✅" elseif ready then "Claim!" else Format.Number(have) .. "/" .. Format.Number(award.Goal)
			row.Button.BackgroundColor3 = if ready then C.Green else C.Grey
			-- Abholbare nach oben, erledigte nach unten
			row.Frame.LayoutOrder = i + (if claimed then 1000 elseif ready then -1000 else 0)
		end
	end

	-- Neue fertige Auszeichnungen einmal melden (nicht beim ersten Laden)
	local known: { [string]: boolean } = {}
	local first = true
	local function check(state: any): number
		local count = 0
		for _, award in Config.Awards do
			if not state.Awards[award.Id] and FishLogic.AwardProgress(state, award) >= award.Goal then
				count += 1
				if not known[award.Id] then
					known[award.Id] = true
					if not first then
						notify("🏆 Award unlocked: " .. award.Name .. "! Claim it in Awards.", C.Gold)
					end
				end
			end
		end
		first = false
		return count
	end
	return render, check
end

function Progress.Upgrades(panel: Ui.Panel, call: Call, notify: Notify): (any) -> ()
	local rows: { [string]: Row } = {}
	local scroll = list(panel)
	local header = Ui.label({ Text = "", TextColor3 = C.Sub, Size = UDim2.new(1, -8, 0, 28), LayoutOrder = 0, Parent = scroll })
	local eliteHeader = Ui.label({ Text = "", TextColor3 = C.Gold, Size = UDim2.new(1, -8, 0, 28), LayoutOrder = 100, Parent = scroll })

	return function(state: any)
		local total = FishLogic.TotalUpgrades(state.Upgrades)
		local look, nextLook = FishLogic.BaseLook(total)
		header.Text = "Base look: " .. look.Name .. (if nextLook then string.format("  •  %s at %d/%d upgrades", nextLook.Name, total, nextLook.At) else "  •  MAX")
		eliteHeader.Text = string.format("💎 ELITE  •  your playtime: %.1fh", math.floor(state.PlaySeconds / 360) / 10)
		for i, upgrade in Config.Upgrades do
			local elite = upgrade.Hours ~= nil
			local row = rows[upgrade.Id]
			if not row then
				row = makeRow(scroll, if elite then 100 + i else i, function()
					local ok, msg = call("BuyUpgrade", upgrade.Id)
					notify(msg, if ok then C.Gold else C.Red)
				end)
				row.Info.Text = upgrade.Text
				row.Bar.BackgroundColor3 = if elite then C.Gold else C.Blue
				if elite then
					local stroke = row.Frame:FindFirstChildOfClass("UIStroke")
					if stroke then
						stroke.Color = C.Gold
					end
				end
				rows[upgrade.Id] = row
			end
			local level = FishLogic.UpgradeLevel(state.Upgrades, upgrade.Id)
			row.Title.Text = string.format("%s %s  %d/%d", upgrade.Icon, upgrade.Name, level, upgrade.Max)
			row.Bar.Size = UDim2.fromScale(level / upgrade.Max, 1)
			if level >= upgrade.Max then
				row.Button.Text = "MAX"
				row.Button.BackgroundColor3 = C.Grey
			else
				local cost = FishLogic.UpgradeCost(upgrade, level)
				local hours = FishLogic.UpgradeHours(upgrade, level)
				local enoughTime = state.PlaySeconds >= hours * 3600
				row.Button.Text = if enoughTime then Format.Cash(cost) else string.format("🔒 %s\nneeds %dh", Format.Cash(cost), hours)
				row.Button.BackgroundColor3 = if enoughTime and state.Cash >= cost then C.Green else C.Grey
			end
		end
	end
end

return Progress
