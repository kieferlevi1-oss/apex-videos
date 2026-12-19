--!strict
-- Raumstationen: Zuteilung, Gehege, Bau-Knöpfe im Boden, Einkommen, Geld abholen,
-- Schild, Klauen, Stun Blaster und die Rakete auf der Startrampe.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local AlienLogic = require(ReplicatedStorage.Shared.AlienLogic)
local AlienModel = require(ReplicatedStorage.Shared.AlienModel)
local RocketModel = require(ReplicatedStorage.Shared.RocketModel)
local Data = require(script.Parent.Data)
local State = require(script.Parent.State)
local Remotes = require(script.Parent.Remotes)
local MapBuilder = require(script.Parent.MapBuilder)

type Item = AlienLogic.Item

type Plot = {
	Info: MapBuilder.PlotInfo,
	Owner: Player?,
	Models: { [number]: Model },
	LockedUntil: number,
	CooldownUntil: number,
	Stealing: { [number]: Player },
	TakePrompts: { ProximityPrompt },
	StealPrompts: { ProximityPrompt },
	LookParts: { { Part: BasePart, Color: Color3 } }, -- Boden und Kanten mit Grundfarbe
	BuildIndex: number?, -- Gehege, das gerade als Bau-Knopf leuchtet
	OfferIndex: number?, -- Gehege, das gerade das "Extra Pens"-Angebot zeigt
	Stunned: { [Player]: boolean }, -- Diebe, die der Besitzer getroffen hat
}

local BaseService = {}

local plots: { Plot } = {}
local carrying: { [Player]: boolean } = {}
local buildDebounce: { [Player]: number } = {}

local RED = Color3.fromRGB(255, 90, 90)
local GREEN = Color3.fromRGB(110, 255, 140)
local GOLD = Color3.fromRGB(255, 210, 70)

local function plotOf(player: Player): Plot?
	local rt = State.Get(player)
	if rt and rt.PlotIndex then
		return plots[rt.PlotIndex]
	end
	return nil
end

local function rootOf(player: Player): BasePart?
	local char = player.Character
	if not char then
		return nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return nil
	end
	return char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function inside(plot: Plot, pos: Vector3): boolean
	local mn, mx = plot.Info.Min, plot.Info.Max
	return pos.X >= mn.X and pos.X <= mx.X and pos.Z >= mn.Y and pos.Z <= mx.Y
end

local function freePen(player: Player, profile: Data.Profile): number?
	local slots = State.PenSlots(player, profile)
	for i = 1, slots do
		if not profile.Pens[tostring(i)] then
			return i
		end
	end
	return nil
end

local function isLocked(plot: Plot): boolean
	return os.clock() < plot.LockedUntil
end

------------------------------------------------------------------------
-- Aquarium-Anzeige
------------------------------------------------------------------------
local function clearModel(plot: Plot, index: number)
	local m = plot.Models[index]
	if m then
		m:Destroy()
		plot.Models[index] = nil
	end
end

local function setPadVisible(plot: Plot, index: number, visible: boolean)
	local pad = plot.Info.Pads[index]
	pad.Transparency = if visible then 0 else 1
	pad.CanCollide = visible
	plot.Info.Domes[index].Transparency = if visible then 0.82 else 1
end

