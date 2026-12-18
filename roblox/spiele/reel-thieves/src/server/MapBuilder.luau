--!strict
-- Baut die komplette Karte beim Serverstart aus Code:
-- See (Terrain-Wasser), 8 Basen am Ufer, Stege, Tiefsee-Steg, Abyss-Plattform,
-- Spawn-Platz mit Shop, Fischmarkt und Ranglisten.

local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local FishLogic = require(ReplicatedStorage.Shared.FishLogic)

local MapBuilder = {}

export type PlotInfo = {
	Index: number,
	Model: Model,
	Side: number,
	Pads: { BasePart },
	PadLabels: { TextLabel },
	CollectPad: BasePart,
	CollectLabel: TextLabel,
	LockButton: BasePart,
	LockLabel: TextLabel,
	Barrier: BasePart,
	SignLabel: TextLabel,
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
local LAKE_X = 180
local LAKE_Z = 55
local PLOT_W = 72
local PLOT_D = 80
local PLOT_FRONT = 70
local PLOT_XS = { -135, -45, 45, 135 }
local WALL_H = 10
local ENTRANCE_W = 18
local WOOD = Color3.fromRGB(150, 105, 65)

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

local function zone(zoneId: string, cf: CFrame, size: Vector3)
	local z = part({
		Name = "FishingZone",
		CFrame = cf,
		Size = size,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
	z:SetAttribute("Zone", zoneId)
	z:AddTag("FishingZone")
end

local function setupLighting()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2.2
	Lighting.ColorShift_Top = Color3.fromRGB(30, 22, 8)
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.5
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.25
	atmosphere.Haze = 1
	atmosphere.Color = Color3.fromRGB(200, 225, 255)
	atmosphere.Decay = Color3.fromRGB(110, 150, 200)
	atmosphere.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 24
	bloom.Threshold = 1.9
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.18
	cc.Contrast = 0.06
	cc.Parent = Lighting
	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.06
	rays.Spread = 0.6
	rays.Parent = Lighting
	if not Lighting:FindFirstChildOfClass("Sky") then
		Instance.new("Sky").Parent = Lighting
	end
end

local function setupTerrain()
	local terrain = Workspace.Terrain
	local clouds = Instance.new("Clouds")
	clouds.Cover = 0.55
	clouds.Density = 0.5
	clouds.Parent = terrain
	terrain.WaterColor = Color3.fromRGB(25, 120, 165)
	terrain.WaterTransparency = 0.45
	terrain.WaterWaveSize = 0.12
	terrain.WaterWaveSpeed = 8
	terrain.WaterReflectance = 0.4
	terrain:FillBlock(CFrame.new(0, -26, 0), Vector3.new(LAKE_X * 2 + 24, 8, LAKE_Z * 2 + 24), Enum.Material.Sand)
	terrain:FillBlock(CFrame.new(0, -11, 0), Vector3.new(LAKE_X * 2, 22, LAKE_Z * 2), Enum.Material.Water)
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

-- Deko zwischen den Basen, am Wasser und auf dem Spawn-Platz
local function decorate(plazaX: number)
	local rng = Random.new(21)
	local petals = { Color3.fromRGB(255, 120, 160), Color3.fromRGB(255, 215, 90), Color3.fromRGB(245, 245, 255) }
	for _, side in { -1, 1 } do
		for _, x in { -90, 0, 90, 180 } do
			lantern(Vector3.new(x, 0, side * 73), 8)
			bush(Vector3.new(x - 4, 0, side * 84), 1)
			bush(Vector3.new(x + 3, 0, side * 112), 1.2)
			rock(Vector3.new(x + 4, 0, side * 96), 1, rng)
			rock(Vector3.new(x - 3, 0, side * 130), 1.3, rng)
			for _ = 1, 8 do
				local spot = Vector3.new(x + rng:NextNumber(-7, 7), 0, side * rng:NextNumber(76, 140))
				part({ Name = "Stem", Size = Vector3.new(0.15, 1.2, 0.15), CFrame = CFrame.new(spot + Vector3.new(0, 0.6, 0)), Color = Color3.fromRGB(70, 150, 70), CanCollide = false, CastShadow = false })
				part({ Name = "Flower", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.7, CFrame = CFrame.new(spot + Vector3.new(0, 1.3, 0)), Color = petals[rng:NextInteger(1, #petals)], CanCollide = false, CastShadow = false })
			end
		end
		-- Seerosen, weit genug weg von den Stegen
		for _, x in { -158, -112, -70, -20, 22, 68, 112, 158 } do
			local spot = Vector3.new(x + rng:NextNumber(-4, 4), 0.15, side * rng:NextNumber(38, 50))
			part({ Name = "LilyPad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 4, 4), CFrame = CFrame.new(spot) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(70, 150, 80), Material = Enum.Material.LeafyGrass, CanCollide = false, CanQuery = false, CanTouch = false })
		end
	end
	-- Kisten und Laternen am Spawn
	for _, z in { -32, 32 } do
		lantern(Vector3.new(plazaX + 32, 0.5, z), 9)
		lantern(Vector3.new(plazaX - 4, 0.5, z), 9) -- nicht vor den Ranglisten
	end
	for i, spot in { Vector3.new(27, 2, -30), Vector3.new(27, 2, 30), Vector3.new(27, 5, 30) } do
		part({ Name = "Crate", Size = Vector3.new(3, 3, 3), CFrame = CFrame.new(Vector3.new(plazaX, 0, 0) + spot) * CFrame.Angles(0, i * 0.4, 0), Color = Color3.fromRGB(170, 120, 70), Material = Enum.Material.WoodPlanks })
	end
end

local function buildPlot(index: number, cx: number, side: number): PlotInfo
	local model = Instance.new("Model")
	model.Name = "Plot" .. index
	model:SetAttribute("PlotIndex", index)
	model.Parent = mapFolder

	local frontZ = side * PLOT_FRONT
	local centerZ = side * (PLOT_FRONT + PLOT_D / 2)
	local backZ = side * (PLOT_FRONT + PLOT_D)
	local function world(lx: number, y: number, lz: number): Vector3
		return Vector3.new(cx + lx, y, side * (PLOT_FRONT + lz))
	end

	local hue = (index - 1) / Config.PlotCount
	local accent = Color3.fromHSV(hue, 0.6, 0.95)
	local floorColor = Color3.fromRGB(200, 160, 115):Lerp(accent, 0.15)

	part({ Name = "Floor", Parent = model, Size = Vector3.new(PLOT_W, 1, PLOT_D), CFrame = CFrame.new(cx, 0, centerZ), Color = floorColor, Material = Enum.Material.WoodPlanks })

	local wall = Color3.fromRGB(235, 222, 198)
	part({ Name = "WallBack", Parent = model, Size = Vector3.new(PLOT_W, WALL_H, 2), CFrame = CFrame.new(cx, WALL_H / 2, backZ), Color = wall, Material = Enum.Material.Plaster })
	part({ Name = "WallL", Parent = model, Size = Vector3.new(2, WALL_H, PLOT_D), CFrame = CFrame.new(cx - PLOT_W / 2, WALL_H / 2, centerZ), Color = wall, Material = Enum.Material.Plaster })
	part({ Name = "WallR", Parent = model, Size = Vector3.new(2, WALL_H, PLOT_D), CFrame = CFrame.new(cx + PLOT_W / 2, WALL_H / 2, centerZ), Color = wall, Material = Enum.Material.Plaster })
	local seg = (PLOT_W - ENTRANCE_W) / 2
	for _, dir in { -1, 1 } do
		part({ Name = "WallFront", Parent = model, Size = Vector3.new(seg, WALL_H, 2), CFrame = CFrame.new(cx + dir * (ENTRANCE_W / 2 + seg / 2), WALL_H / 2, frontZ), Color = wall, Material = Enum.Material.Plaster })
		part({ Name = "BrickBase", Parent = model, Size = Vector3.new(seg, 2.2, 2.5), CFrame = CFrame.new(cx + dir * (ENTRANCE_W / 2 + seg / 2), 1.1, frontZ), Color = Color3.fromRGB(165, 95, 75), Material = Enum.Material.Brick })
		-- Seitenwand: Ziegelsockel und farbige Kante
		part({ Name = "BrickBase", Parent = model, Size = Vector3.new(2.5, 2.2, PLOT_D), CFrame = CFrame.new(cx + dir * PLOT_W / 2, 1.1, centerZ), Color = Color3.fromRGB(165, 95, 75), Material = Enum.Material.Brick })
		part({ Name = "Trim", Parent = model, Size = Vector3.new(2.4, 0.6, PLOT_D), CFrame = CFrame.new(cx + dir * PLOT_W / 2, WALL_H + 0.25, centerZ), Color = accent, Material = Enum.Material.SmoothPlastic })
		-- Holzpfosten an Eingang und Ecken
		for _, post in { { dir * (ENTRANCE_W / 2 + 1), frontZ }, { dir * PLOT_W / 2, frontZ }, { dir * PLOT_W / 2, backZ } } do
			part({ Name = "CornerPost", Parent = model, Size = Vector3.new(2.8, WALL_H + 1.5, 2.8), CFrame = CFrame.new(cx + post[1], (WALL_H + 1.5) / 2, post[2]), Color = WOOD:Lerp(Color3.new(0, 0, 0), 0.25), Material = Enum.Material.Wood })
		end
	end
	for _, z in { frontZ, backZ } do
		part({ Name = "Trim", Parent = model, Size = Vector3.new(PLOT_W + 2, 0.6, 2.4), CFrame = CFrame.new(cx, WALL_H + 0.3, z), Color = accent, Material = Enum.Material.SmoothPlastic })
	end

	local barrier = part({
		Name = "Barrier",
		Parent = model,
		Size = Vector3.new(ENTRANCE_W, WALL_H + 8, 1),
		CFrame = CFrame.new(cx, (WALL_H + 8) / 2, frontZ),
		Color = Color3.fromRGB(255, 60, 60),
		Material = Enum.Material.ForceField,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
	barrier.CollisionGroup = "Barrier" .. index

	-- Aquarien 5 x 5 (Reihen vom Eingang nach hinten)
	local pads: { BasePart } = {}
	local padLabels: { TextLabel } = {}
	local n = 0
	for _, lz in { 20, 33, 46, 59, 72 } do
		for _, lx in { -28, -14, 0, 14, 28 } do
			n += 1
			local pad = part({
				Name = "Tank" .. n,
				Parent = model,
				Size = Vector3.new(10, 1, 10),
				CFrame = CFrame.new(world(lx, 1, lz)),
				Color = Color3.fromRGB(225, 205, 160),
				Material = Enum.Material.Sand,
			})
			pad:SetAttribute("TankIndex", n)
			-- Glaswand + Wasser
			part({ Name = "Glass", Parent = pad, Size = Vector3.new(10, 8, 10), CFrame = pad.CFrame * CFrame.new(0, 4.5, 0), Color = Color3.fromRGB(200, 240, 255), Material = Enum.Material.Glass, Transparency = 0.8, CanCollide = false, CanQuery = false, CanTouch = false })
			part({ Name = "Water", Parent = pad, Size = Vector3.new(9.4, 6.5, 9.4), CFrame = pad.CFrame * CFrame.new(0, 3.8, 0), Color = Color3.fromRGB(60, 170, 230), Material = Enum.Material.SmoothPlastic, Transparency = 0.7, CanCollide = false, CanQuery = false, CanTouch = false })
			table.insert(pads, pad)
			table.insert(padLabels, billboard(pad, "", UDim2.fromScale(6, 2.4), Vector3.new(0, 6.5, 0), Color3.new(1, 1, 1), 45))
		end
	end

	local collect = part({ Name = "CollectPad", Parent = model, Size = Vector3.new(9, 0.6, 9), CFrame = CFrame.new(world(-28, 0.8, 7)), Color = Color3.fromRGB(60, 230, 90), Material = Enum.Material.Neon })
	local collectLabel = billboard(collect, "$0", UDim2.fromScale(12, 3), Vector3.new(0, 4, 0), Color3.fromRGB(150, 255, 150))

	local lock = part({
		Name = "LockButton",
		Parent = model,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, 7, 7),
		CFrame = CFrame.new(world(28, 0.9, 7)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(240, 50, 50),
		Material = Enum.Material.Neon,
	})
	local lockLabel = billboard(lock, "🔓 LOCK BASE", UDim2.fromScale(12, 3), Vector3.new(0, 4, 0), Color3.fromRGB(255, 130, 130))

	local signAnchor = part({ Name = "Sign", Parent = model, Size = Vector3.one, CFrame = CFrame.new(world(0, WALL_H + 9, PLOT_D - 2)), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	local signLabel = billboard(signAnchor, "Empty Base", UDim2.fromScale(44, 8), Vector3.zero, Color3.new(1, 1, 1), 250)

	-- Steg vor der Basis in den See
	part({ Name = "Dock", Size = Vector3.new(8, 1, LAKE_Z - 30), CFrame = CFrame.new(cx, 0, side * (30 + (LAKE_Z - 30) / 2)), Color = WOOD, Material = Enum.Material.WoodPlanks })
	for _, dx in { -3.5, 3.5 } do
		part({ Name = "Post", Size = Vector3.new(1, 6, 1), CFrame = CFrame.new(cx + dx, -1.5, side * 31), Color = WOOD:Lerp(Color3.new(0, 0, 0), 0.3), Material = Enum.Material.Wood })
	end

	lantern(Vector3.new(cx + 3.5, 0.5, side * 33), 6)

	return {
		Index = index,
		Model = model,
		Side = side,
		Pads = pads,
		PadLabels = padLabels,
		CollectPad = collect,
		CollectLabel = collectLabel,
		LockButton = lock,
		LockLabel = lockLabel,
		Barrier = barrier,
		SignLabel = signLabel,
		SpawnCFrame = CFrame.lookAt(world(0, 4, 8), Vector3.new(cx, 4, 0)),
		Min = Vector2.new(cx - PLOT_W / 2, math.min(frontZ, backZ)),
		Max = Vector2.new(cx + PLOT_W / 2, math.max(frontZ, backZ)),
		EntranceOutside = Vector3.new(cx, 4, side * (PLOT_FRONT - 6)),
	}
end

local function stand(name: string, title: string, position: Vector3, color: Color3, uiKey: string, promptText: string)
	local base = part({ Name = name, Size = Vector3.new(12, 4, 6), CFrame = CFrame.new(position + Vector3.new(0, 2, 0)), Color = WOOD, Material = Enum.Material.WoodPlanks })
	-- gestreifte Markise
	for i = 1, 7 do
		part({ Name = "Roof", Size = Vector3.new(2, 0.8, 8), CFrame = CFrame.new(position + Vector3.new(-8 + i * 2, 10, 0)), Color = if i % 2 == 1 then color else Color3.fromRGB(245, 240, 230), Material = Enum.Material.Fabric })
	end
	for _, dx in { -6, 6 } do
		part({ Name = "Pole", Size = Vector3.new(0.8, 6, 0.8), CFrame = CFrame.new(position + Vector3.new(dx, 7, 0)), Color = WOOD, Material = Enum.Material.Wood })
	end
	billboard(base, title, UDim2.fromScale(18, 4), Vector3.new(0, 11, 0), color)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = promptText
	prompt.ObjectText = title
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("OpensUi", uiKey)
	prompt.Parent = base
end

------------------------------------------------------------------------
-- Winter-Look (nur während Config.Season): Schnee, Weihnachtsbaum, Geschenke,
-- Lichterketten, Schneemänner und Santa's Workshop. Schneefall macht der Client.
------------------------------------------------------------------------
local XMAS_COLORS = {
	Color3.fromRGB(230, 40, 55),
	Color3.fromRGB(40, 190, 90),
	Color3.fromRGB(255, 210, 60),
	Color3.fromRGB(80, 170, 255),
}

local function giftBox(position: Vector3, size: number, color: Color3, ribbon: Color3, turn: number)
	local cf = CFrame.new(position + Vector3.new(0, size / 2, 0)) * CFrame.Angles(0, turn, 0)
	part({ Name = "Gift", Size = Vector3.one * size, CFrame = cf, Color = color, Material = Enum.Material.SmoothPlastic })
	part({ Name = "Ribbon", Size = Vector3.new(size + 0.1, size + 0.1, size * 0.18), CFrame = cf, Color = ribbon, Material = Enum.Material.Fabric, CanCollide = false })
	part({ Name = "Ribbon", Size = Vector3.new(size * 0.18, size + 0.1, size + 0.1), CFrame = cf, Color = ribbon, Material = Enum.Material.Fabric, CanCollide = false })
	part({ Name = "Bow", Shape = Enum.PartType.Ball, Size = Vector3.one * size * 0.35, CFrame = cf * CFrame.new(0, size / 2 + 0.1, 0), Color = ribbon, Material = Enum.Material.Fabric, CanCollide = false })
end

local function xmasTree(position: Vector3, scale: number)
	local rng = Random.new(1225)
	part({ Name = "XmasTrunk", Size = Vector3.new(2.4, 6, 2.4) * scale, CFrame = CFrame.new(position + Vector3.new(0, 3 * scale, 0)), Color = Color3.fromRGB(95, 60, 40), Material = Enum.Material.Wood })
	local layers = { 20, 16.5, 13, 9.5, 6 }
	for i, width in layers do
		local y = (4 + i * 4.2) * scale
		part({
			Name = "XmasNeedles",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(4.6, width, width) * scale,
			CFrame = CFrame.new(position + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(30, 105 + i * 7, 60),
			Material = Enum.Material.LeafyGrass,
			CanCollide = false,
		})
		-- Kugeln rund um die Schicht
		local count = math.floor(width * 0.9)
		for k = 1, count do
			local a = (k / count) * math.pi * 2 + i
			local r = width / 2 * scale
			part({
				Name = "Ornament",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * 1.1 * scale,
				CFrame = CFrame.new(position + Vector3.new(math.cos(a) * r, y - 1.6 * scale, math.sin(a) * r)),
				Color = XMAS_COLORS[rng:NextInteger(1, #XMAS_COLORS)],
				Material = Enum.Material.Neon,
				CanCollide = false,
				CastShadow = false,
			})
		end
	end
	local star = part({
		Name = "XmasStar",
		Size = Vector3.new(0.6, 3.2, 3.2) * scale,
		CFrame = CFrame.new(position + Vector3.new(0, (4 + #layers * 4.2 + 3.5) * scale, 0)) * CFrame.Angles(math.rad(45), 0, 0),
		Color = Color3.fromRGB(255, 225, 80),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 220, 120)
	light.Range = 30
	light.Brightness = 2
	light.Parent = star
	-- Geschenke unter dem Baum
	for k = 1, 8 do
		local a = k / 8 * math.pi * 2
		local spot = position + Vector3.new(math.cos(a) * 9, 0.5, math.sin(a) * 9) * scale
		giftBox(spot, rng:NextNumber(1.8, 3.2), XMAS_COLORS[(k % #XMAS_COLORS) + 1], Color3.fromRGB(250, 250, 250), a)
	end
end

local function snowman(position: Vector3, turn: number)
	local white = Color3.fromRGB(248, 250, 255)
	for _, b in { { 0, 4.4 }, { 3.6, 3.2 }, { 6.3, 2.3 } } do
		part({ Name = "Snowman", Shape = Enum.PartType.Ball, Size = Vector3.one * b[2], CFrame = CFrame.new(position + Vector3.new(0, b[1] + b[2] / 2 - 0.3, 0)), Color = white, Material = Enum.Material.Snow })
	end
	local head = CFrame.new(position + Vector3.new(0, 7.4, 0)) * CFrame.Angles(0, turn, 0)
	part({ Name = "Carrot", Size = Vector3.new(0.35, 0.35, 1.4), CFrame = head * CFrame.new(0, 0, -1.4), Color = Color3.fromRGB(255, 130, 30), Material = Enum.Material.SmoothPlastic, CanCollide = false })
	part({ Name = "HatBrim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 2.6, 2.6), CFrame = head * CFrame.new(0, 0.95, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(25, 25, 30), CanCollide = false })
	part({ Name = "Hat", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 1.7, 1.7), CFrame = head * CFrame.new(0, 1.8, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(25, 25, 30), CanCollide = false })
	part({ Name = "Scarf", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 2.7, 2.7), CFrame = CFrame.new(position + Vector3.new(0, 5.25, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(220, 30, 45), Material = Enum.Material.Fabric, CanCollide = false })
end

local function winterize(plazaX: number)
	-- Licht: kühler, etwas tiefere Sonne
	Lighting.ClockTime = 15.6
	Lighting.ColorShift_Top = Color3.fromRGB(10, 18, 35)
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		atmosphere.Color = Color3.fromRGB(225, 235, 255)
		atmosphere.Decay = Color3.fromRGB(150, 175, 215)
		atmosphere.Density = 0.3
	end
	Workspace.Terrain.WaterColor = Color3.fromRGB(35, 105, 150)

	-- Wiese wird Schnee, Blätter bekommen Raureif, Blumen verschwinden, Seerosen werden Eisschollen
	for _, d in mapFolder:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Material == Enum.Material.Grass then
				d.Material = Enum.Material.Snow
				d.Color = Color3.fromRGB(236, 241, 250)
			elseif d.Name == "Leaves" or d.Name == "Needles" or d.Name == "Bush" then
				d.Color = d.Color:Lerp(Color3.fromRGB(235, 245, 255), 0.35)
			elseif d.Name == "Flower" or d.Name == "Stem" then
				d:Destroy()
			elseif d.Name == "LilyPad" then
				d.Color = Color3.fromRGB(215, 238, 252)
				d.Material = Enum.Material.Ice
			end
		end
	end

	-- Lichterketten an der Wasserkante beider Uferwege
	for _, side in { -1, 1 } do
		local k = 0
		for x = -LAKE_X - 20, LAKE_X + 20, 7 do
			k += 1
			part({
				Name = "XmasLight",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * 0.8,
				CFrame = CFrame.new(x, 1.1, side * (LAKE_Z + 0.6)),
				Color = XMAS_COLORS[(k % #XMAS_COLORS) + 1],
				Material = Enum.Material.Neon,
				CanCollide = false,
				CanQuery = false,
				CastShadow = false,
			})
		end
	end

	-- Weihnachtsbaum mitten auf dem Spawn-Platz (nur der Stamm ist fest)
	xmasTree(Vector3.new(plazaX + 6, 0.5, 0), 1)
	snowman(Vector3.new(plazaX + 30, 0.5, -10), math.rad(-90))
	snowman(Vector3.new(plazaX + 30, 0.5, 10), math.rad(-90))
	for _, x in { -120, 0, 120 } do
		-- hinter den Basen (die reichen bis z = ±150)
		snowman(Vector3.new(x, 0, 158), math.rad(180))
		snowman(Vector3.new(x + 40, 0, -158), 0)
	end
	-- Geschenkestapel neben den Ständen
	giftBox(Vector3.new(plazaX + 26, 0.5, -30), 2.5, XMAS_COLORS[1], XMAS_COLORS[3], 0.3)
	giftBox(Vector3.new(plazaX + 26, 0.5, 30), 2.5, XMAS_COLORS[2], XMAS_COLORS[1], 0.6)
	giftBox(Vector3.new(plazaX - 10, 0.5, 30), 2, XMAS_COLORS[4], XMAS_COLORS[3], 0.1)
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
	setupTerrain()

	-- Wiese rund um den See (Loch in der Mitte)
	local grass = Color3.fromRGB(95, 165, 80)
	part({ Name = "GroundN", Size = Vector3.new(760, 4, 220), CFrame = CFrame.new(-40, -2, LAKE_Z + 110), Color = grass, Material = Enum.Material.Grass })
	part({ Name = "GroundS", Size = Vector3.new(760, 4, 220), CFrame = CFrame.new(-40, -2, -LAKE_Z - 110), Color = grass, Material = Enum.Material.Grass })
	part({ Name = "GroundW", Size = Vector3.new(240, 4, LAKE_Z * 2), CFrame = CFrame.new(-LAKE_X - 120, -2, 0), Color = grass, Material = Enum.Material.Grass })
	part({ Name = "GroundE", Size = Vector3.new(160, 4, LAKE_Z * 2), CFrame = CFrame.new(LAKE_X + 80, -2, 0), Color = grass, Material = Enum.Material.Grass })

	-- Uferweg auf beiden Seiten
	for _, side in { -1, 1 } do
		part({ Name = "Boardwalk", Size = Vector3.new(LAKE_X * 2 + 60, 1, 13), CFrame = CFrame.new(-30, 0, side * (LAKE_Z + 6.5)), Color = WOOD, Material = Enum.Material.WoodPlanks })
		zone("Shore", CFrame.new(0, 5, side * 47), Vector3.new(LAKE_X * 2, 16, 40))
	end

	-- Tiefsee-Steg und Abyss-Plattform
	part({ Name = "DeepPier", Size = Vector3.new(170, 1, 12), CFrame = CFrame.new(-LAKE_X + 83, 0, 0), Color = WOOD:Lerp(Color3.fromRGB(60, 80, 140), 0.25), Material = Enum.Material.WoodPlanks })
	for _, dz in { -6.5, 6.5 } do
		part({ Name = "Rail", Size = Vector3.new(170, 1, 0.6), CFrame = CFrame.new(-LAKE_X + 83, 2.5, dz), Color = Color3.fromRGB(90, 200, 255), Material = Enum.Material.Neon })
	end
	zone("Deep", CFrame.new(-85, 5, 0), Vector3.new(130, 16, 20))
	local gate = part({ Name = "DeepGate", Size = Vector3.new(2, 2, 16), CFrame = CFrame.new(-155, 14, 0), Color = Color3.fromRGB(60, 120, 255), Material = Enum.Material.Neon })
	for _, dz in { -8, 8 } do
		part({ Name = "GatePillar", Size = Vector3.new(2, 14, 2), CFrame = CFrame.new(-155, 7, dz), Color = Color3.fromRGB(60, 120, 255), Material = Enum.Material.Neon })
	end
	billboard(gate, "🌊 DEEP PIER  (Rebirth " .. Config.Zones.Deep.Rebirths .. "+)  x" .. Config.Zones.Deep.Luck .. " luck", UDim2.fromScale(40, 4), Vector3.new(0, 4, 0), Color3.fromRGB(150, 200, 255))

	local abyss = part({
		Name = "AbyssPlatform",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, 40, 40),
		CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(45, 30, 80),
		Material = Enum.Material.Slate,
	})
	part({ Name = "AbyssRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 41, 41), CFrame = CFrame.new(0, 0.4, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(170, 80, 255), Material = Enum.Material.Neon, CanCollide = false })
	billboard(abyss, "🌀 ABYSS  (Rebirth " .. Config.Zones.Abyss.Rebirths .. "+)  x" .. Config.Zones.Abyss.Luck .. " luck", UDim2.fromScale(40, 4), Vector3.new(0, 14, 0), Color3.fromRGB(210, 160, 255))
	zone("Abyss", CFrame.new(0, 5, 0), Vector3.new(42, 16, 42))

	-- Spawn-Platz
	local plazaX = -LAKE_X - 50
	part({ Name = "Plaza", Size = Vector3.new(70, 1, 70), CFrame = CFrame.new(plazaX, 0, 0), Color = Color3.fromRGB(225, 215, 190), Material = Enum.Material.Cobblestone })
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(14, 1, 14)
	spawn.CFrame = CFrame.new(plazaX - 10, 0.6, 0)
	spawn.Color = Color3.fromRGB(80, 180, 255)
	spawn.Material = Enum.Material.Neon
	spawn.Duration = 0
	spawn.Parent = mapFolder
	local title = part({ Name = "Title", Size = Vector3.one, CFrame = CFrame.new(plazaX, 34, 0), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	billboard(title, "🎣 " .. string.upper(Config.GameName) .. " 🎣", UDim2.fromScale(70, 11), Vector3.zero, Color3.fromRGB(255, 230, 90), 400)

	stand("RodShop", "🎣 ROD SHOP", Vector3.new(plazaX + 18, 0.5, -24), Color3.fromRGB(255, 170, 40), "Shop", "Browse rods")
	stand("FishMarket", "🐟 FISH MARKET", Vector3.new(plazaX + 18, 0.5, 24), Color3.fromRGB(60, 200, 255), "Bag", "Sell fish")
	stand("RewardsStand", "🎁 REWARDS & CODES", Vector3.new(plazaX - 22, 0.5, -24), Color3.fromRGB(255, 90, 180), "Rewards", "Open")

	-- Ranglisten-Tafeln
	local boards: { [string]: BasePart } = {}
	local boardDefs = { { "Earned", -26 }, { "Rebirths", 0 }, { "Caught", 26 } }
	for _, b in boardDefs do
		local board = part({
			Name = "Leaderboard_" .. b[1],
			Size = Vector3.new(1, 18, 22),
			CFrame = CFrame.new(plazaX - 34, 10, b[2] :: number),
			Color = Color3.fromRGB(30, 35, 50),
			Material = Enum.Material.SmoothPlastic,
		})
		boards[b[1] :: string] = board
	end

	-- Basen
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

	-- Bäume außen herum
	local rng = Random.new(7)
	for _ = 1, 45 do
		local x = rng:NextNumber(-380, 300)
		local zSide = if rng:NextNumber() < 0.5 then -1 else 1
		local spot = Vector3.new(x, 0, zSide * rng:NextNumber(165, 250))
		local scale = rng:NextNumber(0.8, 1.5)
		if rng:NextNumber() < 0.35 then
			pine(spot, scale)
		else
			tree(spot, scale, rng)
		end
	end
	decorate(plazaX)
	if FishLogic.SeasonActive(os.time()) then
		winterize(plazaX)
		stand("Workshop", "🎅 SANTA'S WORKSHOP", Vector3.new(plazaX - 22, 0.5, 24), Color3.fromRGB(230, 40, 55), "Winter", "Open")
	end

	return { Plots = plots, Leaderboards = boards }
end

return MapBuilder
