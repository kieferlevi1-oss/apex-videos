--!strict
-- REEL THIEVES – zentrale Einstellungen.
-- Balancing, Fische, Ruten, Codes und Robux-Angebote stehen alle hier.
-- Robux-IDs stehen getrennt in ProductIds.luau (wird vom Veröffentlichungs-Skript geschrieben).

local ProductIds = require(script.Parent.ProductIds)

local Config = {}

Config.GameName = "Reel Thieves"
Config.DataStoreName = "ReelThieves_v1"
Config.Version = "1.0.0"

------------------------------------------------------------------------
-- Wirtschaft
------------------------------------------------------------------------
Config.StartCash = 100
Config.IncomeRate = 0.05 -- Fisch im Aquarium bringt pro Sekunde 5 % seines Werts
Config.BaseTanks = 10
Config.MaxTanks = 25 -- 10 Basis + bis zu 10 durch Rebirths + 5 durch Gamepass
Config.BagSize = 60
Config.PlotCount = 8 -- Servergröße in Roblox auf 8 stellen
Config.IndexBonusPerFish = 0.02 -- +2 % Einkommen pro entdeckter Fischart
Config.OfflineEarnings = { Rate = 0.5, MaxHours = 6 }

Config.Rebirth = {
	BaseCost = 100000,
	Growth = 5,
	CashBonus = 0.5, -- +50 % Einkommen pro Rebirth
	ExtraTankPerRebirth = 1,
	MaxExtraTanks = 10,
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
}

local ALL = { "Shore", "Deep", "Abyss" }
local DEEP = { "Deep", "Abyss" }
local ABYSS = { "Abyss" }

