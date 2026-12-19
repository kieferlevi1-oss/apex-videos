--!strict
-- REEL THIEVES – zentrale Einstellungen.
-- Balancing, Fische, Ruten, Codes und Robux-Angebote stehen alle hier.
-- Robux-IDs stehen getrennt in ProductIds.luau (wird vom Veröffentlichungs-Skript geschrieben).

local ProductIds = require(script.Parent.ProductIds)

local Config = {}

Config.GameName = "Reel Thieves"
Config.DataStoreName = "ReelThieves_v1"
Config.Version = "1.5.0"

------------------------------------------------------------------------
-- Saison-Event (Weihnachten). Zeiten in Unix-Sekunden (UTC).
-- Nach Ende verschwinden Schnee, Winter-Fische, Kalender und Winter-Angebote automatisch;
-- gefangene Winter-Fische und Ruten bleiben (= begrenzt, wertvoll zum Klauen).
------------------------------------------------------------------------
Config.Season = {
	Id = "Winter",
	Name = "FROZEN HOLIDAYS",
	Starts = 1797552000, -- 18.12.2026 00:00 UTC
	Ends = 1799366400, -- 08.01.2027 00:00 UTC (letzter Tag: 7. Januar)
	WinterShare = 0.3, -- Anteil Winter-Fische, wenn es in der gewürfelten Seltenheit einen gibt
	-- Schneeflocken pro Fang nach Seltenheit (Common .. Celestial)
	Snowflakes = { 1, 1, 2, 3, 5, 8, 15, 25 },
	WinterFishBonus = 2, -- Winter-Fisch = doppelte Schneeflocken
	FrozenBonus = 2, -- Frozen-Mutation = doppelte Schneeflocken
	SnowflakePack = 500, -- Robux-Produkt
	BlizzardMinutes = 10, -- Robux-Produkt "Blizzard Totem"
}

------------------------------------------------------------------------
-- Wirtschaft
------------------------------------------------------------------------
Config.StartCash = 100
Config.IncomeRate = 0.05 -- Fisch im Aquarium bringt pro Sekunde 5 % seines Werts
Config.BaseTanks = 10
Config.MaxTanks = 25 -- 10 Basis + 5 Rebirths + 5 Ausbau + 5 Gamepass
Config.BagSize = 60
Config.PlotCount = 8 -- Servergröße in Roblox auf 8 stellen
Config.IndexBonusPerFish = 0.02 -- +2 % Einkommen pro entdeckter Fischart
Config.OfflineEarnings = { Rate = 0.5, MaxHours = 6 }

Config.Rebirth = {
	BaseCost = 100000,
	Growth = 5,
	CashBonus = 0.5, -- +50 % Einkommen pro Rebirth
	ExtraTankPerRebirth = 1,
	MaxExtraTanks = 5,
}

------------------------------------------------------------------------
-- Klauen und Schutz (wie bei Basis-Klau-Spielen)
------------------------------------------------------------------------
Config.Steal = {
	HoldTime = 1.5,
	CarryWalkSpeed = 11,
	Timeout = 45,
	CatchDistance = 8,
	LockDuration = 60,
	LockCooldown = 30, -- nach Ablauf kurz verwundbar
}

------------------------------------------------------------------------
-- Angeln
------------------------------------------------------------------------
Config.Fishing = {
	MinBite = 2.5, -- Sekunden bis zum Biss (geteilt durch Ruten-Tempo)
	MaxBite = 7,
	CastDistanceMin = 10,
	CastDistanceMax = 34,
	WaterLevel = 0,
	ProgressStart = 0.3,
	ProgressGain = 0.38, -- pro Sekunde, wenn der Fisch im Balken ist
	ProgressLoss = 0.26,
}

export type Rarity = { Id: string, Weight: number, Color: Color3, LuckPower: number, Difficulty: number }

-- LuckPower: wie stark Glück diese Seltenheit anhebt (0 = gar nicht)
Config.Rarities = {
	{ Id = "Common", Weight = 55, Color = Color3.fromRGB(205, 205, 205), LuckPower = 0, Difficulty = 0.9 },
	{ Id = "Uncommon", Weight = 25, Color = Color3.fromRGB(90, 220, 110), LuckPower = 0.3, Difficulty = 1.0 },
	{ Id = "Rare", Weight = 12, Color = Color3.fromRGB(70, 150, 255), LuckPower = 1, Difficulty = 1.2 },
	{ Id = "Epic", Weight = 5.5, Color = Color3.fromRGB(180, 90, 255), LuckPower = 1, Difficulty = 1.4 },
	{ Id = "Legendary", Weight = 2, Color = Color3.fromRGB(255, 190, 40), LuckPower = 1.1, Difficulty = 1.65 },
	{ Id = "Mythic", Weight = 0.45, Color = Color3.fromRGB(255, 60, 120), LuckPower = 1.2, Difficulty = 1.9 },
	{ Id = "Secret", Weight = 0.05, Color = Color3.fromRGB(20, 255, 230), LuckPower = 1.3, Difficulty = 2.2 },
	{ Id = "Celestial", Weight = 0.0015, Color = Color3.fromRGB(255, 245, 150), LuckPower = 1.2, Difficulty = 2.4 },
} :: { Rarity }

export type Zone = { Id: string, Name: string, Luck: number, Rebirths: number }

Config.Zones = {
	Shore = { Id = "Shore", Name = "Shore", Luck = 1, Rebirths = 0 },
	Deep = { Id = "Deep", Name = "Deep Pier", Luck = 1.6, Rebirths = 1 },
	Abyss = { Id = "Abyss", Name = "Abyss Platform", Luck = 2.5, Rebirths = 3 },
} :: { [string]: Zone }

export type FishDef = {
	Id: string,
	Name: string,
	Rarity: string,
	Value: number, -- Verkaufswert bei Durchschnittsgewicht
	MinW: number,
	MaxW: number,
	Color: Color3,
	Accent: Color3,
	Size: number,
	Zones: { string },
	Season: string?, -- nur während dieses Events fangbar (danach "limited")
}

local ALL = { "Shore", "Deep", "Abyss" }
local DEEP = { "Deep", "Abyss" }
local ABYSS = { "Abyss" }

