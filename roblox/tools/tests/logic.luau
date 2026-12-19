--!nocheck
-- Logik-Tests mit Lune (außerhalb von Roblox):  lune run tools/tests/logic.luau <spielordner>
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local gameDir = process.args[1] or "spiele/reel-thieves"
local sharedDir = gameDir .. "/src/shared/"

local cache = {}
local function loadModule(name)
	if cache[name] ~= nil then
		return cache[name]
	end
	local source = fs.readFile(sharedDir .. name .. ".luau")
	local scriptShim = { Parent = setmetatable({}, { __index = function(_, k)
		return { __module = k }
	end }) }
	local env = setmetatable({
		script = scriptShim,
		Color3 = roblox.Color3,
		Enum = roblox.Enum,
		Vector3 = roblox.Vector3,
		require = function(target)
			return loadModule(target.__module)
		end,
	}, { __index = _G })
	local fn = luau.load(source, { debugName = name, environment = env })
	local result = fn()
	cache[name] = result
	return result
end

-- Spiele mit eigenen Tests (z. B. spiele/rocket-catch/tests/logic.luau) laufen hier.
-- Die Datei bekommt loadModule und gibt die Anzahl der Fehler zurück.
local ownTests = gameDir .. "/tests/logic.luau"
if fs.isFile(ownTests) then
	local env = setmetatable({ loadModule = loadModule }, { __index = _G })
	local run = luau.load(fs.readFile(ownTests), { debugName = "tests", environment = env })
	local failed = run()
	if failed > 0 then
		print(failed .. " Test(s) fehlgeschlagen")
		process.exit(1)
	end
	print("Alle Tests bestanden")
	process.exit(0)
end

local Config = loadModule("Config")
local Format = loadModule("Format")
local FishLogic = loadModule("FishLogic")

local failures = 0
local function check(cond, msg)
	if cond then
		print("  ok   " .. msg)
	else
		failures += 1
		print("  FAIL " .. msg)
	end
end

print("Format")
check(Format.Number(0) == "0", "0")
check(Format.Number(999) == "999", "999")
check(Format.Number(1000) == "1K", "1000 -> 1K, got " .. Format.Number(1000))
check(Format.Number(1250) == "1.25K", "1250 -> 1.25K, got " .. Format.Number(1250))
check(Format.Number(100000) == "100K", "100000 -> 100K, got " .. Format.Number(100000))
check(Format.Number(2500000) == "2.5M", "2.5M, got " .. Format.Number(2500000))
check(Format.Cash(1.5) == "$1.5", "$1.5")
check(Format.Time(125) == "2:05", "2:05")

print("Config")
for _, f in Config.Fish do
	check(Config.RarityById[f.Rarity] ~= nil, "Seltenheit existiert: " .. f.Id)
	check(f.MinW < f.MaxW, "Gewicht ok: " .. f.Id)
	for _, z in f.Zones do
		check(Config.Zones[z] ~= nil, "Zone existiert: " .. f.Id .. "/" .. z)
	end
end
for code, r in Config.Codes do
	check(code == string.upper(code), "Code groß geschrieben: " .. code)
	if r.Rod then
		check(Config.RodById[r.Rod] ~= nil, "Code-Rute existiert: " .. code)
	end
end
for _, p in Config.GamePasses do
	check(Config.ProductIds.GamePasses[p.Key] ~= nil, "Pass-ID-Feld: " .. p.Key)
end
for _, p in Config.DevProducts do
	check(Config.ProductIds.DevProducts[p.Key] ~= nil, "Produkt-ID-Feld: " .. p.Key)
end
local oddsSum = 0
for _, o in Config.MysteryBaitOdds do
	oddsSum += o.Chance
end
check(math.abs(oddsSum - 1) < 1e-9, "Mystery-Bait-Quoten ergeben 100 %")

print("FishLogic")
math.randomseed(12345)
local function rng()
	return math.random()
end
for _, zone in { "Shore", "Deep", "Abyss" } do
	local counts = {}
	local N = 100000
	for _ = 1, N do
		local id, w, m = FishLogic.Roll({ Zone = zone, Luck = 1 }, rng)
		local def = Config.FishById[id]
		assert(def, "unbekannter Fisch " .. tostring(id))
		assert(table.find(def.Zones, zone), "Fisch nicht in Zone: " .. id)
		assert(w >= def.MinW - 0.05 and w <= def.MaxW + 0.05, "Gewicht außerhalb: " .. id)
		assert(m == "" or Config.MutationById[m], "Mutation unbekannt")
		counts[def.Rarity] = (counts[def.Rarity] or 0) + 1
	end
	local line = {}
	for _, r in Config.Rarities do
		table.insert(line, string.format("%s %.2f%%", r.Id, (counts[r.Id] or 0) / N * 100))
	end
	print("  " .. zone .. ": " .. table.concat(line, ", "))
	check((counts.Common or 0) > 0, zone .. " hat Common-Fänge")