local function renderPen(plot: Plot, index: number)
	clearModel(plot, index)
	local pad = plot.Info.Pads[index]
	local label = plot.Info.PadLabels[index]
	local owner = plot.Owner
	local take = plot.TakePrompts[index]
	local steal = plot.StealPrompts[index]
	take.Enabled = false
	steal.Enabled = false
	if plot.BuildIndex == index then
		plot.BuildIndex = nil
	end
	if plot.OfferIndex == index then
		plot.OfferIndex = nil
	end
	pad.Material = Enum.Material.Metal
	pad.Color = Color3.fromRGB(55, 60, 75)
	if not owner then
		label.Text = ""
		setPadVisible(plot, index, index <= Config.Pens.Start)
		return
	end
	local profile = Data.Get(owner)
	if not profile then
		return
	end
	local slots = State.PenSlots(owner, profile)
	if index > slots then
		-- Tycoon: das nächste Gehege ist ein leuchtender Bau-Knopf im Boden
		if index == slots + 1 and profile.PensBuilt < Config.Pens.Buildable then
			setPadVisible(plot, index, true)
			plot.Info.Domes[index].Transparency = 1
			pad.Material = Enum.Material.Neon
			pad.Color = Color3.fromRGB(80, 255, 120)
			label.Text = "🏗️ BUILD PEN\n" .. Format.Cash(AlienLogic.PenCost(profile.PensBuilt))
			label.TextColor3 = if profile.Cash >= AlienLogic.PenCost(profile.PensBuilt) then GREEN else Color3.fromRGB(255, 160, 160)
			plot.BuildIndex = index
		elseif index == slots + 1 and not State.HasPass(owner, "ExtraPens") and Config.ProductIds.GamePasses.ExtraPens > 0 then
			setPadVisible(plot, index, true)
			plot.Info.Domes[index].Transparency = 1
			pad.Material = Enum.Material.Neon
			pad.Color = GOLD
			label.Text = "👑 +" .. Config.Pens.PassBonus .. " PENS"
			label.TextColor3 = GOLD
			plot.OfferIndex = index
		else
			label.Text = ""
			setPadVisible(plot, index, false)
		end
		return
	end
	setPadVisible(plot, index, true)
	local item = profile.Pens[tostring(index)]
	if not item then
		label.Text = "Empty"
		label.TextColor3 = Color3.fromRGB(200, 200, 200)
		return
	end
	local def = Config.AlienById[item.Id]
	local size = AlienLogic.SizeOf(item)
	local scale = math.min(1.4, 4.6 / (3 * def.Size)) * math.min(size.Scale, 1.4)
	local model = AlienModel.Build(item.Id, item.M, scale)
	model:PivotTo(CFrame.new(pad.Position) * CFrame.new(0, 3.2, 0) * CFrame.Angles(0, math.rad(if plot.Info.Side == 1 then 180 else 0), 0))
	model:SetAttribute("Bob", true)
	model.Parent = pad
	plot.Models[index] = model
	local income = AlienLogic.Income(item) * State.CashMult(owner, profile)
	label.Text = string.format("%s\n%s/s", AlienLogic.DisplayName(item), Format.Cash(income))
	label.TextColor3 = Config.RarityById[def.Rarity].Color
	take.ObjectText = AlienLogic.DisplayName(item)
	steal.ObjectText = AlienLogic.DisplayName(item)
	take.Enabled = true
	steal.Enabled = true
end

-- Boden und Kanten passend zum Ausbau färben (ohne Besitzer: Grundfarbe)
local function applyLook(plot: Plot)
	local profile = if plot.Owner then Data.Get(plot.Owner) else nil
	local look = AlienLogic.BaseLook(if profile then profile.PensBuilt else 0)
	for _, entry in plot.LookParts do
		if entry.Part.Name == "Floor" then
			entry.Part.Material = if look.Floor then look.Material else Enum.Material.DiamondPlate
			entry.Part.Color = look.Floor or entry.Color
		else
			entry.Part.Color = look.Trim or entry.Color
		end
	end
end

function BaseService.Render(player: Player)
	local plot = plotOf(player)
	if not plot then
		return
	end
	applyLook(plot)
	for i = 1, #plot.Info.Pads do
		if not plot.Stealing[i] then
			renderPen(plot, i)
		end
	end
	BaseService.UpdateRocket(player)
end

-- Ausgerüstete Rakete auf die Startrampe stellen
function BaseService.UpdateRocket(player: Player)
	local plot = plotOf(player)
	local profile = Data.Get(player)
	if not plot or not profile then
		return
	end
	local old = plot.Info.Model:FindFirstChild("PadRocket")
	if old and old:GetAttribute("RocketId") == profile.Rocket then
		return
	end
	if old then
		old:Destroy()
	end
	local rocket = RocketModel.Build(profile.Rocket)
	rocket.Name = "PadRocket"
	rocket:PivotTo(plot.Info.RocketCFrame)
	rocket.Parent = plot.Info.Model