Config.Fish = {
	-- Common
	{ Id = "puddle_perch", Name = "Puddle Perch", Rarity = "Common", Value = 10, MinW = 0.3, MaxW = 1.5, Color = Color3.fromRGB(150, 190, 120), Accent = Color3.fromRGB(90, 130, 70), Size = 1, Zones = ALL },
	{ Id = "sockfish", Name = "Sockfish", Rarity = "Common", Value = 14, MinW = 0.4, MaxW = 2, Color = Color3.fromRGB(230, 230, 240), Accent = Color3.fromRGB(220, 60, 60), Size = 1, Zones = ALL },
	{ Id = "bubble_minnow", Name = "Bubble Minnow", Rarity = "Common", Value = 18, MinW = 0.2, MaxW = 1, Color = Color3.fromRGB(150, 220, 255), Accent = Color3.fromRGB(255, 255, 255), Size = 0.8, Zones = ALL },
	{ Id = "pebble_goby", Name = "Pebble Goby", Rarity = "Common", Value = 12, MinW = 0.2, MaxW = 1.2, Color = Color3.fromRGB(150,150,145), Accent = Color3.fromRGB(95,95,100), Size = 0.8, Zones = ALL },
	{ Id = "leaf_loach", Name = "Leaf Loach", Rarity = "Common", Value = 16, MinW = 0.3, MaxW = 1.4, Color = Color3.fromRGB(120,200,80), Accent = Color3.fromRGB(70,120,40), Size = 0.9, Zones = ALL },
	{ Id = "cookie_chub", Name = "Cookie Chub", Rarity = "Common", Value = 20, MinW = 0.5, MaxW = 2.5, Color = Color3.fromRGB(205,150,90), Accent = Color3.fromRGB(90,55,30), Size = 1, Zones = ALL },
	{ Id = "mud_minnow", Name = "Mud Minnow", Rarity = "Common", Value = 11, MinW = 0.2, MaxW = 1, Color = Color3.fromRGB(125, 95, 65), Accent = Color3.fromRGB(190, 160, 115), Size = 0.8, Zones = ALL },
	{ Id = "button_blenny", Name = "Button Blenny", Rarity = "Common", Value = 13, MinW = 0.2, MaxW = 1.1, Color = Color3.fromRGB(90, 130, 200), Accent = Color3.fromRGB(240, 225, 190), Size = 0.8, Zones = ALL },
	{ Id = "noodle_smelt", Name = "Noodle Smelt", Rarity = "Common", Value = 15, MinW = 0.1, MaxW = 0.8, Color = Color3.fromRGB(245, 220, 150), Accent = Color3.fromRGB(225, 150, 70), Size = 0.8, Zones = ALL },
	{ Id = "raindrop_roach", Name = "Raindrop Roach", Rarity = "Common", Value = 17, MinW = 0.3, MaxW = 1.6, Color = Color3.fromRGB(85, 145, 190), Accent = Color3.fromRGB(185, 215, 235), Size = 0.9, Zones = ALL },
	{ Id = "potato_plaice", Name = "Potato Plaice", Rarity = "Common", Value = 22, MinW = 0.6, MaxW = 3, Color = Color3.fromRGB(200, 170, 105), Accent = Color3.fromRGB(140, 110, 65), Size = 1.1, Zones = ALL },
	-- Uncommon
	{ Id = "banana_bass", Name = "Banana Bass", Rarity = "Uncommon", Value = 60, MinW = 1, MaxW = 4, Color = Color3.fromRGB(255, 225, 70), Accent = Color3.fromRGB(120, 90, 30), Size = 1.2, Zones = ALL },
	{ Id = "grumpy_carp", Name = "Grumpy Carp", Rarity = "Uncommon", Value = 85, MinW = 2, MaxW = 6, Color = Color3.fromRGB(200, 120, 60), Accent = Color3.fromRGB(110, 60, 30), Size = 1.3, Zones = ALL },
	{ Id = "disco_guppy", Name = "Disco Guppy", Rarity = "Uncommon", Value = 110, MinW = 0.3, MaxW = 1.2, Color = Color3.fromRGB(255, 100, 220), Accent = Color3.fromRGB(100, 240, 255), Size = 0.9, Zones = ALL },
	{ Id = "melon_mullet", Name = "Melon Mullet", Rarity = "Uncommon", Value = 70, MinW = 1, MaxW = 4, Color = Color3.fromRGB(70,180,80), Accent = Color3.fromRGB(255,90,100), Size = 1.2, Zones = ALL },
	{ Id = "bandit_barbel", Name = "Bandit Barbel", Rarity = "Uncommon", Value = 95, MinW = 1.5, MaxW = 5, Color = Color3.fromRGB(120,120,130), Accent = Color3.fromRGB(30,30,35), Size = 1.2, Zones = ALL },
	{ Id = "cloud_cod", Name = "Cloud Cod", Rarity = "Uncommon", Value = 125, MinW = 1, MaxW = 4, Color = Color3.fromRGB(240,245,255), Accent = Color3.fromRGB(170,200,240), Size = 1.2, Zones = ALL },
	{ Id = "pickle_perch", Name = "Pickle Perch", Rarity = "Uncommon", Value = 65, MinW = 0.8, MaxW = 3, Color = Color3.fromRGB(110, 150, 50), Accent = Color3.fromRGB(200, 220, 110), Size = 1.1, Zones = ALL },
	{ Id = "paper_pike", Name = "Paper Pike", Rarity = "Uncommon", Value = 80, MinW = 0.5, MaxW = 2.5, Color = Color3.fromRGB(250, 248, 235), Accent = Color3.fromRGB(70, 110, 200), Size = 1.2, Zones = ALL },
	{ Id = "traffic_tetra", Name = "Traffic Tetra", Rarity = "Uncommon", Value = 100, MinW = 0.3, MaxW = 1.4, Color = Color3.fromRGB(255, 120, 30), Accent = Color3.fromRGB(250, 250, 250), Size = 0.9, Zones = ALL },
	{ Id = "soda_snapper", Name = "Soda Snapper", Rarity = "Uncommon", Value = 115, MinW = 1, MaxW = 4.5, Color = Color3.fromRGB(130, 40, 40), Accent = Color3.fromRGB(255, 205, 150), Size = 1.2, Zones = ALL },
	{ Id = "mossy_mackerel", Name = "Mossy Mackerel", Rarity = "Uncommon", Value = 140, MinW = 1.5, MaxW = 5, Color = Color3.fromRGB(60, 100, 70), Accent = Color3.fromRGB(150, 200, 90), Size = 1.3, Zones = ALL },
	-- Rare
	{ Id = "toaster_trout", Name = "Toaster Trout", Rarity = "Rare", Value = 400, MinW = 2, MaxW = 7, Color = Color3.fromRGB(190, 190, 200), Accent = Color3.fromRGB(255, 140, 40), Size = 1.4, Zones = ALL },
	{ Id = "jelly_pike", Name = "Jelly Pike", Rarity = "Rare", Value = 550, MinW = 3, MaxW = 9, Color = Color3.fromRGB(255, 120, 160), Accent = Color3.fromRGB(255, 220, 230), Size = 1.5, Zones = ALL },
	{ Id = "neon_eel", Name = "Neon Eel", Rarity = "Rare", Value = 750, MinW = 1, MaxW = 5, Color = Color3.fromRGB(60, 255, 140), Accent = Color3.fromRGB(20, 80, 50), Size = 1.6, Zones = ALL },
	{ Id = "pixel_piranha", Name = "Pixel Piranha", Rarity = "Rare", Value = 480, MinW = 1, MaxW = 4, Color = Color3.fromRGB(230,60,60), Accent = Color3.fromRGB(60,60,220), Size = 1.3, Zones = ALL },
	{ Id = "honey_hake", Name = "Honey Hake", Rarity = "Rare", Value = 650, MinW = 2, MaxW = 8, Color = Color3.fromRGB(255,180,40), Accent = Color3.fromRGB(90,60,20), Size = 1.4, Zones = ALL },
	{ Id = "ghost_grouper", Name = "Ghost Grouper", Rarity = "Rare", Value = 900, MinW = 4, MaxW = 12, Color = Color3.fromRGB(225,240,240), Accent = Color3.fromRGB(140,170,200), Size = 1.6, Zones = DEEP },
	{ Id = "popcorn_pollock", Name = "Popcorn Pollock", Rarity = "Rare", Value = 420, MinW = 1, MaxW = 5, Color = Color3.fromRGB(255, 245, 205), Accent = Color3.fromRGB(225, 50, 50), Size = 1.3, Zones = ALL },
	{ Id = "zebra_zander", Name = "Zebra Zander", Rarity = "Rare", Value = 500, MinW = 2, MaxW = 8, Color = Color3.fromRGB(245, 245, 245), Accent = Color3.fromRGB(25, 25, 30), Size = 1.5, Zones = ALL },
	{ Id = "candy_char", Name = "Candy Char", Rarity = "Rare", Value = 600, MinW = 1, MaxW = 6, Color = Color3.fromRGB(255, 150, 210), Accent = Color3.fromRGB(120, 235, 200), Size = 1.4, Zones = ALL },
	{ Id = "coral_clownfish", Name = "Coral Clownfish", Rarity = "Rare", Value = 700, MinW = 0.5, MaxW = 3, Color = Color3.fromRGB(255, 110, 85), Accent = Color3.fromRGB(255, 240, 230), Size = 1.2, Zones = ALL },
	{ Id = "ninja_needlefish", Name = "Ninja Needlefish", Rarity = "Rare", Value = 850, MinW = 2, MaxW = 7, Color = Color3.fromRGB(35, 35, 45), Accent = Color3.fromRGB(220, 40, 50), Size = 1.5, Zones = DEEP },
	{ Id = "midnight_mackerel", Name = "Midnight Mackerel", Rarity = "Rare", Value = 1000, MinW = 3, MaxW = 10, Color = Color3.fromRGB(25, 35, 90), Accent = Color3.fromRGB(150, 170, 255), Size = 1.6, Zones = DEEP },
	-- Epic
	{ Id = "captain_cod", Name = "Captain Cod", Rarity = "Epic", Value = 2500, MinW = 5, MaxW = 15, Color = Color3.fromRGB(70, 90, 160), Accent = Color3.fromRGB(240, 240, 240), Size = 1.8, Zones = ALL },
	{ Id = "frost_fang", Name = "Frost Fang", Rarity = "Epic", Value = 3500, MinW = 4, MaxW = 12, Color = Color3.fromRGB(180, 235, 255), Accent = Color3.fromRGB(60, 120, 200), Size = 1.8, Zones = DEEP },
	{ Id = "lava_koi", Name = "Lava Koi", Rarity = "Epic", Value = 5000, MinW = 3, MaxW = 10, Color = Color3.fromRGB(255, 90, 30), Accent = Color3.fromRGB(255, 220, 60), Size = 1.7, Zones = DEEP },
	{ Id = "wizard_wrasse", Name = "Wizard Wrasse", Rarity = "Epic", Value = 3000, MinW = 3, MaxW = 9, Color = Color3.fromRGB(100,60,200), Accent = Color3.fromRGB(255,220,80), Size = 1.7, Zones = ALL },
	{ Id = "cactus_puffer", Name = "Cactus Puffer", Rarity = "Epic", Value = 4200, MinW = 2, MaxW = 9, Color = Color3.fromRGB(60,160,80), Accent = Color3.fromRGB(255,150,200), Size = 1.6, Zones = DEEP },
	{ Id = "robo_ray", Name = "Robo Ray", Rarity = "Epic", Value = 6500, MinW = 8, MaxW = 20, Color = Color3.fromRGB(150,160,175), Accent = Color3.fromRGB(60,230,255), Size = 1.9, Zones = DEEP },
	{ Id = "samurai_salmon", Name = "Samurai Salmon", Rarity = "Epic", Value = 2800, MinW = 4, MaxW = 14, Color = Color3.fromRGB(190, 35, 45), Accent = Color3.fromRGB(235, 195, 90), Size = 1.8, Zones = ALL },
	{ Id = "toxic_tilapia", Name = "Toxic Tilapia", Rarity = "Epic", Value = 3800, MinW = 3, MaxW = 11, Color = Color3.fromRGB(170, 255, 40), Accent = Color3.fromRGB(90, 35, 130), Size = 1.7, Zones = DEEP },
	{ Id = "ruby_rockfish", Name = "Ruby Rockfish", Rarity = "Epic", Value = 4600, MinW = 5, MaxW = 16, Color = Color3.fromRGB(215, 20, 75), Accent = Color3.fromRGB(255, 150, 175), Size = 1.8, Zones = DEEP },
	{ Id = "astro_angler", Name = "Astro Angler", Rarity = "Epic", Value = 5800, MinW = 6, MaxW = 18, Color = Color3.fromRGB(235, 235, 245), Accent = Color3.fromRGB(255, 125, 40), Size = 1.9, Zones = DEEP },
	{ Id = "vampire_viperfish", Name = "Vampire Viperfish", Rarity = "Epic", Value = 8000, MinW = 4, MaxW = 15, Color = Color3.fromRGB(55, 10, 25), Accent = Color3.fromRGB(200, 20, 40), Size = 1.9, Zones = ABYSS },
	-- Legendary
	{ Id = "golden_gulper", Name = "Golden Gulper", Rarity = "Legendary", Value = 20000, MinW = 10, MaxW = 30, Color = Color3.fromRGB(255, 200, 50), Accent = Color3.fromRGB(255, 250, 200), Size = 2.2, Zones = ALL },
	{ Id = "thunder_tuna", Name = "Thunder Tuna", Rarity = "Legendary", Value = 32000, MinW = 20, MaxW = 60, Color = Color3.fromRGB(70, 70, 200), Accent = Color3.fromRGB(255, 255, 90), Size = 2.4, Zones = DEEP },
	{ Id = "moon_ray", Name = "Moon Ray", Rarity = "Legendary", Value = 45000, MinW = 15, MaxW = 40, Color = Color3.fromRGB(200, 200, 255), Accent = Color3.fromRGB(110, 110, 180), Size = 2.4, Zones = DEEP },
	{ Id = "sunset_sailfish", Name = "Sunset Sailfish", Rarity = "Legendary", Value = 26000, MinW = 15, MaxW = 50, Color = Color3.fromRGB(255,120,70), Accent = Color3.fromRGB(130,50,160), Size = 2.3, Zones = ALL },
	{ Id = "phantom_marlin", Name = "Phantom Marlin", Rarity = "Legendary", Value = 55000, MinW = 25, MaxW = 80, Color = Color3.fromRGB(60,50,90), Accent = Color3.fromRGB(180,255,220), Size = 2.5, Zones = DEEP },
	{ Id = "magma_manta", Name = "Magma Manta", Rarity = "Legendary", Value = 75000, MinW = 30, MaxW = 90, Color = Color3.fromRGB(70,30,30), Accent = Color3.fromRGB(255,110,20), Size = 2.5, Zones = ABYSS },
	{ Id = "pharaoh_puffer", Name = "Pharaoh Puffer", Rarity = "Legendary", Value = 23000, MinW = 12, MaxW = 35, Color = Color3.fromRGB(235, 190, 70), Accent = Color3.fromRGB(25, 90, 170), Size = 2.2, Zones = ALL },
	{ Id = "storm_sturgeon", Name = "Storm Sturgeon", Rarity = "Legendary", Value = 38000, MinW = 30, MaxW = 100, Color = Color3.fromRGB(80, 95, 120), Accent = Color3.fromRGB(120, 225, 255), Size = 2.5, Zones = DEEP },
	{ Id = "phoenix_flounder", Name = "Phoenix Flounder", Rarity = "Legendary", Value = 65000, MinW = 15, MaxW = 45, Color = Color3.fromRGB(255, 70, 30), Accent = Color3.fromRGB(255, 215, 70), Size = 2.4, Zones = DEEP },
	{ Id = "diamond_dorado", Name = "Diamond Dorado", Rarity = "Legendary", Value = 90000, MinW = 20, MaxW = 70, Color = Color3.fromRGB(205, 245, 255), Accent = Color3.fromRGB(90, 215, 190), Size = 2.5, Zones = ABYSS },
	-- Mythic
	{ Id = "kraken_jr", Name = "Kraken Jr.", Rarity = "Mythic", Value = 200000, MinW = 40, MaxW = 120, Color = Color3.fromRGB(160, 40, 90), Accent = Color3.fromRGB(255, 170, 200), Size = 2.8, Zones = DEEP },
	{ Id = "crystal_leviathan", Name = "Crystal Leviathan", Rarity = "Mythic", Value = 350000, MinW = 60, MaxW = 200, Color = Color3.fromRGB(150, 255, 255), Accent = Color3.fromRGB(80, 160, 255), Size = 3, Zones = DEEP },
	{ Id = "aurora_dragonfish", Name = "Aurora Dragonfish", Rarity = "Mythic", Value = 500000, MinW = 50, MaxW = 160, Color = Color3.fromRGB(70,255,190), Accent = Color3.fromRGB(190,90,255), Size = 3, Zones = DEEP },
	{ Id = "clockwork_colossus", Name = "Clockwork Colossus", Rarity = "Mythic", Value = 750000, MinW = 120, MaxW = 400, Color = Color3.fromRGB(190,130,60), Accent = Color3.fromRGB(70,220,210), Size = 3.1, Zones = ABYSS },
	{ Id = "dragon_arowana", Name = "Dragon Arowana", Rarity = "Mythic", Value = 420000, MinW = 60, MaxW = 180, Color = Color3.fromRGB(200, 25, 25), Accent = Color3.fromRGB(255, 190, 40), Size = 3, Zones = DEEP },
	{ Id = "titan_turbot", Name = "Titan Turbot", Rarity = "Mythic", Value = 900000, MinW = 150, MaxW = 500, Color = Color3.fromRGB(70, 85, 75), Accent = Color3.fromRGB(255, 130, 50), Size = 3.2, Zones = ABYSS },
	-- Secret
	{ Id = "void_whale", Name = "Void Whale", Rarity = "Secret", Value = 2500000, MinW = 500, MaxW = 2000, Color = Color3.fromRGB(25, 10, 45), Accent = Color3.fromRGB(170, 80, 255), Size = 3.6, Zones = ABYSS },
	{ Id = "shark_king", Name = "Ancient Shark King", Rarity = "Secret", Value = 4000000, MinW = 300, MaxW = 1200, Color = Color3.fromRGB(90, 100, 110), Accent = Color3.fromRGB(255, 215, 0), Size = 3.6, Zones = ABYSS },
	{ Id = "time_eater", Name = "Time Eater", Rarity = "Secret", Value = 6000000, MinW = 400, MaxW = 1500, Color = Color3.fromRGB(240,235,210), Accent = Color3.fromRGB(60,40,120), Size = 3.6, Zones = ABYSS },
	{ Id = "glitch_goliath", Name = "Glitch Goliath", Rarity = "Secret", Value = 8000000, MinW = 600, MaxW = 2500, Color = Color3.fromRGB(20,20,25), Accent = Color3.fromRGB(0,255,120), Size = 3.7, Zones = ABYSS },
	{ Id = "shadow_megalodon", Name = "Shadow Megalodon", Rarity = "Secret", Value = 10000000, MinW = 800, MaxW = 3000, Color = Color3.fromRGB(30, 35, 50), Accent = Color3.fromRGB(255, 45, 65), Size = 3.7, Zones = ABYSS },
	{ Id = "quantum_coelacanth", Name = "Quantum Coelacanth", Rarity = "Secret", Value = 12000000, MinW = 500, MaxW = 2200, Color = Color3.fromRGB(40, 90, 255), Accent = Color3.fromRGB(255, 80, 220), Size = 3.7, Zones = ABYSS },
	-- Celestial (extrem selten)
	{ Id = "star_serpent", Name = "Star Serpent", Rarity = "Celestial", Value = 40000000, MinW = 1000, MaxW = 4000, Color = Color3.fromRGB(90,110,255), Accent = Color3.fromRGB(255,245,170), Size = 3.8, Zones = DEEP },
	{ Id = "galaxy_emperor", Name = "Galaxy Emperor", Rarity = "Celestial", Value = 100000000, MinW = 3000, MaxW = 12000, Color = Color3.fromRGB(60,20,120), Accent = Color3.fromRGB(255,120,240), Size = 4, Zones = ABYSS },
	{ Id = "tom_fisch", Name = "Tom Fisch", Rarity = "Celestial", Value = 250000000, MinW = 5000, MaxW = 20000, Color = Color3.fromRGB(227, 11, 92), Accent = Color3.fromRGB(120, 235, 80), Size = 4, Zones = ABYSS },
	-- ❄️ Winter-Fische (nur während Config.Season fangbar)
	{ Id = "candy_cane_carp", Name = "Candy Cane Carp", Rarity = "Common", Value = 25, MinW = 0.5, MaxW = 2.5, Color = Color3.fromRGB(245, 245, 250), Accent = Color3.fromRGB(225, 30, 45), Size = 1, Zones = ALL, Season = "Winter" },
	{ Id = "snowball_sprat", Name = "Snowball Sprat", Rarity = "Common", Value = 20, MinW = 0.2, MaxW = 1.2, Color = Color3.fromRGB(235, 245, 255), Accent = Color3.fromRGB(160, 200, 240), Size = 0.8, Zones = ALL, Season = "Winter" },
	{ Id = "gingerbread_goby", Name = "Gingerbread Goby", Rarity = "Uncommon", Value = 130, MinW = 0.8, MaxW = 3, Color = Color3.fromRGB(175, 105, 55), Accent = Color3.fromRGB(250, 250, 250), Size = 1.1, Zones = ALL, Season = "Winter" },
	{ Id = "tinsel_tetra", Name = "Tinsel Tetra", Rarity = "Uncommon", Value = 150, MinW = 0.3, MaxW = 1.4, Color = Color3.fromRGB(255, 215, 70), Accent = Color3.fromRGB(40, 170, 80), Size = 0.9, Zones = ALL, Season = "Winter" },
	{ Id = "ornament_puffer", Name = "Ornament Puffer", Rarity = "Rare", Value = 900, MinW = 1, MaxW = 5, Color = Color3.fromRGB(210, 25, 50), Accent = Color3.fromRGB(255, 215, 80), Size = 1.3, Zones = ALL, Season = "Winter" },
	{ Id = "mistletoe_mackerel", Name = "Mistletoe Mackerel", Rarity = "Rare", Value = 1100, MinW = 2, MaxW = 8, Color = Color3.fromRGB(40, 140, 70), Accent = Color3.fromRGB(240, 40, 60), Size = 1.5, Zones = ALL, Season = "Winter" },
	{ Id = "reindeer_ray", Name = "Reindeer Ray", Rarity = "Epic", Value = 7000, MinW = 6, MaxW = 18, Color = Color3.fromRGB(150, 95, 55), Accent = Color3.fromRGB(255, 50, 50), Size = 1.9, Zones = ALL, Season = "Winter" },
	{ Id = "snowman_sunfish", Name = "Snowman Sunfish", Rarity = "Epic", Value = 8500, MinW = 5, MaxW = 16, Color = Color3.fromRGB(250, 252, 255), Accent = Color3.fromRGB(255, 130, 30), Size = 1.8, Zones = ALL, Season = "Winter" },
	{ Id = "nutcracker_needlefish", Name = "Nutcracker Needlefish", Rarity = "Legendary", Value = 80000, MinW = 15, MaxW = 50, Color = Color3.fromRGB(200, 20, 40), Accent = Color3.fromRGB(255, 205, 60), Size = 2.4, Zones = DEEP, Season = "Winter" },
	{ Id = "yule_dragonfish", Name = "Yule Dragonfish", Rarity = "Mythic", Value = 800000, MinW = 60, MaxW = 200, Color = Color3.fromRGB(30, 120, 70), Accent = Color3.fromRGB(255, 230, 120), Size = 3, Zones = DEEP, Season = "Winter" },
	{ Id = "sleigh_shark", Name = "Sleigh Shark", Rarity = "Secret", Value = 15000000, MinW = 500, MaxW = 2500, Color = Color3.fromRGB(180, 20, 35), Accent = Color3.fromRGB(255, 255, 255), Size = 3.7, Zones = ABYSS, Season = "Winter" },
} :: { FishDef }

