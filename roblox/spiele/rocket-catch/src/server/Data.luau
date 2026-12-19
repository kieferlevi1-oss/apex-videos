--!strict
-- Spielerdaten mit DataStoreService.
-- Schlägt das Laden fehl, wird in dieser Sitzung NICHT gespeichert,
-- damit nie gute Daten mit leeren überschrieben werden.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local AlienLogic = require(ReplicatedStorage.Shared.AlienLogic)

type Item = AlienLogic.Item

export type Profile = {
	Cash: number,
	TotalEarned: number,
	Stored: number,
	Rebirths: number,
	Bag: { Item },
	Pens: { [string]: Item },
	Rockets: { [string]: boolean },
	Rocket: string,
	Index: { [string]: boolean },
	Codes: { [string]: boolean },
	DailyDay: number,
	DailyStreak: number,
	Receipts: { string },
	MysteryCapsule: number,
	FuelRefill: number, -- nächster Flug mit vollem Tank + Boost
	LuckUntil: number,
	Caught: number,
	ReferredBy: number,
	ReferralsClaimed: number,
	LastSeen: number,
	TutorialDone: boolean,
	NextUid: number,
	Steals: number,
	PlaySeconds: number, -- gesamte Spielzeit über alle Sitzungen
	AlienCount: { [string]: number }, -- Fänge pro Alien-Art
	AlienBest: { [string]: number }, -- größte Größe pro Alien-Art
	Awards: { [string]: boolean }, -- abgeholte Auszeichnungen
	Parts: { [string]: number }, -- Raketen-Bauteile (Werkbank)
	PensBuilt: number, -- per Bau-Knopf gebaute Gehege
	Factory: { [string]: number }, -- Alien-Fabrik: Maschinen-Stufen
	FactoryMade: number, -- Aliens aus der Fabrik insgesamt
	BestAltitude: number,
	Flights: number,
	StarterSeenAt: number, -- wann das Starter-Angebot zuerst gezeigt wurde
	NoSave: boolean?,
}

local Data = {}

local profiles: { [Player]: Profile } = {}

local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DataStoreName)
	end)
	if ok then
		store = result
	else
		warn("[Data] DataStore nicht verfügbar (in Studio: Game Settings > Security > API Services erlauben):", result)
	end
end

local function newProfile(): Profile
	return {
		Cash = Config.StartCash,
		TotalEarned = 0,
		Stored = 0,
		Rebirths = 0,
		Bag = {},
		Pens = {},
		Rockets = { starter = true },
		Rocket = "starter",
		Index = {},
		Codes = {},
		DailyDay = 0,
		DailyStreak = 0,
		Receipts = {},
		MysteryCapsule = 0,
		FuelRefill = 0,
		LuckUntil = 0,
		Caught = 0,
		ReferredBy = 0,
		ReferralsClaimed = 0,
		LastSeen = 0,
		TutorialDone = false,
		NextUid = 1,
		Steals = 0,
		PlaySeconds = 0,
		AlienCount = {},
		AlienBest = {},
		Awards = {},
		Parts = {},
		PensBuilt = 0,
		Factory = {},
		FactoryMade = 0,
		BestAltitude = 0,
		Flights = 0,
		StarterSeenAt = 0,
	}
end