end
check(#FishLogic.RarityChances("Shore", 1) == 5, "Shore hat 5 Seltenheiten (ohne Mythic/Secret)")
local c1 = FishLogic.RarityChances("Deep", 1)
local c5 = FishLogic.RarityChances("Deep", 5)
check(c5[#c5].Chance > c1[#c1].Chance, "Mehr Glück = mehr seltene Fische")
-- Mystery Bait
local epicPlus = 0
for _ = 1, 2000 do
	local id = FishLogic.Roll({ Zone = "Shore", Luck = 1, ForcedOdds = Config.MysteryBaitOdds }, rng)
	if Config.RarityRank[Config.FishById[id].Rarity] >= 4 then
		epicPlus += 1
	end
end
check(epicPlus == 2000, "Mystery Bait gibt immer Epic+")
-- Event-Mutation
local tidal = 0
for _ = 1, 5000 do
	local _, _, m = FishLogic.Roll({ Zone = "Shore", Luck = 1, EventMutation = "Tidal", EventMutationChance = 0.05 }, rng)
	if m == "Tidal" then
		tidal += 1
	end
end
check(tidal > 150 and tidal < 350, "Tidal-Mutation ca. 5 % (" .. tidal .. "/5000)")
local item = { Uid = "1", Id = "puddle_perch", W = 0.9, M = "" }
check(FishLogic.Value(item) == 10, "Durchschnittsgewicht = Grundwert")
item.M = "Golden"
check(FishLogic.Value(item) == 20, "Golden verdoppelt")
check(FishLogic.TankSlots(0, false, 0) == 10, "10 Aquarien zum Start")
check(FishLogic.TankSlots(30, true, 5) == Config.MaxTanks, "Aquarien gedeckelt")
check(FishLogic.RebirthCost(1) == Config.Rebirth.BaseCost * Config.Rebirth.Growth, "Rebirth-Kosten")

-- Weihnachts-Event (nur wenn das Spiel eine Saison hat)
if Config.Season then
	print("Winter-Event")
	local S = Config.Season
	check(S.Starts < S.Ends, "Saison: Start vor Ende")
	check(Config.RegularFishCount + Config.WinterFishCount == #Config.Fish, "Fisch-Zählung stimmt")
	check(Config.WinterFishCount > 0, "Es gibt Winter-Fische")
	check(FishLogic.SeasonActive(S.Starts) and not FishLogic.SeasonActive(S.Ends) and not FishLogic.SeasonActive(S.Starts - 1), "SeasonActive-Grenzen")
	check(FishLogic.CalendarOpen(1, S.Starts) and not FishLogic.CalendarOpen(2, S.Starts), "Tür 1 am ersten Tag, Tür 2 noch zu")
	check(FishLogic.CalendarOpen(2, S.Starts + 86400), "Tür 2 am zweiten Tag")
	check(not FishLogic.CalendarOpen(1, S.Ends), "Nach Event-Ende keine Türen")
	check(S.Starts + (#Config.Calendar - 1) * 86400 < S.Ends, "Letzte Kalendertür öffnet vor Event-Ende")
	for door, r in Config.Calendar do
		if r.Rod then
			check(Config.RodById[r.Rod] ~= nil, "Kalender-Rute existiert: Tür " .. door)
		end
	end
	for _, w in Config.WinterShop do
		check(w.Cost > 0, "Winter-Shop-Preis > 0: " .. w.Id)
		if w.Reward.Rod then
			check(Config.RodById[w.Reward.Rod] ~= nil, "Winter-Shop-Rute existiert: " .. w.Id)
		end
	end
	check(Config.RodById[Config.HolidayBundle.Rod] ~= nil, "Bundle-Rute existiert")
	for _, f in Config.Fish do
		if f.Season then
			check(Config.FishShapes[f.Id] ~= nil, "Winter-Fisch hat Form: " .. f.Id)
		end
	end
	local giftSum = 0
	for _, o in Config.HolidayGiftOdds do
		giftSum += o.Chance
	end
	check(math.abs(giftSum - 1) < 1e-9, "Holiday-Gift-Quoten ergeben 100 %")
	-- Außerhalb der Saison nie Winter-Fische
	local leaked = 0
	for _ = 1, 20000 do
		local id = FishLogic.Roll({ Zone = "Abyss", Luck = 50 }, rng)
		if Config.FishById[id].Season then
			leaked += 1
		end
	end
	check(leaked == 0, "Ohne Saison keine Winter-Fische")
	-- In der Saison: Anteil Winter-Fische, Zonen eingehalten
	for _, zone in { "Shore", "Deep", "Abyss" } do
		local winterN = 0
		local N = 20000
		for _ = 1, N do
			local id = FishLogic.Roll({ Zone = zone, Luck = 3, Season = S.Id }, rng)
			local def = Config.FishById[id]
			assert(table.find(def.Zones, zone), "Fisch nicht in Zone: " .. id)
			if def.Season then
				winterN += 1
			end
		end
		print(string.format("  %s: %.1f%% Winter-Fische", zone, winterN / N * 100))
		check(winterN > N * 0.15 and winterN < N * 0.4, "Winter-Anteil plausibel in " .. zone)
	end
	-- Frost Bait: Common bis Epic haben Winter-Fische in jeder Zone -> fast immer Winter
	local frost = 0
	for _ = 1, 2000 do
		local id = FishLogic.Roll({ Zone = "Shore", Luck = 1, Season = S.Id, WinterOnly = true }, rng)
		if Config.FishById[id].Season then
			frost += 1
		end
	end
	check(frost > 1900, "Frost Bait gibt (fast) immer Winter-Fische (" .. frost .. "/2000)")
	-- Holiday Gift
	local giftOk = true
	for _ = 1, 2000 do
		local id, w = FishLogic.RollGift(rng)
		local def = Config.FishById[id]
		if not def.Season or Config.RarityRank[def.Rarity] < 3 or w < def.MinW - 0.05 or w > def.MaxW + 0.05 then
			giftOk = false
		end
	end
	check(giftOk, "Holiday Gift: nur Winter-Fische ab Rare")
	-- Blizzard: Frozen-Mutation
	local frozen = 0
	for _ = 1, 5000 do
		local _, _, m = FishLogic.Roll({ Zone = "Shore", Luck = 1, Season = S.Id, EventMutation = "Frozen", EventMutationChance = 0.08 }, rng)
		if m == "Frozen" then
			frozen += 1
		end
	end
	check(frozen > 250 and frozen < 550, "Frozen-Mutation ca. 8 % (" .. frozen .. "/5000)")
	-- Schneeflocken
	local snowCommon = FishLogic.SnowflakesFor({ Uid = "1", Id = "puddle_perch", W = 1, M = "" }, 1)
	local snowWinter = FishLogic.SnowflakesFor({ Uid = "1", Id = "candy_cane_carp", W = 1, M = "Frozen" }, 2)
	check(snowCommon == 1, "Common = 1 Schneeflocke")
	check(snowWinter == 8, "Winter + Frozen + Blizzard = 8 (" .. snowWinter .. ")")
	for code, r in Config.Codes do
		if r.Snowflakes then
			check(r.Expires == S.Ends, "Winter-Code läuft mit dem Event ab: " .. code)
		end
	end
	-- "Book Complete" bleibt nach dem Event erreichbar
	local bookAll = Config.AwardById.bookAll
	check(bookAll.Goal == Config.RegularFishCount, "Book Complete zählt nur normale Fische")
	local fakeIndex = {}
	for _, f in Config.Fish do
		if not f.Season then
			fakeIndex[f.Id] = true
		end
	end
	check(FishLogic.AwardProgress({ Index = fakeIndex }, bookAll) == bookAll.Goal, "Book Complete ohne Winter-Fische erreichbar")
	check(FishLogic.AwardProgress({ Index = fakeIndex }, Config.AwardById.winterAll) == 0, "Winter-Auszeichnung zählt nur Winter-Fische")
end

-- Wirtschaft grob: Payback der Ruten
print("Wirtschaft (Info)")
for _, rod in Config.Rods do
	if rod.Price and rod.Price > 0 then
		print(string.format("  %-12s %12s  Luck x%.1f", rod.Name, Format.Cash(rod.Price), rod.Luck))
	end
end

if failures > 0 then
	print(failures .. " Test(s) fehlgeschlagen")
	process.exit(1)
end
print("Alle Tests bestanden")
