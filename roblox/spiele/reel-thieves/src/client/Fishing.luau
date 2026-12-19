--!strict
-- Angeln auf dem Client: Kraft aufladen, Auswerfen, Biss, Kurbel-Minispiel, Fang-Anzeige.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local ContextActionService = game:GetService("ContextActionService")

local Config = require(ReplicatedStorage.Shared.Config)
local FishLogic = require(ReplicatedStorage.Shared.FishLogic)
local FishModel = require(ReplicatedStorage.Shared.FishModel)
local Ui = require(script.Parent.Ui)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CastRemote = Remotes:WaitForChild("Cast") :: RemoteFunction
local ResultRemote = Remotes:WaitForChild("CatchResult") :: RemoteFunction

local player = Players.LocalPlayer

local Fishing = {}

type Notify = (string, Color3?) -> ()

local state = "idle" -- idle | charging | waiting | reeling
local holding = false
local power = 0
local chargeStart = 0
local notify: Notify = function(_text: string, _color: Color3?) end

local gui: ScreenGui
local powerFrame: Frame
local powerFill: Frame
local reelFrame: Frame
local zoneFrame: Frame
local fishIcon: TextLabel
local progressFill: Frame
local hintLabel: TextLabel
local catchCard: Frame
local holdTouch: InputObject? = nil -- welcher Finger hält gerade

local bobber: Part? = nil
local beam: Beam? = nil

local function currentTool(): Tool?
	local char = player.Character
	if not char then
		return nil
	end
	local tool = char:FindFirstChildOfClass("Tool")
	if tool and tool.Name == "Fishing Rod" then
		return tool
	end
	return nil
end

-- Angel in die Hand nehmen, falls sie noch im Rucksack ist
local function ensureTool(): Tool?
	local tool = currentTool()
	if tool then
		return tool
	end
	local char = player.Character
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	local backpack = player:FindFirstChildOfClass("Backpack")
	local stored = if backpack then backpack:FindFirstChild("Fishing Rod") else nil
	if hum and hum.Health > 0 and stored and stored:IsA("Tool") then
		hum:EquipTool(stored)
	end
	return currentTool()
end

local function rootPart(): BasePart?
	local char = player.Character
	return if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end

local function cleanupLine()
	if beam then
		beam:Destroy()
		beam = nil
	end
	if bobber then
		bobber:Destroy()
		bobber = nil
	end
end

local function makeLine(target: Vector3)
	cleanupLine()
	local tool = currentTool()
	local handle = if tool then tool:FindFirstChild("Handle") else nil
	local tip = if handle then handle:FindFirstChild("Tip") :: Attachment? else nil
	local b = Instance.new("Part")
	b.Name = "Bobber"
	b.Shape = Enum.PartType.Ball
	b.Size = Vector3.new(0.9, 0.9, 0.9)
	b.Color = Color3.fromRGB(255, 60, 60)
	b.Material = Enum.Material.SmoothPlastic
	b.Anchored = true
	b.CanCollide = false
	b.CanQuery = false
	b.CanTouch = false
	b.CFrame = if tip then tip.WorldCFrame else CFrame.new(target)
	b.Parent = Workspace
	local att = Instance.new("Attachment")
	att.Parent = b
	if tip then
		local bm = Instance.new("Beam")
		bm.Attachment0 = tip
		bm.Attachment1 = att
		bm.Width0 = 0.06
		bm.Width1 = 0.06
		bm.Color = ColorSequence.new(Color3.fromRGB(240, 240, 240))
		bm.FaceCamera = true
		bm.CurveSize0 = 2
		bm.Parent = b
		beam = bm
	end
	bobber = b
	TweenService:Create(b, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(target) }):Play()
end

