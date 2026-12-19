--!strict
-- Alien-Fabrik hinter jeder Station (passiver Tycoon-Teil).
-- Maschinen werden der Reihe nach über eine Bauplatte im Boden gebaut (nur die nächste
-- ist sichtbar, als Hologramm), danach über Upgrade-Platten verbessert.
-- Türme holen regelmäßig Aliens aus dem Himmel: gewöhnliche werden verkauft (Geld landet
-- auf dem Abhol-Feld), seltene kommen ins Gehege bzw. in den Cargo.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local AlienLogic = require(ReplicatedStorage.Shared.AlienLogic)
local Data = require(script.Parent.Data)
local State = require(script.Parent.State)
local Remotes = require(script.Parent.Remotes)
local MapBuilder = require(script.Parent.MapBuilder)
local BaseService = require(script.Parent.BaseService)

type Machine = Config.Machine

type FPlot = {
	Info: MapBuilder.PlotInfo,
	Folder: Folder,
	BuildPad: Part,
	BuildLabel: TextLabel,
	UpPads: { [string]: { Pad: Part, Label: TextLabel } },
	Progress: { [string]: number },
	Owner: Player?,
}

local FactoryService = {}

local fplots: { FPlot } = {}
local debounce: { [Player]: number } = {}

local GREEN = Color3.fromRGB(110, 255, 140)
local RED = Color3.fromRGB(255, 120, 120)
local DARK = Color3.fromRGB(55, 60, 75)
local BELT_Z = 94

------------------------------------------------------------------------
-- Bauteile
------------------------------------------------------------------------
local function part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.Metal
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function label(adornee: BasePart, text: string, size: UDim2, offset: Vector3, color: Color3, maxDistance: number): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = size
	gui.StudsOffset = offset
	gui.MaxDistance = maxDistance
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

local VERTICAL = CFrame.Angles(0, 0, math.rad(90)) -- Zylinder stehen sonst seitwärts

-- Platz der Bau-/Upgrade-Platte einer Maschine (vor der Maschine, Richtung Tor)
local function padPos(m: Machine): Vector2
	if m.Pos.Z <= 100 then
		return Vector2.new(if m.Kind == "Belt" then -14 else m.Pos.X, 84)
	end
	return Vector2.new(m.Pos.X, m.Pos.Z - 7)
end

