--!strict
-- Baut die komplette Karte beim Serverstart aus Code:
-- Raketen-Feld mit 8 Raumstationen (je Startrampe, Werkbank, Hangar, Gehege),
-- Lobby mit Professor Zorp, Ständen und Ranglisten.

local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RocketModel = require(ReplicatedStorage.Shared.RocketModel)

local MapBuilder = {}

export type PlotInfo = {
	Index: number,
	Model: Model,
	Side: number,
	Pads: { BasePart },
	PadLabels: { TextLabel },
	Domes: { BasePart },
	CollectPad: BasePart,
	CollectLabel: TextLabel,
	LockButton: BasePart,
	LockLabel: TextLabel,
	Barrier: BasePart,
	SignLabel: TextLabel,
	LaunchPad: BasePart,
	RocketCFrame: CFrame,
	World: (number, number, number) -> Vector3, -- lokale Station-Koordinaten -> Welt
	FactoryLabel: TextLabel,
	SpawnCFrame: CFrame,
	Min: Vector2,
	Max: Vector2,
	EntranceOutside: Vector3,
}

export type MapInfo = {
	Plots: { PlotInfo },
	Leaderboards: { [string]: BasePart },
}

-- Maße
local PLOT_W = 64
local PLOT_D = 76
local FACT_D = 60 -- Alien-Fabrik hinter der Station
local DOOR_W = 12
local PLOT_FRONT = 40 -- Abstand der Stationen von der Mittelstraße
local PLOT_XS = { -144, -48, 48, 144 }
local WALL_H = 7
local ENTRANCE_W = 16
local METAL = Color3.fromRGB(165, 172, 185)
local DARK = Color3.fromRGB(55, 60, 75)
local PEN_COLS = { -25, -15, -5, 5, 15, 25 }
local PEN_ROWS = { 38, 48, 58, 68 }

local mapFolder: Folder

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	local parent = props.Parent
	for k, v in props do
		if k ~= "Parent" then
			(p :: any)[k] = v
		end
	end
	p.Parent = parent or mapFolder
	return p
end

local function billboard(adornee: BasePart, text: string, size: UDim2, offset: Vector3, color: Color3, maxDistance: number?): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = size
	gui.StudsOffset = offset
	gui.MaxDistance = maxDistance or 160
	gui.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.1
	t.Text = text
	t.Parent = gui
	gui.Parent = adornee
	return t
end

-- Sonnenuntergang mit Sternen über der Basis (Goats Wunsch 19.12.)
local function setupLighting()
	Lighting.ClockTime = 17.95
	Lighting.GeographicLatitude = 35
	Lighting.Brightness = 3.2
	Lighting.ColorShift_Top = Color3.fromRGB(255, 140, 60)
	Lighting.ColorShift_Bottom = Color3.fromRGB(90, 40, 120)
	Lighting.Ambient = Color3.fromRGB(110, 90, 130)
	Lighting.OutdoorAmbient = Color3.fromRGB(180, 150, 190)
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.5
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.3
	atmosphere.Haze = 0 -- sonst verschwinden die Sterne im Dunst
	atmosphere.Glare = 0.8
	atmosphere.Offset = 0.1
	atmosphere.Color = Color3.fromRGB(210, 120, 200)
	atmosphere.Decay = Color3.fromRGB(255, 130, 80)
	atmosphere.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 24
	bloom.Threshold = 1.9
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.3
	cc.TintColor = Color3.fromRGB(255, 235, 250)
	cc.Contrast = 0.06
	cc.Parent = Lighting
	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.06
	rays.Spread = 0.6
	rays.Parent = Lighting
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if not sky then
		sky = Instance.new("Sky")
		sky.Parent = Lighting
	end
	if sky then
		sky.StarCount = 6000
		sky.CelestialBodiesShown = true
		sky.SunAngularSize = 14
		sky.MoonAngularSize = 9
	end
end

