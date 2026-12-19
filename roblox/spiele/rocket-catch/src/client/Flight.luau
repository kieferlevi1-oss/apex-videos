--!strict
-- Raketenflug am Client: Start, Kamera, Steuerung (Tastatur, Controller, Handy-Stick),
-- Fangstrahl, Timing-Minispiel für seltene Aliens, Hindernisse mit Comic-BOOM,
-- Boost-Ringe, Zonen-Wechsel und die Landung mit Zusammenfassung.
-- Der Server hat alle Aliens vorab gewürfelt; hier wird nur geflogen und gemeldet.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local AlienLogic = require(ReplicatedStorage.Shared.AlienLogic)
local AlienModel = require(ReplicatedStorage.Shared.AlienModel)
local RocketModel = require(ReplicatedStorage.Shared.RocketModel)
local Ui = require(script.Parent.Ui)

local Flight = {}

type Notify = (string, Color3?) -> ()
export type Hooks = {
	Notify: Notify,
	GetState: () -> any,
	OnStart: () -> (),
	OnEnd: (summary: any) -> (),
	OnCatch: (result: any) -> (),
	OnEscape: (alienId: string) -> (),
	OnZone: (zoneId: string) -> (),
}

type Thing = { Kind: string, Alt: number, X: number, Z: number, Model: Instance?, Done: boolean, Index: number? }

local player = Players.LocalPlayer
local C = Ui.Colors
local f = Config.Flight
local VIEW_AHEAD = 260
local VIEW_BEHIND = 40

local flying = false

-- Roblox-Steuerung liefert Tastatur, Controller-Stick und Handy-Stick in einem Vektor
local controls: any = nil
local function controlsVector(): Vector3
	if not controls then
		local ok, result = pcall(function()
			local module = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule") :: any) :: any
			return module:GetControls()
		end)
		if not ok then
			return Vector3.zero
		end
		controls = result
	end
	local ok, mv = pcall(function()
		return controls:GetMoveVector()
	end)
	return if ok and typeof(mv) == "Vector3" then mv else Vector3.zero
end

local function ownPlot(): Model?
	local map = Workspace:FindFirstChild("Map")
	if not map then
		return nil
	end
	for _, m in map:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("OwnerUserId") == player.UserId then
			return m
		end
	end
	return nil
end