-- Baut das Modell einer Maschine. ghost = Hologramm der nächsten Maschine.
local function buildMachine(fp: FPlot, m: Machine, level: number, ghost: boolean, dim: boolean?): Model
	local world = fp.Info.World
	local model = Instance.new("Model")
	model.Name = m.Id
	local x, z = m.Pos.X, m.Pos.Z
	local c = m.Color
	local function at(lx: number, y: number, lz: number): CFrame
		return CFrame.new(world(x + lx, y, z + lz))
	end
	local top: BasePart

	if m.Kind == "Tower" then
		part(model, { Name = "Base", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 7, 7), CFrame = at(0, 1.5, 0) * VERTICAL, Color = DARK })
		part(model, { Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 7.4, 7.4), CFrame = at(0, 2.6, 0) * VERTICAL, Color = c, Material = Enum.Material.Neon, CanCollide = false })
		part(model, { Name = "Pillar", Size = Vector3.new(2, 18, 2), CFrame = at(0, 11, 0), Color = Color3.fromRGB(190, 195, 210) })
		for _, dx in { -1.6, 1.6 } do
			part(model, { Name = "Strut", Size = Vector3.new(0.6, 16, 0.6), CFrame = at(dx, 10, 0) * CFrame.Angles(0, 0, math.rad(if dx > 0 then -6 else 6)), Color = DARK })
		end
		top = part(model, { Name = "Dish", Shape = Enum.PartType.Ball, Size = Vector3.new(8, 1.6, 8), CFrame = at(0, 20.5, 0), Color = c })
		part(model, { Name = "Emitter", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.6, CFrame = at(0, 21.8, 0), Color = c, Material = Enum.Material.Neon })
		if not ghost then
			part(model, { Name = "SkyBeam", Shape = Enum.PartType.Cylinder, Size = Vector3.new(80, 1, 1), CFrame = at(0, 62, 0) * VERTICAL, Color = c, Material = Enum.Material.Neon, Transparency = 0.55, CanCollide = false, CastShadow = false })
		end
		-- Hier fällt das Alien auf das Band (oder davor, solange kein Band da ist)
		part(model, { Name = "Drop", Size = Vector3.one, CFrame = CFrame.new(world(x, 3.4, BELT_Z)), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	elseif m.Kind == "Belt" then
		top = part(model, { Name = "Belt", Size = Vector3.new(54, 1, 4), CFrame = CFrame.new(world(0, 2.4, BELT_Z)), Color = Color3.fromRGB(40, 42, 50), Material = Enum.Material.Rubber })
		for _, dz in { -2.2, 2.2 } do
			part(model, { Name = "Rail", Size = Vector3.new(54, 0.6, 0.5), CFrame = CFrame.new(world(0, 3.1, BELT_Z + dz)), Color = c, Material = Enum.Material.Neon, CanCollide = false })
		end
		for lx = -24, 24, 8 do
			part(model, { Name = "Leg", Size = Vector3.new(0.8, 2, 3.6), CFrame = CFrame.new(world(lx, 1, BELT_Z)), Color = DARK })
		end
		part(model, { Name = "Chute", Size = Vector3.new(3, 4, 5), CFrame = CFrame.new(world(28.5, 2, BELT_Z)), Color = DARK })
		part(model, { Name = "BeltEnd", Size = Vector3.one, CFrame = CFrame.new(world(27, 3.4, BELT_Z)), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	elseif m.Kind == "Scanner" then
		for _, dz in { -3.2, 3.2 } do
			part(model, { Name = "Post", Size = Vector3.new(1, 8, 1), CFrame = at(0, 4, dz), Color = DARK })
		end
		top = part(model, { Name = "Top", Size = Vector3.new(1.6, 1.2, 7.4), CFrame = at(0, 8.4, 0), Color = c, Material = Enum.Material.Neon })
		part(model, { Name = "ScanField", Size = Vector3.new(0.2, 5, 5.6), CFrame = at(0, 5.4, 0), Color = c, Material = Enum.Material.Neon, Transparency = 0.6, CanCollide = false, CastShadow = false })
	elseif m.Kind == "Sorter" then
		top = part(model, { Name = "Box", Size = Vector3.new(6, 4, 7), CFrame = at(0, 7.5, 0), Color = Color3.fromRGB(70, 80, 95) })
		part(model, { Name = "Light", Size = Vector3.new(6.2, 0.6, 7.2), CFrame = at(0, 9.6, 0), Color = c, Material = Enum.Material.Neon, CanCollide = false })
		for _, dz in { -3.2, 3.2 } do
			part(model, { Name = "Post", Size = Vector3.new(1, 6, 1), CFrame = at(0, 3, dz), Color = DARK })
		end
		part(model, { Name = "Pipe", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 2, 2), CFrame = at(0, 11.5, 0) * VERTICAL, Color = c, Material = Enum.Material.Glass, Transparency = 0.3, CanCollide = false })
	elseif m.Kind == "Turbo" then
		top = part(model, { Name = "Core", Shape = Enum.PartType.Cylinder, Size = Vector3.new(9, 5, 5), CFrame = at(0, 4.5, 0) * VERTICAL, Color = Color3.fromRGB(80, 85, 100) })
		for i = 1, 3 do
			part(model, { Name = "Coil", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 5.6, 5.6), CFrame = at(0, 1.5 + i * 2, 0) * VERTICAL, Color = c, Material = Enum.Material.Neon, CanCollide = false })
		end
		part(model, { Name = "Bolt", Size = Vector3.new(0.6, 3, 0.6), CFrame = at(0, 10.5, 0) * CFrame.Angles(0, 0, math.rad(20)), Color = Color3.fromRGB(255, 240, 90), Material = Enum.Material.Neon, CanCollide = false })
	elseif m.Kind == "Lab" then
		part(model, { Name = "Table", Size = Vector3.new(8, 3, 6), CFrame = at(0, 1.5, 0), Color = Color3.fromRGB(220, 225, 235) })
		top = part(model, { Name = "Dome", Shape = Enum.PartType.Ball, Size = Vector3.one * 6, CFrame = at(0, 5.5, 0), Color = Color3.fromRGB(200, 255, 220), Material = Enum.Material.Glass, Transparency = 0.5, CanCollide = false })
		part(model, { Name = "Potion", Shape = Enum.PartType.Ball, Size = Vector3.one * 3, CFrame = at(0, 5, 0), Color = c, Material = Enum.Material.Neon, CanCollide = false })
		for _, dx in { -3, 3 } do
			part(model, { Name = "Tube", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 1, 1), CFrame = at(dx, 5, 2) * VERTICAL, Color = c, Material = Enum.Material.Glass, Transparency = 0.2 })
		end
	elseif m.Kind == "Packer" then
		part(model, { Name = "Base", Size = Vector3.new(5, 3, 5), CFrame = at(0, 1.5, 0), Color = DARK })
		part(model, { Name = "Arm1", Size = Vector3.new(1.2, 7, 1.2), CFrame = at(0, 5.5, 0) * CFrame.Angles(0, 0, math.rad(-20)), Color = c })
		top = part(model, { Name = "Arm2", Size = Vector3.new(1, 6, 1), CFrame = at(2.6, 9.5, -2) * CFrame.Angles(math.rad(-50), 0, 0), Color = c })
		part(model, { Name = "Claw", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.6, CFrame = at(2.6, 11, -4.5), Color = Color3.fromRGB(255, 200, 40), Material = Enum.Material.Neon, CanCollide = false })
		for i = 0, 2 do
			part(model, { Name = "Crate", Size = Vector3.new(2.4, 2.4, 2.4), CFrame = at(-3.5, 1.2 + i * 2.5, 3), Color = Color3.fromRGB(200, 150, 90), Material = Enum.Material.WoodPlanks })
		end
	else -- Core
		part(model, { Name = "Pedestal", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 8, 8), CFrame = at(0, 1.5, 0) * VERTICAL, Color = DARK })
		top = part(model, { Name = "Orb", Shape = Enum.PartType.Ball, Size = Vector3.one * 6, CFrame = at(0, 8, 0), Color = c, Material = Enum.Material.Neon, CanCollide = false })
		for i, angle in { 30, -30 } do
			part(model, { Name = "OrbRing" .. i, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 10, 10), CFrame = at(0, 8, 0) * CFrame.Angles(math.rad(angle), 0, math.rad(90)), Color = Color3.fromRGB(255, 255, 255), Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false })
		end
	end

	if ghost then
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 then
				d.Material = if dim then Enum.Material.Glass else Enum.Material.ForceField
				d.Color = if dim then Color3.fromRGB(120, 130, 150) else m.Color
				d.Transparency = if dim then 0.85 else 0.2
				d.CanCollide = false
				d.CastShadow = false
			end
		end
		if dim then
			label(top, "🔒 " .. m.Name .. "  " .. Format.Cash(m.Cost), UDim2.fromScale(8, 1.6), Vector3.new(0, 3, 0), Color3.fromRGB(170, 175, 190), 45)
		else
			label(top, "🔓 NEXT: " .. m.Icon .. " " .. m.Name, UDim2.fromScale(10, 2), Vector3.new(0, 4, 0), m.Color, 60)
		end
	else
		local lvlText = if m.Max > 1 then "  Lv " .. level else ""
		label(top, m.Icon .. " " .. m.Name .. lvlText, UDim2.fromScale(10, 2), Vector3.new(0, 4, 0), Color3.new(1, 1, 1), 60)
		local light = Instance.new("PointLight")
		light.Color = m.Color
		light.Range = 14
		light.Brightness = 1.2
		light.Parent = top
	end
	model.Parent = fp.Folder
	return model
