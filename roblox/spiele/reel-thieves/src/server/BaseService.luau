--!strict
-- Basen: Zuteilung, Aquarien, Einkommen, Geld abholen, Abschließen und Klauen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local FishLogic = require(ReplicatedStorage.Shared.FishLogic)
local FishModel = require(ReplicatedStorage.Shared.FishModel)
local Data = require(script.Parent.Data)
local State = require(script.Parent.State)
local Remotes = require(script.Parent.Remotes)
local MapBuilder = require(script.Parent.MapBuilder)

type Item = FishLogic.Item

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
}

local BaseService = {}

local plots: { Plot } = {}
local carrying: { [Player]: boolean } = {}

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

local function freeTank(player: Player, profile: Data.Profile): number?
	local slots = State.TankSlots(player, profile)
	for i = 1, slots do
		if not profile.Tanks[tostring(i)] then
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

local function renderTank(plot: Plot, index: number)
	clearModel(plot, index)
	local pad = plot.Info.Pads[index]
	local label = plot.Info.PadLabels[index]
	local owner = plot.Owner
	local take = plot.TakePrompts[index]
	local steal = plot.StealPrompts[index]
	take.Enabled = false
	steal.Enabled = false
	if not owner then
		label.Text = ""
		return
	end
	local profile = Data.Get(owner)
	if not profile then
		return
	end
	local slots = State.TankSlots(owner, profile)
	if index > slots then
		label.Text = "🔒"
		label.TextColor3 = Color3.fromRGB(180, 180, 180)
		return
	end
	local item = profile.Tanks[tostring(index)]
	if not item then
		label.Text = "Empty"
		label.TextColor3 = Color3.fromRGB(200, 200, 200)
		return
	end
	local def = Config.FishById[item.Id]
	local scale = math.min(1, 6.6 / (3 * def.Size))
	local model = FishModel.Build(item.Id, item.M, scale)
	model:PivotTo(pad.CFrame * CFrame.new(0, 4, 0) * CFrame.Angles(0, math.rad(90 * plot.Info.Side), 0))
	model:SetAttribute("Bob", true)
	model.Parent = pad
	plot.Models[index] = model
	local income = FishLogic.Income(item) * State.CashMult(owner, profile)
	label.Text = string.format("%s\n%s/s", FishLogic.DisplayName(item), Format.Cash(income))
	label.TextColor3 = Config.RarityById[def.Rarity].Color
	take.ObjectText = FishLogic.DisplayName(item)
	steal.ObjectText = FishLogic.DisplayName(item)
	take.Enabled = true
	steal.Enabled = true
end

-- Boden und Kanten passend zum Ausbau färben (ohne Besitzer: Holz)
local function applyLook(plot: Plot)
	local profile = if plot.Owner then Data.Get(plot.Owner) else nil
	local look = FishLogic.BaseLook(if profile then FishLogic.TotalUpgrades(profile.Upgrades) else 0)
	for _, entry in plot.LookParts do
		if entry.Part.Name == "Floor" then
			entry.Part.Material = look.Material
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
			renderTank(plot, i)
		end
	end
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
		return false, "Fish not found"
	end
	local slot = freeTank(player, profile)
	if not slot then
		return false, "Aquarium full! Take out a weaker fish first."
	end
	local item = table.remove(profile.Bag, bagIndex) :: Item
	profile.Tanks[tostring(slot)] = item
	renderTank(plot, slot)
	State.MarkDirty(player)
	return true, "Placed " .. FishLogic.DisplayName(item)
end

local function takeToBag(player: Player, index: number)
	local profile = Data.Get(player)
	local plot = plotOf(player)
	if not profile or not plot or plot.Stealing[index] then
		return
	end
	local item = profile.Tanks[tostring(index)]
	if not item then
		return
	end
	if #profile.Bag >= Config.BagSize then
		Remotes.NotifyPlayer(player, "Your bag is full!", RED)
		return
	end
	profile.Tanks[tostring(index)] = nil
	table.insert(profile.Bag, item)
	renderTank(plot, index)
	State.MarkDirty(player)
	Remotes.NotifyPlayer(player, FishLogic.DisplayName(item) .. " moved to your bag")
end