end

------------------------------------------------------------------------
-- Bau-Knöpfe: Gehege direkt in der Station bauen
------------------------------------------------------------------------
local function tryBuild(player: Player): (boolean, string)
	local profile = Data.Get(player)
	local plot = plotOf(player)
	if not profile or not plot then
		return false, "No station"
	end
	if profile.PensBuilt >= Config.Pens.Buildable then
		return false, "All pens built! ♻️ Rebirth for more power."
	end
	local cost = AlienLogic.PenCost(profile.PensBuilt)
	if profile.Cash < cost then
		return false, "Need " .. Format.Cash(cost) .. " to build this pen 💰"
	end
	profile.Cash -= cost
	profile.PensBuilt += 1
	State.MarkDirty(player)
	BaseService.Render(player)
	return true, "🏗️ New pen built!"
end

function BaseService.BuildPen(player: Player): (boolean, string)
	return tryBuild(player)
end

------------------------------------------------------------------------
-- Aquarium-Aktionen (aus dem Inventar)
------------------------------------------------------------------------
function BaseService.PlaceFromBag(player: Player, uid: string): (boolean, string)
	local profile = Data.Get(player)
	local plot = plotOf(player)
	if not profile or not plot then
		return false, "No base"
	end
	local bagIndex: number? = nil
	for i, it in profile.Bag do
		if it.Uid == uid then
			bagIndex = i
			break
		end
	end
	if not bagIndex then
		return false, "Alien not found"
	end
	local slot = freePen(player, profile)
	if not slot then
		return false, "All pens full! Build more pens in your station 🏗️"
	end
	local item = table.remove(profile.Bag, bagIndex) :: Item
	profile.Pens[tostring(slot)] = item
	renderPen(plot, slot)
	State.MarkDirty(player)
	return true, "Placed " .. AlienLogic.DisplayName(item)
end

local function takeToBag(player: Player, index: number)
	local profile = Data.Get(player)
	local plot = plotOf(player)
	if not profile or not plot or plot.Stealing[index] then
		return
	end
	local item = profile.Pens[tostring(index)]
	if not item then
		return
	end
	if #profile.Bag >= Config.BagSize then
		Remotes.NotifyPlayer(player, "Your cargo is full!", RED)
		return
	end
	profile.Pens[tostring(index)] = nil
	table.insert(profile.Bag, item)
	renderPen(plot, index)
	State.MarkDirty(player)
	Remotes.NotifyPlayer(player, AlienLogic.DisplayName(item) .. " moved to your cargo")
end

------------------------------------------------------------------------
-- Klauen
------------------------------------------------------------------------
local function attachCarry(thief: Player, item: Item): Model?
	local root = rootOf(thief)
	if not root then
		return nil
	end
	local def = Config.AlienById[item.Id]
	local model = AlienModel.Build(item.Id, item.M, math.min(1, 5 / (3 * def.Size)))
	AlienModel.MakeCarryable(model)
	model.Name = "CarriedAlien"
	model:PivotTo(root.CFrame * CFrame.new(0, 4.5, 0))
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = model.PrimaryPart
	weld.Parent = model
	model.Parent = thief.Character
	return model
end

