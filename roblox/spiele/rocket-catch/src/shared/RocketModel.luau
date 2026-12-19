--!strict
-- Baut eine Rakete aus einfachen Teilen (keine fremden Assets).
-- Wird vom Server (Rakete auf der Startrampe) und vom Client (Flug) benutzt.

local Config = require(script.Parent.Config)

local RocketModel = {}

local function make(model: Model, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = model
	return p
end

-- Rakete steht aufrecht, Pivot = Mitte des Rumpfs. Höhe ca. 14 Studs.
function RocketModel.Build(rocketId: string): Model
	local def = Config.RocketById[rocketId] or Config.RocketById.starter
	local model = Instance.new("Model")
	model.Name = "Rocket"
	local up = CFrame.Angles(0, 0, math.rad(90)) -- Zylinder zeigen sonst seitwärts

	-- Unsichtbarer, gerader Anker: PivotTo dreht sonst den (seitlich gedrehten) Zylinder zurück und die Rakete liegt waagerecht
	local root = make(model, { Name = "Root", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(), Transparency = 1, CastShadow = false })
	model.PrimaryPart = root
	make(model, { Name = "Body", Shape = Enum.PartType.Cylinder, Size = Vector3.new(9, 4.4, 4.4), CFrame = up, Color = def.Body })
	make(model, { Name = "Nose", Shape = Enum.PartType.Ball, Size = Vector3.new(4.4, 4.4, 4.4), CFrame = CFrame.new(0, 4.5, 0), Color = def.Trim })
	make(model, { Name = "Tip", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.4, 1.2, 1.2), CFrame = CFrame.new(0, 7, 0) * up, Color = def.Trim })
	make(model, { Name = "Stripe", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 4.6, 4.6), CFrame = CFrame.new(0, 1.5, 0) * up, Color = def.Trim, Material = Enum.Material.Neon })
	-- Fenster
	make(model, { Name = "Window", Shape = Enum.PartType.Ball, Size = Vector3.new(1.8, 1.8, 1.8), CFrame = CFrame.new(0, 2.2, -1.8), Color = Color3.fromRGB(150, 230, 255), Material = Enum.Material.Glass, Transparency = 0.2 })
	-- drei Flossen
	for i = 0, 2 do
		local a = math.rad(i * 120)
		make(model, {
			Name = "Fin",
			Size = Vector3.new(0.5, 4, 2.6),
			CFrame = CFrame.Angles(0, a, 0) * CFrame.new(0, -3.4, 2.6) * CFrame.Angles(math.rad(-15), 0, 0),
			Color = def.Trim,
		})
	end
	make(model, { Name = "Nozzle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 3, 3), CFrame = CFrame.new(0, -5.2, 0) * up, Color = Color3.fromRGB(70, 70, 80), Material = Enum.Material.Metal })
	local flame = make(model, { Name = "Flame", Shape = Enum.PartType.Ball, Size = Vector3.new(2.4, 4, 2.4), CFrame = CFrame.new(0, -7.2, 0), Color = def.Flame, Material = Enum.Material.Neon, Transparency = 1 })
	local light = Instance.new("PointLight")
	light.Color = def.Flame
	light.Range = 14
	light.Brightness = 0
	light.Parent = flame
	model:SetAttribute("RocketId", def.Id)
	return model
end

-- Flamme an/aus (für Start und Flug)
function RocketModel.SetFlame(model: Model, on: boolean)
	local flame = model:FindFirstChild("Flame") :: BasePart?
	if flame then
		flame.Transparency = if on then 0.15 else 1
		local light = flame:FindFirstChildOfClass("PointLight")
		if light then
			light.Brightness = if on then 3 else 0
		end
	end
end

return RocketModel