local function tree(position: Vector3, scale: number, rng: Random)
	local green = Color3.fromRGB(70 + rng:NextInteger(0, 30), 145 + rng:NextInteger(0, 35), 70)
	local turn = rng:NextNumber(0, 6)
	part({
		Name = "Trunk",
		Size = Vector3.new(2, 10, 2) * scale,
		Color = Color3.fromRGB(110, 75, 45),
		Material = Enum.Material.Wood,
		CFrame = CFrame.new(position + Vector3.new(0, 5 * scale, 0)),
	})
	part({
		Name = "Leaves",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(11, 11, 11) * scale,
		Color = green,
		Material = Enum.Material.LeafyGrass,
		CanCollide = false,
		CFrame = CFrame.new(position + Vector3.new(0, 12 * scale, 0)),
	})
	-- zwei kleinere Kronen, damit der Baum nicht wie eine Kugel aussieht
	for i = 1, 2 do
		local angle = turn + i * 2.4
		part({
			Name = "Leaves",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(7.5, 7.5, 7.5) * scale,
			Color = green:Lerp(Color3.new(0, 0, 0), 0.08 * i),
			Material = Enum.Material.LeafyGrass,
			CanCollide = false,
			CFrame = CFrame.new(position + Vector3.new(math.cos(angle) * 4.5, 10 + i, math.sin(angle) * 4.5) * scale),
		})
	end
end

-- Nadelbaum aus vier flachen Scheiben
local function pine(position: Vector3, scale: number)
	part({
		Name = "Trunk",
		Size = Vector3.new(1.6, 6, 1.6) * scale,
		Color = Color3.fromRGB(95, 65, 45),
		Material = Enum.Material.Wood,
		CFrame = CFrame.new(position + Vector3.new(0, 3 * scale, 0)),
	})
	for i, width in { 11, 8.5, 6, 3.2 } do
		part({
			Name = "Needles",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(3.4, width, width) * scale,
			Color = Color3.fromRGB(45, 110 + i * 8, 70),
			Material = Enum.Material.LeafyGrass,
			CanCollide = false,
			CFrame = CFrame.new(position + Vector3.new(0, (3 + i * 3) * scale, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		})
	end
end

-- Laterne mit warmem Licht
local function lantern(position: Vector3, height: number)
	part({ Name = "LampPost", Size = Vector3.new(0.6, height, 0.6), CFrame = CFrame.new(position + Vector3.new(0, height / 2, 0)), Color = Color3.fromRGB(70, 50, 40), Material = Enum.Material.Wood })
	local lamp = part({ Name = "Lamp", Size = Vector3.new(1.3, 1.5, 1.3), CFrame = CFrame.new(position + Vector3.new(0, height + 0.75, 0)), Color = Color3.fromRGB(255, 205, 120), Material = Enum.Material.Neon, CanCollide = false })
	part({ Name = "LampRoof", Size = Vector3.new(1.9, 0.4, 1.9), CFrame = CFrame.new(position + Vector3.new(0, height + 1.7, 0)), Color = Color3.fromRGB(60, 45, 40), Material = Enum.Material.Wood, CanCollide = false })
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 200, 130)
	light.Range = 16
	light.Brightness = 0.8
	light.Parent = lamp
end

local function bush(position: Vector3, scale: number)
	for i, dx in { -1.6, 0, 1.6 } do
		part({
			Name = "Bush",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * (if i == 2 then 4.4 else 3.2) * scale,
			Color = Color3.fromRGB(65, 140 + i * 8, 70),
			Material = Enum.Material.LeafyGrass,
			CanCollide = false,
			CFrame = CFrame.new(position + Vector3.new(dx, 0.9, 0) * scale),
		})
	end
end

local function rock(position: Vector3, scale: number, rng: Random)
	part({
		Name = "Rock",
		Size = Vector3.new(4, 2.6, 3.2) * scale,
		Color = Color3.fromRGB(125, 125, 130),
		Material = Enum.Material.Rock,
		CFrame = CFrame.new(position + Vector3.new(0, 0.7 * scale, 0)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)),
	})
end