-- Anzahl normaler Fische (für "Book Complete") und Winter-Fische
Config.RegularFishCount = 0
Config.WinterFishCount = 0
for _, f in Config.Fish do
	if f.Season then
		Config.WinterFishCount += 1
	else
		Config.RegularFishCount += 1
	end
end

-- Körperform je Fisch (siehe FishShapes). Nicht genannte Fische sind "Classic".
Config.FishShapes = {
	sockfish = "Long", pebble_goby = "Round", leaf_loach = "Long", cookie_chub = "Round",
	button_blenny = "Tall", noodle_smelt = "Serpent", potato_plaice = "Ray",
	disco_guppy = "Tall", melon_mullet = "Round", bandit_barbel = "Long", cloud_cod = "Whale",
	pickle_perch = "Long", paper_pike = "Long", traffic_tetra = "Tall", grumpy_carp = "Round",
	toaster_trout = "Pixel", jelly_pike = "Long", neon_eel = "Serpent", pixel_piranha = "Pixel", ghost_grouper = "Round",
	popcorn_pollock = "Puffer", zebra_zander = "Tall", coral_clownfish = "Tall", ninja_needlefish = "Sword", midnight_mackerel = "Shark",
	frost_fang = "Shark", wizard_wrasse = "Tall", cactus_puffer = "Puffer", robo_ray = "Ray", samurai_salmon = "Sword",
	toxic_tilapia = "Puffer", ruby_rockfish = "Angler", astro_angler = "Angler", vampire_viperfish = "Serpent",
	golden_gulper = "Angler", thunder_tuna = "Shark", moon_ray = "Ray", sunset_sailfish = "Sword", phantom_marlin = "Sword",
	magma_manta = "Ray", pharaoh_puffer = "Puffer", storm_sturgeon = "Long", phoenix_flounder = "Dragon", diamond_dorado = "Tall",
	kraken_jr = "Kraken", crystal_leviathan = "Serpent", aurora_dragonfish = "Dragon", clockwork_colossus = "Pixel",
	dragon_arowana = "Dragon", titan_turbot = "Whale",
	void_whale = "Whale", shark_king = "Shark", time_eater = "Angler", glitch_goliath = "Pixel",
	shadow_megalodon = "Shark", quantum_coelacanth = "Long",
	star_serpent = "Dragon", galaxy_emperor = "Whale", tom_fisch = "Berry",
	candy_cane_carp = "Long", snowball_sprat = "Round", gingerbread_goby = "Tall", tinsel_tetra = "Tall",
	ornament_puffer = "Puffer", mistletoe_mackerel = "Shark", reindeer_ray = "Ray", snowman_sunfish = "Round",
	nutcracker_needlefish = "Sword", yule_dragonfish = "Dragon", sleigh_shark = "Shark",
} :: { [string]: string }