Config.Fish = {
	-- Common
	{ Id = "puddle_perch", Name = "Puddle Perch", Rarity = "Common", Value = 10, MinW = 0.3, MaxW = 1.5, Color = Color3.fromRGB(150, 190, 120), Accent = Color3.fromRGB(90, 130, 70), Size = 1, Zones = ALL },
	{ Id = "sockfish", Name = "Sockfish", Rarity = "Common", Value = 14, MinW = 0.4, MaxW = 2, Color = Color3.fromRGB(230, 230, 240), Accent = Color3.fromRGB(220, 60, 60), Size = 1, Zones = ALL },
	{ Id = "bubble_minnow", Name = "Bubble Minnow", Rarity = "Common", Value = 18, MinW = 0.2, MaxW = 1, Color = Color3.fromRGB(150, 220, 255), Accent = Color3.fromRGB(255, 255, 255), Size = 0.8, Zones = ALL },
	-- Uncommon
	{ Id = "banana_bass", Name = "Banana Bass", Rarity = "Uncommon", Value = 60, MinW = 1, MaxW = 4, Color = Color3.fromRGB(255, 225, 70), Accent = Color3.fromRGB(120, 90, 30), Size = 1.2, Zones = ALL },
	{ Id = "grumpy_carp", Name = "Grumpy Carp", Rarity = "Uncommon", Value = 85, MinW = 2, MaxW = 6, Color = Color3.fromRGB(200, 120, 60), Accent = Color3.fromRGB(110, 60, 30), Size = 1.3, Zones = ALL },
	{ Id = "disco_guppy", Name = "Disco Guppy", Rarity = "Uncommon", Value = 110, MinW = 0.3, MaxW = 1.2, Color = Color3.fromRGB(255, 100, 220), Accent = Color3.fromRGB(100, 240, 255), Size = 0.9, Zones = ALL },
	-- Rare
	{ Id = "toaster_trout", Name = "Toaster Trout", Rarity = "Rare", Value = 400, MinW = 2, MaxW = 7, Color = Color3.fromRGB(190, 190, 200), Accent = Color3.fromRGB(255, 140, 40), Size = 1.4, Zones = ALL },
	{ Id = "jelly_pike", Name = "Jelly Pike", Rarity = "Rare", Value = 550, MinW = 3, MaxW = 9, Color = Color3.fromRGB(255, 120, 160), Accent = Color3.fromRGB(255, 220, 230), Size = 1.5, Zones = ALL },
	{ Id = "neon_eel", Name = "Neon Eel", Rarity = "Rare", Value = 750, MinW = 1, MaxW = 5, Color = Color3.fromRGB(60, 255, 140), Accent = Color3.fromRGB(20, 80, 50), Size = 1.6, Zones = ALL },
	-- Epic
	{ Id = "captain_cod", Name = "Captain Cod", Rarity = "Epic", Value = 2500, MinW = 5, MaxW = 15, Color = Color3.fromRGB(70, 90, 160), Accent = Color3.fromRGB(240, 240, 240), Size = 1.8, Zones = ALL },
	{ Id = "frost_fang", Name = "Frost Fang", Rarity = "Epic", Value = 3500, MinW = 4, MaxW = 12, Color = Color3.fromRGB(180, 235, 255), Accent = Color3.fromRGB(60, 120, 200), Size = 1.8, Zones = DEEP },
	{ Id = "lava_koi", Name = "Lava Koi", Rarity = "Epic", Value = 5000, MinW = 3, MaxW = 10, Color = Color3.fromRGB(255, 90, 30), Accent = Color3.fromRGB(255, 220, 60), Size = 1.7, Zones = DEEP },
	-- Legendary
	{ Id = "golden_gulper", Name = "Golden Gulper", Rarity = "Legendary", Value = 20000, MinW = 10, MaxW = 30, Color = Color3.fromRGB(255, 200, 50), Accent = Color3.fromRGB(255, 250, 200), Size = 2.2, Zones = ALL },
	{ Id = "thunder_tuna", Name = "Thunder Tuna", Rarity = "Legendary", Value = 32000, MinW = 20, MaxW = 60, Color = Color3.fromRGB(70, 70, 200), Accent = Color3.fromRGB(255, 255, 90), Size = 2.4, Zones = DEEP },
	{ Id = "moon_ray", Name = "Moon Ray", Rarity = "Legendary", Value = 45000, MinW = 15, MaxW = 40, Color = Color3.fromRGB(200, 200, 255), Accent = Color3.fromRGB(110, 110, 180), Size = 2.4, Zones = DEEP },
	-- Mythic
	{ Id = "kraken_jr", Name = "Kraken Jr.", Rarity = "Mythic", Value = 200000, MinW = 40, MaxW = 120, Color = Color3.fromRGB(160, 40, 90), Accent = Color3.fromRGB(255, 170, 200), Size = 2.8, Zones = DEEP },
	{ Id = "crystal_leviathan", Name = "Crystal Leviathan", Rarity = "Mythic", Value = 350000, MinW = 60, MaxW = 200, Color = Color3.fromRGB(150, 255, 255), Accent = Color3.fromRGB(80, 160, 255), Size = 3, Zones = DEEP },
	-- Secret
	{ Id = "void_whale", Name = "Void Whale", Rarity = "Secret", Value = 2500000, MinW = 500, MaxW = 2000, Color = Color3.fromRGB(25, 10, 45), Accent = Color3.fromRGB(170, 80, 255), Size = 3.6, Zones = ABYSS },
	{ Id = "shark_king", Name = "Ancient Shark King", Rarity = "Secret", Value = 4000000, MinW = 300, MaxW = 1200, Color = Color3.fromRGB(90, 100, 110), Accent = Color3.fromRGB(255, 215, 0), Size = 3.6, Zones = ABYSS },
} :: { FishDef }

export type Mutation = { Id: string, Mult: number, Chance: number, Color: Color3?, Material: Enum.Material? }

-- Chance pro Fang. Events können Chancen erhöhen.
Config.Mutations = {
	{ Id = "Golden", Mult = 2, Chance = 0.06, Color = Color3.fromRGB(255, 205, 60), Material = Enum.Material.Foil },
	{ Id = "Diamond", Mult = 3, Chance = 0.025, Color = Color3.fromRGB(190, 240, 255), Material = Enum.Material.Glass },
	{ Id = "Tidal", Mult = 4, Chance = 0, Color = Color3.fromRGB(40, 220, 255), Material = Enum.Material.Neon },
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
	Source: string, -- "Shop", "Code", "Referral", "GamePass"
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
} :: { Rod }

