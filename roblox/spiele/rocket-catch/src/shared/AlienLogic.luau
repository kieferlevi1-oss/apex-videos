--!strict
-- Reine Spiel-Logik ohne Roblox-Instanzen (darum auch außerhalb von Roblox testbar).

local Config = require(script.Parent.Config)

local AlienLogic = {}

export type Item = {
	Uid: string,
	Id: string,
	W: number, -- Größen-Index in Config.Sizes (1 = Mini ... 6 = Titan)
	M: string, -- Mutation oder ""
	Fav: boolean?,
}

export type RollContext = {
	Zone: string,
	Luck: number,
	EventMutation: string?,
	EventMutationChance: number?,
	ForcedMutation: string?, -- z. B. Golden Sky: jede Wolken-Alien ist Gold
	SeasonMutation: string?,
	SeasonMutationChance: number?,
	TomBoost: number?,
	ForcedRarity: string?, -- erster Fang: garantiert Rare
	Factory: boolean?, -- Wurf aus der Alien-Fabrik (Fabrik-Aliens möglich)
	MutationMult: number?, -- Mutations-Scanner / Galaxy Core
}

-- Ein Alien, das beim Flug in der Luft schwebt (vom Server vorab gewürfelt)
export type Spawn = {
	Id: string,
	W: number,
	M: string,
	Alt: number, -- Höhe
	X: number, -- seitlicher Versatz in der Flugbahn
	Z: number,
}

export type FlightStats = {
	Climb: number,
	Side: number,
	Fuel: number,
	Beam: number,
	HitLoss: number,
	MaxAlt: number,
}

type Rng = () -> number