local function startSteal(thief: Player, plot: Plot, index: number)
	local owner = plot.Owner
	if not owner or owner == thief then
		return
	end
	if carrying[thief] then
		Remotes.NotifyPlayer(thief, "You are already carrying an alien!", RED)
		return
	end
	if isLocked(plot) then
		Remotes.NotifyPlayer(thief, "This station has its shield up! 🛡️", RED)
		return
	end
	if State.Shielded(owner) then
		Remotes.NotifyPlayer(thief, "This player is protected right now! 🛡️", RED)
		return
	end
	local thiefRt = State.Get(thief)
	if thiefRt and thiefRt.Flying then
		return
	end
	if plot.Stealing[index] then
		return
	end
	local ownerProfile = Data.Get(owner)
	local thiefProfile = Data.Get(thief)
	if not ownerProfile or not thiefProfile then
		return
	end
	local item = ownerProfile.Pens[tostring(index)]
	if not item then
		return
	end
	if not freePen(thief, thiefProfile) and #thiefProfile.Bag >= Config.BagSize then
		Remotes.NotifyPlayer(thief, "No space in your pens or cargo!", RED)
		return
	end
	local carried = attachCarry(thief, item)
	if not carried then
		return
	end

	carrying[thief] = true
	if thiefRt then
		thiefRt.Carrying = true
	end
	plot.Stunned[thief] = nil
	plot.Stealing[index] = thief
	clearModel(plot, index)
	plot.Info.PadLabels[index].Text = "⚠️ BEING STOLEN"
	plot.Info.PadLabels[index].TextColor3 = RED
	plot.TakePrompts[index].Enabled = false
	plot.StealPrompts[index].Enabled = false

	local thiefChar = thief.Character
	local hum = if thiefChar then thiefChar:FindFirstChildOfClass("Humanoid") else nil
	local oldSpeed = if hum then hum.WalkSpeed else 16
	if hum then
		hum.WalkSpeed = Config.Steal.CarryWalkSpeed + (if State.HasPass(thief, "ProThief") then Config.Luck.ProThiefSpeed else 0)
	end

	local fishName = AlienLogic.DisplayName(item)
	Remotes.Alarm:FireClient(owner, thief.DisplayName, fishName)
	Remotes.NotifyPlayer(owner, "🚨 " .. thief.DisplayName .. " is stealing your " .. fishName .. "! Zap them with your Stun Blaster!", RED)
	Remotes.NotifyPlayer(thief, "Bring the " .. fishName .. " to your station! 🏃", GOLD)

	local started = os.clock()
	local result = "fail"
	while true do
		task.wait(0.15)
		if plot.Owner ~= owner or owner.Parent ~= Players then
			result = "abort"
			break
		end
		local thiefRoot = rootOf(thief)
		if not thiefRoot or thief.Parent ~= Players then
			result = "fail"
			break
		end
		local ownerRoot = rootOf(owner)
		if plot.Stunned[thief] or (ownerRoot and (ownerRoot.Position - thiefRoot.Position).Magnitude <= Config.Steal.CatchDistance) then
			result = "caught"
			break
		end
		local thiefPlot = plotOf(thief)
		if thiefPlot and inside(thiefPlot, thiefRoot.Position) then
			result = "success"
			break
		end
		if os.clock() - started > Config.Steal.Timeout then
			result = "fail"
			break
		end
	end

	carrying[thief] = nil
	plot.Stunned[thief] = nil
	if thiefRt then
		thiefRt.Carrying = false
	end
	if carried.Parent then
		carried:Destroy()
	end
	if hum and hum.Parent then
		hum.WalkSpeed = oldSpeed
	end
	plot.Stealing[index] = nil

	if result == "success" and ownerProfile.Pens[tostring(index)] == item then
		ownerProfile.Pens[tostring(index)] = nil
		local slot = freePen(thief, thiefProfile)
		if slot then
			thiefProfile.Pens[tostring(slot)] = item
			local thiefPlot = plotOf(thief)
			if thiefPlot then
				renderPen(thiefPlot, slot)
			end
		else
			table.insert(thiefProfile.Bag, item)
		end
		thiefProfile.Index[item.Id] = true
		thiefProfile.Steals += 1
		local ownerRt = State.Get(owner)
		if ownerRt then
			ownerRt.LastThief = thief
		end
		renderPen(plot, index)
		State.MarkDirty(owner)
		State.MarkDirty(thief)
		Remotes.NotifyPlayer(thief, "✅ You stole " .. fishName .. "!", GREEN)
		Remotes.NotifyPlayer(owner, "😭 " .. thief.DisplayName .. " stole your " .. fishName .. "!", RED)
	elseif result ~= "abort" then
		renderPen(plot, index)
		if result == "caught" then
			Remotes.NotifyPlayer(owner, "💪 You got your " .. fishName .. " back!", GREEN)
			Remotes.NotifyPlayer(thief, "❌ Zapped! The alien flew back home.", RED)
		else
			Remotes.NotifyPlayer(thief, "❌ The alien escaped back home.", RED)
		end
	end
