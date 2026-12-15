--!strict
-- Baut die komplette Karte beim Serverstart aus Code:
-- See (Terrain-Wasser), 8 Basen am Ufer, Stege, Tiefsee-Steg, Abyss-Plattform,
-- Spawn-Platz mit Shop, Fischmarkt und Ranglisten.

local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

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
	Lighting.Brightness = 2.5
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.5
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.25
	atmosphere.Haze = 1
	atmosphere.Color = Color3.fromRGB(200, 225, 255)
	atmosphere.Decay = Color3.fromRGB(110, 150, 200)
	atmosphere.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.5
	bloom.Size = 28
	bloom.Threshold = 1.7
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.18
	cc.Contrast = 0.06
	cc.Parent = Lighting
	if not Lighting:FindFirstChildOfClass("Sky") then
		Instance.new("Sky").Parent = Lighting
	end
end

local function setupTerrain()
	local terrain = Workspace.Terrain
	terrain.WaterColor = Color3.fromRGB(40, 140, 190)
	terrain.WaterTransparency = 0.55
	terrain.WaterWaveSize = 0.12
	terrain.WaterWaveSpeed = 8
	terrain.WaterReflectance = 0.4
	terrain:FillBlock(CFrame.new(0, -26, 0), Vector3.new(LAKE_X * 2 + 24, 8, LAKE_Z * 2 + 24), Enum.Material.Sand)
	terrain:FillBlock(CFrame.new(0, -11, 0), Vector3.new(LAKE_X * 2, 22, LAKE_Z * 2), Enum.Material.Water)
end

local function tree(position: Vector3, scale: number, rng: Random)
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
		Color = Color3.fromRGB(60 + rng:NextInteger(0, 40), 160 + rng:NextInteger(0, 40), 80),
		Material = Enum.Material.Grass,
		CanCollide = false,
		CFrame = CFrame.new(position + Vector3.new(0, 12 * scale, 0)),
	})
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
	local floorColor = Color3.fromHSV(hue, 0.18, 0.95)
	local accent = Color3.fromHSV(hue, 0.65, 1)

	part({ Name = "Floor", Parent = model, Size = Vector3.new(PLOT_W, 1, PLOT_D), CFrame = CFrame.new(cx, 0, centerZ), Color = floorColor, Material = Enum.Material.WoodPlanks })

	local wall = Color3.fromRGB(240, 240, 245)
	part({ Name = "WallBack", Parent = model, Size = Vector3.new(PLOT_W, WALL_H, 2), CFrame = CFrame.new(cx, WALL_H / 2, backZ), Color = wall })
	part({ Name = "WallL", Parent = model, Size = Vector3.new(2, WALL_H, PLOT_D), CFrame = CFrame.new(cx - PLOT_W / 2, WALL_H / 2, centerZ), Color = wall })
	part({ Name = "WallR", Parent = model, Size = Vector3.new(2, WALL_H, PLOT_D), CFrame = CFrame.new(cx + PLOT_W / 2, WALL_H / 2, centerZ), Color = wall })
	local seg = (PLOT_W - ENTRANCE_W) / 2
	for _, dir in { -1, 1 } do
		part({ Name = "WallFront", Parent = model, Size = Vector3.new(seg, WALL_H, 2), CFrame = CFrame.new(cx + dir * (ENTRANCE_W / 2 + seg / 2), WALL_H / 2, frontZ), Color = wall })
	end
	for _, z in { frontZ, backZ } do
		part({ Name = "Trim", Parent = model, Size = Vector3.new(PLOT_W + 2, 0.6, 2.4), CFrame = CFrame.new(cx, WALL_H + 0.3, z), Color = accent, Material = Enum.Material.Neon })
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
				Color = accent:Lerp(Color3.new(1, 1, 1), 0.5),
				Material = Enum.Material.SmoothPlastic,
			})
			pad:SetAttribute("TankIndex", n)
			-- Glaswand + Wasser
			part({ Name = "Glass", Parent = pad, Size = Vector3.new(10, 8, 10), CFrame = pad.CFrame * CFrame.new(0, 4.5, 0), Color = Color3.fromRGB(200, 240, 255), Material = Enum.Material.Glass, Transparency = 0.8, CanCollide = false, CanQuery = false, CanTouch = false })
			part({ Name = "Water", Parent = pad, Size = Vector3.new(9.4, 6.5, 9.4), CFrame = pad.CFrame * CFrame.new(0, 3.8, 0), Color = Color3.fromRGB(60, 170, 230), Material = Enum.Material.SmoothPlastic, Transparency = 0.7, CanCollide = false, CanQuery = false, CanTouch = false })
			table.insert(pads, pad)
			table.insert(padLabels, billboard(pad, "", UDim2.fromScale(8, 3.5), Vector3.new(0, 7, 0), Color3.new(1, 1, 1), 70))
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
	part({ Name = "Roof", Size = Vector3.new(14, 1, 8), CFrame = CFrame.new(position + Vector3.new(0, 10, 0)), Color = color, Material = Enum.Material.SmoothPlastic })
	for _, dx in { -6, 6 } do
		part({ Name = "Pole", Size = Vector3.new(0.8, 6, 0.8), CFrame = CFrame.new(position + Vector3.new(dx, 7, 0)), Color = WOOD })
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
	local grass = Color3.fromRGB(105, 195, 90)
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
		tree(Vector3.new(x, 0, zSide * rng:NextNumber(165, 250)), rng:NextNumber(0.8, 1.5), rng)
	end

	return { Plots = plots, Leaderboards = boards }
end

return MapBuilder