end

------------------------------------------------------------------------
-- Zeichnen
------------------------------------------------------------------------
local function factoryOf(fp: FPlot): { [string]: number }
	local profile = if fp.Owner then Data.Get(fp.Owner) else nil
	return if profile then profile.Factory else {}
end

local function placePad(fp: FPlot, pad: Part, pos: Vector2)
	pad.CFrame = CFrame.new(fp.Info.World(pos.X, 0.75, pos.Y))
end

local function setPad(pad: Part, visible: boolean)
	pad.Transparency = if visible then 0.05 else 1
	pad.CanTouch = visible
	pad.CanQuery = visible
	local gui = pad:FindFirstChildOfClass("BillboardGui")
	if gui then
		gui.Enabled = visible
	end
end

local function refreshLabels(fp: FPlot)
	local profile = if fp.Owner then Data.Get(fp.Owner) else nil
	if not profile then
		return
	end
	local factory = profile.Factory
	local nextM = AlienLogic.NextMachine(factory)
	if nextM then
		local cost = AlienLogic.MachineCost(nextM.Id, 0)
		fp.BuildLabel.Text = "🏗️ BUILD " .. string.upper(nextM.Name) .. "\n" .. Format.Cash(cost)
		fp.BuildLabel.TextColor3 = if profile.Cash >= cost then GREEN else RED
	end
	for id, entry in fp.UpPads do
		local level = factory[id] or 0
		local m = Config.MachineById[id]
		if level > 0 and level < m.Max then
			local cost = AlienLogic.MachineCost(id, level)
			entry.Label.Text = "⬆️ Lv " .. (level + 1) .. "\n" .. Format.Cash(cost)
			entry.Label.TextColor3 = if profile.Cash >= cost then GREEN else RED
		end
	end
	fp.Info.FactoryLabel.Text = "🏭 ALIEN FACTORY  " .. AlienLogic.MachinesBuilt(factory) .. "/" .. #Config.Factory.Machines
