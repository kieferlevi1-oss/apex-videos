--!strict
-- Reine Spiel-Logik ohne Roblox-Instanzen (darum auch außerhalb von Roblox testbar).

local Config = require(script.Parent.Config)

local FishLogic = {}

export type Item = {
	Uid: string,
	Id: string,
	W: number, -- Gewicht in kg
	M: string, -- Mutation oder ""
	Fav: boolean?,
}

export type RollContext = {
	Zone: string,
	Luck: number,
	EventMutation: string?,
	EventMutationChance: number?,
	MutationMult: number?, -- Mutation Lab
	ForcedOdds: { { Rarity: string, Chance: number } }?,
	Season: string?, -- aktives Saison-Event (Winter-Fische möglich)
	WinterOnly: boolean?, -- Frost Bait: wenn möglich garantiert ein Winter-Fisch
}

type Rng = () -> number

-- Wert eines gefangenen Fisches
function FishLogic.Value(item: Item): number
	local def = Config.FishById[item.Id]
	if not def then
		return 0
	end
	local avg = (def.MinW + def.MaxW) / 2
	local sizeFactor = math.clamp(item.W / avg, 0.5, 2.5)
	local mult = 1
	if item.M ~= "" then
		local m = Config.MutationById[item.M]
		if m then
			mult = m.Mult
		end
	end
	return math.floor(def.Value * sizeFactor * mult + 0.5)
end

function FishLogic.Income(item: Item): number
	return FishLogic.Value(item) * Config.IncomeRate
end

------------------------------------------------------------------------
-- Saison-Event
------------------------------------------------------------------------
function FishLogic.SeasonActive(now: number): boolean
	return now >= Config.Season.Starts and now < Config.Season.Ends
end

-- Aktive Saison-Id oder nil
function FishLogic.ActiveSeason(now: number): string?
	return if FishLogic.SeasonActive(now) then Config.Season.Id else nil
end

-- Tür des Adventskalenders offen? (Tür 1 am ersten Tag, danach jeden Tag eine mehr)
function FishLogic.CalendarOpen(door: number, now: number): boolean
	if not FishLogic.SeasonActive(now) or door < 1 or door > #Config.Calendar then
		return false
	end
	return now >= Config.Season.Starts + (door - 1) * 86400
end

-- Sekunden bis zur nächsten Kalendertür (nil = keine mehr)
function FishLogic.NextDoorIn(now: number): number?
	for door = 1, #Config.Calendar do
		local at = Config.Season.Starts + (door - 1) * 86400
		if at > now then
			return if at < Config.Season.Ends then at - now else nil
		end
	end
	return nil
end

-- Schneeflocken für einen Fang. mult = Event * Gamepass
function FishLogic.SnowflakesFor(item: Item, mult: number): number
	local def = Config.FishById[item.Id]
	if not def then
		return 0
	end
	local n = Config.Season.Snowflakes[Config.RarityRank[def.Rarity]] or 1
	if def.Season then
		n *= Config.Season.WinterFishBonus
	end
	if item.M == "Frozen" then
		n *= Config.Season.FrozenBonus
	end
	return math.floor(n * mult + 0.5)
end

-- Gewichtete Seltenheits-Tabelle für eine Zone und ein Glück
function FishLogic.RarityWeights(zoneId: string, luck: number): { { Rarity: string, Weight: number } }
	local available: { [string]: boolean } = {}
	for _, f in Config.Fish do
		if not f.Season and table.find(f.Zones, zoneId) then
			available[f.Rarity] = true
		end
	end
	local out = {}
	for _, r in Config.Rarities do
		if available[r.Id] then
			local w = r.Weight * (math.max(luck, 0.01) ^ r.LuckPower)
			table.insert(out, { Rarity = r.Id, Weight = w })
		end
	end
	return out
end

function FishLogic.RarityChances(zoneId: string, luck: number): { { Rarity: string, Chance: number } }
	local weights = FishLogic.RarityWeights(zoneId, luck)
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

-- season = nil: normale Fische, sonst nur Fische dieser Saison
local function fishOfRarity(rarity: string, zoneId: string?, season: string?): { Config.FishDef }
	local list = {}
	for _, f in Config.Fish do
		if f.Rarity == rarity and f.Season == season and (zoneId == nil or table.find(f.Zones, zoneId)) then
			table.insert(list, f)
		end
	end
	return list
end

