--!strict
-- Globale Ranglisten (OrderedDataStore) auf Tafeln am Spawn.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Data = require(script.Parent.Data)

local LeaderboardService = {}

type Board = {
	Key: string,
	Title: string,
	Store: OrderedDataStore?,
	Rows: { TextLabel },
	Value: (Data.Profile) -> number,
	Format: (number) -> string,
}

local boards: { Board } = {}
local nameCache: { [number]: string } = {}

local function nameOf(userId: number): string
	if nameCache[userId] then
		return nameCache[userId]
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	local result = if ok and type(name) == "string" then name else "Player"
	nameCache[userId] = result
	return result
end

local function buildGui(part: BasePart, title: string, color: Color3): { TextLabel }
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Right
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Parent = part
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 4)
	list.Parent = gui
	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, 0, 0, 70)
	header.BackgroundColor3 = color
	header.Font = Enum.Font.FredokaOne
	header.TextScaled = true
	header.TextColor3 = Color3.new(1, 1, 1)
	header.Text = title
	header.LayoutOrder = 0
	header.Parent = gui
	local rows = {}
	for i = 1, 10 do
		local row = Instance.new("TextLabel")
		row.Size = UDim2.new(1, 0, 0, 42)
		row.BackgroundTransparency = if i % 2 == 0 then 1 else 0.85
		row.BackgroundColor3 = Color3.new(1, 1, 1)
		row.Font = Enum.Font.GothamBold
		row.TextScaled = true
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextColor3 = if i == 1 then Color3.fromRGB(255, 215, 0) elseif i == 2 then Color3.fromRGB(220, 220, 230) elseif i == 3 then Color3.fromRGB(230, 150, 80) else Color3.new(1, 1, 1)
		row.Text = "  " .. i .. ". ---"
		row.LayoutOrder = i
		row.Parent = gui
		table.insert(rows, row)
	end
	return rows
end

local function storeFor(key: string): OrderedDataStore?
	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(Config.DataStoreName .. "_LB_" .. key)
	end)
	return if ok then store else nil
end

local function refresh()
	for _, board in boards do
		local store = board.Store
		if store then
			-- Werte der Spieler in diesem Server eintragen
			for _, player in Players:GetPlayers() do
				local profile = Data.Get(player)
				if profile and not profile.NoSave then
					local value = math.floor(board.Value(profile))
					pcall(function()
						store:SetAsync(tostring(player.UserId), value)
					end)
				end
			end
			local ok, pages = pcall(function()
				return store:GetSortedAsync(false, 10)
			end)
			if ok and pages then
				local entries = pages:GetCurrentPage()
				for i, row in board.Rows do
					local e = entries[i]
					if e then
						row.Text = string.format("  %d. %s  –  %s", i, nameOf(tonumber(e.key) or 0), board.Format(e.value))
					else
						row.Text = "  " .. i .. ". ---"
					end
				end
			end
		end
	end
end

function LeaderboardService.Init(parts: { [string]: BasePart })
	local defs = {
		{ Key = "Altitude", Title = "🚀 HIGHEST FLIGHT", Color = Color3.fromRGB(60, 120, 255), Value = function(p: Data.Profile)
			return p.BestAltitude
		end, Format = function(n: number)
			return Format.Number(n) .. " m"
		end },
		{ Key = "Earned", Title = "💰 RICHEST STATION", Color = Color3.fromRGB(40, 170, 80), Value = function(p: Data.Profile)
			return p.TotalEarned
		end, Format = Format.Cash },
		{ Key = "Steals", Title = "🦝 MASTER THIEF", Color = Color3.fromRGB(230, 80, 80), Value = function(p: Data.Profile)
			return p.Steals
		end, Format = Format.Number },
		{ Key = "Caught", Title = "🛸 MOST ALIENS CAUGHT", Color = Color3.fromRGB(150, 80, 230), Value = function(p: Data.Profile)
			return p.Caught
		end, Format = Format.Number },
	}
	for _, d in defs do
		local part = parts[d.Key]
		if part then
			table.insert(boards, {
				Key = d.Key,
				Title = d.Title,
				Store = storeFor(d.Key),
				Rows = buildGui(part, d.Title, d.Color),
				Value = d.Value,
				Format = d.Format,
			})
		end
	end
	task.spawn(function()
		task.wait(10)
		while true do
			refresh()
			task.wait(120)
		end
	end)
end

return LeaderboardService