local function validItem(x: any): Item?
	if type(x) ~= "table" then
		return nil
	end
	if type(x.Id) ~= "string" or not Config.AlienById[x.Id] then
		return nil
	end
	if type(x.W) ~= "number" or x.W ~= x.W then
		return nil
	end
	local m = if type(x.M) == "string" and (x.M == "" or Config.MutationById[x.M]) then x.M else ""
	return {
		Uid = if type(x.Uid) == "string" then x.Uid else tostring(math.random(1, 1e9)),
		Id = x.Id,
		W = math.clamp(math.floor(x.W), 1, #Config.Sizes),
		M = m,
		Fav = x.Fav == true,
	}
end

local NUMBER_FIELDS = {
	"Cash",
	"TotalEarned",
	"Stored",
	"Rebirths",
	"DailyDay",
	"DailyStreak",
	"MysteryCapsule",
	"FuelRefill",
	"LuckUntil",
	"Caught",
	"ReferredBy",
	"ReferralsClaimed",
	"LastSeen",
	"NextUid",
	"Steals",
	"PlaySeconds",
	"PensBuilt",
	"FactoryMade",
	"BestAltitude",
	"Flights",
	"StarterSeenAt",
}

local function reconcile(saved: any): Profile
	local p = newProfile()
	if type(saved) ~= "table" then
		return p
	end
	local pAny = p :: any
	for _, key in NUMBER_FIELDS do
		if type(saved[key]) == "number" and saved[key] == saved[key] then
			pAny[key] = saved[key]
		end
	end
	if type(saved.TutorialDone) == "boolean" then
		p.TutorialDone = saved.TutorialDone
	end
	if type(saved.Rocket) == "string" and Config.RocketById[saved.Rocket] then
		p.Rocket = saved.Rocket
	end
	for _, field in { "Rockets", "Index", "Codes", "Awards" } do
		if type(saved[field]) == "table" then
			for k, v in saved[field] do
				if type(k) == "string" and v == true then
					pAny[field][k] = true
				end
			end
		end
	end
	for _, field in { "AlienCount", "AlienBest", "Parts", "Factory" } do
		if type(saved[field]) == "table" then
			for k, v in saved[field] do
				if type(k) == "string" and type(v) == "number" and v == v then
					pAny[field][k] = v
				end
			end
		end
	end
	if type(saved.Bag) == "table" then
		for _, raw in saved.Bag do
			local item = validItem(raw)
			-- +20 Puffer: Robux-Geschenke dürfen die Tasche überfüllen und gehen nie verloren
			if item and #p.Bag < Config.BagSize + 20 then
				table.insert(p.Bag, item)
			end
		end
	end
	if type(saved.Pens) == "table" then
		for key, raw in saved.Pens do
			local index = tonumber(key)
			local item = validItem(raw)
			if index and item and index >= 1 and index <= Config.MaxPens then
				p.Pens[tostring(index)] = item
			end
		end
	end
	if type(saved.Receipts) == "table" then
		for _, r in saved.Receipts do
			if type(r) == "string" then
				table.insert(p.Receipts, r)
			end
		end
	end
	if not p.Rockets[p.Rocket] then
		p.Rocket = "starter"
	end
	return p
end

local function keyFor(userId: number): string
	return "p_" .. userId
end

function Data.Load(player: Player): Profile
	if not store then
		local p = newProfile()
		p.NoSave = true
		profiles[player] = p
		return p
	end
	local activeStore = store :: DataStore
	local saved: any = nil
	local success = false
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return activeStore:GetAsync(keyFor(player.UserId))
		end)
		if ok then
			saved = result
			success = true
			break
		end
		warn(string.format("[Data] Laden fehlgeschlagen (Versuch %d): %s", attempt, tostring(result)))
		task.wait(attempt * 2)
	end
	local profile = reconcile(saved)
	profile.NoSave = not success
	profiles[player] = profile
	return profile
end

function Data.IsNew(profile: Profile): boolean
	return profile.LastSeen == 0
end

function Data.Get(player: Player): Profile?
	return profiles[player]
end

function Data.All(): { [Player]: Profile }
	return profiles
end

function Data.Save(player: Player)
	local profile = profiles[player]
	if not profile or profile.NoSave or not store then
		return
	end
	profile.LastSeen = os.time()
	local activeStore = store :: DataStore
	local payload = table.clone(profile) :: any
	payload.NoSave = nil
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			activeStore:SetAsync(keyFor(player.UserId), payload, { player.UserId })
		end)
		if ok then
			return
		end
		warn(string.format("[Data] Speichern fehlgeschlagen (Versuch %d): %s", attempt, tostring(err)))
		task.wait(attempt)
	end
end

function Data.Release(player: Player)
	Data.Save(player)
	profiles[player] = nil
end

function Data.NewUid(profile: Profile): string
	local uid = tostring(profile.NextUid)
	profile.NextUid += 1
	return uid
end

function Data.AddReceipt(profile: Profile, id: string)
	table.insert(profile.Receipts, id)
	while #profile.Receipts > 60 do
		table.remove(profile.Receipts, 1)
	end
end

function Data.HasReceipt(profile: Profile, id: string): boolean
	return table.find(profile.Receipts, id) ~= nil
end

-- Alle 2 Minuten automatisch speichern
task.spawn(function()
	while true do
		task.wait(120)
		for _, player in Players:GetPlayers() do
			task.spawn(Data.Save, player)
		end
	end
end)

game:BindToClose(function()
	local pending = 0
	for _, player in Players:GetPlayers() do
		pending += 1
		task.spawn(function()
			Data.Save(player)
			pending -= 1
		end)
	end
	local start = os.clock()
	while pending > 0 and os.clock() - start < 25 do
		task.wait(0.2)
	end
end)

return Data
