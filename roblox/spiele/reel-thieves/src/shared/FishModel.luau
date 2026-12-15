--!strict
-- Baut Fisch-Modelle nur aus Parts. Wird vom Server (Aquarium, Klauen)
-- und vom Client (Fang-Anzeige) benutzt. Kopf zeigt in Richtung +X.

local CollectionService = game:GetService("CollectionService")

local Config = require(script.Parent.Config)

local FishModel = {}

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

-- scale: 1 = normale Aquarium-Größe
function FishModel.Build(fishId: string, mutation: string, scale: number): Model
	local def = Config.FishById[fishId]
	assert(def, "Unbekannter Fisch " .. tostring(fishId))
	local s = def.Size * scale
	local mut = if mutation ~= "" then Config.MutationById[mutation] else nil

	local bodyColor = def.Color
	local accentColor = def.Accent
	local rarityColor = Config.RarityById[def.Rarity].Color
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
	model:SetAttribute("FishId", fishId)

	local body = newPart("Body", Vector3.new(3 * s, 1.6 * s, 1.1 * s), bodyColor, material)
	sphereMesh(body)
	body.Anchored = true
	body.Parent = model
	model.PrimaryPart = body
	local cf = body.CFrame

	-- Bauchstreifen
	local belly = newPart("Belly", Vector3.new(2.4 * s, 0.9 * s, 1.15 * s), accentColor, material)
	sphereMesh(belly)
	belly.CFrame = cf * CFrame.new(0.1 * s, -0.35 * s, 0)
	belly.Parent = model
	weld(body, belly)

	-- Schwanzflosse: gedrehter, flacher Block
	local tail = newPart("Tail", Vector3.new(1.1 * s, 1.1 * s, 0.15 * s), accentColor, material)
	tail.CFrame = cf * CFrame.new(-1.65 * s, 0, 0) * CFrame.Angles(0, 0, math.rad(45))
	tail.Parent = model
	weld(body, tail)

	-- Rückenflosse
	local fin = newPart("Fin", Vector3.new(0.8 * s, 0.8 * s, 0.12 * s), accentColor, material)
	fin.CFrame = cf * CFrame.new(-0.1 * s, 0.75 * s, 0) * CFrame.Angles(0, 0, math.rad(45))
	fin.Parent = model
	weld(body, fin)

	-- Augen und Brustflossen auf beiden Seiten
	for _, side in { -1, 1 } do
		local sideFin = newPart("SideFin", Vector3.new(0.7 * s, 0.12 * s, 0.5 * s), accentColor, material)
		sideFin.CFrame = cf * CFrame.new(0.3 * s, -0.15 * s, side * 0.65 * s) * CFrame.Angles(math.rad(side * 25), math.rad(side * 30), 0)
		sideFin.Parent = model
		weld(body, sideFin)
		local eye = newPart("Eye", Vector3.new(0.35 * s, 0.35 * s, 0.35 * s), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
		sphereMesh(eye)
		eye.CFrame = cf * CFrame.new(0.95 * s, 0.2 * s, side * 0.45 * s)
		eye.Parent = model
		weld(body, eye)
		local pupil = newPart("Pupil", Vector3.new(0.18 * s, 0.18 * s, 0.18 * s), Color3.fromRGB(15, 15, 25), Enum.Material.SmoothPlastic)
		sphereMesh(pupil)
		pupil.CFrame = cf * CFrame.new(1.02 * s, 0.2 * s, side * 0.58 * s)
		pupil.Parent = model
		weld(body, pupil)
	end

	-- Leuchtender Ring für Celestial-Fische
	if def.Rarity == "Celestial" then
		for i, tilt in { 20, -20 } do
			local ring = newPart("Ring", Vector3.new(0.08 * s, 2.6 * s, 2.6 * s), if i == 1 then accentColor else rarityColor, Enum.Material.Neon)
			ring.Shape = Enum.PartType.Cylinder
			ring.Transparency = 0.45
			ring.CFrame = cf * CFrame.new(-0.2 * s, 0, 0) * CFrame.Angles(0, math.rad(tilt), 0)
			ring.Parent = model
			weld(body, ring)
		end
	end

	-- Krone ab Mythic
	if Config.RarityRank[def.Rarity] >= Config.RarityRank.Mythic then
		local crown = newPart("Crown", Vector3.new(0.3 * s, 0.7 * s, 0.7 * s), Color3.fromRGB(255, 210, 60), Enum.Material.Foil)
		crown.Shape = Enum.PartType.Cylinder
		crown.CFrame = cf * CFrame.new(0.5 * s, 0.85 * s, 0) * CFrame.Angles(0, 0, math.rad(90))
		crown.Parent = model
		weld(body, crown)
	end

	local rarity = Config.RarityById[def.Rarity]
	local rank = Config.RarityRank[def.Rarity]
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
		CollectionService:AddTag(model, "RainbowFish")
	end

	return model
end

-- Alles lose und masselos machen (zum Tragen auf dem Kopf)
function FishModel.MakeCarryable(model: Model)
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

return FishModel