------------------------------------------------------------------------
-- Oberfläche
------------------------------------------------------------------------
local function buildUi(parent: ScreenGui)
	gui = parent
	powerFrame = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -150), Size = UDim2.fromOffset(260, 26), BackgroundColor3 = Color3.fromRGB(20, 25, 45), Visible = false, Parent = gui })
	Ui.corner(13).Parent = powerFrame
	Ui.stroke(3).Parent = powerFrame
	powerFill = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.Colors.Green, Parent = powerFrame })
	Ui.corner(13).Parent = powerFill
	Ui.label({ Text = "POWER – release to cast!", Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 0, -26), Parent = powerFrame })

	reelFrame = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -140), Size = UDim2.new(0.5, 0, 0, 90), BackgroundTransparency = 1, Visible = false, Parent = gui })
	Ui.new("UISizeConstraint", { MaxSize = Vector2.new(560, 90), MinSize = Vector2.new(280, 90), Parent = reelFrame })
	hintLabel = Ui.label({ Text = "HOLD to move the green bar onto the fish!", Size = UDim2.new(1, 0, 0, 24), Parent = reelFrame })
	local track = Ui.new("Frame", { Position = UDim2.new(0, 0, 0, 28), Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = Color3.fromRGB(25, 50, 90), Parent = reelFrame })
	Ui.corner(10).Parent = track
	Ui.stroke(3).Parent = track
	zoneFrame = Ui.new("Frame", { Size = UDim2.new(0.25, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(90, 255, 120), BackgroundTransparency = 0.3, Parent = track })
	Ui.corner(8).Parent = zoneFrame
	fishIcon = Ui.label({ Text = "🐟", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(36, 36), Parent = track })
	local progressTrack = Ui.new("Frame", { Position = UDim2.new(0, 0, 0, 72), Size = UDim2.new(1, 0, 0, 14), BackgroundColor3 = Color3.fromRGB(20, 25, 45), Parent = reelFrame })
	Ui.corner(7).Parent = progressTrack
	Ui.stroke(2).Parent = progressTrack
	progressFill = Ui.new("Frame", { Size = UDim2.fromScale(0.3, 1), BackgroundColor3 = Ui.Colors.Gold, Parent = progressTrack })
	Ui.corner(7).Parent = progressFill

	catchCard = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(300, 300), BackgroundColor3 = Ui.Colors.Panel, Visible = false, Parent = gui })
	Ui.corner(20).Parent = catchCard
	Ui.stroke(5).Parent = catchCard
end

local function showCatch(item: FishLogic.Item, valueText: string, isNew: boolean, where: string, snowflakes: number?)
	for _, c in catchCard:GetChildren() do
		if not c:IsA("UICorner") and not c:IsA("UIStroke") then
			c:Destroy()
		end
	end
	local def = Config.FishById[item.Id]
	local rarity = Config.RarityById[def.Rarity]
	local stroke = catchCard:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = rarity.Color
	end
	local vp = Ui.new("ViewportFrame", { Size = UDim2.new(1, -20, 0, 150), Position = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, Parent = catchCard })
	local model = FishModel.Build(item.Id, item.M, 1)
	model.Parent = vp
	local cam = Instance.new("Camera")
	cam.Parent = vp
	vp.CurrentCamera = cam
	local size = def.Size * 3
	cam.CFrame = CFrame.lookAt(Vector3.new(0.5, 0.8, size * 1.25), Vector3.zero)
	task.spawn(function()
		local angle = 0
		while vp.Parent and model.PrimaryPart do
			angle += 0.03
			model:PivotTo(CFrame.Angles(0, math.sin(angle) * 0.6, 0))
			task.wait()
		end
	end)
	Ui.label({ Text = (if isNew then "✨ NEW! " else "") .. FishLogic.DisplayName(item), Position = UDim2.fromOffset(10, 165), Size = UDim2.new(1, -20, 0, 34), Parent = catchCard })
	local rarityText = def.Rarity .. (if def.Season then "  ❄️ WINTER" else "")
	Ui.label({ Text = rarityText, TextColor3 = rarity.Color, Position = UDim2.fromOffset(10, 200), Size = UDim2.new(1, -20, 0, 26), Parent = catchCard })
	Ui.label({ Text = string.format("%.1f kg  •  %s", item.W, valueText), TextColor3 = Ui.Colors.Sub, Position = UDim2.fromOffset(10, 230), Size = UDim2.new(1, -20, 0, 24), Parent = catchCard })
	local whereText = if where == "bag" then "Added to your 🎒 bag" else "Added to your aquarium"
	if snowflakes and snowflakes > 0 then
		whereText ..= "  •  +" .. snowflakes .. " ❄️"
	end
	Ui.label({ Text = whereText, TextColor3 = Ui.Colors.Sub, Position = UDim2.fromOffset(10, 260), Size = UDim2.new(1, -20, 0, 20), Parent = catchCard })
	catchCard.Visible = true
	local scale = catchCard:FindFirstChildOfClass("UIScale") or Ui.new("UIScale", { Parent = catchCard })
	scale.Scale = 0.5
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(3, function()
		catchCard.Visible = false
	end)