export type Mutation = { Id: string, Mult: number, Chance: number, Color: Color3?, Material: Enum.Material? }

-- Chance pro Fang. Events können Chancen erhöhen.
Config.Mutations = {
	{ Id = "Golden", Mult = 2, Chance = 0.06, Color = Color3.fromRGB(255, 205, 60), Material = Enum.Material.Foil },
	{ Id = "Diamond", Mult = 3, Chance = 0.025, Color = Color3.fromRGB(190, 240, 255), Material = Enum.Material.Glass },
	{ Id = "Tidal", Mult = 4, Chance = 0, Color = Color3.fromRGB(40, 220, 255), Material = Enum.Material.Neon },
	{ Id = "Frozen", Mult = 3.5, Chance = 0, Color = Color3.fromRGB(200, 240, 255), Material = Enum.Material.Ice }, -- nur im Blizzard
	{ Id = "Rainbow", Mult = 5, Chance = 0.006, Color = nil, Material = Enum.Material.Neon },
} :: { Mutation }

------------------------------------------------------------------------
-- Ruten
------------------------------------------------------------------------
export type Rod = {
	Id: string,
	Name: string,
	Price: number?, -- nil = nicht im Cash-Shop
	Luck: number,
	Speed: number,
	Control: number, -- Breite des Fangbalkens (0..1)
	Color: Color3,
	Source: string, -- "Shop", "Code", "Referral", "GamePass", "Award", "Snowflakes", "Calendar"
}