-- Kleiner Stand mit Schild und Prompt. uiKey öffnet am Client ein Menü
-- ("Shop", "Bag", "Pass:VIP", "Product:FuelRefill" ...)
local function stand(parent: Instance?, name: string, title: string, cf: CFrame, color: Color3, uiKey: string, promptText: string): BasePart
	local base = part({ Name = name, Parent = parent, Size = Vector3.new(8, 3.5, 4), CFrame = cf * CFrame.new(0, 1.75, 0), Color = DARK, Material = Enum.Material.Metal })
	part({ Name = "Top", Parent = parent, Size = Vector3.new(8.4, 0.4, 4.4), CFrame = cf * CFrame.new(0, 3.7, 0), Color = color, Material = Enum.Material.Neon })
	part({ Name = "Screen", Parent = parent, Size = Vector3.new(6, 3.5, 0.4), CFrame = cf * CFrame.new(0, 6, 1.6), Color = color:Lerp(Color3.new(0, 0, 0), 0.5), Material = Enum.Material.Glass })
	billboard(base, title, UDim2.fromScale(9, 2), Vector3.new(0, 7.5, 0), color, 38) -- nur aus der Nähe, sonst überlagern sich die Schilder
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = promptText
	prompt.ObjectText = title
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt:SetAttribute("OpensUi", uiKey)
	prompt.Parent = base
	return base
end