end

------------------------------------------------------------------------
-- Minispiel
------------------------------------------------------------------------
local function reel(token: string, difficulty: number, control: number, auto: boolean, rarityColor: Color3)
	state = "reeling"
	reelFrame.Visible = true
	hintLabel.Text = if auto then "🤖 Auto Reel is catching it…" else if UserInputService.TouchEnabled then "HOLD the button – keep green on the fish!" else "HOLD click, Q or SPACE – keep green on the fish!"
	fishIcon.TextColor3 = rarityColor
	local width = math.clamp(control, 0.12, 0.6)
	zoneFrame.Size = UDim2.new(width, 0, 1, 0)
	local zoneX = 0.5 - width / 2
	local zoneV = 0
	local fishX = 0.5
	local fishTarget = 0.5
	local nextMove = 0
	local progress = Config.Fishing.ProgressStart
	local done: boolean? = nil
	local t = 0
	-- Leertaste und A-Knopf steuern jetzt den Balken statt zu springen
	ContextActionService:BindActionAtPriority("ReelHold", function(_name, inputState)
		holding = inputState == Enum.UserInputState.Begin
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function(dt)
		t += dt
		-- Fisch bewegt sich zu zufälligen Zielen, schwerer = schneller und sprunghafter
		if t >= nextMove then
			fishTarget = math.random()
			nextMove = t + (0.5 + math.random() * 1.1) / difficulty
		end
		local fishSpeed = 0.35 * difficulty
		fishX += math.clamp(fishTarget - fishX, -fishSpeed * dt, fishSpeed * dt)

		if auto then
			local desired = math.clamp(fishX - width / 2, 0, 1 - width)
			zoneX += (desired - zoneX) * math.min(1, dt * 8)
		else
			-- Balken folgt direkt der Eingabe: weich anfahren, aber ohne langes Nachrutschen
			local targetV = if holding then 0.95 else -0.8
			zoneV += (targetV - zoneV) * math.min(1, dt * 7)
			zoneX += zoneV * dt
			if zoneX <= 0 then
				zoneX = 0
				zoneV = math.max(zoneV, 0)
			elseif zoneX >= 1 - width then
				zoneX = 1 - width
				zoneV = math.min(zoneV, 0)
			end
		end

		local insideZone = fishX >= zoneX and fishX <= zoneX + width
		if insideZone then
			progress += Config.Fishing.ProgressGain * dt
		elseif t > 1 then -- erste Sekunde ohne Verlust, zum Reinfinden
			progress -= Config.Fishing.ProgressLoss * dt
		end
		zoneFrame.Position = UDim2.fromScale(zoneX, 0)
		zoneFrame.BackgroundColor3 = if insideZone then Color3.fromRGB(90, 255, 120) else Color3.fromRGB(255, 200, 80)
		fishIcon.Position = UDim2.fromScale(fishX, 0.5)
		progressFill.Size = UDim2.fromScale(math.clamp(progress, 0, 1), 1)
		if progress >= 1 then
			done = true
		elseif progress <= 0 or not currentTool() then
			done = false
		end
		if done ~= nil then
			conn:Disconnect()
		end
	end)
	while done == nil do
		task.wait()
	end
	ContextActionService:UnbindAction("ReelHold")
	reelFrame.Visible = false
	cleanupLine()
	local ok, res = pcall(function()
		return ResultRemote:InvokeServer(token, done)
	end)
	state = "idle"
	if not ok or type(res) ~= "table" then
		return
	end
	if res.Escaped then
		notify("💨 The fish got away…", Color3.fromRGB(255, 140, 140))
	elseif res.Item then
		showCatch(res.Item, res.ValueText, res.New, res.Where, res.Snowflakes)
	end