end

local function render(fp: FPlot)
	fp.Folder:ClearAllChildren()
	local factory = factoryOf(fp)
	local nextM = if fp.Owner then AlienLogic.NextMachine(factory) else nil
	for _, m in Config.Factory.Machines do
		local level = factory[m.Id] or 0
		if level > 0 then
			buildMachine(fp, m, level, false)
		elseif nextM == m then
			buildMachine(fp, m, 0, true)
		elseif fp.Owner then
			buildMachine(fp, m, 0, true, true) -- spätere Maschinen als blasse Vorschau
		end
		local up = fp.UpPads[m.Id]
		if up then
			setPad(up.Pad, fp.Owner ~= nil and level > 0 and level < m.Max)
		end
	end
	if nextM then
		placePad(fp, fp.BuildPad, padPos(nextM))
	end
	setPad(fp.BuildPad, nextM ~= nil)
	if fp.Owner then
		refreshLabels(fp)
	else
		fp.Info.FactoryLabel.Text = "🏭 ALIEN FACTORY"
	end
end

------------------------------------------------------------------------
-- Bauen und Aufrüsten
------------------------------------------------------------------------
local function tryBuild(player: Player, fp: FPlot)
	local profile = Data.Get(player)
	if not profile then
		return
	end
	local m = AlienLogic.NextMachine(profile.Factory)
	if not m then
		return
	end
	local cost = AlienLogic.MachineCost(m.Id, 0)
	if profile.Cash < cost then
		Remotes.NotifyPlayer(player, "Need " .. Format.Cash(cost) .. " to build the " .. m.Name .. " 💰", RED)
		return
	end
	profile.Cash -= cost
	profile.Factory[m.Id] = 1
	State.MarkDirty(player)
	render(fp)
	Remotes.NotifyPlayer(player, "🏭 " .. m.Name .. " built! " .. m.Text, GREEN)
	local nextM = AlienLogic.NextMachine(profile.Factory)
	if nextM then
		Remotes.NotifyPlayer(player, "🔓 Next: " .. nextM.Icon .. " " .. nextM.Name .. " for " .. Format.Cash(nextM.Cost), Color3.fromRGB(255, 220, 120))
	end