------------------------------------------------------------------------
-- Werte
------------------------------------------------------------------------
function AlienLogic.SizeOf(item: Item): Config.Size
	return Config.Sizes[math.clamp(math.floor(item.W), 1, #Config.Sizes)]
end

function AlienLogic.Value(item: Item): number
	local def = Config.AlienById[item.Id]
	if not def then
		return 0
	end
	local mult = AlienLogic.SizeOf(item).Mult
	if item.M ~= "" then
		local m = Config.MutationById[item.M]
		if m then
			mult *= m.Mult
		end
	end
	return math.floor(def.Value * mult + 0.5)
end

function AlienLogic.Income(item: Item): number
	return AlienLogic.Value(item) * Config.IncomeRate
end

function AlienLogic.DisplayName(item: Item): string
	local def = Config.AlienById[item.Id]
	local name = if def then def.Name else item.Id
	if item.M ~= "" then
		name = item.M .. " " .. name
	end
	local size = AlienLogic.SizeOf(item).Id
	if size ~= "" then
		name = size .. " " .. name
	end
	return name
end

------------------------------------------------------------------------
-- Zonen und Höhe
------------------------------------------------------------------------
function AlienLogic.OpenZones(): { Config.Zone }
	local out = {}
	for _, z in Config.Zones do
		if z.Enabled then
			table.insert(out, z)
		end
	end
	return out
end

-- Höchste erreichbare Höhe = Obergrenze der höchsten offenen Zone
function AlienLogic.MaxAltitude(): number
	local top = 0
	for _, z in Config.Zones do
		if z.Enabled then
			top = math.max(top, z.To)
		end
	end
	return top
end

function AlienLogic.ZoneAt(alt: number): Config.Zone
	local found = Config.Zones[1]
	for _, z in Config.Zones do
		if alt >= z.From then
			found = z
		end
	end
	return found
end

function AlienLogic.ActiveSeason(now: number): typeof(Config.Seasons[1])?
	for _, s in Config.Seasons do
		if now >= s.Starts and now < s.Ends then
			return s
		end
	end
	return nil
end

------------------------------------------------------------------------
-- Würfeln
------------------------------------------------------------------------
local function aliensOf(rarity: string, zoneId: string?, factory: boolean?): { Config.AlienDef }
	local list = {}
	for _, a in Config.Aliens do
		if a.Rarity == rarity and (zoneId == nil or a.Zone == zoneId) and (factory or not a.Factory) then
			table.insert(list, a)
		end
	end
	return list
end

-- Gewichtete Seltenheits-Tabelle für eine Zone. Nur Seltenheiten, die es dort gibt.
function AlienLogic.RarityWeights(zoneId: string, luck: number, tomBoost: number?, factory: boolean?): { { Rarity: string, Weight: number } }
	local available: { [string]: boolean } = {}
	for _, a in Config.Aliens do
		if a.Zone == zoneId and (factory or not a.Factory) then
			available[a.Rarity] = true
		end
	end
	local out = {}
	for _, r in Config.Rarities do
		if available[r.Id] then
			local w = r.Weight * (math.max(luck, 0.01) ^ r.LuckPower)
			if r.Id == "TOM" and tomBoost then
				w *= tomBoost
			end
			table.insert(out, { Rarity = r.Id, Weight = w })
		end
	end
	return out
end

function AlienLogic.RarityChances(zoneId: string, luck: number): { { Rarity: string, Chance: number } }
	local weights = AlienLogic.RarityWeights(zoneId, luck)
	local total = 0
	for _, e in weights do
		total += e.Weight
	end
	local out = {}
	for _, e in weights do
		table.insert(out, { Rarity = e.Rarity, Chance = e.Weight / total })
	end
	return out
end

local function pickWeighted(entries: { { Rarity: string, Weight: number } }, rng: Rng): string
	local total = 0
	for _, e in entries do
		total += e.Weight
	end
	local roll = rng() * total
	for _, e in entries do
		roll -= e.Weight
		if roll <= 0 then
			return e.Rarity
		end
	end
	return entries[#entries].Rarity
end

-- Größe: Glück macht große Exemplare etwas häufiger (Wurzel, damit es nicht explodiert)
function AlienLogic.RollSize(luck: number, rng: Rng): number
	local boost = math.max(luck, 1) ^ 0.5
	local total = 0
	local weights = {}
	for i, s in Config.Sizes do
		local w = if i > Config.NormalSize then s.Chance * boost else s.Chance
		weights[i] = w
		total += w
	end
	local roll = rng() * total
	for i, w in weights do
		roll -= w
		if roll <= 0 then
			return i
		end
	end
	return Config.NormalSize
end

function AlienLogic.RollMutation(ctx: RollContext, rng: Rng): string
	if ctx.ForcedMutation then
		return ctx.ForcedMutation
	end
	if ctx.SeasonMutation and ctx.SeasonMutationChance and rng() < ctx.SeasonMutationChance then
		return ctx.SeasonMutation
	end
	if ctx.EventMutation and ctx.EventMutationChance and rng() < ctx.EventMutationChance then
		return ctx.EventMutation
	end
	-- Von selten zu häufig, damit seltene Mutationen nicht von häufigen verdeckt werden
	for i = #Config.Mutations, 1, -1 do
		local m = Config.Mutations[i]
		if m.Chance > 0 and (m.Zone == nil or m.Zone == ctx.Zone) and rng() < m.Chance * (ctx.MutationMult or 1) then
			return m.Id
		end
	end
	return ""
end

-- Würfelt ein Alien. Gibt Id, Größen-Index und Mutation zurück.
function AlienLogic.Roll(ctx: RollContext, rng: Rng): (string, number, string)
	local rarity = ctx.ForcedRarity or pickWeighted(AlienLogic.RarityWeights(ctx.Zone, ctx.Luck, ctx.TomBoost, ctx.Factory), rng)
	local pool = aliensOf(rarity, ctx.Zone, ctx.Factory)
	if #pool == 0 then
		pool = aliensOf(rarity, nil)
	end
	if #pool == 0 then
		pool = aliensOf("Common", "Clouds")
	end
	local def = pool[math.clamp(math.floor(rng() * #pool) + 1, 1, #pool)]
	local size = AlienLogic.RollSize(ctx.Luck, rng)
	local mutation = AlienLogic.RollMutation(ctx, rng)
	return def.Id, size, mutation
end

-- Alien-Kapsel (Spielgeld/Codes): Seltenheit nach CapsuleOdds, aus offenen Zonen
function AlienLogic.RollCapsule(rng: Rng): (string, number)
	local entries = {}
	for _, o in Config.CapsuleOdds do
		table.insert(entries, { Rarity = o.Rarity, Weight = o.Chance })
	end
	local rarity = pickWeighted(entries, rng)
	local pool = {}
	for _, a in Config.Aliens do
		if a.Rarity == rarity and Config.ZoneById[a.Zone].Enabled and not a.Factory then
			table.insert(pool, a)
		end
	end
	if #pool == 0 then
		pool = aliensOf("Rare", "Clouds")
	end
	local def = pool[math.clamp(math.floor(rng() * #pool) + 1, 1, #pool)]
	return def.Id, AlienLogic.RollSize(1, rng)
end

-- Plant alle Aliens eines Flugs vorab (Server). ctxFor(zoneId) liefert den Würfel-Kontext.
-- firstFlight = true: ganz unten, genau vor der Rakete, wartet garantiert ein Rare.
function AlienLogic.PlanFlight(ctxFor: (string) -> RollContext, maxAlt: number, firstFlight: boolean, rng: Rng): { Spawn }
	local f = Config.Flight
	local out: { Spawn } = {}
	if firstFlight then
		local ctx = table.clone(ctxFor("Clouds"))
		ctx.ForcedRarity = "Rare"
		local id, w, m = AlienLogic.Roll(ctx, rng)
		table.insert(out, { Id = id, W = math.max(w, Config.NormalSize), M = m, Alt = 45, X = 0, Z = 0 })
	end
	local alt = 70
	while alt < maxAlt do
		local zone = AlienLogic.ZoneAt(alt)
		if not zone.Enabled then
			break
		end
		local ctx = ctxFor(zone.Id)
		for _ = 1, f.AliensPerRow do
			local id, w, m = AlienLogic.Roll(ctx, rng)
			local x = (rng() * 2 - 1) * (f.LaneRadius - 4)
			local z = (rng() * 2 - 1) * (f.LaneRadius - 4) * 0.4
			table.insert(out, { Id = id, W = w, M = m, Alt = math.floor(alt + rng() * f.AlienSpacing * 0.5), X = math.floor(x * 10) / 10, Z = math.floor(z * 10) / 10 })
		end
		alt += f.AlienSpacing
	end
	return out
end

function AlienLogic.Difficulty(alienId: string): number
	local def = Config.AlienById[alienId]
	if not def then
		return 1
	end
	return Config.RarityById[def.Rarity].Difficulty
end

-- Braucht dieses Alien das Timing-Minispiel?
function AlienLogic.NeedsMinigame(alienId: string): boolean
	local def = Config.AlienById[alienId]
	return def ~= nil and Config.RarityRank[def.Rarity] >= Config.Flight.MinigameFromRank
end

------------------------------------------------------------------------
-- Rakete und Bauteile
------------------------------------------------------------------------
function AlienLogic.PartLevel(parts: { [string]: number }, id: string): number
	local def = Config.PartById[id]
	if not def then
		return 0
	end
	return math.clamp(math.floor(parts[id] or 0), 0, def.Max)
end

function AlienLogic.PartCost(id: string, level: number): number
	local def = Config.PartById[id]
	return math.floor(def.Cost * (def.Growth ^ level) + 0.5)
end

function AlienLogic.PartBonus(parts: { [string]: number }, id: string): number
	return AlienLogic.PartLevel(parts, id) * Config.PartById[id].Step
end

function AlienLogic.TotalParts(parts: { [string]: number }): number
	local n = 0
	for _, p in Config.Parts do
		n += AlienLogic.PartLevel(parts, p.Id)
	end
	return n
end

-- Werte für einen Flug. rocketId = ausgerüstete Rakete.
function AlienLogic.FlightStats(parts: { [string]: number }, rocketId: string, turbo: boolean, autoCatch: boolean): FlightStats
	local f = Config.Flight
	local rocket = Config.RocketById[rocketId] or Config.RocketById.starter
	local climb = f.ClimbSpeed * (1 + AlienLogic.PartBonus(parts, "Engine")) * rocket.Speed
	if turbo then
		climb *= Config.Luck.TurboEngine
	end
	local beam = f.BeamRange + AlienLogic.PartBonus(parts, "Beam")
	if autoCatch then
		beam += Config.Luck.AutoCatchRange
	end
	return {
		Climb = climb,
		Side = f.SideSpeed * (1 + AlienLogic.PartBonus(parts, "Steering")) * rocket.Speed,
		Fuel = math.min(f.BaseFuel + AlienLogic.PartBonus(parts, "Tank"), f.MaxFuel),
		Beam = beam,
		HitLoss = f.HitFuelLoss * math.max(0.2, 1 - AlienLogic.PartBonus(parts, "Hull")),
		MaxAlt = AlienLogic.MaxAltitude(),
	}
end

-- Größte Höhe, die mit diesen Werten physikalisch möglich ist (Server-Plausibilität)
function AlienLogic.ReachableAltitude(stats: FlightStats, elapsed: number): number
	local f = Config.Flight
	local t = math.min(elapsed, stats.Fuel + f.RingFuel * 30) -- Ringe verlängern den Flug ein bisschen
	return math.min(stats.MaxAlt, t * stats.Climb * f.RingBoost + 60)
end

------------------------------------------------------------------------
-- Station
------------------------------------------------------------------------
function AlienLogic.PenCost(built: number): number
	return math.floor(Config.Pens.Cost * (Config.Pens.Growth ^ built) + 0.5)
end

function AlienLogic.PenSlots(built: number, hasPass: boolean): number
	local slots = Config.Pens.Start + math.clamp(built, 0, Config.Pens.Buildable) + (if hasPass then Config.Pens.PassBonus else 0)
	return math.min(slots, Config.MaxPens)
end

function AlienLogic.BaseLook(built: number): (Config.Look, Config.Look?)
	local index = 1
	for i, look in Config.BaseLooks do
		if built >= look.At then
			index = i
		end
	end
	return Config.BaseLooks[index], Config.BaseLooks[index + 1]
end

function AlienLogic.RebirthCost(rebirths: number): number
	return Config.Rebirth.BaseCost * (Config.Rebirth.Growth ^ rebirths)
end

------------------------------------------------------------------------
-- Alien-Fabrik. factory = { [machineId]: Stufe } (0/nil = nicht gebaut)
------------------------------------------------------------------------
function AlienLogic.MachineLevel(factory: { [string]: number }, id: string): number
	return factory[id] or 0
end

function AlienLogic.MachinesBuilt(factory: { [string]: number }): number
	local n = 0
	for _, m in Config.Factory.Machines do
		if (factory[m.Id] or 0) > 0 then
			n += 1
		end
	end
	return n
end

-- Nächste Maschine, die gebaut werden kann (feste Reihenfolge), oder nil
function AlienLogic.NextMachine(factory: { [string]: number }): Config.Machine?
	for _, m in Config.Factory.Machines do
		if (factory[m.Id] or 0) <= 0 then
			return m
		end
	end
	return nil
end

-- Preis für die nächste Stufe (Stufe 0 -> 1 = Bauen)
function AlienLogic.MachineCost(id: string, level: number): number
	local m = Config.MachineById[id]
	if level <= 0 then
		return m.Cost
	end
	local f = Config.Factory
	return math.floor(m.Cost * f.UpgradeFactor * f.UpgradeGrowth ^ (level - 1))
end

-- Sekunden pro Alien für einen Turm
function AlienLogic.TowerInterval(factory: { [string]: number }, id: string): number
	local m = Config.MachineById[id]
	local f = Config.Factory
	local level = factory[id] or 0
	local speed = (1 + f.TurboPerLevel * (factory.turbo or 0)) * (if (factory.belt or 0) > 0 then f.BeltSpeed else 1)
	return (m.Interval or 10) * (1 - f.TowerSpeedPerLevel) ^ math.max(level - 1, 0) / speed
end

function AlienLogic.FactoryLuck(factory: { [string]: number }): number
	local f = Config.Factory
	return f.Luck * (1 + f.LabPerLevel * (factory.lab or 0)) * (1 + f.CoreLuckPerLevel * (factory.core or 0))
end

function AlienLogic.FactoryMutationMult(factory: { [string]: number }): number
	local f = Config.Factory
	return (1 + f.ScannerPerLevel * (factory.scanner or 0)) * (1 + f.CoreMutationPerLevel * (factory.core or 0))
end

function AlienLogic.FactorySellMult(factory: { [string]: number }): number
	local f = Config.Factory
	return f.SellMult * (1 + f.PackerPerLevel * (factory.packer or 0))
end

-- Ab welcher Seltenheit (Rang) ein Fabrik-Alien behalten statt verkauft wird
function AlienLogic.FactoryKeepRank(factory: { [string]: number }): number
	local sorter = factory.sorter or 0
	if sorter >= 2 then
		return 2
	elseif sorter >= 1 then
		return 3
	end
	return Config.Factory.KeepRank
end

------------------------------------------------------------------------
-- Auszeichnungen. data = Profil (Server) oder Spielstand (Client)
------------------------------------------------------------------------
function AlienLogic.AwardProgress(data: any, award: Config.Award): number
	if award.Stat == "Caught" then
		return data.Caught
	elseif award.Stat == "Steals" then
		return data.Steals
	elseif award.Stat == "Earned" then
		return data.TotalEarned
	elseif award.Stat == "Rebirths" then
		return data.Rebirths
	elseif award.Stat == "Altitude" then
		return data.BestAltitude
	elseif award.Stat == "Built" then
		return data.PensBuilt
	elseif award.Stat == "Factory" then
		return AlienLogic.MachinesBuilt(data.Factory or {})
	end
	local n = 0
	if award.Stat == "Species" then
		for _, def in Config.Aliens do
			if data.Index[def.Id] then
				n += 1
			end
		end
	elseif award.Stat == "Zone" and award.Rarity then
		for _, def in Config.Aliens do
			if def.Zone == award.Rarity and data.Index[def.Id] then
				n += 1
			end
		end
	elseif award.Stat == "Rarity" and award.Rarity then
		local rank = Config.RarityRank[award.Rarity]
		for _, def in Config.Aliens do
			if Config.RarityRank[def.Rarity] >= rank then
				n += data.AlienCount[def.Id] or 0
			end
		end
	end
	return n
end

return AlienLogic
