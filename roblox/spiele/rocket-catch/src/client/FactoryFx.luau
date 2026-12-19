--!strict
-- Optik der Alien-Fabrik: Alien schwebt vom Turm herunter, fährt übers Band
-- und verschwindet am Ende mit "+$..." (verkauft) oder "→ PEN!" (behalten).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local AlienModel = require(ReplicatedStorage.Shared.AlienModel)

local FactoryFx = {}

local VIEW_DISTANCE = 220
local MAX_ACTIVE = 24
local active = 0

local function popText(at: Vector3, text: string, color: Color3)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.CFrame = CFrame.new(at)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(7, 2.2)
	gui.StudsOffset = Vector3.new(0, 2, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 90
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = color
	t.TextStrokeTransparency = 0
	t.Text = text
	t.Parent = gui
	gui.Parent = anchor
	anchor.Parent = Workspace
	local start = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local k = os.clock() - start
		anchor.CFrame = CFrame.new(at + Vector3.new(0, k * 3, 0))
		t.TextTransparency = math.clamp((k - 0.8) / 0.6, 0, 1)
		t.TextStrokeTransparency = t.TextTransparency
		if k > 1.4 then
			conn:Disconnect()
			anchor:Destroy()
		end
	end)
end

local function play(plotIndex: number, towerId: string, alienId: string, w: number, mutation: string, kept: boolean, text: string)
	local map = Workspace:FindFirstChild("Map")
	local plot = if map then map:FindFirstChild("Plot" .. plotIndex) else nil
	local folder = if plot then plot:FindFirstChild("FactoryMachines") else nil
	local tower = if folder then folder:FindFirstChild(towerId) else nil
	if not folder or not tower then
		return
	end
	local dish = tower:FindFirstChild("Dish") :: BasePart?
	local drop = tower:FindFirstChild("Drop") :: BasePart?
	if not dish or not drop then
		return
	end
	local camera = Workspace.CurrentCamera
	if (camera.CFrame.Position - drop.Position).Magnitude > VIEW_DISTANCE or active >= MAX_ACTIVE then
		return
	end
	local def = Config.AlienById[alienId]
	if not def then
		return
	end
	local belt = folder:FindFirstChild("belt")
	local beltEnd = if belt then belt:FindFirstChild("BeltEnd") :: BasePart? else nil
	local size = Config.Sizes[w] or Config.Sizes[Config.NormalSize]
	local model = AlienModel.Build(alienId, mutation, 0.55 / def.Size * size.Scale)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	model.Parent = Workspace
	active += 1

	-- Strecke: Schüssel -> Band -> Bandende (ohne Band: kurz liegen bleiben)
	local points = { dish.Position + Vector3.new(0, 1, 0), drop.Position }
	local times = { 1.1 }
	if beltEnd then
		table.insert(points, beltEnd.Position)
		table.insert(times, (beltEnd.Position - drop.Position).Magnitude / 12)
	else
		table.insert(points, drop.Position)
		table.insert(times, 0.6)
	end
	local seg = 1
	local segStart = os.clock()
	local spin = math.random() * 6
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local k = math.clamp((os.clock() - segStart) / times[seg], 0, 1)
		local a, b = points[seg], points[seg + 1]
		local pos = a:Lerp(b, if seg == 1 then 1 - (1 - k) ^ 2 else k)
		model:PivotTo(CFrame.new(pos + Vector3.new(0, 0.9, 0)) * CFrame.Angles(0, spin + os.clock() * (if seg == 1 then 4 else 0.5), 0))
		if k >= 1 then
			seg += 1
			segStart = os.clock()
			if seg > #times then
				conn:Disconnect()
				local rarity = Config.RarityById[def.Rarity]
				popText(b, text, if kept then rarity.Color else Color3.fromRGB(140, 255, 140))
				model:Destroy()
				active -= 1
			end
		end
	end)
end

function FactoryFx.Init()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local event = remotes:WaitForChild("FactoryItem") :: RemoteEvent
	event.OnClientEvent:Connect(function(plotIndex: any, towerId: any, alienId: any, w: any, mutation: any, kept: any, text: any)
		if type(plotIndex) == "number" and type(towerId) == "string" and type(alienId) == "string" then
			play(plotIndex, towerId, alienId, if type(w) == "number" then w else Config.NormalSize, if type(mutation) == "string" then mutation else "", kept == true, tostring(text))
		end
	end)
end

return FactoryFx