end

------------------------------------------------------------------------
-- Stun Blaster: trifft den nächsten Dieb, der gerade aus DEINER Station klaut
------------------------------------------------------------------------
local stunReady: { [Player]: number } = {}

function BaseService.Stun(owner: Player): (boolean, string)
	local plot = plotOf(owner)
	local ownerRoot = rootOf(owner)
	if not plot or not ownerRoot then
		return false, ""
	end
	local now = os.clock()
	if (stunReady[owner] or 0) > now then
		return false, "Recharging..."
	end
	stunReady[owner] = now + Config.Steal.StunCooldown
	local best: Player? = nil
	local bestDist = Config.Steal.StunRange
	for _, thief in plot.Stealing do
		local r = rootOf(thief)
		if r then
			local d = (r.Position - ownerRoot.Position).Magnitude
			if d <= bestDist then
				best = thief
				bestDist = d
			end
		end
	end
	if not best then
		return false, "No thief in range"
	end
	plot.Stunned[best] = true
	local char = best.Character
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	if hum then
		local speed = hum.WalkSpeed
		hum.WalkSpeed = 0
		task.delay(Config.Steal.StunSeconds, function()
			if hum.Parent then
				hum.WalkSpeed = math.max(speed, 16)
			end
		end)
	end
	return true, "⚡ ZAP!"
end

local function giveBlaster(player: Player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack or backpack:FindFirstChild("Stun Blaster") then
		return
	end
	local tool = Instance.new("Tool")
	tool.Name = "Stun Blaster"
	tool.ToolTip = "Zap thieves in your station!"
	tool.CanBeDropped = false
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.8, 1, 2.6)
	handle.Color = Color3.fromRGB(80, 200, 255)
	handle.Material = Enum.Material.Neon
	handle.CanCollide = false
	handle.Parent = tool
	tool.Activated:Connect(function()
		local ok, msg = BaseService.Stun(player)
		if msg ~= "" then
			Remotes.NotifyPlayer(player, msg, if ok then GREEN else RED)
		end
	end)
	tool.Parent = backpack
end

------------------------------------------------------------------------
-- Schild (Abschließen)
------------------------------------------------------------------------
local function setLockVisual(plot: Plot)
	local locked = isLocked(plot)
	plot.Info.Barrier.Transparency = if locked then 0.35 else 1
	plot.Info.Barrier.CanCollide = locked
end

local function tryLock(plot: Plot, player: Player)
	if plot.Owner ~= player then
		return
	end
	local now = os.clock()
	if now < plot.LockedUntil or now < plot.CooldownUntil then
		return
	end
	local duration = Config.Steal.LockDuration
	plot.LockedUntil = now + duration
	plot.CooldownUntil = plot.LockedUntil + Config.Steal.LockCooldown
	setLockVisual(plot)
	-- Fremde aus der Basis werfen
	for _, other in Players:GetPlayers() do
		if other ~= player then
			local r = rootOf(other)
			if r and inside(plot, r.Position) then
				r.CFrame = CFrame.new(plot.Info.EntranceOutside)
			end
		end
	end
	Remotes.NotifyPlayer(player, "🛡️ Shield up for " .. duration .. "s", GREEN)
end

------------------------------------------------------------------------
-- Zuteilung
------------------------------------------------------------------------
local function setCollisionGroup(character: Model, group: string)
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = group
		end
	end
	character.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			d.CollisionGroup = group
		end
	end)
end

function BaseService.OnCharacter(player: Player, character: Model)
	local plot = plotOf(player)
	if not plot then
		return
	end
	setCollisionGroup(character, "Owner" .. plot.Info.Index)
	task.defer(giveBlaster, player)
	task.defer(function()
		local root = character:WaitForChild("HumanoidRootPart", 5) :: BasePart?
		if root then
			task.wait(0.1)
			character:PivotTo(plot.Info.SpawnCFrame)
		end
	end)
end