Config.Rods = {
	{ Id = "twig", Name = "Twig Rod", Price = 0, Luck = 1, Speed = 1, Control = 0.22, Color = Color3.fromRGB(140, 100, 60), Source = "Shop" },
	{ Id = "bamboo", Name = "Bamboo Rod", Price = 750, Luck = 1.2, Speed = 1.1, Control = 0.25, Color = Color3.fromRGB(170, 200, 90), Source = "Shop" },
	{ Id = "carbon", Name = "Carbon Rod", Price = 7500, Luck = 1.5, Speed = 1.25, Control = 0.27, Color = Color3.fromRGB(40, 40, 45), Source = "Shop" },
	{ Id = "steel", Name = "Steel Rod", Price = 60000, Luck = 2, Speed = 1.4, Control = 0.29, Color = Color3.fromRGB(170, 175, 185), Source = "Shop" },
	{ Id = "golden", Name = "Golden Rod", Price = 450000, Luck = 3, Speed = 1.6, Control = 0.31, Color = Color3.fromRGB(255, 200, 50), Source = "Shop" },
	{ Id = "crystal", Name = "Crystal Rod", Price = 3500000, Luck = 4.5, Speed = 1.8, Control = 0.33, Color = Color3.fromRGB(150, 230, 255), Source = "Shop" },
	{ Id = "cosmic", Name = "Cosmic Rod", Price = 30000000, Luck = 7, Speed = 2.1, Control = 0.36, Color = Color3.fromRGB(120, 60, 220), Source = "Shop" },
	-- Spezial-Ruten
	{ Id = "tiktok", Name = "TikTok Rod", Price = nil, Luck = 1.8, Speed = 1.5, Control = 0.31, Color = Color3.fromRGB(255, 40, 90), Source = "Code" },
	{ Id = "friend", Name = "Friendship Rod", Price = nil, Luck = 2.2, Speed = 1.5, Control = 0.32, Color = Color3.fromRGB(255, 160, 210), Source = "Referral" },
	{ Id = "mythic", Name = "Mythic Rod", Price = nil, Luck = 5, Speed = 2, Control = 0.35, Color = Color3.fromRGB(255, 60, 120), Source = "GamePass" },
	{ Id = "candycane", Name = "Candy Cane Rod", Price = nil, Luck = 2.6, Speed = 1.6, Control = 0.32, Color = Color3.fromRGB(235, 40, 60), Source = "Snowflakes" },
	{ Id = "frostbite", Name = "Frostbite Rod", Price = nil, Luck = 4.5, Speed = 1.9, Control = 0.34, Color = Color3.fromRGB(140, 220, 255), Source = "Calendar" },
	{ Id = "collector", Name = "Collector Rod", Price = nil, Luck = 6, Speed = 2, Control = 0.36, Color = Color3.fromRGB(255, 245, 150), Source = "Award" },
} :: { Rod }