------------------------------------------------------------------------
-- Events (laufen automatisch)
------------------------------------------------------------------------
Config.Events = {
	Interval = 900, -- alle 15 Minuten
	Duration = 300, -- 5 Minuten
	List = {
		{ Id = "LuckyTide", Name = "LUCKY TIDE", Luck = 2, Mutation = "Tidal", MutationChance = 0.05, Color = Color3.fromRGB(40, 220, 255) },
		{ Id = "GoldenHour", Name = "GOLDEN HOUR", Luck = 1.25, Mutation = "Golden", MutationChance = 0.25, Color = Color3.fromRGB(255, 205, 60) },
	},
}

------------------------------------------------------------------------
-- Belohnungen
------------------------------------------------------------------------
-- Codes: Großschreibung egal. Reward-Felder: Cash, Rod, LuckMinutes, MysteryBait. Expires = os.time() oder nil.
Config.Codes = {
	TIKTOK = { Rod = "tiktok", Cash = 1000 },
	RELEASE = { Cash = 2500, LuckMinutes = 15 },
	REELTHIEVES = { MysteryBait = 1 },
} :: { [string]: { Cash: number?, Rod: string?, LuckMinutes: number?, MysteryBait: number?, Expires: number? } }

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
export type PassDef = { Key: string, Name: string, Description: string, Price: number, Icon: string }
export type ProductDef = { Key: string, Name: string, Description: string, Price: number, Icon: string }

Config.GamePasses = {
	{ Key = "VIP", Name = "VIP", Description = "1.5x cash, +25% luck, golden VIP tag", Price = 349, Icon = "👑" },
	{ Key = "DoubleCash", Name = "2x Cash", Description = "Double all cash forever", Price = 299, Icon = "💰" },
	{ Key = "AutoFish", Name = "Auto Reel", Description = "The reel minigame plays itself", Price = 249, Icon = "🤖" },
	{ Key = "LuckyAngler", Name = "Lucky Angler", Description = "2x luck forever", Price = 399, Icon = "🍀" },
	{ Key = "BigAquarium", Name = "Big Aquarium", Description = "+5 aquarium slots", Price = 199, Icon = "🐠" },
	{ Key = "MythicRod", Name = "Mythic Rod", Description = "Exclusive rod: 5x luck, 2x speed", Price = 499, Icon = "🎣" },
} :: { PassDef }

Config.DevProducts = {
	{ Key = "CashSmall", Name = "Cash Pack S", Description = "15 min of income (min $2.5K)", Price = 49, Icon = "💵" },
	{ Key = "CashMedium", Name = "Cash Pack M", Description = "1 hour of income (min $15K)", Price = 199, Icon = "💵" },
	{ Key = "CashLarge", Name = "Cash Pack L", Description = "5 hours of income (min $100K)", Price = 699, Icon = "💵" },
	{ Key = "ServerLuck", Name = "2x Server Luck", Description = "Everyone in the server gets 2x luck for 15 min", Price = 199, Icon = "🌟" },
	{ Key = "PersonalLuck", Name = "3x Luck Potion", Description = "3x luck for 10 min", Price = 99, Icon = "🧪" },
	{ Key = "MysteryBait", Name = "Mystery Bait", Description = "Your next catch is Epic or better (see odds)", Price = 149, Icon = "🎁" },
} :: { ProductDef }

-- Wahrscheinlichkeiten für Mystery Bait (müssen laut Roblox-Regeln vor dem Kauf sichtbar sein)
Config.MysteryBaitOdds = {
	{ Rarity = "Epic", Chance = 0.70 },
	{ Rarity = "Legendary", Chance = 0.25 },
	{ Rarity = "Mythic", Chance = 0.045 },
	{ Rarity = "Secret", Chance = 0.005 },
}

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

Config.Tutorial = {
	"Welcome to REEL THIEVES! 🎣",
	"Equip your rod, walk onto a dock and hold click to cast.",
	"When a fish bites, hold to keep the green bar on the fish!",
	"Put fish in your aquarium (🎒 Bag) – they earn cash every second.",
	"Step on the GREEN pad at your base to collect cash.",
	"Steal fish from other bases… and lock yours with the RED button!",
}

return Config