local function neon(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

------------------------------------------------------------------------
-- Hindernisse, Ringe, Deko (nur Optik am Client, aus dem Seed gebaut)
------------------------------------------------------------------------
local function buildObstacle(kind: string): Model
	local m = Instance.new("Model")
	m.Name = "Obstacle"
	if kind == "Lightning" then
		for i = 0, 3 do
			neon({ Name = "Bolt", Size = Vector3.new(0.8, 3.2, 0.8), CFrame = CFrame.new(if i % 2 == 0 then -0.6 else 0.6, i * 2.6 - 4, 0) * CFrame.Angles(0, 0, math.rad(if i % 2 == 0 then 25 else -25)), Color = Color3.fromRGB(255, 240, 90), Parent = m })
		end
		neon({ Name = "Cloud", Shape = Enum.PartType.Ball, Size = Vector3.new(6, 3, 6), CFrame = CFrame.new(0, 5, 0), Color = Color3.fromRGB(80, 85, 110), Material = Enum.Material.SmoothPlastic, Parent = m })
	elseif kind == "Junk" then
		-- Weltraumschrott: kaputter Satellit mit Solarflügel
		local box = neon({ Name = "Box", Size = Vector3.new(3, 3, 3), CFrame = CFrame.Angles(0.4, 0.7, 0.2), Color = Color3.fromRGB(150, 150, 160), Material = Enum.Material.DiamondPlate, Parent = m })
		for _, side in { -1, 1 } do
			neon({ Name = "Panel", Size = Vector3.new(0.3, 2.4, 4), CFrame = box.CFrame * CFrame.new(0, 0, side * 3.5), Color = Color3.fromRGB(40, 70, 160), Material = Enum.Material.Glass, Parent = m })
		end
		neon({ Name = "Blink", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.8, CFrame = box.CFrame * CFrame.new(0, 1.8, 0), Color = Color3.fromRGB(255, 60, 60), Parent = m })
	else
		-- "Bird": grummeliger Vogel mit Flügeln
		local body = neon({ Name = "Body", Shape = Enum.PartType.Ball, Size = Vector3.new(3.6, 3, 3), Color = Color3.fromRGB(110, 80, 60), Material = Enum.Material.SmoothPlastic, Parent = m })
		for _, side in { -1, 1 } do
			neon({ Name = "Wing", Size = Vector3.new(0.4, 1.4, 3.2), CFrame = body.CFrame * CFrame.new(0, 0.6, side * 2.2) * CFrame.Angles(math.rad(side * 30), 0, 0), Color = Color3.fromRGB(80, 60, 45), Material = Enum.Material.SmoothPlastic, Parent = m })
		end
		neon({ Name = "Beak", Size = Vector3.new(1.2, 0.6, 0.6), CFrame = body.CFrame * CFrame.new(2, 0, 0), Color = Color3.fromRGB(255, 170, 40), Material = Enum.Material.SmoothPlastic, Parent = m })
		neon({ Name = "Brow", Size = Vector3.new(0.3, 0.3, 1.8), CFrame = body.CFrame * CFrame.new(1.4, 1, 0) * CFrame.Angles(0, 0, math.rad(-20)), Color = Color3.fromRGB(30, 20, 20), Material = Enum.Material.SmoothPlastic, Parent = m })
	end
	return m
end

local function buildRing(): Model
	local m = Instance.new("Model")
	m.Name = "BoostRing"
	for i = 1, 12 do
		local a = (i / 12) * math.pi * 2
		neon({ Name = "Dot", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.1, CFrame = CFrame.new(math.cos(a) * 4.5, 0, math.sin(a) * 4.5), Color = Color3.fromRGB(90, 255, 200), Parent = m })
	end
	return m
end

local function buildPuff(color: Color3, rng: Random): Model
	local m = Instance.new("Model")
	m.Name = "Puff"
	for _ = 1, 4 do
		neon({
			Name = "Cloud",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * rng:NextNumber(5, 10),
			CFrame = CFrame.new(rng:NextNumber(-5, 5), rng:NextNumber(-1.5, 1.5), rng:NextNumber(-3, 3)),
			Color = color,
			Material = Enum.Material.SmoothPlastic,
			Transparency = 0.25,
			Parent = m,
		})
	end
	return m
end

-- Comic-Explosion: oranger Ball wird groß und "BOOM!" springt heraus. Kein Schaden.
local function boom(at: Vector3, text: string)
	local ball = neon({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, CFrame = CFrame.new(at), Color = Color3.fromRGB(255, 150, 40), Parent = Workspace })
	local ring = neon({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, CFrame = CFrame.new(at), Color = Color3.fromRGB(255, 240, 120), Transparency = 0.4, Parent = Workspace })
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(10, 4)
	gui.AlwaysOnTop = true
	gui.Adornee = ball
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = Color3.fromRGB(255, 230, 60)
	label.TextStrokeTransparency = 0
	label.Rotation = math.random(-15, 15)
	label.Parent = gui
	gui.Parent = ball
	TweenService:Create(ball, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = Vector3.one * 7, Transparency = 1 }):Play()
	TweenService:Create(ring, TweenInfo.new(0.45), { Size = Vector3.one * 11, Transparency = 1 }):Play()
	task.delay(0.8, function()
		ball:Destroy()
		ring:Destroy()
	end)
end