------------------------------------------------------------------------
-- Events (laufen automatisch)
------------------------------------------------------------------------
export type GameEvent = {
	Id: string,
	Name: string,
	Icon: string?,
	Luck: number,
	Mutation: string,
	MutationChance: number,
	Snowflakes: number?, -- Schneeflocken-Multiplikator
	Season: string?, -- nur während dieses Saison-Events
	Color: Color3,
}

Config.Events = {
	Interval = 900, -- alle 15 Minuten
	Duration = 300, -- 5 Minuten
	List = {
		{ Id = "LuckyTide", Name = "LUCKY TIDE", Luck = 2, Mutation = "Tidal", MutationChance = 0.05, Color = Color3.fromRGB(40, 220, 255) },
		{ Id = "GoldenHour", Name = "GOLDEN HOUR", Luck = 1.25, Mutation = "Golden", MutationChance = 0.25, Color = Color3.fromRGB(255, 205, 60) },
		-- Nur während Config.Season: mehr Glück, Frozen-Mutation, doppelte Schneeflocken
		{ Id = "Blizzard", Name = "BLIZZARD", Icon = "❄️", Luck = 2, Mutation = "Frozen", MutationChance = 0.08, Snowflakes = 2, Season = "Winter", Color = Color3.fromRGB(190, 235, 255) },
	} :: { GameEvent },
}

------------------------------------------------------------------------
-- Belohnungen
------------------------------------------------------------------------
-- Codes: Großschreibung egal. Reward-Felder: Cash, Rod, LuckMinutes, MysteryBait, Snowflakes, FrostBait.
-- Expires = Unix-Zeit oder nil.
Config.Codes = {
	TIKTOK = { Rod = "tiktok", Cash = 1000 },
	RELEASE = { Cash = 2500, LuckMinutes = 15 },
	REELTHIEVES = { MysteryBait = 1 },
	-- Weihnachten (gelten bis Event-Ende)
	XMAS = { Snowflakes = 150, MysteryBait = 1, LuckMinutes = 15, Expires = Config.Season.Ends },
	FISHMAS = { Snowflakes = 100, FrostBait = 3, Expires = Config.Season.Ends },
} :: { [string]: { Cash: number?, Rod: string?, LuckMinutes: number?, MysteryBait: number?, Snowflakes: number?, FrostBait: number?, Expires: number? } }

-- Tägliche Belohnung, Tag 1 bis 7, danach wieder von vorn
Config.DailyRewards = {
	{ Cash = 500 },
	{ Cash = 1500 },
	{ LuckMinutes = 15 },
	{ Cash = 5000 },
	{ MysteryBait = 1 },
	{ Cash = 15000 },
	{ MysteryBait = 2, LuckMinutes = 30 },
}

-- Spielzeit-Geschenke pro Sitzung (Minuten)
Config.PlaytimeRewards = {
	{ Minutes = 5, Cash = 500 },
	{ Minutes = 15, LuckMinutes = 10 },
	{ Minutes = 30, Cash = 5000 },
	{ Minutes = 60, MysteryBait = 1 },
	{ Minutes = 120, Cash = 50000 },
}

------------------------------------------------------------------------
-- Auszeichnungen. Stat siehe FishLogic.AwardProgress. Cash wächst mit den Rebirths.
------------------------------------------------------------------------
export type Reward = { Cash: number?, Rod: string?, LuckMinutes: number?, MysteryBait: number?, Snowflakes: number?, FrostBait: number? }
export type Award = { Id: string, Icon: string, Name: string, Text: string, Stat: string, Rarity: string?, Goal: number, Reward: Reward }

Config.Awards = {
	{ Id = "catch10", Icon = "🎣", Name = "First Nibbles", Text = "Catch 10 fish", Stat = "Caught", Goal = 10, Reward = { Cash = 500 } },
	{ Id = "catch100", Icon = "🎣", Name = "Dock Regular", Text = "Catch 100 fish", Stat = "Caught", Goal = 100, Reward = { Cash = 5000, LuckMinutes = 10 } },
	{ Id = "catch500", Icon = "🎣", Name = "Reel Master", Text = "Catch 500 fish", Stat = "Caught", Goal = 500, Reward = { Cash = 50000, MysteryBait = 2 } },
	{ Id = "catch2500", Icon = "🎣", Name = "Lake Legend", Text = "Catch 2,500 fish", Stat = "Caught", Goal = 2500, Reward = { Cash = 500000, MysteryBait = 5 } },
	{ Id = "book10", Icon = "📖", Name = "Fish Fan", Text = "Discover 10 species", Stat = "Species", Goal = 10, Reward = { Cash = 5000 } },
	{ Id = "book20", Icon = "📖", Name = "Fish Expert", Text = "Discover 20 species", Stat = "Species", Goal = 20, Reward = { Cash = 50000, MysteryBait = 1 } },
	{ Id = "book30", Icon = "📖", Name = "Fish Professor", Text = "Discover 30 species", Stat = "Species", Goal = 30, Reward = { Rod = "collector" } },
	{ Id = "book50", Icon = "📖", Name = "Fish Genius", Text = "Discover 50 species", Stat = "Species", Goal = 50, Reward = { Cash = 5000000, MysteryBait = 5 } },
	{ Id = "bookAll", Icon = "👑", Name = "Book Complete", Text = "Discover every species", Stat = "Species", Goal = Config.RegularFishCount, Reward = { Cash = 100000000, MysteryBait = 10 } },
	{ Id = "legendary1", Icon = "⭐", Name = "Living Legend", Text = "Catch a Legendary or better", Stat = "Rarity", Rarity = "Legendary", Goal = 1, Reward = { Cash = 10000, LuckMinutes = 15 } },
	{ Id = "mythic1", Icon = "🔥", Name = "Myth Hunter", Text = "Catch a Mythic or better", Stat = "Rarity", Rarity = "Mythic", Goal = 1, Reward = { Cash = 100000, MysteryBait = 2 } },
	{ Id = "secret1", Icon = "🤫", Name = "Secret Keeper", Text = "Catch a Secret or better", Stat = "Rarity", Rarity = "Secret", Goal = 1, Reward = { Cash = 1000000, MysteryBait = 5 } },
	{ Id = "celestial1", Icon = "🌌", Name = "Touched the Stars", Text = "Catch a Celestial fish", Stat = "Rarity", Rarity = "Celestial", Goal = 1, Reward = { Cash = 25000000, MysteryBait = 10 } },
	{ Id = "steal1", Icon = "🦝", Name = "Sticky Fingers", Text = "Steal a fish", Stat = "Steals", Goal = 1, Reward = { Cash = 1000 } },
	{ Id = "steal25", Icon = "🦝", Name = "Master Thief", Text = "Steal 25 fish", Stat = "Steals", Goal = 25, Reward = { Cash = 100000, LuckMinutes = 30 } },
	{ Id = "earn1m", Icon = "💰", Name = "Millionaire", Text = "Earn $1M in total", Stat = "Earned", Goal = 1000000, Reward = { Cash = 50000 } },
	{ Id = "earn1b", Icon = "💰", Name = "Billionaire", Text = "Earn $1B in total", Stat = "Earned", Goal = 1000000000, Reward = { Cash = 25000000, MysteryBait = 3 } },
	{ Id = "rebirth1", Icon = "♻️", Name = "Fresh Start", Text = "Rebirth once", Stat = "Rebirths", Goal = 1, Reward = { Cash = 5000, LuckMinutes = 15 } },
	{ Id = "rebirth5", Icon = "♻️", Name = "Reborn", Text = "Rebirth 5 times", Stat = "Rebirths", Goal = 5, Reward = { Cash = 100000, MysteryBait = 3 } },
	{ Id = "winterAll", Icon = "❄️", Name = "Winter Collector", Text = "Discover every winter fish", Stat = "Winter", Goal = Config.WinterFishCount, Reward = { Cash = 1000000, Snowflakes = 500, MysteryBait = 5 } },
	{ Id = "winter3", Icon = "☃️", Name = "Snow Spotter", Text = "Discover 3 winter fish", Stat = "Winter", Goal = 3, Reward = { Cash = 10000, Snowflakes = 100 } },
	{ Id = "base10", Icon = "🏠", Name = "Home Improver", Text = "Buy 10 base upgrades", Stat = "Upgrades", Goal = 10, Reward = { Cash = 25000, LuckMinutes = 15 } },
} :: { Award }