end

local function tryUpgrade(player: Player, fp: FPlot, id: string)
	local profile = Data.Get(player)
	local m = Config.MachineById[id]
	if not profile or not m then
		return
	end
	local level = profile.Factory[id] or 0
	if level <= 0 or level >= m.Max then
		return
	end
	local cost = AlienLogic.MachineCost(id, level)
	if profile.Cash < cost then
		Remotes.NotifyPlayer(player, "Need " .. Format.Cash(cost) .. " for " .. m.Name .. " Lv " .. (level + 1) .. " 💰", RED)
		return
	end
	profile.Cash -= cost
	profile.Factory[id] = level + 1
	State.MarkDirty(player)
	render(fp)
	Remotes.NotifyPlayer(player, "⬆️ " .. m.Name .. " is now Lv " .. (level + 1) .. "!", GREEN)
end

local function onPad(fp: FPlot, hit: BasePart, action: (Player) -> ())
	local player = Players:GetPlayerFromCharacter(hit.Parent)
	if not player or player ~= fp.Owner then
		return
	end
	local now = os.clock()
	if (debounce[player] or 0) > now then
		return
	end
	debounce[player] = now + 1
	action(player)
end

------------------------------------------------------------------------
-- Produktion
------------------------------------------------------------------------
local rand = Random.new()
local function rng(): number
	return rand:NextNumber()
end

local function produce(player: Player, profile: Data.Profile, fp: FPlot, tower: Machine)
	local zone = Config.ZoneById[tower.Zone or "Clouds"]
	local factory = profile.Factory
	local event = State.ActiveEvent()
	local ctx: AlienLogic.RollContext = {
		Zone = zone.Id,
		Luck = State.Luck(player, profile) * zone.Luck * AlienLogic.FactoryLuck(factory),
		Factory = true,
		MutationMult = AlienLogic.FactoryMutationMult(factory),
		EventMutation = if event then event.Mutation else nil,
		EventMutationChance = if event then event.MutationChance else nil,
	}
	local id, w, mut = AlienLogic.Roll(ctx, rng)
	local item: AlienLogic.Item = { Uid = Data.NewUid(profile), Id = id, W = w, M = mut, Fav = false }
	local def = Config.AlienById[id]
	local isNew = not profile.Index[id]
	profile.Index[id] = true
	profile.AlienCount[id] = (profile.AlienCount[id] or 0) + 1
	profile.AlienBest[id] = math.max(profile.AlienBest[id] or 0, w)
	profile.FactoryMade += 1

	local rank = Config.RarityRank[def.Rarity]
	local kept = false
	local text = ""
	if rank >= AlienLogic.FactoryKeepRank(factory) then
		local where = BaseService.Store(player, item)
		if where then
			kept = true
			text = if where == "pen" then "→ PEN!" else "→ CARGO!"
			Remotes.NotifyPlayer(player, "🏭 Your factory made a " .. AlienLogic.DisplayName(item) .. " (" .. def.Rarity .. ")!", Config.RarityById[def.Rarity].Color)
			if rank >= 5 or w >= 5 or mut == "Rainbow" or mut == "Galaxy" then
				Remotes.BigCatch:FireAllClients(player.DisplayName, AlienLogic.DisplayName(item), def.Rarity)
			end
		end
	end
	if not kept then
		local cash = math.floor(AlienLogic.Value(item) * AlienLogic.FactorySellMult(factory) * State.CashMult(player, profile))
		profile.Stored += cash
		profile.TotalEarned += cash
		text = "+" .. Format.Cash(cash)
	end
	if isNew then
		Remotes.NotifyPlayer(player, "📖 New species from your factory: " .. def.Name .. "!", Color3.fromRGB(150, 255, 140))
	end
	if kept or isNew then
		State.MarkDirty(player)
	end
	Remotes.FactoryItem:FireAllClients(fp.Info.Index, tower.Id, id, w, mut, kept, text)