local function buildPlot(index: number, cx: number, side: number): PlotInfo
	local model = Instance.new("Model")
	model.Name = "Plot" .. index
	model:SetAttribute("PlotIndex", index)
	model.Parent = mapFolder

	local frontZ = side * PLOT_FRONT
	local centerZ = side * (PLOT_FRONT + PLOT_D / 2)
	local backZ = side * (PLOT_FRONT + PLOT_D)
	-- lokale Koordinaten: lx nach rechts (vom Eingang aus gesehen egal), lz = Abstand vom Eingang
	local function world(lx: number, y: number, lz: number): Vector3
		return Vector3.new(cx + lx, y, side * (PLOT_FRONT + lz))
	end
	-- Blickrichtung zum Eingang (Mittelstraße)
	local facing = CFrame.Angles(0, if side == 1 then 0 else math.pi, 0)
	local function at(lx: number, y: number, lz: number): CFrame
		return CFrame.new(world(lx, y, lz)) * facing
	end

	local hue = (index - 1) / Config.PlotCount
	local accent = Color3.fromHSV(hue, 0.65, 1)

	part({ Name = "Floor", Parent = model, Size = Vector3.new(PLOT_W, 1, PLOT_D), CFrame = CFrame.new(cx, 0, centerZ), Color = METAL, Material = Enum.Material.DiamondPlate })
	-- Leuchtstreifen am Boden: Weg vom Eingang zur Rakete
	part({ Name = "Trim", Parent = model, Size = Vector3.new(2, 0.2, 14), CFrame = CFrame.new(world(-12, 0.6, 7)), Color = accent, Material = Enum.Material.Neon, CanCollide = false })

	-- Wände (niedrig, damit man die Station von außen sieht)
	local wall = Color3.fromRGB(225, 230, 240)
	-- Rückwand mit Tor zur Fabrik
	for _, dir in { -1, 1 } do
		local seg = (PLOT_W - DOOR_W) / 2
		part({ Name = "WallBack", Parent = model, Size = Vector3.new(seg, WALL_H, 2), CFrame = CFrame.new(cx + dir * (DOOR_W / 2 + seg / 2), WALL_H / 2, backZ), Color = wall, Material = Enum.Material.Metal })
	end
	part({ Name = "DoorFrame", Parent = model, Size = Vector3.new(DOOR_W + 2, 2, 2.4), CFrame = CFrame.new(cx, WALL_H + 4, backZ), Color = DARK, Material = Enum.Material.Metal })
	for _, dir in { -1, 1 } do
		part({ Name = "DoorPost", Parent = model, Size = Vector3.new(1.6, WALL_H + 5, 2.4), CFrame = CFrame.new(cx + dir * (DOOR_W / 2 + 0.8), (WALL_H + 5) / 2, backZ), Color = DARK, Material = Enum.Material.Metal })
	end
	local doorSign = part({ Name = "FactorySign", Parent = model, Size = Vector3.new(DOOR_W, 2, 0.4), CFrame = CFrame.new(cx, WALL_H + 4, backZ - side * 1.3), Color = Color3.fromRGB(255, 180, 40), Material = Enum.Material.Neon, CanCollide = false })
	local factoryLabel = billboard(doorSign, "🏭 ALIEN FACTORY", UDim2.fromScale(10, 2), Vector3.zero, Color3.new(1, 1, 1), 90)

	-- Fabrikhalle: Boden, Wände (geschlossen, nur durch die Station erreichbar)
	local factZ = side * (PLOT_FRONT + PLOT_D + FACT_D / 2)
	local factBack = side * (PLOT_FRONT + PLOT_D + FACT_D)
	part({ Name = "FactoryFloor", Parent = model, Size = Vector3.new(PLOT_W, 1, FACT_D), CFrame = CFrame.new(cx, 0, factZ), Color = Color3.fromRGB(70, 74, 86), Material = Enum.Material.Concrete })
	for _, x in { -24, -8, 8, 24 } do
		part({ Name = "FloorLine", Parent = model, Size = Vector3.new(0.4, 0.2, FACT_D - 4), CFrame = CFrame.new(cx + x, 0.55, factZ), Color = Color3.fromRGB(95, 100, 115), Material = Enum.Material.SmoothPlastic, CanCollide = false })
	end
	part({ Name = "FactoryWall", Parent = model, Size = Vector3.new(PLOT_W, WALL_H + 3, 2), CFrame = CFrame.new(cx, (WALL_H + 3) / 2, factBack), Color = DARK, Material = Enum.Material.Metal })
	for _, dir in { -1, 1 } do
		part({ Name = "FactoryWall", Parent = model, Size = Vector3.new(2, WALL_H + 3, FACT_D), CFrame = CFrame.new(cx + dir * PLOT_W / 2, (WALL_H + 3) / 2, factZ), Color = DARK, Material = Enum.Material.Metal })
		part({ Name = "Trim", Parent = model, Size = Vector3.new(2.4, 0.6, FACT_D), CFrame = CFrame.new(cx + dir * PLOT_W / 2, WALL_H + 3.3, factZ), Color = accent, Material = Enum.Material.Neon })
	end
	part({ Name = "Trim", Parent = model, Size = Vector3.new(PLOT_W + 2, 0.6, 2.4), CFrame = CFrame.new(cx, WALL_H + 3.3, factBack), Color = accent, Material = Enum.Material.Neon })
	-- Hallenlampen an zwei Trägern
	for _, lz in { 18, 44 } do
		part({ Name = "Girder", Parent = model, Size = Vector3.new(PLOT_W, 1.2, 1.4), CFrame = CFrame.new(cx, WALL_H + 9.9, side * (PLOT_FRONT + PLOT_D + lz)), Color = DARK, Material = Enum.Material.Metal })
		for _, dir in { -1, 1 } do
			part({ Name = "GirderPost", Parent = model, Size = Vector3.new(1.4, 7, 1.4), CFrame = CFrame.new(cx + dir * (PLOT_W / 2 - 0.7), WALL_H + 6.5, side * (PLOT_FRONT + PLOT_D + lz)), Color = DARK, Material = Enum.Material.Metal })
		end
	end
	for _, lp in { Vector2.new(-16, 18), Vector2.new(16, 18), Vector2.new(-16, 44), Vector2.new(16, 44) } do
		local lamp = part({ Name = "Lamp", Parent = model, Size = Vector3.new(4, 0.6, 4), CFrame = CFrame.new(cx + lp.X, WALL_H + 9, side * (PLOT_FRONT + PLOT_D + lp.Y)), Color = Color3.fromRGB(255, 240, 210), Material = Enum.Material.Neon, CanCollide = false })
		local light = Instance.new("PointLight")
		light.Range = 30
		light.Brightness = 1.4
		light.Color = Color3.fromRGB(255, 235, 200)
		light.Parent = lamp
	end
	for _, dir in { -1, 1 } do
		part({ Name = "WallSide", Parent = model, Size = Vector3.new(2, WALL_H, PLOT_D), CFrame = CFrame.new(cx + dir * PLOT_W / 2, WALL_H / 2, centerZ), Color = wall, Material = Enum.Material.Metal })
		part({ Name = "Trim", Parent = model, Size = Vector3.new(2.4, 0.6, PLOT_D), CFrame = CFrame.new(cx + dir * PLOT_W / 2, WALL_H + 0.3, centerZ), Color = accent, Material = Enum.Material.Neon })
		local seg = (PLOT_W - ENTRANCE_W) / 2
		part({ Name = "WallFront", Parent = model, Size = Vector3.new(seg, WALL_H, 2), CFrame = CFrame.new(cx + dir * (ENTRANCE_W / 2 + seg / 2), WALL_H / 2, frontZ), Color = wall, Material = Enum.Material.Metal })
		part({ Name = "Pillar", Parent = model, Size = Vector3.new(2.6, WALL_H + 3, 2.6), CFrame = CFrame.new(cx + dir * (ENTRANCE_W / 2 + 1.3), (WALL_H + 3) / 2, frontZ), Color = DARK, Material = Enum.Material.Metal })
	end
	for _, z in { frontZ, backZ } do
		part({ Name = "Trim", Parent = model, Size = Vector3.new(PLOT_W + 2, 0.6, 2.4), CFrame = CFrame.new(cx, WALL_H + 0.3, z), Color = accent, Material = Enum.Material.Neon })
	end

	local barrier = part({
		Name = "Barrier",
		Parent = model,
		Size = Vector3.new(ENTRANCE_W, WALL_H + 8, 1),
		CFrame = CFrame.new(cx, (WALL_H + 8) / 2, frontZ),
		Color = Color3.fromRGB(90, 200, 255),
		Material = Enum.Material.ForceField,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
	barrier.CollisionGroup = "Barrier" .. index

	-- Startrampe mit Rakete
	local launchPad = part({
		Name = "LaunchPad",
		Parent = model,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, 14, 14),
		CFrame = CFrame.new(world(-20, 0.9, 18)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = DARK,
		Material = Enum.Material.Metal,
	})
	part({ Name = "PadRing", Parent = model, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 14.6, 14.6), CFrame = CFrame.new(world(-20, 1, 18)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 200, 40), Material = Enum.Material.Neon, CanCollide = false })
	for _, dx in { -6.5, 6.5 } do
		part({ Name = "Tower", Parent = model, Size = Vector3.new(1.2, 16, 1.2), CFrame = CFrame.new(world(-20 + dx, 8.5, 22)), Color = Color3.fromRGB(230, 90, 60), Material = Enum.Material.Metal })
	end
	local rocketCFrame = at(-20, 8.4, 18)
	local padRocket = RocketModel.Build("starter")
	padRocket.Name = "PadRocket"
	padRocket:PivotTo(rocketCFrame)
	padRocket.Parent = model
	billboard(launchPad, "🚀 LAUNCH", UDim2.fromScale(10, 2.5), Vector3.new(0, 19, 0), Color3.fromRGB(255, 220, 80), 120)
	local launchPrompt = Instance.new("ProximityPrompt")
	launchPrompt.ActionText = "LAUNCH!"
	launchPrompt.ObjectText = "Rocket"
	launchPrompt.HoldDuration = 0
	launchPrompt.MaxActivationDistance = 14
	launchPrompt.RequiresLineOfSight = false
	launchPrompt.KeyboardKeyCode = Enum.KeyCode.E
	launchPrompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	launchPrompt:SetAttribute("OpensUi", "Launch")
	launchPrompt:SetAttribute("OwnerOnly", true)
	launchPrompt.Parent = launchPad

	-- Station: Werkbank, Hangar, Tankstelle (Robux-Angebot genau dort, wo es passt)
	for _, def in {
		{ "Workbench", "🔧 WORKBENCH", at(14, 0.5, 20), Color3.fromRGB(255, 150, 40), "Workbench", "Upgrade rocket" },
		{ "Hangar", "🛠️ HANGAR", at(26, 0.5, 24), Color3.fromRGB(90, 160, 255), "Hangar", "Change rocket" },
		{ "FuelPump", "⛽ FUEL REFILL", at(-6, 0.5, 27), Color3.fromRGB(255, 80, 80), "Product:FuelRefill", "Refuel" },
	} :: { any } do
		local base = stand(model, def[1], def[2], def[3], def[4], def[5], def[6])
		local prompt = base:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			prompt:SetAttribute("OwnerOnly", true) -- nur der Besitzer der Station
		end
	end

	-- Gehege 6 x 4, kompakt. Reihe 1 nah am Eingang.
	local pads: { BasePart } = {}
	local padLabels: { TextLabel } = {}
	local domes: { BasePart } = {}
	local n = 0
	for _, lz in PEN_ROWS do
		for _, lx in PEN_COLS do
			n += 1
			local pad = part({
				Name = "Pen" .. n,
				Parent = model,
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.8, 7.5, 7.5),
				CFrame = CFrame.new(world(lx, 0.9, lz)) * CFrame.Angles(0, 0, math.rad(90)),
				Color = DARK,
				Material = Enum.Material.Metal,
			})
			pad:SetAttribute("PenIndex", n)
			local dome = part({
				Name = "Dome",
				Parent = pad,
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(7, 7, 7),
				CFrame = CFrame.new(world(lx, 1.3, lz)),
				Color = Color3.fromRGB(170, 240, 255),
				Material = Enum.Material.Glass,
				Transparency = 0.82,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
			})
			table.insert(pads, pad)
			table.insert(domes, dome)
			table.insert(padLabels, billboard(pad, "", UDim2.fromScale(6, 2.2), Vector3.new(0, 5.5, 0), Color3.new(1, 1, 1), 40))
		end
	end

	local collect = part({ Name = "CollectPad", Parent = model, Size = Vector3.new(7, 0.6, 7), CFrame = CFrame.new(world(16, 0.8, 7)), Color = Color3.fromRGB(60, 230, 90), Material = Enum.Material.Neon })
	local collectLabel = billboard(collect, "$0", UDim2.fromScale(8, 2.2), Vector3.new(0, 4, 0), Color3.fromRGB(150, 255, 150), 60)

	local lock = part({
		Name = "LockButton",
		Parent = model,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, 6, 6),
		CFrame = CFrame.new(world(26, 0.9, 7)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(80, 200, 255),
		Material = Enum.Material.Neon,
	})
	local lockLabel = billboard(lock, "🛡️ SHIELD", UDim2.fromScale(8, 2.2), Vector3.new(0, 4, 0), Color3.fromRGB(150, 220, 255), 45)

	local signAnchor = part({ Name = "Sign", Parent = model, Size = Vector3.one, CFrame = CFrame.new(world(0, WALL_H + 9, PLOT_D - 2)), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	local signLabel = billboard(signAnchor, "Empty Station", UDim2.fromScale(26, 4.5), Vector3.zero, Color3.new(1, 1, 1), 220)

	-- Antenne hinten als Wiedererkennung
	part({ Name = "Antenna", Parent = model, Size = Vector3.new(1, 14, 1), CFrame = CFrame.new(world(29, 7, PLOT_D - 2.5)), Color = DARK, Material = Enum.Material.Metal })
	part({ Name = "Dish", Parent = model, Shape = Enum.PartType.Ball, Size = Vector3.new(5, 1.5, 5), CFrame = CFrame.new(world(29, 14.5, PLOT_D - 2.5)), Color = wall, Material = Enum.Material.Metal })
	part({ Name = "Beacon", Parent = model, Shape = Enum.PartType.Ball, Size = Vector3.one * 1.4, CFrame = CFrame.new(world(29, 15.8, PLOT_D - 2.5)), Color = accent, Material = Enum.Material.Neon })

	return {
		Index = index,
		Model = model,
		Side = side,
		Pads = pads,
		PadLabels = padLabels,
		Domes = domes,
		CollectPad = collect,
		CollectLabel = collectLabel,
		LockButton = lock,
		LockLabel = lockLabel,
		Barrier = barrier,
		SignLabel = signLabel,
		LaunchPad = launchPad,
		RocketCFrame = rocketCFrame,
		SpawnCFrame = CFrame.lookAt(world(-10, 4, 10), world(-20, 4, 18)),
		World = world,
		FactoryLabel = factoryLabel,
		Min = Vector2.new(cx - PLOT_W / 2, math.min(frontZ, side * (PLOT_FRONT + PLOT_D + FACT_D))),
		Max = Vector2.new(cx + PLOT_W / 2, math.max(frontZ, side * (PLOT_FRONT + PLOT_D + FACT_D))),
		EntranceOutside = Vector3.new(cx, 4, side * (PLOT_FRONT - 6)),
	}
end

-- Professor Zorp: kleiner grüner Alien-Wissenschaftler mit drei Augen
local function buildZorp(cf: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "Zorp"
	model.Parent = mapFolder
	local green = Color3.fromRGB(120, 230, 110)
	local body = part({ Name = "Body", Parent = model, Shape = Enum.PartType.Ball, Size = Vector3.new(5, 6, 5), CFrame = cf * CFrame.new(0, 3.2, 0), Color = Color3.fromRGB(245, 245, 250), Material = Enum.Material.SmoothPlastic })
	model.PrimaryPart = body
	part({ Name = "Head", Parent = model, Shape = Enum.PartType.Ball, Size = Vector3.new(5.5, 5, 5.5), CFrame = cf * CFrame.new(0, 7.5, 0), Color = green })
	for i, dx in { -1.4, 0, 1.4 } do
		local y = if i == 2 then 8.6 else 7.9
		part({ Name = "Eye", Parent = model, Shape = Enum.PartType.Ball, Size = Vector3.one * 1.4, CFrame = cf * CFrame.new(dx, y, -2.4), Color = Color3.new(1, 1, 1), CanCollide = false })
		part({ Name = "Pupil", Parent = model, Shape = Enum.PartType.Ball, Size = Vector3.one * 0.6, CFrame = cf * CFrame.new(dx, y, -3), Color = Color3.fromRGB(20, 20, 30), CanCollide = false })
	end
	for _, dx in { -1.6, 1.6 } do
		part({ Name = "Antenna", Parent = model, Size = Vector3.new(0.3, 2.4, 0.3), CFrame = cf * CFrame.new(dx, 10.8, 0) * CFrame.Angles(0, 0, math.rad(dx * -10)), Color = green, CanCollide = false })
		part({ Name = "AntennaBall", Parent = model, Shape = Enum.PartType.Ball, Size = Vector3.one * 0.9, CFrame = cf * CFrame.new(dx * 1.3, 12, 0), Color = Color3.fromRGB(255, 220, 60), Material = Enum.Material.Neon, CanCollide = false })
	end
	part({ Name = "Goggles", Parent = model, Size = Vector3.new(5.6, 0.5, 0.4), CFrame = cf * CFrame.new(0, 9.4, -2.3), Color = Color3.fromRGB(60, 60, 70), CanCollide = false })
	billboard(body, "Professor Zorp", UDim2.fromScale(10, 2), Vector3.new(0, 10.5, 0), Color3.fromRGB(150, 255, 140), 80)
	return model
end

local function setupSky()
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.5
	local clouds = Instance.new("Clouds")
	clouds.Cover = 0.3
	clouds.Density = 0.45
	clouds.Parent = Workspace.Terrain
end

function MapBuilder.Build(): MapInfo
	for i = 1, Config.PlotCount do
		pcall(function()
			PhysicsService:RegisterCollisionGroup("Barrier" .. i)
			PhysicsService:RegisterCollisionGroup("Owner" .. i)
			PhysicsService:CollisionGroupSetCollidable("Barrier" .. i, "Owner" .. i, false)
		end)
	end

	mapFolder = Instance.new("Folder")
	mapFolder.Name = "Map"
	mapFolder.Parent = Workspace

	setupLighting()
	setupSky()

	-- Wiese, Mittelstraße (Startbahn) und Lobby
	part({ Name = "Ground", Size = Vector3.new(800, 4, 520), CFrame = CFrame.new(-60, -2, 0), Color = Color3.fromRGB(95, 175, 85), Material = Enum.Material.Grass })
	part({ Name = "Runway", Size = Vector3.new(420, 1, 60), CFrame = CFrame.new(0, 0, 0), Color = Color3.fromRGB(70, 72, 80), Material = Enum.Material.Asphalt })
	for x = -200, 200, 24 do
		part({ Name = "RunwayLine", Size = Vector3.new(12, 0.2, 1.2), CFrame = CFrame.new(x, 0.55, 0), Color = Color3.fromRGB(255, 230, 90), Material = Enum.Material.Neon, CanCollide = false })
	end

	local plazaX = -250
	part({ Name = "Plaza", Size = Vector3.new(80, 1, 90), CFrame = CFrame.new(plazaX, 0, 0), Color = Color3.fromRGB(200, 205, 215), Material = Enum.Material.Concrete })
	part({ Name = "PlazaRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 30, 30), CFrame = CFrame.new(plazaX + 6, 0.55, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(90, 200, 255), Material = Enum.Material.Neon, CanCollide = false })
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(14, 1, 14)
	spawn.CFrame = CFrame.new(plazaX - 6, 0.6, 0)
	spawn.Color = Color3.fromRGB(80, 180, 255)
	spawn.Material = Enum.Material.Neon
	spawn.Duration = 0
	spawn.Parent = mapFolder
	local title = part({ Name = "Title", Size = Vector3.one, CFrame = CFrame.new(plazaX, 36, 0), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	billboard(title, "🚀 " .. string.upper(Config.GameName) .. " 🛸", UDim2.fromScale(80, 11), Vector3.zero, Color3.fromRGB(255, 230, 90), 450)

	local toStations = CFrame.Angles(0, math.rad(-90), 0) -- Stände schauen zur Spawn-Mitte
	stand(nil, "AlienMarket", "🛸 ALIEN MARKET", CFrame.new(plazaX + 22, 0.5, -28) * toStations, Color3.fromRGB(60, 200, 255), "Bag", "Sell aliens")
	stand(nil, "RewardsStand", "🎁 REWARDS & CODES", CFrame.new(plazaX + 22, 0.5, 28) * toStations, Color3.fromRGB(255, 90, 180), "Rewards", "Open")
	stand(nil, "AtlasStand", "📖 ALIEN ATLAS", CFrame.new(plazaX - 2, 0.5, -36), Color3.fromRGB(150, 255, 140), "Atlas", "Open")
	stand(nil, "VipLounge", "👑 VIP LOUNGE", CFrame.new(plazaX - 2, 0.5, 36) * CFrame.Angles(0, math.pi, 0), Color3.fromRGB(255, 205, 60), "Pass:VIP", "Become VIP")
	stand(nil, "ServerLuck", "🌟 SERVER LUCK", CFrame.new(plazaX + 22, 0.5, 0) * toStations, Color3.fromRGB(120, 255, 160), "Product:ServerLuck", "Boost everyone")
	buildZorp(CFrame.new(plazaX + 8, 0.5, -12) * CFrame.Angles(0, math.rad(90), 0))

	-- Ranglisten-Tafeln (Schrift auf der rechten Seite = Richtung +X)
	local boards: { [string]: BasePart } = {}
	local boardDefs = { { "Altitude", -33 }, { "Earned", -11 }, { "Steals", 11 }, { "Caught", 33 } }
	for _, b in boardDefs do
		local board = part({
			Name = "Leaderboard_" .. b[1],
			Size = Vector3.new(1, 18, 20),
			CFrame = CFrame.new(plazaX - 38, 10, b[2] :: number),
			Color = Color3.fromRGB(25, 30, 45),
			Material = Enum.Material.SmoothPlastic,
		})
		boards[b[1] :: string] = board
	end

	-- Stationen
	local plots: { PlotInfo } = {}
	local index = 0
	for _, side in { 1, -1 } do
		for _, cx in PLOT_XS do
			index += 1
			if index > Config.PlotCount then
				break
			end
			table.insert(plots, buildPlot(index, cx, side))
		end
	end

	-- Deko: Bäume, Büsche, Felsen, Laternen an der Startbahn
	local rng = Random.new(7)
	for _ = 1, 50 do
		local x = rng:NextNumber(-420, 320)
		local zSide = if rng:NextNumber() < 0.5 then -1 else 1
		local spot = Vector3.new(x, 0, zSide * rng:NextNumber(if x > -190 and x < 190 then 186 else 125, 245)) -- hinter den Fabriken frei lassen
		local scale = rng:NextNumber(0.8, 1.5)
		if rng:NextNumber() < 0.35 then
			pine(spot, scale)
		else
			tree(spot, scale, rng)
		end
	end
	for _, side in { -1, 1 } do
		for x = -190, 190, 48 do
			lantern(Vector3.new(x, 0.5, side * 31), 7)
			bush(Vector3.new(x + 20, 0, side * 34), 0.9)
			rock(Vector3.new(x + 10, 0, side * 36), 0.8, rng)
		end
	end
	return { Plots = plots, Leaderboards = boards }
end

return MapBuilder