------------------------------------------------------------------------
-- Basis-Ausbau (bleibt beim Rebirth erhalten). Preis = Cost * Growth ^ Stufe
------------------------------------------------------------------------
-- Hours/HoursStep (nur Elite): nötige Spielzeit in Stunden für Stufe 1 und jede weitere Stufe
export type Upgrade = { Id: string, Icon: string, Name: string, Text: string, Max: number, Cost: number, Growth: number, Step: number, Hours: number?, HoursStep: number? }

Config.Upgrades = {
	{ Id = "Filter", Icon = "💧", Name = "Water Filter", Text = "+10% fish income per level", Max = 8, Cost = 2000, Growth = 3.5, Step = 0.1 },
	{ Id = "Tanks", Icon = "🐠", Name = "Extra Tanks", Text = "+1 aquarium slot per level", Max = 5, Cost = 5000, Growth = 6, Step = 1 },
	{ Id = "Lock", Icon = "🔒", Name = "Strong Lock", Text = "+10s base lock per level", Max = 6, Cost = 3000, Growth = 3, Step = 10 },
	{ Id = "Sticky", Icon = "🍯", Name = "Sticky Floor", Text = "Thieves run slower with your fish", Max = 5, Cost = 4000, Growth = 4, Step = 0.5 },
	{ Id = "Night", Icon = "🌙", Name = "Night Pump", Text = "+10% offline earnings per level", Max = 5, Cost = 4000, Growth = 4, Step = 0.1 },
	-- Elite: extrem teuer und erst nach vielen Stunden Spielzeit kaufbar
	{ Id = "Reef", Icon = "🐚", Name = "Golden Reef", Text = "+25% fish income per level", Max = 5, Cost = 5e9, Growth = 6, Step = 0.25, Hours = 10, HoursStep = 10 },
	{ Id = "Fountain", Icon = "⛲", Name = "Lucky Fountain", Text = "+20% luck per level", Max = 5, Cost = 1e10, Growth = 6, Step = 0.2, Hours = 15, HoursStep = 10 },
	{ Id = "Current", Icon = "🌊", Name = "Rapid Current", Text = "Fish bite 10% faster per level", Max = 5, Cost = 1e10, Growth = 6, Step = 0.1, Hours = 20, HoursStep = 10 },
	{ Id = "Lab", Icon = "🧬", Name = "Mutation Lab", Text = "+25% mutation chance per level", Max = 4, Cost = 2.5e10, Growth = 8, Step = 0.25, Hours = 30, HoursStep = 15 },
	{ Id = "Core", Icon = "🌌", Name = "Celestial Core", Text = "Doubles all fish income", Max = 1, Cost = 1e14, Growth = 1, Step = 1, Hours = 100, HoursStep = 0 },
} :: { Upgrade }

-- Aussehen der Basis nach gekauften Stufen insgesamt
export type Look = { At: number, Name: string, Material: Enum.Material, Floor: Color3?, Trim: Color3? }

Config.BaseLooks = {
	{ At = 0, Name = "Wood", Material = Enum.Material.WoodPlanks, Floor = nil, Trim = nil },
	{ At = 5, Name = "Stone", Material = Enum.Material.Slate, Floor = Color3.fromRGB(150, 155, 165), Trim = Color3.fromRGB(210, 215, 225) },
	{ At = 12, Name = "Marble", Material = Enum.Material.Marble, Floor = Color3.fromRGB(240, 238, 230), Trim = Color3.fromRGB(90, 190, 255) },
	{ At = 20, Name = "Gold", Material = Enum.Material.Foil, Floor = Color3.fromRGB(235, 185, 70), Trim = Color3.fromRGB(255, 225, 110) },
	{ At = 29, Name = "Galaxy", Material = Enum.Material.Glacier, Floor = Color3.fromRGB(75, 45, 140), Trim = Color3.fromRGB(255, 120, 240) },
	{ At = 49, Name = "Celestial", Material = Enum.Material.Foil, Floor = Color3.fromRGB(30, 110, 130), Trim = Color3.fromRGB(255, 245, 150) },
} :: { Look }

Config.Friends = {
	BoostPerFriend = 0.1, -- +10 % Geld pro Freund im Server
	MaxBoost = 0.4,
	ReferralInviteeCash = 1000, -- Neuer Spieler über Einladung
	ReferralInviterCash = 5000, -- pro eingeladenem Freund
	ReferralRodAt = 3, -- ab 3 Freunden gibt es die Friendship Rod
}

------------------------------------------------------------------------
-- Robux (IDs kommen aus ProductIds.luau; 0 = noch nicht angelegt -> Knopf versteckt)
------------------------------------------------------------------------
-- Season gesetzt = nur während des Events im Shop sichtbar
export type PassDef = { Key: string, Name: string, Description: string, Price: number, Icon: string, Season: string? }
export type ProductDef = { Key: string, Name: string, Description: string, Price: number, Icon: string, Season: string? }

Config.GamePasses = {
	{ Key = "VIP", Name = "VIP", Description = "1.5x cash, +25% luck, golden VIP tag", Price = 349, Icon = "👑" },
	{ Key = "DoubleCash", Name = "2x Cash", Description = "Double all cash forever", Price = 299, Icon = "💰" },
	{ Key = "AutoFish", Name = "Auto Reel", Description = "The reel minigame plays itself", Price = 249, Icon = "🤖" },
	{ Key = "LuckyAngler", Name = "Lucky Angler", Description = "2x luck forever", Price = 399, Icon = "🍀" },
	{ Key = "BigAquarium", Name = "Big Aquarium", Description = "+5 aquarium slots", Price = 199, Icon = "🐠" },
	{ Key = "MythicRod", Name = "Mythic Rod", Description = "Exclusive rod: 5x luck, 2x speed", Price = 499, Icon = "🎣" },
	{ Key = "SnowCollector", Name = "Snow Collector", Description = "2x Snowflakes in every winter event", Price = 199, Icon = "❄️", Season = "Winter" },
} :: { PassDef }

