--!nocheck
-- Logik-Tests für Rocket Catch. Wird von tools/tests/logic.luau geladen (loadModule kommt von dort).
-- Gibt die Anzahl der Fehler zurück.

local Config = loadModule("Config")
local Format = loadModule("Format")
local AlienLogic = loadModule("AlienLogic")
local AlienShapes = loadModule("AlienShapes")

local failures = 0
local function check(cond, msg)
	if cond then
		print("  ok   " .. msg)
	else
		failures += 1
		print("  FAIL " .. msg)
	end
end

math.randomseed(4242)
local function rng()
	return math.random()
end

print("Format")
check(Format.Number(1000) == "1K", "1000 -> 1K")
check(Format.Cash(1.5) == "$1.5", "$1.5")

print("Config")
local perZone = {}
for _, a in Config.Aliens do
	check(Config.RarityById[a.Rarity] ~= nil, "Seltenheit existiert: " .. a.Id)
	check(Config.ZoneById[a.Zone] ~= nil, "Zone existiert: " .. a.Id)
	check(AlienShapes.List[a.Shape] ~= nil, "Form existiert: " .. a.Id .. " (" .. a.Shape .. ")")
	perZone[a.Zone] = (perZone[a.Zone] or 0) + 1
end
check(perZone.Clouds == 23, "23 Aliens in Cloud Kingdom (20 + 3 Fabrik)")
check(perZone.Stratosphere == 23, "23 Aliens in der Stratosphäre (20 + 3 Fabrik)")
check(perZone.Orbit == 23, "23 Aliens im Junkyard Orbit (20 + 3 Fabrik)")
check(Config.AlienById.tom and Config.AlienById.tom.Rarity == "TOM", "TOM ist eigene Seltenheit")
check(not Config.ZoneById.BlackHole.Enabled, "Schwarzes Loch (TOM) kommt erst mit Update")
check(Config.OpenAlienCount == 69, "69 Aliens in offenen Zonen")
local sizeSum = 0
for _, sz in Config.Sizes do
	sizeSum += sz.Chance
