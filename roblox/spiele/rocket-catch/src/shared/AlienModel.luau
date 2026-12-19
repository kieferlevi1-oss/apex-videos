--!strict
-- Baut Alien-Modelle nur aus Parts. Wird vom Server (Gehege, Klauen)
-- und vom Client (Flug, Fang-Anzeige, Atlas) benutzt. Gesicht zeigt in Richtung +X.

local CollectionService = game:GetService("CollectionService")

local Config = require(script.Parent.Config)
local AlienShapes = require(script.Parent.AlienShapes)

local AlienModel = {}

local function weld(root: BasePart, p: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = root
	w.Part1 = p
	w.Parent = p
end

local function newPart(name: string, size: Vector3, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

local function sphereMesh(p: BasePart)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
end

-- Ab Epic werden die Farben mit jeder Stufe kräftiger (Grautöne bleiben)
local function vivid(color: Color3, rank: number): Color3
	local h, s, v = color:ToHSV()
	if rank < 4 or s < 0.12 then
		return color
	end
	local amount = (rank - 3) * 0.07
	return Color3.fromHSV(h, math.min(1, s * (1 + amount * 1.5)), math.min(1, v * (1 + amount)))
end

-- scale: 1 = normale Gehege-Größe
function AlienModel.Build(alienId: string, mutation: string, scale: number): Model
	local def = Config.AlienById[alienId]
	assert(def, "Unbekanntes Alien " .. tostring(alienId))
	local s = def.Size * scale
	local mut = if mutation ~= "" then Config.MutationById[mutation] else nil

	local rarity = Config.RarityById[def.Rarity]
	local rank = Config.RarityRank[def.Rarity]
	local shape = AlienShapes.List[def.Shape] or AlienShapes.List.Blob
	local bodyColor = vivid(def.Color, rank)
	local accentColor = vivid(def.Accent, rank)
	local material = Enum.Material.SmoothPlastic
	if mut then
		if mut.Color then
			bodyColor = mut.Color
		end
		if mut.Material then
			material = mut.Material
		end
	end

	local model = Instance.new("Model")
	model.Name = def.Name
	model:SetAttribute("AlienId", alienId)

	local body = newPart("Body", shape.Body * s, bodyColor, material)
	if shape.Kind == "Ball" then
		sphereMesh(body)
	end
	body.Anchored = true
	body.Parent = model
	model.PrimaryPart = body
	local cf = body.CFrame

	-- Teil anbauen, Maße und Versatz für Größe 1
	local function add(name: string, kind: string, size: Vector3, offset: CFrame, color: Color3, partMaterial: Enum.Material?)
		local p = newPart(name, size * s, color, partMaterial or material)
		if kind == "Ball" then
			sphereMesh(p)
		elseif kind == "Wedge" then
			p.Shape = Enum.PartType.Wedge
		end
		p.CFrame = cf * (offset.Rotation + offset.Position * s)
		p.Parent = model
		weld(body, p)
	end

	-- Flügel, Tentakel usw. leuchten ab Legendary
	local glow = if rank >= Config.RarityRank.Legendary then Enum.Material.Neon else material
	shape.Extra({ Add = add, Main = bodyColor, Accent = accentColor, Glow = glow })

	local eyeSize = shape.EyeSize
	for _, side in { -1, 1 } do
		local at = Vector3.new(shape.Eye.X, shape.Eye.Y, shape.Eye.Z * side)
		add("Eye", shape.Kind, Vector3.one * eyeSize, CFrame.new(at), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
		add("Pupil", shape.Kind, Vector3.one * eyeSize * 0.52, CFrame.new(at + Vector3.new(0.2, 0, 0.37 * side) * eyeSize), Color3.fromRGB(15, 15, 25), Enum.Material.SmoothPlastic)
		-- Leuchtpunkte auf den Seiten ab Mythic
		if shape.Spots and rank >= Config.RarityRank.Mythic then
			local half = shape.Body / 2
			for _, p in { Vector2.new(0.25, 0.45), Vector2.new(-0.1, 0.2), Vector2.new(-0.4, 0.4), Vector2.new(-0.6, 0.05) } do
				local z = half.Z * math.sqrt(1 - p.X * p.X - p.Y * p.Y)
				add("Spot", "Ball", Vector3.new(0.24, 0.24, 0.12), CFrame.new(p.X * half.X, p.Y * half.Y, z * side), accentColor, Enum.Material.Neon)
			end
		end
	end

	-- Kreis aus leuchtenden Sternen für Cosmic-Aliens und TOM
	if rank >= Config.RarityRank.Cosmic then
		for i = 1, 12 do
			local at = CFrame.new(0, -0.45, 0) * CFrame.Angles(math.rad(22), 0, math.rad(-12)) * CFrame.Angles(0, math.rad(i * 30), 0) * CFrame.new(1.95, 0, 0)
			local size = if i % 2 == 0 then 0.24 else 0.15
			add("Star", "Block", Vector3.one * size, at * CFrame.Angles(math.rad(45), 0, math.rad(45)), if i % 2 == 0 then rarity.Color else Color3.new(1, 1, 1), Enum.Material.Neon)
		end
	end

	-- Krone ab Mythic
	if shape.Crown and rank >= Config.RarityRank.Mythic then
		local crown = newPart("Crown", Vector3.new(0.3 * s, 0.7 * s, 0.7 * s), Color3.fromRGB(255, 210, 60), Enum.Material.Foil)
		crown.Shape = Enum.PartType.Cylinder
		crown.CFrame = cf * CFrame.new(shape.Crown * s) * CFrame.Angles(0, 0, math.rad(90))
		crown.Parent = model
		weld(body, crown)
	end

	if rank >= 4 or mut then
		local light = Instance.new("PointLight")
		light.Color = if mut and mut.Color then mut.Color else rarity.Color
		light.Range = 6 * s
		light.Brightness = 1.2
		light.Parent = body
		local sparkles = Instance.new("ParticleEmitter")
		sparkles.Color = ColorSequence.new(light.Color)
		sparkles.LightEmission = 1
		sparkles.Rate = if rank >= 6 then 14 else 5
		sparkles.Lifetime = NumberRange.new(0.6, 1.2)
		sparkles.Speed = NumberRange.new(1, 2.5)
		sparkles.SpreadAngle = Vector2.new(180, 180)
		sparkles.Size = NumberSequence.new(0.25 * s, 0)
		sparkles.Parent = body
	end

	if mutation == "Rainbow" then
		CollectionService:AddTag(model, "RainbowAlien")
	end

	return model
end

-- Alles lose und masselos machen (zum Tragen auf dem Kopf)
function AlienModel.MakeCarryable(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Massless = true
		end
	end
end

return AlienModel