------------------------------------------------------------------------
-- Start
------------------------------------------------------------------------
function Flight.Init(screen: ScreenGui, call: (string, ...any) -> (boolean, any), hooks: Hooks)
	local notify = hooks.Notify

	-- Flug-HUD
	local hud = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = screen })
	local meterBack = Ui.new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.new(0, 22, 0.6, 0), BackgroundColor3 = Color3.fromRGB(20, 25, 45), Parent = hud })
	Ui.corner(11).Parent = meterBack
	local meterFill = Ui.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = C.Blue, Parent = meterBack })
	Ui.corner(11).Parent = meterFill
	local maxAlt = AlienLogic.MaxAltitude()
	for _, z in AlienLogic.OpenZones() do
		Ui.label({ Text = z.Icon, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0, -4, 1 - z.From / maxAlt, 0), Size = UDim2.fromOffset(28, 28), Parent = meterBack })
	end
	local altLabel = Ui.label({ Text = "0 m", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -46, 0.2, -36), Size = UDim2.fromOffset(160, 32), TextXAlignment = Enum.TextXAlignment.Right, Parent = hud })
	local zoneLabel = Ui.label({ Text = "", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70), Size = UDim2.new(0.6, 0, 0, 44), TextTransparency = 1, Parent = hud })
	local fuelBack = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Size = UDim2.new(0.36, 0, 0, 22), BackgroundColor3 = Color3.fromRGB(20, 25, 45), Parent = hud })
	Ui.corner(11).Parent = fuelBack
	Ui.stroke(3).Parent = fuelBack
	local fuelFill = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 170, 40), Parent = fuelBack })
	Ui.corner(11).Parent = fuelFill
	local fuelLabel = Ui.label({ Text = "⛽", Size = UDim2.fromScale(1, 1), Parent = fuelBack })
	local catchPop = Ui.label({ Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.new(0.7, 0, 0, 56), TextTransparency = 1, Parent = hud })
	local catchPopStroke = catchPop:FindFirstChildOfClass("UIStroke")
	local function popCatch(text: string, color: Color3)
		catchPop.Text = text
		catchPop.TextColor3 = color
		catchPop.TextTransparency = 0
		catchPop.Size = UDim2.new(0.5, 0, 0, 40)
		TweenService:Create(catchPop, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.new(0.7, 0, 0, 56) }):Play()
		TweenService:Create(catchPop, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.2), { TextTransparency = 1 }):Play()
		if catchPopStroke then
			catchPopStroke.Transparency = 0
			TweenService:Create(catchPopStroke, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.2), { Transparency = 1 }):Play()
		end
	end
	local catchLabel = Ui.label({ Text = "🛸 0", AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 16, 0.2, -36), Size = UDim2.fromOffset(200, 32), TextXAlignment = Enum.TextXAlignment.Left, Parent = hud })

	-- Minispiel: Nadel läuft hin und her, im grünen Feld drücken
	local mini = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.fromOffset(420, 120), BackgroundColor3 = C.Panel, Visible = false, Parent = hud })
	Ui.new("UISizeConstraint", { MaxSize = Vector2.new(420, 120), Parent = mini })
	Ui.corner(16).Parent = mini
	Ui.stroke(4).Parent = mini
	local miniTitle = Ui.label({ Text = "", Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 32), Parent = mini })
	local track = Ui.new("Frame", { Position = UDim2.new(0, 16, 0, 46), Size = UDim2.new(1, -32, 0, 26), BackgroundColor3 = Color3.fromRGB(20, 25, 45), Parent = mini })
	Ui.corner(8).Parent = track
	local zone = Ui.new("Frame", { Size = UDim2.fromScale(0.2, 1), BackgroundColor3 = C.Green, Parent = track })
	Ui.corner(8).Parent = zone
	local needle = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0, 6, 1, 12), BackgroundColor3 = Color3.new(1, 1, 1), Parent = track })
	local miniHint = Ui.label({ Text = "", TextColor3 = C.Sub, Position = UDim2.new(0, 10, 1, -40), Size = UDim2.new(1, -20, 0, 30), Parent = mini })
	local miniButton = Ui.button({ Text = "CATCH!", BackgroundColor3 = C.Green, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 10), Size = UDim2.fromOffset(200, 70), Visible = false, Parent = mini }, function() end)

	local miniPressed: BindableEvent = Instance.new("BindableEvent")
	miniButton.Activated:Connect(function()
		miniPressed:Fire()
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not mini.Visible then
			return
		end
		local k = input.KeyCode
		if k == Enum.KeyCode.Space or k == Enum.KeyCode.ButtonA or k == Enum.KeyCode.ButtonR2 or (not processed and input.UserInputType == Enum.UserInputType.MouseButton1) then
			miniPressed:Fire()
		end
	end)

	-- Gibt true zurück, wenn im grünen Feld gedrückt wurde
	local function playMinigame(alienId: string): boolean
		local def = Config.AlienById[alienId]
		local diff = AlienLogic.Difficulty(alienId)
		local width = math.clamp(0.34 / diff, 0.1, 0.3)
		local start = math.random() * (1 - width)
		zone.Position = UDim2.fromScale(start, 0)
		zone.Size = UDim2.fromScale(width, 1)
		miniTitle.Text = "✨ " .. string.upper(def.Rarity) .. " ALIEN! ✨"
		miniTitle.TextColor3 = Config.RarityById[def.Rarity].Color
		miniHint.Text = if UserInputService.TouchEnabled then "Tap CATCH in the green zone!" elseif UserInputService.GamepadEnabled then "Press Ⓐ in the green zone!" else "Press SPACE in the green zone!"
		miniButton.Visible = UserInputService.TouchEnabled
		mini.Visible = true
		local t0 = os.clock()
		local speed = 0.9 * diff
		local pressed = false
		local conn = miniPressed.Event:Connect(function()
			pressed = true
		end)
		local pos = 0
		while not pressed and os.clock() - t0 < 4 do
			local t = (os.clock() - t0) * speed
			pos = math.abs((t % 2) - 1)
			pos = 1 - pos
			needle.Position = UDim2.fromScale(pos, 0.5)
			RunService.RenderStepped:Wait()
		end
		conn:Disconnect()
		mini.Visible = false
		return pressed and pos >= start and pos <= start + width
	end

	local api = {}

	function api.IsFlying(): boolean
		return flying
	end

	function api.Launch()
		if flying then
			return
		end
		local plot = ownPlot()
		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		if not plot or not root then
			notify("Wait a moment...", C.Sub)
			return
		end
		local ok, plan = call("Launch")
		if not ok then
			notify(tostring(plan), C.Red)
			return
		end
		flying = true
		hooks.OnStart()

		local pad = plot:FindFirstChild("LaunchPad") :: BasePart?
		local padRocket = plot:FindFirstChild("PadRocket") :: Model?
		local origin = (if pad then pad.Position else root.Position) + Vector3.new(0, 8.4, 0)
		local stats: AlienLogic.FlightStats = plan.Stats
		local state = hooks.GetState()

		-- Spieler bleibt an der Rampe stehen (seine Station kann beklaut werden!)
		root.CFrame = CFrame.new(origin + Vector3.new(0, -5, 9), origin + Vector3.new(0, -5, 0))
		root.Anchored = true
		local hidden: { [BasePart]: number } = {}
		if padRocket then
			for _, d in padRocket:GetDescendants() do
				if d:IsA("BasePart") then
					hidden[d] = d.Transparency
					d.Transparency = 1
				end
			end
		end

		local rocket = RocketModel.Build(if state then state.Rocket else "starter")
		rocket.Name = "MyFlight"
		rocket.Parent = Workspace
		RocketModel.SetFlame(rocket, true)

		local camera = Workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable
		local oldFog = { Lighting.FogColor, Lighting.FogEnd, Lighting.ClockTime }
		local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
		local oldAtmo = if atmo then { atmo.Color, atmo.Decay, atmo.Density, atmo.Haze } else nil
		local ccFx = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
		local oldTint = if ccFx then ccFx.TintColor else nil

		-- Fangkreis: zeigt, wie nah man an ein Alien ran muss
		local beamRing = neon({ Name = "BeamRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, stats.Beam * 2, stats.Beam * 2), Color = Color3.fromRGB(120, 255, 220), Transparency = 0.65, Parent = rocket })
		local beamEdge = neon({ Name = "BeamEdge", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, stats.Beam * 2 + 0.6, stats.Beam * 2 + 0.6), Color = Color3.fromRGB(200, 255, 245), Transparency = 0.35, Parent = rocket })

		-- Dinge im Flug: Aliens (Server-Plan), Hindernisse, Ringe, Wolken (aus Seed)
		local things: { Thing } = {}
		for i, sp in plan.Plan do
			table.insert(things, { Kind = "Alien", Alt = sp.Alt, X = sp.X, Z = sp.Z, Model = nil, Done = false, Index = i })
		end
		local rng = Random.new(plan.Seed)
		local spacing = if plan.MeteorShower then f.ObstacleSpacing * 0.6 else f.ObstacleSpacing
		local alt = 120
		while alt < stats.MaxAlt do
			table.insert(things, { Kind = "Obstacle", Alt = alt, X = rng:NextNumber(-f.LaneRadius, f.LaneRadius), Z = rng:NextNumber(-8, 8), Model = nil, Done = false, Index = nil })
			alt += spacing * rng:NextNumber(0.7, 1.3)
		end
		alt = 160
		while alt < stats.MaxAlt do
			table.insert(things, { Kind = "Ring", Alt = alt, X = rng:NextNumber(-f.LaneRadius + 6, f.LaneRadius - 6), Z = rng:NextNumber(-6, 6), Model = nil, Done = false, Index = nil })
			alt += f.RingSpacing * rng:NextNumber(0.8, 1.2)
		end
		alt = 40
		while alt < stats.MaxAlt do
			table.insert(things, { Kind = "Puff", Alt = alt, X = rng:NextNumber(-70, 70), Z = rng:NextNumber(-60, -25), Model = nil, Done = false, Index = nil })
			alt += 22
		end

		local x, z = 0, 0
		local altitude = 0
		local fuel = stats.Fuel
		local boostUntil = 0
		local catches = 0
		local busy = false -- Minispiel läuft
		local pending = 0 -- Fänge, die der Server noch prüft
		local currentZone = ""
		local finished = false
		local launchT = os.clock()

		hud.Visible = true
		catchLabel.Text = "🛸 0"

		local function positionOf(th: Thing): Vector3
			return origin + Vector3.new(th.X, th.Alt, th.Z)
		end

		local function spawnModel(th: Thing)
			if th.Kind == "Alien" then
				local sp = plan.Plan[th.Index :: number]
				local def = Config.AlienById[sp.Id]
				local size = Config.Sizes[sp.W] or Config.Sizes[Config.NormalSize]
				local m = AlienModel.Build(sp.Id, sp.M, math.min(1.6, 1.1 / def.Size) * size.Scale)
				m:PivotTo(CFrame.new(positionOf(th)) * CFrame.Angles(0, math.rad(90), 0))
				m.Parent = Workspace
				th.Model = m
				-- Seltene Aliens leuchten in ihrer Farbe, damit man sie von weitem sieht
				if Config.RarityRank[def.Rarity] >= 3 then
					local light = Instance.new("PointLight")
					light.Color = Config.RarityById[def.Rarity].Color
					light.Range = 18
					light.Brightness = 2
					light.Parent = m.PrimaryPart
				end
			elseif th.Kind == "Obstacle" then
				local zoneDef = AlienLogic.ZoneAt(th.Alt)
				local m = buildObstacle(zoneDef.Obstacle)
				m:PivotTo(CFrame.new(positionOf(th)))
				m.Parent = Workspace
				th.Model = m
			elseif th.Kind == "Ring" then
				local m = buildRing()
				m:PivotTo(CFrame.new(positionOf(th)))
				m.Parent = Workspace
				th.Model = m
			else
				local zoneDef = AlienLogic.ZoneAt(th.Alt)
				local m = buildPuff(zoneDef.Fog, rng)
				m:PivotTo(CFrame.new(positionOf(th)))
				m.Parent = Workspace
				th.Model = m
			end
		end

		local function despawn(th: Thing)
			if th.Model then
				th.Model:Destroy()
				th.Model = nil
			end
		end

		local function catchAlien(th: Thing)
			th.Done = true
			local sp = plan.Plan[th.Index :: number]
			local model = th.Model
			-- Strahl-Optik: Alien wird zur Rakete gezogen und schrumpft
			if model and model:IsA("Model") then
				for _, d in model:GetDescendants() do
					if d:IsA("BasePart") then
						TweenService:Create(d, TweenInfo.new(0.35), { Transparency = 1 }):Play()
					end
				end
				local beam = neon({ Size = Vector3.new(0.6, 0.6, 1), Color = Color3.fromRGB(120, 255, 220), Transparency = 0.3, Parent = Workspace })
				local from = rocket:GetPivot().Position
				local to = model:GetPivot().Position
				beam.Size = Vector3.new(0.6, 0.6, (to - from).Magnitude)
				beam.CFrame = CFrame.lookAt((from + to) / 2, to)
				task.delay(0.3, function()
					beam:Destroy()
				end)
			end
			task.spawn(function()
				local needsGame = AlienLogic.NeedsMinigame(sp.Id) and not plan.Auto
				local won = true
				if needsGame then
					busy = true
					won = playMinigame(sp.Id)
					busy = false
				end
				pending += 1
				local okCatch, result = call("Catch", plan.Token, th.Index, won)
				pending -= 1
				if okCatch and type(result) == "table" then
					catches += 1
					catchLabel.Text = "🛸 " .. catches
					local cdef = Config.AlienById[result.Item.Id]
					local crar = Config.RarityById[cdef.Rarity]
					popCatch("+ " .. AlienLogic.DisplayName(result.Item) .. "  (" .. crar.Name .. ")", crar.Color)
					hooks.OnCatch(result)
				elseif result == "escaped" then
					notify("💨 It escaped! So close...", C.Red)
					hooks.OnEscape(sp.Id)
				elseif type(result) == "string" and result ~= "" then
					notify(result, C.Red)
				end
			end)
		end

		local function land(reason: string)
			if finished then
				return
			end
			finished = true
			notify(reason, C.Sub)
			-- erst landen, wenn alle Fänge bestätigt sind (sonst gingen sie verloren)
			local waitStart = os.clock()
			while pending > 0 and os.clock() - waitStart < 4 do
				task.wait(0.1)
			end
			local okLand, summary = call("Land", plan.Token, altitude)
			RocketModel.SetFlame(rocket, false)
			-- kurzer Fallschirm-Moment, dann zurück zur Station
			TweenService:Create(camera, TweenInfo.new(0.6), { FieldOfView = 70 }):Play()
			task.wait(0.6)
			for _, th in things do
				despawn(th)
			end
			rocket:Destroy()
			for part, transparency in hidden do
				part.Transparency = transparency
			end
			Lighting.FogColor, Lighting.FogEnd, Lighting.ClockTime = oldFog[1], oldFog[2], oldFog[3]
			if atmo and oldAtmo then
				atmo.Color, atmo.Decay, atmo.Density, atmo.Haze = oldAtmo[1], oldAtmo[2], oldAtmo[3], oldAtmo[4]
			end
			if ccFx and oldTint then
				ccFx.TintColor = oldTint
			end
			hud.Visible = false
			mini.Visible = false
			camera.CameraType = Enum.CameraType.Custom
			camera.FieldOfView = 70
			root.Anchored = false
			flying = false
			hooks.OnEnd(if okLand ~= nil then summary else nil)
		end

		local conn: RBXScriptConnection
		conn = RunService.RenderStepped:Connect(function(dt)
			if finished then
				conn:Disconnect()
				return
			end
			dt = math.min(dt, 0.1)
			local slow = if busy then 0.15 else 1 -- Zeitlupe beim Minispiel
			local now = os.clock()
			local boost = if now < boostUntil then f.RingBoost else 1
			-- Start: kurzer Countdown-Ruck, damit es sich nach Abheben anfühlt
			local warm = math.clamp((now - launchT) / 0.8, 0.2, 1)
			altitude = math.min(stats.MaxAlt, altitude + stats.Climb * boost * warm * dt * slow)
			fuel -= dt * slow
			local mv = controlsVector()
			x = math.clamp(x + mv.X * stats.Side * dt * slow, -f.LaneRadius, f.LaneRadius)
			z = math.clamp(z + mv.Z * stats.Side * 0.6 * dt * slow, -12, 12)
			local tilt = CFrame.Angles(mv.Z * 0.25, 0, -mv.X * 0.3)
			local pos = origin + Vector3.new(x, altitude, z)
			rocket:PivotTo(CFrame.new(pos) * tilt)
			-- Fangkreis liegt flach unter der Rakete und pulsiert leicht
			local ringCf = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
			beamRing.CFrame = ringCf
			beamEdge.CFrame = ringCf
			beamEdge.Transparency = 0.35 + math.sin(os.clock() * 6) * 0.15

			-- Himmel wird mit der Höhe dunkler (Wolken hell, Stratosphäre Gewitter-Lila, darüber Weltraum)
			local skyT = math.clamp(altitude / 4200, 0, 1)
			local zNow = AlienLogic.ZoneAt(altitude)
			if atmo and oldAtmo then
				atmo.Color = oldAtmo[1]:Lerp(zNow.Sky, skyT)
				atmo.Decay = oldAtmo[2]:Lerp(zNow.Fog, skyT)
				atmo.Density = oldAtmo[3] + skyT * 0.15
				atmo.Haze = oldAtmo[4] + skyT * 1
			end
			if ccFx then
				ccFx.TintColor = (oldTint or Color3.new(1, 1, 1)):Lerp(Color3.fromRGB(190, 195, 255), skyT)
			end
			Lighting.ClockTime = oldFog[3] + skyT * 1.2 -- vom Sonnenuntergang in die Nacht
			local camPos = pos + Vector3.new(0, -16, 34)
			camPos = Vector3.new(camPos.X, math.max(camPos.Y, origin.Y - 4), camPos.Z) -- nie unter den Boden
			camera.CFrame = CFrame.lookAt(camPos, pos + Vector3.new(0, 14, 0))
			camera.FieldOfView = 70 + (boost - 1) * 25

			-- Zone
			local zoneDef = AlienLogic.ZoneAt(altitude)
			if zoneDef.Id ~= currentZone then
				currentZone = zoneDef.Id
				zoneLabel.Text = zoneDef.Icon .. " " .. string.upper(zoneDef.Name) .. " " .. zoneDef.Icon
				zoneLabel.TextColor3 = zoneDef.Fog
				zoneLabel.TextTransparency = 0
				TweenService:Create(zoneLabel, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.5), { TextTransparency = 1 }):Play()
				Lighting.FogColor = zoneDef.Fog
				Lighting.FogEnd = 900
				hooks.OnZone(zoneDef.Id)
			end

			-- HUD
			meterFill.Size = UDim2.fromScale(1, altitude / stats.MaxAlt)
			altLabel.Text = Format.Number(math.floor(altitude)) .. " m"
			fuelFill.Size = UDim2.fromScale(math.clamp(fuel / stats.Fuel, 0, 1), 1)
			fuelLabel.Text = "⛽ " .. math.max(0, math.ceil(fuel)) .. "s"

			-- Dinge sichtbar machen / einsammeln
			for _, th in things do
				if not th.Done then
					local rel = th.Alt - altitude
					if rel < -VIEW_BEHIND then
						th.Done = true
						despawn(th)
					elseif rel < VIEW_AHEAD then
						if not th.Model then
							spawnModel(th)
						end
						local tpos = positionOf(th)
						local dist = (tpos - pos).Magnitude
						if th.Kind == "Alien" then
							local m = th.Model
							if m and m:IsA("Model") then
								m:PivotTo(CFrame.new(tpos + Vector3.new(0, math.sin(now * 2 + th.Alt) * 0.8, 0)) * CFrame.Angles(0, now + th.Alt, 0))
							end
							if m and m:IsA("Model") and not m:GetAttribute("Tagged") and dist <= stats.Beam * 4 then
								m:SetAttribute("Tagged", true)
								local adef = Config.AlienById[plan.Plan[th.Index :: number].Id]
								local rar = Config.RarityById[adef.Rarity]
								local hl = Instance.new("Highlight")
								hl.FillTransparency = 0.75
								hl.FillColor = rar.Color
								hl.OutlineColor = rar.Color
								hl.Parent = m
								local tag = Instance.new("BillboardGui")
								tag.Size = UDim2.fromOffset(220, 46)
								tag.StudsOffset = Vector3.new(0, 4, 0)
								tag.AlwaysOnTop = true
								tag.Adornee = m.PrimaryPart
								local tl = Instance.new("TextLabel")
								tl.BackgroundTransparency = 1
								tl.Size = UDim2.fromScale(1, 1)
								tl.Font = Enum.Font.FredokaOne
								tl.TextScaled = true
								tl.TextColor3 = rar.Color
								tl.TextStrokeTransparency = 0
								tl.Text = adef.Name .. "\n" .. rar.Name
								tl.Parent = tag
								tag.Parent = m
							end
							if dist <= stats.Beam and not busy and catches < f.MaxCatchesPerFlight then
								catchAlien(th)
							end
						elseif th.Kind == "Obstacle" then
							if dist <= 5 then
								th.Done = true
								fuel -= stats.HitLoss
								boom(tpos, if math.random() < 0.5 then "BOOM!" else "POW!")
								despawn(th)
							end
						elseif th.Kind == "Ring" then
							if dist <= 5.5 then
								th.Done = true
								boostUntil = now + f.RingSeconds
								fuel = math.min(stats.Fuel, fuel + f.RingFuel)
								boom(tpos, "BOOST!")
								despawn(th)
							end
						end
					end
				end
			end

			if not busy then
				if fuel <= 0 then
					task.spawn(land, "⛽ Out of fuel – parachute deployed! 🪂")
				elseif altitude >= stats.MaxAlt then
					task.spawn(land, "🚀 Top of the sky! New zones are coming soon...")
				end
			end
		end)
	end

	return api
end

return Flight