-- Würfelt einen Fang. Gibt Fisch-Id, Gewicht und Mutation zurück.
function FishLogic.Roll(ctx: RollContext, rng: Rng): (string, number, string)
	local rarity: string
	local pool: { Config.FishDef }
	local zoneFilter: string? = ctx.Zone
	if ctx.ForcedOdds then
		local entries = {}
		for _, o in ctx.ForcedOdds do
			table.insert(entries, { Rarity = o.Rarity, Weight = o.Chance })
		end
		rarity = pickWeighted(entries, rng)
		-- Mystery Bait darf jeden Fisch dieser Seltenheit geben, egal welche Zone
		zoneFilter = nil
		pool = fishOfRarity(rarity, nil)
	else
		rarity = pickWeighted(FishLogic.RarityWeights(ctx.Zone, ctx.Luck), rng)
		pool = fishOfRarity(rarity, ctx.Zone)
	end
	-- Saison: ein Teil der Fänge wird zum Winter-Fisch derselben Seltenheit
	if ctx.Season then
		local seasonal = fishOfRarity(rarity, zoneFilter, ctx.Season)
		if #seasonal > 0 and (ctx.WinterOnly or rng() < Config.Season.WinterShare) then
			pool = seasonal
		end
	end
	if #pool == 0 then
		pool = fishOfRarity("Common", nil)
	end
	local def = pool[math.clamp(math.floor(rng() * #pool) + 1, 1, #pool)]

	-- Gewicht: meistens klein, selten riesig (rng^2 verschiebt nach unten)
	local t = rng() ^ 2
	local weight = def.MinW + (def.MaxW - def.MinW) * t
	weight = math.floor(weight * 10 + 0.5) / 10

	-- Mutation: Event-Mutation zuerst, dann die normalen von selten zu häufig
	local mutation = ""
	if ctx.EventMutation and ctx.EventMutationChance and rng() < ctx.EventMutationChance then
		mutation = ctx.EventMutation
	else
		for i = #Config.Mutations, 1, -1 do
			local m = Config.Mutations[i]
			local chance = m.Chance * (ctx.MutationMult or 1)
			if ctx.EventMutation == m.Id then
				chance = 0 -- schon oben gewürfelt
			end
			if chance > 0 and rng() < chance then
				mutation = m.Id
				break
			end
		end
	end
	return def.Id, weight, mutation
end

-- Holiday Gift (Robux): Winter-Fisch nach Config.HolidayGiftOdds, egal welche Zone
function FishLogic.RollGift(rng: Rng): (string, number)
	local entries = {}
	for _, o in Config.HolidayGiftOdds do
		table.insert(entries, { Rarity = o.Rarity, Weight = o.Chance })
	end
	local rarity = pickWeighted(entries, rng)
	local pool = fishOfRarity(rarity, nil, Config.Season.Id)
	if #pool == 0 then
		pool = fishOfRarity("Rare", nil, Config.Season.Id)
	end
	local def = pool[math.clamp(math.floor(rng() * #pool) + 1, 1, #pool)]
	local weight = def.MinW + (def.MaxW - def.MinW) * rng() ^ 2
	return def.Id, math.floor(weight * 10 + 0.5) / 10
end

-- Bisschen Schwierigkeit fürs Minispiel
function FishLogic.Difficulty(fishId: string): number
	local def = Config.FishById[fishId]
	if not def then
		return 1
	end
	return Config.RarityById[def.Rarity].Difficulty
end

function FishLogic.RebirthCost(rebirths: number): number
	return Config.Rebirth.BaseCost * (Config.Rebirth.Growth ^ rebirths)
end

function FishLogic.UpgradeLevel(upgrades: { [string]: number }, id: string): number
	return math.clamp(upgrades[id] or 0, 0, Config.UpgradeById[id].Max)
end

function FishLogic.UpgradeCost(upgrade: Config.Upgrade, level: number): number
	return math.floor(upgrade.Cost * (upgrade.Growth ^ level) + 0.5)
end

-- Nötige Spielzeit in Stunden, um von dieser Stufe auf die nächste zu kommen (0 = keine)
function FishLogic.UpgradeHours(upgrade: Config.Upgrade, level: number): number
	return (upgrade.Hours or 0) + (upgrade.HoursStep or 0) * level
end

-- Wirkung einer Verbesserung, z. B. Filter Stufe 3 = 0.3
function FishLogic.UpgradeBonus(upgrades: { [string]: number }, id: string): number
	return FishLogic.UpgradeLevel(upgrades, id) * Config.UpgradeById[id].Step
end

function FishLogic.TotalUpgrades(upgrades: { [string]: number }): number
	local n = 0
	for _, u in Config.Upgrades do
		n += FishLogic.UpgradeLevel(upgrades, u.Id)
	end
	return n
end

-- Aktuelles Aussehen der Basis und das nächste (nil = Maximum)
function FishLogic.BaseLook(total: number): (Config.Look, Config.Look?)
	local index = 1
	for i, look in Config.BaseLooks do
		if total >= look.At then
			index = i
		end
	end
	return Config.BaseLooks[index], Config.BaseLooks[index + 1]
end

-- Fortschritt einer Auszeichnung. data = Profil (Server) oder Spielstand (Client)
function FishLogic.AwardProgress(data: any, award: Config.Award): number
	if award.Stat == "Caught" then
		return data.Caught
	elseif award.Stat == "Steals" then
		return data.Steals
	elseif award.Stat == "Earned" then
		return data.TotalEarned
	elseif award.Stat == "Rebirths" then
		return data.Rebirths
	elseif award.Stat == "Upgrades" then
		return FishLogic.TotalUpgrades(data.Upgrades)
	end
	local n = 0
	if award.Stat == "Species" or award.Stat == "Winter" then
		local winter = award.Stat == "Winter"
		for _, def in Config.Fish do
			if data.Index[def.Id] and (def.Season ~= nil) == winter then
				n += 1
			end
		end
	elseif award.Stat == "Rarity" and award.Rarity then
		local rank = Config.RarityRank[award.Rarity]
		for _, def in Config.Fish do
			if Config.RarityRank[def.Rarity] >= rank then
				n += data.FishCount[def.Id] or 0
			end
		end
	end
	return n
end

function FishLogic.TankSlots(rebirths: number, hasBigAquarium: boolean, tankLevel: number): number
	local extra = math.min(rebirths * Config.Rebirth.ExtraTankPerRebirth, Config.Rebirth.MaxExtraTanks)
	local slots = Config.BaseTanks + extra + (if hasBigAquarium then 5 else 0) + tankLevel
	return math.min(slots, Config.MaxTanks)
end

function FishLogic.DisplayName(item: Item): string
	local def = Config.FishById[item.Id]
	local name = if def then def.Name else item.Id
	if item.M ~= "" then
		return item.M .. " " .. name
	end
	return name
end

return FishLogic
