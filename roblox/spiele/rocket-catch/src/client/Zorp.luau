--!strict
-- Professor Zorp: kurze Sprechblasen statt Text-Tutorial.
-- Der Einstieg läuft von selbst über Ereignisse (Start -> Launch -> Steer -> Back -> Build).

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Ui)

local Zorp = {}

local C = Ui.Colors

export type Api = {
	Say: (text: string, seconds: number?) -> (),
	Step: (key: string) -> (),
	Done: () -> boolean,
}

local ORDER = { "Start", "Launch", "Steer", "Back", "Build" }

function Zorp.Init(screen: ScreenGui, onFinished: () -> ()): Api
	local frame = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 116), Size = UDim2.fromOffset(440, 84), BackgroundColor3 = C.Panel, Visible = false, Parent = screen })
	Ui.new("UISizeConstraint", { MaxSize = Vector2.new(440, 84), Parent = frame })
	Ui.corner(18).Parent = frame
	local stroke = Ui.stroke(4)
	stroke.Color = Color3.fromRGB(120, 230, 110)
	stroke.Parent = frame
	-- Gesicht aus Formen: grüner Kopf mit drei Augen
	local face = Ui.new("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(64, 64), BackgroundColor3 = Color3.fromRGB(120, 230, 110), Parent = frame })
	Ui.corner(32).Parent = face
	for i, x in { 0.25, 0.5, 0.75 } do
		local eye = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, if i == 2 then 0.32 else 0.42), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = Color3.new(1, 1, 1), Parent = face })
		Ui.corner(8).Parent = eye
		local pupil = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.55, 0.55), Size = UDim2.fromOffset(7, 7), BackgroundColor3 = Color3.fromRGB(20, 20, 30), Parent = eye })
		Ui.corner(4).Parent = pupil
	end
	local mouth = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.68), Size = UDim2.fromOffset(22, 5), BackgroundColor3 = Color3.fromRGB(40, 90, 40), Parent = face })
	Ui.corner(3).Parent = mouth
	Ui.label({ Text = "Professor Zorp", TextColor3 = Color3.fromRGB(150, 255, 140), Position = UDim2.fromOffset(84, 6), Size = UDim2.new(1, -94, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, Parent = frame })
	local text = Ui.label({ Text = "", TextWrapped = true, Position = UDim2.fromOffset(84, 30), Size = UDim2.new(1, -94, 0, 46), TextXAlignment = Enum.TextXAlignment.Left, Parent = frame })
	local scale = Ui.new("UIScale", { Scale = 1, Parent = frame })

	local token = 0
	local step = 0
	local finished = false

	local function say(line: string, seconds: number?)
		token += 1
		local my = token
		text.Text = line
		frame.Visible = true
		scale.Scale = 0.7
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		-- Mund "spricht" kurz
		task.spawn(function()
			for _ = 1, 6 do
				if token ~= my then
					return
				end
				mouth.Size = UDim2.fromOffset(22, 12)
				task.wait(0.09)
				mouth.Size = UDim2.fromOffset(22, 5)
				task.wait(0.09)
			end
		end)
		if seconds then
			task.delay(seconds, function()
				if token == my then
					frame.Visible = false
				end
			end)
		end
	end

	-- Ein Schritt zählt nur, wenn er der nächste im Ablauf ist
	local function advance(key: string)
		if finished then
			return
		end
		local index = table.find(ORDER, key)
		if not index or index ~= step + 1 then
			return
		end
		step = index
		local line = (Config.Tutorial :: any)[key]
		say(line, if key == "Build" then 7 elseif key == "Back" then 6 else nil)
		if key == "Build" then
			finished = true
			onFinished()
		end
	end

	return {
		Say = say,
		Step = advance,
		Done = function()
			return finished
		end,
	}
end

return Zorp