function BaseService.Assign(player: Player): boolean
	for i, plot in plots do
		if not plot.Owner then
			plot.Owner = player
			plot.LockedUntil = 0
			plot.CooldownUntil = 0
			local rt = State.Get(player)
			if rt then
				rt.PlotIndex = i
			end
			plot.Info.SignLabel.Text = player.DisplayName .. "'s Station"
			plot.Info.Model:SetAttribute("OwnerUserId", player.UserId)
			for _, pad in plot.Info.Pads do
				pad:SetAttribute("OwnerUserId", player.UserId)
			end
			setLockVisual(plot)
			-- Neue Spieler: 5 Minuten Schild, damit niemand sie sofort ausräumt
			local profile = Data.Get(player)
			if rt and profile and profile.PlaySeconds < Config.Steal.NewPlayerSeconds then
				rt.ShieldUntil = os.time() + Config.Steal.NewPlayerShield
			end
			BaseService.Render(player)
			return true
		end
	end
	return false
end

function BaseService.Release(player: Player)
	local plot = plotOf(player)
	if not plot then
		return
	end
	plot.Owner = nil
	plot.LockedUntil = 0
	setLockVisual(plot)
	applyLook(plot)
	plot.Info.SignLabel.Text = "Empty Station"
	plot.Info.CollectLabel.Text = ""
	plot.Info.LockLabel.Text = "🛡️ SHIELD"
	stunReady[player] = nil
	buildDebounce[player] = nil
	plot.Info.Model:SetAttribute("OwnerUserId", nil)
	for i, pad in plot.Info.Pads do
		pad:SetAttribute("OwnerUserId", nil)
		renderPen(plot, i)
	end
end

function BaseService.HasPlot(player: Player): boolean
	return plotOf(player) ~= nil
end

-- Nach Rebirth/Gamepass neu zeichnen
function BaseService.Refresh(player: Player)
	BaseService.Render(player)
end

-- Wird beim Rebirth benutzt
function BaseService.ClearPens(player: Player)
	local profile = Data.Get(player)
	if profile then
		profile.Pens = {}
	end
	BaseService.Render(player)
end

-- Legt ein Alien in ein freies Gehege, sonst in den Frachtraum. Gibt "pen"/"bag"/nil zurück.
function BaseService.Store(player: Player, item: Item): string?
	local profile = Data.Get(player)
	if not profile then
		return nil
	end
	local slot = freePen(player, profile)
	local plot = plotOf(player)
	if slot and plot then
		profile.Pens[tostring(slot)] = item
		renderPen(plot, slot)
		return "pen"
	end
	if #profile.Bag < Config.BagSize then
		table.insert(profile.Bag, item)
		return "bag"
	end
	return nil
end

function BaseService.IncomeOf(player: Player, profile: Data.Profile): number
	local sum = 0
	local plot = plotOf(player)
	for key, item in profile.Pens do
		local idx = tonumber(key)
		if not (plot and idx and plot.Stealing[idx]) then
			sum += AlienLogic.Income(item)
		end
	end
	return sum * State.CashMult(player, profile)
end

------------------------------------------------------------------------
-- Start
------------------------------------------------------------------------
local function makePrompt(pad: BasePart, action: string, kind: string, hold: number): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.HoldDuration = hold
	p.MaxActivationDistance = 7
	p.RequiresLineOfSight = false
	p.Enabled = false
	p.KeyboardKeyCode = if kind == "Take" then Enum.KeyCode.E else Enum.KeyCode.F
	-- Take sieht nur der Besitzer, STEAL nur andere -> beide auf X (Y startet die Rakete)
	p.GamepadKeyCode = Enum.KeyCode.ButtonX
	p.UIOffset = if kind == "Take" then Vector2.zero else Vector2.new(0, 70)
	p:SetAttribute("PromptKind", kind)
	p.Parent = pad
	return p
end