end
check(math.abs(sizeSum - 1) < 1e-9, "Größen-Chancen ergeben 100 %")
check(Config.Sizes[#Config.Sizes].Id == "Titan", "Größte Größe heißt Titan")
for code, r in Config.Codes do
	check(code == string.upper(code), "Code groß geschrieben: " .. code)
	if r.Rocket then
		check(Config.RocketById[r.Rocket] ~= nil, "Code-Rakete existiert: " .. code)
	end
end
check(Config.Codes.REELTHIEVES == nil, "Kein Cross-Promo-Code")
for _, p in Config.GamePasses do
	check(Config.ProductIds.GamePasses[p.Key] ~= nil, "Pass-ID-Feld: " .. p.Key)
end
for _, p in Config.DevProducts do
	check(Config.ProductIds.DevProducts[p.Key] ~= nil, "Produkt-ID-Feld: " .. p.Key)
end
for key in Config.ProductIds.GamePasses do
	local found = false
	for _, p in Config.GamePasses do
		found = found or p.Key == key
	end
	check(found, "ID-Feld hat einen Pass: " .. key)
end
local capsuleSum = 0
for _, o in Config.CapsuleOdds do
	capsuleSum += o.Chance
end
check(math.abs(capsuleSum - 1) < 1e-9, "Kapsel-Quoten ergeben 100 %")
check(Config.AlienById[Config.StarterPack.AlienId] ~= nil, "Starter-Pack-Alien existiert (fest, kein Zufall)")
for _, id in Config.GarageRockets do
	check(Config.RocketById[id] and Config.RocketById[id].Source == "GamePass", "Garage-Rakete: " .. id)
end
for _, r in Config.Rockets do
	check(r.Luck <= 1.1 and r.Speed <= 1.1, "Rakete nur leichter Boost: " .. r.Id)
end
for _, award in Config.Awards do
	if award.Reward.Rocket then
		check(Config.RocketById[award.Reward.Rocket] ~= nil, "Award-Rakete existiert: " .. award.Id)
	end
end
for _, s in Config.Seasons do
	check(Config.MutationById[s.Mutation] ~= nil and s.Starts < s.Ends, "Saison ok: " .. s.Id)
end
for _, e in Config.Events.List do
	if e.ForcedMutation then
		check(Config.MutationById[e.ForcedMutation.Mutation] ~= nil, "Event-Mutation existiert: " .. e.Id)
	end
	if e.Mutation then
		check(Config.MutationById[e.Mutation] ~= nil, "Event-Mutation existiert: " .. e.Id)
	end
end
for key in pairs(Config.Tutorial) do
	check(type(Config.Tutorial[key]) == "string", "Zorp-Satz: " .. key)
end

print("Würfeln")
for _, zone in { "Clouds", "Stratosphere" } do
	local counts = {}
	local N = 100000
	for _ = 1, N do
		local id, w, m = AlienLogic.Roll({ Zone = zone, Luck = 1 }, rng)
		local def = Config.AlienById[id]
		assert(def, "unbekanntes Alien " .. tostring(id))
		assert(def.Zone == zone, "Alien nicht in Zone: " .. id)
		assert(Config.Sizes[w], "Größe ungültig")
		assert(m == "" or Config.MutationById[m], "Mutation unbekannt")
		assert(m ~= "Shadow", "Shadow nur im Schwarzen Loch")
		counts[def.Rarity] = (counts[def.Rarity] or 0) + 1
	end
	local line = {}
	for _, r in Config.Rarities do
		table.insert(line, string.format("%s %.3f%%", r.Id, (counts[r.Id] or 0) / N * 100))
	end
	print("  " .. zone .. ": " .. table.concat(line, ", "))
	check((counts.Common or 0) > N * 0.4, zone .. ": Common häufig")
	check((counts.TOM or 0) == 0, zone .. ": kein TOM")
end
local c1 = AlienLogic.RarityChances("Stratosphere", 1)
local c5 = AlienLogic.RarityChances("Stratosphere", 5)
check(c5[#c5].Chance > c1[#c1].Chance, "Mehr Glück = mehr seltene Aliens")
local tomW = AlienLogic.RarityWeights("BlackHole", 1, 10)
check(#tomW == 1 and tomW[1].Rarity == "TOM", "Schwarzes Loch hat (vorerst) nur TOM")
local base = AlienLogic.RarityWeights("BlackHole", 1)[1].Weight
check(math.abs(tomW[1].Weight - base * 10) < 1e-12, "TOM Sighting = 10x TOM-Chance")
-- Größen
local titans, minis, N = 0, 0, 200000
for _ = 1, N do
	local s = AlienLogic.RollSize(1, rng)
	if s == #Config.Sizes then
		titans += 1
	elseif s == 1 then
		minis += 1
	end
end
print(string.format("  Titan %.3f%%, Mini %.1f%%", titans / N * 100, minis / N * 100))
check(titans > 100 and titans < 320, "Titan ca. 0,1 %")
-- Erzwungene Mutation (Golden Sky)
local _, _, gm = AlienLogic.Roll({ Zone = "Clouds", Luck = 1, ForcedMutation = "Gold" }, rng)
check(gm == "Gold", "Golden Sky macht Gold")
-- Kapsel
local capsOk = true
for _ = 1, 3000 do
	local id = AlienLogic.RollCapsule(rng)
	local def = Config.AlienById[id]
	if Config.RarityRank[def.Rarity] < 3 or not Config.ZoneById[def.Zone].Enabled then
		capsOk = false
	end
end
check(capsOk, "Kapsel: nur Rare+ aus offenen Zonen")

print("Flug")
local function ctxFor(zoneId)
	return { Zone = zoneId, Luck = Config.ZoneById[zoneId].Luck }
end
local maxAlt = AlienLogic.MaxAltitude()
check(maxAlt == 4200, "Höchste Höhe = Obergrenze Junkyard Orbit")
local plan = AlienLogic.PlanFlight(ctxFor, maxAlt, true, rng)
check(#plan > 150, "Genug Aliens im Flug (" .. #plan .. ")")
check(Config.RarityRank[Config.AlienById[plan[1].Id].Rarity] == Config.RarityRank.Rare and plan[1].Alt < 60 and plan[1].X == 0, "Erster Flug: garantiertes Rare direkt vor der Rakete")
check(plan[1].W >= Config.NormalSize, "Erster Fang mindestens normal groß")
local laneOk, zoneOk = true, true
for _, sp in plan do
	if math.abs(sp.X) > Config.Flight.LaneRadius or sp.Alt >= maxAlt + Config.Flight.AlienSpacing then
		laneOk = false
	end
	if sp ~= plan[1] and Config.AlienById[sp.Id].Zone ~= AlienLogic.ZoneAt(sp.Alt).Id and AlienLogic.ZoneAt(sp.Alt - Config.Flight.AlienSpacing).Id ~= Config.AlienById[sp.Id].Zone then
		zoneOk = false
	end
end
check(laneOk, "Alle Aliens in der Flugbahn")
check(zoneOk, "Aliens passen zu ihrer Höhe")
local plan2 = AlienLogic.PlanFlight(ctxFor, maxAlt, false, rng)
check(plan2[1].Alt >= 70, "Ab dem zweiten Flug kein Geschenk-Alien")

local stats0 = AlienLogic.FlightStats({}, "starter", false, false)
check(stats0.Fuel == Config.Flight.BaseFuel, "Start-Treibstoff 30 s")
check(stats0.Climb * stats0.Fuel < 1200, "Ohne Upgrades erreicht man die Stratosphäre noch nicht")
check(stats0.Climb * stats0.Fuel > 600, "Erster Flug kommt trotzdem ordentlich hoch")
local maxParts = {}
for _, p in Config.Parts do
	maxParts[p.Id] = p.Max
end
local statsMax = AlienLogic.FlightStats(maxParts, "cosmic", true, true)
check(statsMax.Fuel <= Config.Flight.MaxFuel and statsMax.Fuel >= 110, "Voll ausgebaut: ~120 s Flug")
check(statsMax.Climb * 30 > maxAlt, "Voll ausgebaut erreicht man die Spitze")
check(statsMax.HitLoss < stats0.HitLoss, "Hülle verringert Treffer-Verlust")
check(AlienLogic.ReachableAltitude(stats0, 1) < 200, "Server-Plausibilität: nach 1 s keine 200 m")
check(AlienLogic.ReachableAltitude(stats0, 1000) <= maxAlt, "Plausibilität gedeckelt")
check(AlienLogic.NeedsMinigame("rainbow_noodle") and not AlienLogic.NeedsMinigame("puff"), "Minispiel erst ab Epic")
print(string.format("  Start: %d/s Steigen, %ds Treibstoff -> max %d m", stats0.Climb, stats0.Fuel, stats0.Climb * stats0.Fuel))

print("Station und Werte")
local item = { Uid = "1", Id = "puff", W = Config.NormalSize, M = "" }
check(AlienLogic.Value(item) == 12, "Normalgröße = Grundwert")
item.M = "Gold"
check(AlienLogic.Value(item) == 24, "Gold verdoppelt")
item.W = #Config.Sizes
check(AlienLogic.Value(item) == 12 * 2 * 20, "Titan x20")
check(AlienLogic.DisplayName(item) == "Titan Gold Puff", "Name: Titan Gold Puff (" .. AlienLogic.DisplayName(item) .. ")")
check(AlienLogic.PenSlots(0, false) == 4, "4 Gehege zum Start")
check(AlienLogic.PenSlots(99, true) == Config.MaxPens, "Gehege gedeckelt auf " .. Config.MaxPens)
check(AlienLogic.PenSlots(Config.Pens.Buildable, true) == Config.MaxPens, "Alle gebaut + Pass = 24")
check(Config.MaxPens <= 24, "MapBuilder hat 24 Gehege-Plätze")
check(AlienLogic.PenCost(0) == Config.Pens.Cost, "Erstes Gehege kostet " .. Config.Pens.Cost)
check(AlienLogic.PenCost(1) > AlienLogic.PenCost(0), "Gehege werden teurer")
check(AlienLogic.PartCost("Engine", 1) > AlienLogic.PartCost("Engine", 0), "Bauteile werden teurer")
check(AlienLogic.RebirthCost(1) == Config.Rebirth.BaseCost * Config.Rebirth.Growth, "Rebirth-Kosten")
local look = AlienLogic.BaseLook(Config.Pens.Buildable)
check(look.Name == "Galaxy", "Alle Gehege gebaut = Galaxy-Look")

print("Auszeichnungen")
local fake = { Caught = 10, Steals = 0, TotalEarned = 0, Rebirths = 0, BestAltitude = 1200, PensBuilt = 3, Index = {}, AlienCount = {} }
for _, a in Config.Aliens do
	if a.Zone == "Clouds" then
		fake.Index[a.Id] = true
	end
end
check(AlienLogic.AwardProgress(fake, Config.AwardById.zoneClouds) == 23, "Zonen-Award zählt 23")
check(Config.AwardById.zoneClouds.Goal == 23, "Zonen-Award-Ziel = ganze Seite")

print("Alien-Fabrik")
local fac = {}
check(AlienLogic.NextMachine(fac).Id == "cloud_tower", "Erste Maschine: Wolken-Turm")
check(AlienLogic.MachineCost("cloud_tower", 0) == 100000, "Erste Maschine kostet 100K")
local prev = 0
local ordered = true
for _, m in Config.Factory.Machines do
	if m.Cost <= prev then
		ordered = false
	end
	prev = m.Cost
end
check(ordered, "Jede Maschine teurer als die davor")
fac.cloud_tower = 1
local i1 = AlienLogic.TowerInterval(fac, "cloud_tower")
fac.belt = 1
local i2 = AlienLogic.TowerInterval(fac, "cloud_tower")
check(i2 < i1, "Band macht Türme schneller")
fac.cloud_tower = 5
check(AlienLogic.TowerInterval(fac, "cloud_tower") < i2, "Turm-Stufe macht schneller")
check(AlienLogic.MachineCost("cloud_tower", 2) > AlienLogic.MachineCost("cloud_tower", 1), "Upgrades werden teurer")
check(AlienLogic.FactoryKeepRank({}) == 4, "Ohne Sortierer: Epic+ behalten")
check(AlienLogic.FactoryKeepRank({ sorter = 1 }) == 3, "Sortierer: Rare+ behalten")
check(AlienLogic.NextMachine(fac).Id == "scanner", "Danach Scanner")
-- Fabrik-Aliens nur aus der Fabrik
local factoryInFlight = false
local planF = AlienLogic.PlanFlight(function(z)
	return { Zone = z, Luck = 50 }
end, AlienLogic.MaxAltitude(), false, rng)
for _, sp in planF do
	if Config.AlienById[sp.Id].Factory then
		factoryInFlight = true
	end
end
check(not factoryInFlight, "Keine Fabrik-Aliens im Flug")
local gotFactory = false
for _ = 1, 3000 do
	local id = AlienLogic.Roll({ Zone = "Clouds", Luck = 1, Factory = true }, rng)
	if Config.AlienById[id].Factory then
		gotFactory = true
	end
end
check(gotFactory, "Fabrik kann Fabrik-Aliens machen")
fake.Factory = { cloud_tower = 3, belt = 1 }
check(AlienLogic.AwardProgress(fake, Config.AwardById.factory1) == 2, "Fabrik-Award zählt Maschinen")
check(AlienLogic.AwardProgress(fake, Config.AwardById.alt1000) == 1200, "Höhen-Award")
check(AlienLogic.AwardProgress(fake, Config.AwardById.build10) == 3, "Bau-Award")
fake.AlienCount.toilet_ufo = 2
check(AlienLogic.AwardProgress(fake, Config.AwardById.mythic1) == 2, "Mythic-Award zählt Mythic+")

print("Wirtschaft (Info)")
for _, r in Config.Rockets do
	if r.Price and r.Price > 0 then
		print(string.format("  %-14s %10s  Luck x%.2f", r.Name, Format.Cash(r.Price), r.Luck))
	end
end
local penTotal = 0
for n = 0, Config.Pens.Buildable - 1 do
	penTotal += AlienLogic.PenCost(n)
end
print("  Alle Gehege zusammen: " .. Format.Cash(penTotal))

return failures