end

local function tick(dt: number)
	for _, fp in fplots do
		local owner = fp.Owner
		local profile = if owner then Data.Get(owner) else nil
		if owner and profile then
			for _, m in Config.Factory.Machines do
				if m.Kind == "Tower" and (profile.Factory[m.Id] or 0) > 0 then
					local interval = AlienLogic.TowerInterval(profile.Factory, m.Id)
					local p = (fp.Progress[m.Id] or 0) + dt / interval
					local made = 0
					while p >= 1 and made < 3 do
						p -= 1
						made += 1
						produce(owner, profile, fp, m)
					end
					fp.Progress[m.Id] = math.min(p, 1)
				end
			end
			refreshLabels(fp)
		end
	end
end

------------------------------------------------------------------------
-- Öffentlich
------------------------------------------------------------------------
local function fplotOf(player: Player): FPlot?
	local rt = State.Get(player)
	if rt and rt.PlotIndex then
		return fplots[rt.PlotIndex]
	end
	return nil
end

-- Nach dem Zuteilen der Station
function FactoryService.Assign(player: Player)
	local fp = fplotOf(player)
	if fp then
		fp.Owner = player
		fp.Progress = {}
		render(fp)
	end
end

function FactoryService.Release(player: Player)
	for _, fp in fplots do
		if fp.Owner == player then
			fp.Owner = nil
			render(fp)
		end
	end
	debounce[player] = nil
end

function FactoryService.Init(map: MapBuilder.MapInfo)
	for i, info in map.Plots do
		local folder = Instance.new("Folder")
		folder.Name = "FactoryMachines"
		folder.Parent = info.Model
		local buildPad = part(info.Model, { Name = "FactoryBuildPad", Size = Vector3.new(6, 0.5, 6), Color = Color3.fromRGB(80, 255, 120), Material = Enum.Material.Neon, CanCollide = false })
		local buildLabel = label(buildPad, "", UDim2.fromScale(10, 3), Vector3.new(0, 4, 0), GREEN, 50)
		local fp: FPlot = {
			Info = info,
			Folder = folder,
			BuildPad = buildPad,
			BuildLabel = buildLabel,
			UpPads = {},
			Progress = {},
			Owner = nil,
		}
		fplots[i] = fp
		buildPad.Touched:Connect(function(hit)
			onPad(fp, hit, function(player)
				tryBuild(player, fp)
			end)
		end)
		for _, m in Config.Factory.Machines do
			if m.Max > 1 then
				local pad = part(info.Model, { Name = "FactoryUpgrade_" .. m.Id, Size = Vector3.new(5, 0.5, 5), Color = Color3.fromRGB(255, 110, 30), Material = Enum.Material.Neon, CanCollide = false })
				placePad(fp, pad, padPos(m))
				local lbl = label(pad, "", UDim2.fromScale(7, 2.4), Vector3.new(0, 3.5, 0), GREEN, 40)
				fp.UpPads[m.Id] = { Pad = pad, Label = lbl }
				pad.Touched:Connect(function(hit)
					onPad(fp, hit, function(player)
						tryUpgrade(player, fp, m.Id)
					end)
				end)
			end
		end
		render(fp)
	end

	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(0.5)
			local now = os.clock()
			tick(now - last)
			last = now
		end
	end)
end

return FactoryService