function BaseService.Init(map: MapBuilder.MapInfo)
	for i, info in map.Plots do
		local plot: Plot = {
			Info = info,
			Owner = nil,
			Models = {},
			LockedUntil = 0,
			CooldownUntil = 0,
			Stealing = {},
			TakePrompts = {},
			StealPrompts = {},
			LookParts = {},
			BuildIndex = nil,
			OfferIndex = nil,
			Stunned = {},
		}
		plots[i] = plot
		for _, d in info.Model:GetChildren() do
			if d:IsA("BasePart") and (d.Name == "Floor" or d.Name == "Trim") then
				table.insert(plot.LookParts, { Part = d, Color = d.Color })
			end
		end
		for index, pad in info.Pads do
			local take = makePrompt(pad, "Take to cargo", "Take", 0)
			local steal = makePrompt(pad, "STEAL", "Steal", Config.Steal.HoldTime)
			plot.TakePrompts[index] = take
			plot.StealPrompts[index] = steal
			take.Triggered:Connect(function(player)
				if plot.Owner == player then
					takeToBag(player, index)
				end
			end)
			steal.Triggered:Connect(function(player)
				if plot.Owner and plot.Owner ~= player then
					task.spawn(startSteal, player, plot, index)
				end
			end)
			-- Bau-Knopf: einfach drauflaufen
			pad.Touched:Connect(function(hit)
				local player = Players:GetPlayerFromCharacter(hit.Parent)
				if not player or player ~= plot.Owner then
					return
				end
				local now = os.clock()
				if (buildDebounce[player] or 0) > now then
					return
				end
				if plot.BuildIndex == index then
					buildDebounce[player] = now + 1
					local ok, msg = tryBuild(player)
					Remotes.NotifyPlayer(player, msg, if ok then GREEN else RED)
				elseif plot.OfferIndex == index then
					buildDebounce[player] = now + 4
					local id = Config.ProductIds.GamePasses.ExtraPens
					if id > 0 then
						MarketplaceService:PromptGamePassPurchase(player, id)
					end
				end
			end)
		end

		local collectDebounce: { [Player]: number } = {}
		info.CollectPad.Touched:Connect(function(hit)
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			if not player or player ~= plot.Owner then
				return
			end
			local now = os.clock()
			if (collectDebounce[player] or 0) > now then
				return
			end
			collectDebounce[player] = now + 0.5
			local profile = Data.Get(player)
			if profile and profile.Stored >= 1 then
				local amount = math.floor(profile.Stored)
				profile.Stored -= amount
				State.AddCash(player, amount, true)
				Remotes.NotifyPlayer(player, "+" .. Format.Cash(amount), GREEN)
			end
		end)

		info.LockButton.Touched:Connect(function(hit)
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			if player then
				tryLock(plot, player)
			end
		end)
	end

	-- Einkommen jede Sekunde + Schilder aktualisieren
	task.spawn(function()
		while true do
			task.wait(1)
			for _, plot in plots do
				local owner = plot.Owner
				if owner then
					local profile = Data.Get(owner)
					local rt = State.Get(owner)
					if profile and rt then
						local income = BaseService.IncomeOf(owner, profile)
						profile.Stored += income
						if rt.Income ~= income or income > 0 then
							rt.Income = income
							State.MarkDirty(owner)
						end
						plot.Info.CollectLabel.Text = "💰 " .. Format.Cash(profile.Stored) .. "\nStep here to collect"
						-- Preis-Farbe des Bau-Knopfs live anpassen
						if plot.BuildIndex then
							local cost = AlienLogic.PenCost(profile.PensBuilt)
							plot.Info.PadLabels[plot.BuildIndex].TextColor3 = if profile.Cash >= cost then GREEN else Color3.fromRGB(255, 160, 160)
						end
					end
					local now = os.clock()
					if now < plot.LockedUntil then
						plot.Info.LockLabel.Text = "🛡️ SHIELD " .. math.ceil(plot.LockedUntil - now) .. "s"
					elseif now < plot.CooldownUntil then
						plot.Info.LockLabel.Text = "⏳ Ready in " .. math.ceil(plot.CooldownUntil - now) .. "s"
					else
						plot.Info.LockLabel.Text = "🛡️ SHIELD"
					end
					setLockVisual(plot)
				end
			end
		end
	end)
end

return BaseService