end

local function doCast()
	local root = rootPart()
	if not root then
		state = "idle"
		return
	end
	state = "waiting"
	powerFrame.Visible = false
	local ok, res = pcall(function()
		return CastRemote:InvokeServer(power)
	end)
	if not ok or type(res) ~= "table" or not res.Ok then
		state = "idle"
		if ok and type(res) == "table" and res.Message then
			notify(res.Message, Color3.fromRGB(255, 200, 120))
		end
		return
	end
	local dist = Config.Fishing.CastDistanceMin + (Config.Fishing.CastDistanceMax - Config.Fishing.CastDistanceMin) * power
	local flat = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if flat.Magnitude < 0.01 then
		flat = Vector3.new(0, 0, -1)
	end
	local target = Vector3.new(root.Position.X, Config.Fishing.WaterLevel + 0.2, root.Position.Z) + flat.Unit * dist
	makeLine(target)
	local origin = root.Position

	-- Warten auf den Biss
	local waited = 0
	while waited < res.BiteDelay do
		local dt = task.wait()
		waited += dt
		if bobber then
			bobber.CFrame = CFrame.new(target + Vector3.new(0, math.sin(waited * 4) * 0.15, 0))
		end
		local r = rootPart()
		if not currentTool() or not r or (r.Position - origin).Magnitude > 14 then
			cleanupLine()
			state = "idle"
			return
		end
	end

	-- Biss!
	if bobber then
		local mark = Instance.new("BillboardGui")
		mark.Size = UDim2.fromOffset(60, 60)
		mark.StudsOffset = Vector3.new(0, 3, 0)
		mark.AlwaysOnTop = true
		local l = Ui.label({ Text = if res.Rank >= 5 then "!!!" elseif res.Rank >= 3 then "!!" else "!", TextColor3 = res.RarityColor, Size = UDim2.fromScale(1, 1), Parent = mark })
		l.Font = Enum.Font.FredokaOne
		mark.Parent = bobber
		bobber.CFrame = CFrame.new(target - Vector3.new(0, 0.5, 0))
	end
	task.wait(0.5)
	reel(res.Token, res.Difficulty, res.Control, res.Auto, res.RarityColor)
end

------------------------------------------------------------------------
-- Eingaben
------------------------------------------------------------------------
local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2
end

-- Blickrichtung der Kamera übernehmen, damit der Wurf dahin geht, wo man hinschaut
local function faceCamera()
	local root = rootPart()
	local camera = Workspace.CurrentCamera
	if not root or not camera then
		return
	end
	local look = camera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude > 0.05 then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + flat.Unit)
	end
end

local function startCharge()
	if state ~= "idle" or not ensureTool() then
		return
	end
	state = "charging"
	faceCamera()
	chargeStart = os.clock()
	powerFrame.Visible = true
	task.spawn(function()
		while state == "charging" do
			local t = (os.clock() - chargeStart) * 1.3
			power = 1 - math.abs((t % 2) - 1) -- pendelt 0..1..0
			powerFill.Size = UDim2.fromScale(power, 1)
			powerFill.BackgroundColor3 = if power > 0.8 then Ui.Colors.Green elseif power > 0.4 then Ui.Colors.Gold else Ui.Colors.Red
			task.wait()
		end
	end)
end

local function releaseCharge()
	if state == "charging" then
		task.spawn(doCast)
	end