Config.DevProducts = {
	{ Key = "CashSmall", Name = "Cash Pack S", Description = "15 min of income (min $2.5K)", Price = 49, Icon = "💵" },
	{ Key = "CashMedium", Name = "Cash Pack M", Description = "1 hour of income (min $15K)", Price = 199, Icon = "💵" },
	{ Key = "CashLarge", Name = "Cash Pack L", Description = "5 hours of income (min $100K)", Price = 699, Icon = "💵" },
	{ Key = "ServerLuck", Name = "2x Server Luck", Description = "Everyone in the server gets 2x luck for 15 min", Price = 199, Icon = "🌟" },
	{ Key = "PersonalLuck", Name = "3x Luck Potion", Description = "3x luck for 10 min", Price = 99, Icon = "🧪" },
	{ Key = "MysteryBait", Name = "Mystery Bait", Description = "Your next catch is Epic or better (see odds)", Price = 149, Icon = "🎁" },
	{ Key = "HolidayGift", Name = "Holiday Gift", Description = "A random winter fish straight to your bag (see odds)", Price = 99, Icon = "🎁", Season = "Winter" },
	{ Key = "SnowflakePack", Name = "Snowflake Pack", Description = "500 Snowflakes for the Winter Shop", Price = 149, Icon = "❄️", Season = "Winter" },
	{ Key = "BlizzardTotem", Name = "Blizzard Totem", Description = "Starts a 10 min BLIZZARD for the whole server", Price = 199, Icon = "🌨️", Season = "Winter" },
	{ Key = "HolidayBundle", Name = "Holiday Bundle", Description = "Candy Cane Rod + 300 Snowflakes + 3 Mystery Bait", Price = 399, Icon = "🎄", Season = "Winter" },
} :: { ProductDef }

-- Wahrscheinlichkeiten für Mystery Bait (müssen laut Roblox-Regeln vor dem Kauf sichtbar sein)
Config.MysteryBaitOdds = {
	{ Rarity = "Epic", Chance = 0.70 },
	{ Rarity = "Legendary", Chance = 0.25 },
	{ Rarity = "Mythic", Chance = 0.045 },
	{ Rarity = "Secret", Chance = 0.005 },
}

-- Quoten für das Holiday Gift (nur Winter-Fische, vor dem Kauf sichtbar)
Config.HolidayGiftOdds = {
	{ Rarity = "Rare", Chance = 0.60 },
	{ Rarity = "Epic", Chance = 0.30 },
	{ Rarity = "Legendary", Chance = 0.08 },
	{ Rarity = "Mythic", Chance = 0.018 },
	{ Rarity = "Secret", Chance = 0.002 },
}

Config.HolidayBundle = { Rod = "candycane", Snowflakes = 300, MysteryBait = 3 }

------------------------------------------------------------------------
-- Winter: Adventskalender ("12 Days of Fishmas") und Schneeflocken-Shop
------------------------------------------------------------------------
-- Tür n öffnet am Tag n des Events (ab Config.Season.Starts) und bleibt bis Event-Ende abholbar.
Config.Calendar = {
	{ Snowflakes = 50 },
	{ Cash = 2500 },
	{ FrostBait = 2 },
	{ LuckMinutes = 15 },
	{ Snowflakes = 100 },
	{ MysteryBait = 1 },
	{ Cash = 15000, FrostBait = 2 },
	{ Snowflakes = 150 },
	{ LuckMinutes = 30 },
	{ MysteryBait = 2 },
	{ Snowflakes = 250, FrostBait = 3 },
	{ Rod = "frostbite", MysteryBait = 3 }, -- Tür 12: exklusive Rute
} :: { Reward }

export type WinterItem = { Id: string, Icon: string, Name: string, Text: string, Cost: number, Reward: Reward, Once: boolean? }

Config.WinterShop = {
	{ Id = "frostbait", Icon = "🧊", Name = "Frost Bait", Text = "Next catch is a winter fish", Cost = 40, Reward = { FrostBait = 1 } },
	{ Id = "frostbait5", Icon = "🧊", Name = "Frost Bait x5", Text = "5 winter-fish baits", Cost = 175, Reward = { FrostBait = 5 } },
	{ Id = "luck", Icon = "🧪", Name = "Cocoa Potion", Text = "3x luck for 20 min", Cost = 120, Reward = { LuckMinutes = 20 } },
	{ Id = "mystery", Icon = "🎁", Name = "Mystery Bait", Text = "Next catch Epic or better", Cost = 200, Reward = { MysteryBait = 1 } },
	{ Id = "cash", Icon = "💵", Name = "Stocking of Cash", Text = "$25K (grows with rebirths)", Cost = 80, Reward = { Cash = 25000 } },
	{ Id = "candycane", Icon = "🍬", Name = "Candy Cane Rod", Text = "2.6x luck, 1.6x speed – yours forever", Cost = 600, Reward = { Rod = "candycane" }, Once = true },
} :: { WinterItem }

Config.CashPack = {
	CashSmall = { Minutes = 15, Min = 2500 },
	CashMedium = { Minutes = 60, Min = 15000 },
	CashLarge = { Minutes = 300, Min = 100000 },
}

Config.Luck = {
	VIP = 1.25,
	LuckyAngler = 2,
	ServerLuck = 2,
	ServerLuckMinutes = 15,
	PersonalPotion = 3,
	PersonalPotionMinutes = 10,
}

Config.ProductIds = ProductIds

------------------------------------------------------------------------
-- Schnellzugriffe
------------------------------------------------------------------------
Config.FishById = {} :: { [string]: FishDef }
for _, f in Config.Fish do
	Config.FishById[f.Id] = f
end
Config.RarityById = {} :: { [string]: Rarity }
Config.RarityRank = {} :: { [string]: number }
for i, r in Config.Rarities do
	Config.RarityById[r.Id] = r
	Config.RarityRank[r.Id] = i
end
Config.RodById = {} :: { [string]: Rod }
for _, r in Config.Rods do
	Config.RodById[r.Id] = r
end
Config.MutationById = {} :: { [string]: Mutation }
for _, m in Config.Mutations do
	Config.MutationById[m.Id] = m
end

Config.AwardById = {} :: { [string]: Award }
for _, a in Config.Awards do
	Config.AwardById[a.Id] = a
end
Config.WinterItemById = {} :: { [string]: WinterItem }
for _, w in Config.WinterShop do
	Config.WinterItemById[w.Id] = w
end
Config.UpgradeById = {} :: { [string]: Upgrade }
for _, u in Config.Upgrades do
	Config.UpgradeById[u.Id] = u
end

Config.Tutorial = {
	"Welcome to REEL THIEVES! 🎣",
	"Walk onto a dock. HOLD click (or Q) and let go to cast!",
	"When a fish bites, hold to keep the green bar on the fish!",
	"Put fish in your aquarium (🎒 Bag) – they earn cash every second.",
	"Step on the GREEN pad at your base to collect cash.",
	"Steal fish from other bases… and lock yours with the RED button!",
	"Fill your Fish Book, claim Awards and upgrade your Base! 🏆",
}

return Config