------------------------------------------------------------------------
-- Klauen
------------------------------------------------------------------------
local function attachCarry(thief: Player, item: Item): Model?
	local root = rootOf(thief)
	if not root then
		return nil
	end
	local def = Config.FishById[item.Id]
	local model = FishModel.Build(item.Id, item.M, math.min(1, 5 / (3 * def.Size)))
	FishModel.MakeCarryable(model)
	model.Name = "CarriedFish"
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
		Remotes.NotifyPlayer(thief, "You are already carrying a fish!", RED)
		return
	end
	if isLocked(plot) then
		Remotes.NotifyPlayer(thief, "This base is locked! 🔒", RED)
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
	local item = ownerProfile.Tanks[tostring(index)]
	if not item then
		return
	end
	if not freeTank(thief, thiefProfile) and #thiefProfile.Bag >= Config.BagSize then
		Remotes.NotifyPlayer(thief, "No space in your aquarium or bag!", RED)
		return
	end
	local carried = attachCarry(thief, item)
	if not carried then
		return
	end

	carrying[thief] = true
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
		hum.WalkSpeed = Config.Steal.CarryWalkSpeed - FishLogic.UpgradeBonus(ownerProfile.Upgrades, "Sticky")
	end

	local fishName = FishLogic.DisplayName(item)
	Remotes.NotifyPlayer(owner, "🚨 " .. thief.DisplayName .. " is stealing your " .. fishName .. "! Touch them to get it back!", RED)
	Remotes.NotifyPlayer(thief, "Bring the " .. fishName .. " to your base! 🏃", GOLD)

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
		if ownerRoot and (ownerRoot.Position - thiefRoot.Position).Magnitude <= Config.Steal.CatchDistance then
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
	if carried.Parent then
		carried:Destroy()
	end
	if hum and hum.Parent then
		hum.WalkSpeed = oldSpeed
	end
	plot.Stealing[index] = nil

	if result == "success" and ownerProfile.Tanks[tostring(index)] == item then
		ownerProfile.Tanks[tostring(index)] = nil
		local slot = freeTank(thief, thiefProfile)
		if slot then
			thiefProfile.Tanks[tostring(slot)] = item
			local thiefPlot = plotOf(thief)
			if thiefPlot then
				renderTank(thiefPlot, slot)
			end
		else
			table.insert(thiefProfile.Bag, item)
		end
		thiefProfile.Index[item.Id] = true
		thiefProfile.Steals += 1
		renderTank(plot, index)
		State.MarkDirty(owner)
		State.MarkDirty(thief)
		Remotes.NotifyPlayer(thief, "✅ You stole " .. fishName .. "!", GREEN)
		Remotes.NotifyPlayer(owner, "😭 " .. thief.DisplayName .. " stole your " .. fishName .. "!", RED)
	elseif result ~= "abort" then
		renderTank(plot, index)
		if result == "caught" then
			Remotes.NotifyPlayer(owner, "💪 You got your " .. fishName .. " back!", GREEN)
			Remotes.NotifyPlayer(thief, "❌ Caught! The fish went back.", RED)
		else
			Remotes.NotifyPlayer(thief, "❌ The fish escaped back home.", RED)
		end
	end
end

------------------------------------------------------------------------
-- Abschließen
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
	local profile = Data.Get(player)
	local duration = Config.Steal.LockDuration + (if profile then FishLogic.UpgradeBonus(profile.Upgrades, "Lock") else 0)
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
	Remotes.NotifyPlayer(player, "🔒 Base locked for " .. duration .. "s", GREEN)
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
			plot.Info.SignLabel.Text = player.DisplayName .. "'s Base"
			plot.Info.Model:SetAttribute("OwnerUserId", player.UserId)
			for _, pad in plot.Info.Pads do
				pad:SetAttribute("OwnerUserId", player.UserId)
			end
			setLockVisual(plot)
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
	plot.Info.SignLabel.Text = "Empty Base"
	plot.Info.CollectLabel.Text = ""
	plot.Info.LockLabel.Text = "🔓 LOCK BASE"
	plot.Info.Model:SetAttribute("OwnerUserId", nil)
	for i, pad in plot.Info.Pads do
		pad:SetAttribute("OwnerUserId", nil)
		renderTank(plot, i)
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
function BaseService.ClearTanks(player: Player)
	local profile = Data.Get(player)
	if profile then
		profile.Tanks = {}
	end
	BaseService.Render(player)
end

-- Fügt einen Fisch ins Aquarium (falls Platz) sonst in die Tasche. Gibt "tank"/"bag"/nil zurück.
function BaseService.Store(player: Player, item: Item): string?
	local profile = Data.Get(player)
	if not profile then
		return nil
	end
	if #profile.Bag < Config.BagSize then
		table.insert(profile.Bag, item)
		return "bag"
	end
	local slot = freeTank(player, profile)
	local plot = plotOf(player)
	if slot and plot then
		profile.Tanks[tostring(slot)] = item
		renderTank(plot, slot)
		return "tank"
	end
	return nil
end

function BaseService.IncomeOf(player: Player, profile: Data.Profile): number
	local sum = 0
	local plot = plotOf(player)
	for key, item in profile.Tanks do
		local idx = tonumber(key)
		if not (plot and idx and plot.Stealing[idx]) then
			sum += FishLogic.Income(item)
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
	p.MaxActivationDistance = 9
	p.RequiresLineOfSight = false
	p.Enabled = false
	p.KeyboardKeyCode = if kind == "Take" then Enum.KeyCode.E else Enum.KeyCode.F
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
		}
		plots[i] = plot
		for _, d in info.Model:GetChildren() do
			if d:IsA("BasePart") and (d.Name == "Floor" or d.Name == "Trim") then
				table.insert(plot.LookParts, { Part = d, Color = d.Color })
			end
		end
		for index, pad in info.Pads do
			local take = makePrompt(pad, "Take to bag", "Take", 0)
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
					end
					local now = os.clock()
					if now < plot.LockedUntil then
						plot.Info.LockLabel.Text = "🔒 LOCKED " .. math.ceil(plot.LockedUntil - now) .. "s"
					elseif now < plot.CooldownUntil then
						plot.Info.LockLabel.Text = "⏳ Ready in " .. math.ceil(plot.CooldownUntil - now) .. "s"
					else
						plot.Info.LockLabel.Text = "🔓 LOCK BASE"
					end
					setLockVisual(plot)
				end
			end
		end
	end)
end

return BaseService