end

local function cancelCharge()
	if state == "charging" then
		state = "idle"
		powerFrame.Visible = false
	end
end

-- Gemeinsame Eingabe für Taste Q und Handy-Knopf
local function press()
	holding = true
	startCharge()
end

local function release()
	holding = false
	releaseCharge()
end

local function hookTool(tool: Tool)
	tool.Activated:Connect(startCharge)
	tool.Deactivated:Connect(releaseCharge)
	tool.Unequipped:Connect(cancelCharge)
end

-- Großer Angel-Knopf für Handy und Tablet, links neben dem Sprung-Knopf
local function buildTouchButton(screen: ScreenGui)
	local b = Ui.button({
		Text = "🎣 CAST",
		BackgroundColor3 = Ui.Colors.Green,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -190, 1, -24),
		Size = UDim2.fromOffset(104, 104),
		Parent = screen,
	}, function() end)
	local corner = b:FindFirstChildOfClass("UICorner")
	if corner then
		corner.CornerRadius = UDim.new(0.5, 0)
	end
	local function place()
		local small = screen.AbsoluteSize.Y < 520
		b.Position = if small then UDim2.new(1, -108, 1, -12) else UDim2.new(1, -190, 1, -24)
		b.Size = if small then UDim2.fromOffset(84, 84) else UDim2.fromOffset(104, 104)
	end
	place()
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and not holdTouch then
			holdTouch = input
			press()
		end
	end)
	task.spawn(function()
		while b.Parent do
			b.Text = if state == "reeling" then "HOLD!" elseif state == "waiting" then "⏳ WAIT" elseif state == "charging" then "LET GO!" else "🎣 CAST"
			b.BackgroundColor3 = if state == "waiting" then Ui.Colors.Grey elseif state == "reeling" then Ui.Colors.Gold else Ui.Colors.Green
			task.wait(0.1)
		end
	end)
end

function Fishing.Init(screen: ScreenGui, notifyFn: Notify)
	notify = notifyFn
	buildUi(screen)
	if UserInputService.TouchEnabled then
		buildTouchButton(screen)
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		if isPress(input) then
			holding = true
		elseif input.UserInputType == Enum.UserInputType.Touch and not processed and not holdTouch then
			-- Tippen in die Welt zählt auch; Steuerkreis und Knöpfe nicht
			holdTouch = input
			holding = true
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if isPress(input) then
			holding = false
		elseif holdTouch and input == holdTouch then
			holdTouch = nil
			release()
		end
	end)
	-- Fenster verlassen: nichts bleibt "gedrückt" hängen
	UserInputService.WindowFocusReleased:Connect(function()
		holding = false
		holdTouch = nil
		cancelCharge()
	end)
	-- Taste Q (F ist schon Klauen): Angel nehmen, auswerfen und kurbeln
	ContextActionService:BindAction("ReelFish", function(_name, inputState)
		if inputState == Enum.UserInputState.Begin then
			press()
		elseif inputState == Enum.UserInputState.End then
			release()
		else
			holding = false
			cancelCharge()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.Q)

	local function watch(container: Instance)
		container.ChildAdded:Connect(function(child)
			if child:IsA("Tool") and child.Name == "Fishing Rod" and not child:GetAttribute("Hooked") then
				child:SetAttribute("Hooked", true)
				hookTool(child)
			end
		end)
		for _, child in container:GetChildren() do
			if child:IsA("Tool") and child.Name == "Fishing Rod" and not child:GetAttribute("Hooked") then
				child:SetAttribute("Hooked", true)
				hookTool(child)
			end
		end
	end
	local backpack = player:WaitForChild("Backpack")
	watch(backpack)
	player.CharacterAdded:Connect(function(char)
		state = "idle"
		cleanupLine()
		watch(char)
		watch(player:WaitForChild("Backpack"))
	end)
	if player.Character then
		watch(player.Character)
	end
end

function Fishing.IsBusy(): boolean
	return state ~= "idle"
end

return Fishing
