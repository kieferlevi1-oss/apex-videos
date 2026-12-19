--!strict
-- LAUNCH A ROCKET, CATCH ALIENS – zentrale Einstellungen.
-- Balancing, Zonen, Aliens, Raketen, Codes und Robux-Angebote stehen alle hier.
-- Robux-IDs stehen getrennt in ProductIds.luau (wird vom Veröffentlichungs-Skript geschrieben).

local ProductIds = require(script.Parent.ProductIds)

local Config = {}

Config.GameName = "Launch a Rocket, Catch Aliens"
Config.ShortName = "Rocket Catch"
Config.DataStoreName = "RocketCatch_v1"
Config.Version = "0.2.0"

------------------------------------------------------------------------
-- Wirtschaft
------------------------------------------------------------------------
Config.StartCash = 150
Config.IncomeRate = 0.05 -- Alien im Gehege bringt pro Sekunde 5 % seines Werts
Config.BagSize = 30 -- "Cargo": Aliens, die gerade in keinem Gehege sind
Config.PlotCount = 8 -- Servergröße in Roblox auf 8 stellen
Config.IndexBonusPerAlien = 0.02 -- +2 % Einkommen pro entdeckter Alien-Art
Config.OfflineEarnings = { Rate = 0.5, MaxHours = 6 }

-- Gehege der Raumstation. Start 4, weitere über Bau-Knöpfe IN der Station,
-- +6 mit dem Gamepass "Extra Pens". Preis Gehege n = Cost * Growth ^ (n - 1)
Config.Pens = {
	Start = 4,
	Buildable = 14,
	PassBonus = 6,
	Cost = 400,
	Growth = 1.9,
}
Config.MaxPens = Config.Pens.Start + Config.Pens.Buildable + Config.Pens.PassBonus -- 24

Config.Rebirth = {
	BaseCost = 250000,
	Growth = 5,
	CashBonus = 0.25, -- +25 % Einkommen pro Rebirth
	LuckBonus = 0.05, -- +5 % Glück pro Rebirth
	Ranks = { "Rookie", "Bronze", "Silver", "Gold", "Platinum", "Cosmic" },
}

------------------------------------------------------------------------
-- Klauen und Schutz
------------------------------------------------------------------------
Config.Steal = {
	HoldTime = 1.5,
	CarryWalkSpeed = 11,
	Timeout = 45,
	CatchDistance = 8, -- Dieb berühren = Alien zurück
	StunRange = 30, -- Reichweite des Stun Blasters
	StunSeconds = 2.5,
	StunCooldown = 4,
	LockDuration = 60,
	LockCooldown = 30, -- nach Ablauf kurz verwundbar
	NewPlayerShield = 300, -- Neue Spieler: 5 Minuten Schild
	NewPlayerSeconds = 900, -- gilt als "neu" bis 15 Minuten Spielzeit
}

------------------------------------------------------------------------
-- Raketenflug. Höhe in Studs über der Station.
------------------------------------------------------------------------
Config.Flight = {
	ClimbSpeed = 34, -- Studs pro Sekunde ohne Upgrades
	SideSpeed = 26, -- Lenkung ohne Upgrades
	LaneRadius = 34, -- so weit darf man seitlich vom Startpunkt weg
	BaseFuel = 30, -- Sekunden Flug ohne Upgrades
	MaxFuel = 120,
	BeamRange = 7, -- Fangradius ohne Upgrades
	AlienSpacing = 17, -- alle so viele Studs eine Reihe Aliens
	AliensPerRow = 2,
	ObstacleSpacing = 40,
	RingSpacing = 70,
	HitFuelLoss = 3, -- Sekunden Treibstoff pro Treffer
	RingBoost = 1.6, -- Tempo-Faktor eines Boost-Rings
	RingSeconds = 2,
	RingFuel = 1,
	MaxCatchesPerFlight = 40,
	MinigameFromRank = 4, -- ab Epic braucht es das Timing-Minispiel
	LaunchCooldown = 3,
	CatchCash = 0.1, -- sofortiges Geld beim Fang: 10 % des Werts (Meteor Shower verdoppelt)
	RefillBoost = 1.25, -- Fuel Refill: voller Tank + 25 % schneller
}

------------------------------------------------------------------------
-- Seltenheiten. LuckPower: wie stark Glück diese Seltenheit anhebt.
------------------------------------------------------------------------
export type Rarity = { Id: string, Name: string, Weight: number, Color: Color3, LuckPower: number, Difficulty: number }

Config.Rarities = {
	{ Id = "Common", Name = "Common", Weight = 55, Color = Color3.fromRGB(205, 205, 205), LuckPower = 0, Difficulty = 0.9 },
	{ Id = "Uncommon", Name = "Uncommon", Weight = 26, Color = Color3.fromRGB(90, 220, 110), LuckPower = 0.3, Difficulty = 1.0 },
	{ Id = "Rare", Name = "Rare", Weight = 12, Color = Color3.fromRGB(70, 150, 255), LuckPower = 1, Difficulty = 1.15 },
	{ Id = "Epic", Name = "Epic", Weight = 5, Color = Color3.fromRGB(180, 90, 255), LuckPower = 1, Difficulty = 1.35 },
	{ Id = "Legendary", Name = "Legendary", Weight = 1.6, Color = Color3.fromRGB(255, 190, 40), LuckPower = 1.1, Difficulty = 1.6 },
	{ Id = "Mythic", Name = "Mythic", Weight = 0.35, Color = Color3.fromRGB(255, 60, 120), LuckPower = 1.2, Difficulty = 1.85 },
	{ Id = "Cosmic", Name = "Cosmic", Weight = 0.01, Color = Color3.fromRGB(20, 255, 230), LuckPower = 1.25, Difficulty = 2.2 },
	-- Endziel: der TOM (nur im Schwarzen Loch, extrem selten)
	{ Id = "TOM", Name = "TOM", Weight = 0.0004, Color = Color3.fromRGB(255, 70, 160), LuckPower = 1.2, Difficulty = 2.5 },
} :: { Rarity }

------------------------------------------------------------------------
-- Zonen nach Höhe. Enabled = false: Inhalt kommt mit einem Update.
------------------------------------------------------------------------
export type Zone = {
	Id: string,
	Name: string,
	Icon: string,
	From: number, -- Höhe in Studs
	To: number,
	Luck: number,
	Enabled: boolean,
	Sky: Color3, -- Himmelsfarbe für den Client
	Fog: Color3,
	Obstacle: string, -- Art der Hindernisse
}

Config.Zones = {
	{ Id = "Clouds", Name = "Cloud Kingdom", Icon = "☁️", From = 0, To = 1200, Luck = 1, Enabled = true, Sky = Color3.fromRGB(140, 200, 255), Fog = Color3.fromRGB(220, 240, 255), Obstacle = "Bird" },
	{ Id = "Stratosphere", Name = "Stormy Stratosphere", Icon = "⚡", From = 1200, To = 2600, Luck = 1.6, Enabled = true, Sky = Color3.fromRGB(70, 90, 170), Fog = Color3.fromRGB(120, 130, 200), Obstacle = "Lightning" },
	{ Id = "Orbit", Name = "Junkyard Orbit", Icon = "🛰️", From = 2600, To = 4200, Luck = 2.4, Enabled = true, Sky = Color3.fromRGB(20, 20, 60), Fog = Color3.fromRGB(40, 40, 90), Obstacle = "Junk" },
	{ Id = "Moon", Name = "Bunny Moon", Icon = "🌙", From = 4200, To = 6000, Luck = 3.5, Enabled = false, Sky = Color3.fromRGB(10, 10, 30), Fog = Color3.fromRGB(60, 60, 80), Obstacle = "Meteor" },
	{ Id = "Mars", Name = "Dusty Mars", Icon = "🔴", From = 6000, To = 8000, Luck = 5, Enabled = false, Sky = Color3.fromRGB(80, 30, 20), Fog = Color3.fromRGB(150, 70, 40), Obstacle = "Dust" },
	{ Id = "BlackHole", Name = "Black Hole", Icon = "🕳️", From = 8000, To = 10000, Luck = 7, Enabled = false, Sky = Color3.fromRGB(5, 0, 15), Fog = Color3.fromRGB(40, 0, 60), Obstacle = "Void" },
} :: { Zone }

------------------------------------------------------------------------
-- Größen (multiplizieren den Wert, kombinierbar mit Mutationen)
------------------------------------------------------------------------
export type Size = { Id: string, Chance: number, Mult: number, Scale: number }

Config.Sizes = {
	{ Id = "Mini", Chance = 0.15, Mult = 0.5, Scale = 0.65 },
	{ Id = "", Chance = 0.70, Mult = 1, Scale = 1 }, -- normal (kein Zusatz im Namen)
	{ Id = "Big", Chance = 0.10, Mult = 2, Scale = 1.3 },
	{ Id = "Huge", Chance = 0.04, Mult = 5, Scale = 1.65 },
	{ Id = "Giant", Chance = 0.009, Mult = 10, Scale = 2.1 },
	{ Id = "Titan", Chance = 0.001, Mult = 20, Scale = 2.8 },
} :: { Size }
Config.NormalSize = 2 -- Index von "normal"

------------------------------------------------------------------------
-- Aliens. Value = Wert bei normaler Größe. Shape siehe AlienShapes.
------------------------------------------------------------------------
export type AlienDef = {
	Id: string,
	Name: string,
	Rarity: string,
	Value: number,
	Color: Color3,
	Accent: Color3,
	Size: number,
	Shape: string,
	Zone: string,
	Fact: string, -- lustiger Steckbrief-Satz (für Atlas und TikTok)
	Factory: boolean?, -- nur aus der Alien-Fabrik, nie im Flug
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

Config.Aliens = {
	---------------- Zone 1: Cloud Kingdom (12) ----------------
	{ Id = "puff", Name = "Puff", Rarity = "Common", Value = 12, Color = rgb(245, 248, 255), Accent = rgb(170, 205, 255), Size = 1, Shape = "Cloud", Zone = "Clouds", Fact = "Sneezes tiny rainbows." },
	{ Id = "drizzle_jelly", Name = "Drizzle Jelly", Rarity = "Common", Value = 15, Color = rgb(150, 210, 255), Accent = rgb(90, 150, 230), Size = 1, Shape = "Jelly", Zone = "Clouds", Fact = "Cries when it's happy. It's always happy." },
	{ Id = "fluffbat", Name = "Fluffbat", Rarity = "Common", Value = 18, Color = rgb(255, 205, 225), Accent = rgb(230, 120, 170), Size = 0.9, Shape = "Bird", Zone = "Clouds", Fact = "Flies backwards to look cool." },
	{ Id = "blip", Name = "Blip", Rarity = "Common", Value = 22, Color = rgb(160, 255, 170), Accent = rgb(70, 190, 100), Size = 0.85, Shape = "Blob", Zone = "Clouds", Fact = "Only says 'blip'. Very wise." },
	{ Id = "zephyr_squid", Name = "Zephyr Squid", Rarity = "Uncommon", Value = 70, Color = rgb(190, 235, 255), Accent = rgb(110, 180, 255), Size = 1.1, Shape = "Squid", Zone = "Clouds", Fact = "Swims through wind like water." },
	{ Id = "marshmallow_mole", Name = "Marshmallow Mole", Rarity = "Uncommon", Value = 90, Color = rgb(255, 240, 230), Accent = rgb(255, 170, 150), Size = 1, Shape = "Bunny", Zone = "Clouds", Fact = "Digs tunnels in clouds. Nobody knows why." },
	{ Id = "kite_ray", Name = "Kite Ray", Rarity = "Uncommon", Value = 115, Color = rgb(255, 120, 80), Accent = rgb(255, 230, 90), Size = 1.2, Shape = "Ray", Zone = "Clouds", Fact = "Was a kite once. Got ambitious." },
	{ Id = "sunbeam_sprite", Name = "Sunbeam Sprite", Rarity = "Rare", Value = 450, Color = rgb(255, 225, 90), Accent = rgb(255, 160, 40), Size = 1, Shape = "Star", Zone = "Clouds", Fact = "Charges its phone with sunshine." },
	{ Id = "bubble_whale", Name = "Bubble Whale", Rarity = "Rare", Value = 650, Color = rgb(120, 190, 255), Accent = rgb(230, 245, 255), Size = 1.5, Shape = "Whale", Zone = "Clouds", Fact = "Burps clouds the size of houses." },
	{ Id = "rainbow_noodle", Name = "Rainbow Noodle", Rarity = "Epic", Value = 3500, Color = rgb(255, 90, 160), Accent = rgb(90, 220, 255), Size = 1.3, Shape = "Worm", Zone = "Clouds", Fact = "Tastes like strawberry. Please don't." },
	{ Id = "cumulus_king", Name = "Cumulus King", Rarity = "Legendary", Value = 25000, Color = rgb(250, 250, 255), Accent = rgb(255, 210, 70), Size = 1.8, Shape = "Cloud", Zone = "Clouds", Fact = "Rules the sky. Afraid of hair dryers." },
	{ Id = "toilet_ufo", Name = "Toilet UFO", Rarity = "Mythic", Value = 180000, Color = rgb(240, 245, 250), Accent = rgb(120, 230, 255), Size = 1.6, Shape = "Ufo", Zone = "Clouds", Fact = "Flushed itself into orbit. Twice." },
	-- v0.2: 8 weitere
	{ Id = "dewdrop", Name = "Dewdrop", Rarity = "Common", Value = 25, Color = rgb(170, 240, 255), Accent = rgb(60, 170, 230), Size = 0.8, Shape = "Blob", Zone = "Clouds", Fact = "Wakes up every morning on a leaf." },
	{ Id = "cloud_puffin", Name = "Cloud Puffin", Rarity = "Common", Value = 28, Color = rgb(250, 250, 255), Accent = rgb(255, 150, 60), Size = 0.9, Shape = "Bird", Zone = "Clouds", Fact = "Fishes for raindrops." },
	{ Id = "mist_bunny", Name = "Mist Bunny", Rarity = "Uncommon", Value = 130, Color = rgb(225, 230, 245), Accent = rgb(160, 170, 210), Size = 1, Shape = "Bunny", Zone = "Clouds", Fact = "Disappears when you blink." },
	{ Id = "lemon_jelly", Name = "Lemon Jelly", Rarity = "Uncommon", Value = 150, Color = rgb(255, 245, 120), Accent = rgb(255, 200, 40), Size = 1, Shape = "Jelly", Zone = "Clouds", Fact = "Sour on the outside, sweet on the inside." },
	{ Id = "breeze_crab", Name = "Breeze Crab", Rarity = "Rare", Value = 800, Color = rgb(255, 180, 200), Accent = rgb(255, 255, 255), Size = 1.1, Shape = "Crab", Zone = "Clouds", Fact = "Walks sideways on the wind." },
	{ Id = "pillow_ray", Name = "Pillow Ray", Rarity = "Rare", Value = 950, Color = rgb(240, 225, 255), Accent = rgb(190, 150, 255), Size = 1.3, Shape = "Ray", Zone = "Clouds", Fact = "The comfiest alien. Pilots nap on it." },
	{ Id = "cotton_dragon", Name = "Cotton Dragon", Rarity = "Epic", Value = 5000, Color = rgb(255, 210, 235), Accent = rgb(150, 220, 255), Size = 1.5, Shape = "Dragon", Zone = "Clouds", Fact = "Breathes cotton candy instead of fire." },
	{ Id = "halo_whale", Name = "Halo Whale", Rarity = "Legendary", Value = 40000, Color = rgb(255, 250, 230), Accent = rgb(255, 220, 90), Size = 1.9, Shape = "Whale", Zone = "Clouds", Fact = "Sings so beautifully that clouds cry." },
	-- Fabrik-Aliens (nur aus der Alien-Fabrik)
	{ Id = "gear_puff", Name = "Gear Puff", Rarity = "Common", Value = 32, Color = rgb(200, 205, 215), Accent = rgb(255, 170, 60), Size = 0.9, Shape = "Cloud", Zone = "Clouds", Fact = "🏭 Factory only. Made of 300 tiny gears.", Factory = true },
	{ Id = "rivet_jelly", Name = "Rivet Jelly", Rarity = "Uncommon", Value = 170, Color = rgb(180, 190, 205), Accent = rgb(90, 220, 255), Size = 1, Shape = "Jelly", Zone = "Clouds", Fact = "🏭 Factory only. Squeaks when it wobbles.", Factory = true },
	{ Id = "copper_kite", Name = "Copper Kite", Rarity = "Rare", Value = 1050, Color = rgb(210, 120, 70), Accent = rgb(255, 220, 140), Size = 1.2, Shape = "Ray", Zone = "Clouds", Fact = "🏭 Factory only. Shiny, proud, slightly rusty.", Factory = true },

	---------------- Zone 2: Stormy Stratosphere (12) ----------------
	{ Id = "zap_jelly", Name = "Zap Jelly", Rarity = "Common", Value = 60, Color = rgb(255, 245, 120), Accent = rgb(120, 110, 255), Size = 1, Shape = "Jelly", Zone = "Stratosphere", Fact = "Gives free hairstyles. Shocking ones." },
	{ Id = "thunder_tot", Name = "Thunder Tot", Rarity = "Common", Value = 75, Color = rgb(130, 140, 200), Accent = rgb(255, 240, 90), Size = 0.9, Shape = "Blob", Zone = "Stratosphere", Fact = "Its tantrums cause thunder." },
	{ Id = "static_bunny", Name = "Static Bunny", Rarity = "Uncommon", Value = 220, Color = rgb(220, 220, 255), Accent = rgb(140, 120, 255), Size = 1, Shape = "Bunny", Zone = "Stratosphere", Fact = "Sticks to balloons forever." },
	{ Id = "volt_crab", Name = "Volt Crab", Rarity = "Uncommon", Value = 280, Color = rgb(80, 120, 255), Accent = rgb(255, 255, 140), Size = 1.1, Shape = "Crab", Zone = "Stratosphere", Fact = "Pinches at 9,000 volts." },
	{ Id = "storm_hawk", Name = "Storm Hawk", Rarity = "Rare", Value = 1100, Color = rgb(70, 80, 130), Accent = rgb(140, 230, 255), Size = 1.3, Shape = "Bird", Zone = "Stratosphere", Fact = "Surfs on lightning for fun." },
	{ Id = "plasma_squid", Name = "Plasma Squid", Rarity = "Rare", Value = 1400, Color = rgb(200, 80, 255), Accent = rgb(255, 160, 255), Size = 1.2, Shape = "Squid", Zone = "Stratosphere", Fact = "Glows brighter when you compliment it." },
	{ Id = "robo_bolt", Name = "Robo Bolt", Rarity = "Rare", Value = 1800, Color = rgb(170, 175, 190), Accent = rgb(255, 210, 40), Size = 1.2, Shape = "Robot", Zone = "Stratosphere", Fact = "Runs on batteries and vibes." },
	{ Id = "cyclone_serpent", Name = "Cyclone Serpent", Rarity = "Epic", Value = 9000, Color = rgb(90, 200, 220), Accent = rgb(220, 255, 255), Size = 1.6, Shape = "Worm", Zone = "Stratosphere", Fact = "Spins so fast it forgot its name." },
	{ Id = "aurora_ray", Name = "Aurora Ray", Rarity = "Epic", Value = 12000, Color = rgb(80, 255, 170), Accent = rgb(180, 90, 255), Size = 1.5, Shape = "Ray", Zone = "Stratosphere", Fact = "Paints the northern lights at night." },
	{ Id = "tempest_titan", Name = "Tempest Titan", Rarity = "Legendary", Value = 70000, Color = rgb(60, 60, 110), Accent = rgb(255, 230, 60), Size = 1.9, Shape = "Robot", Zone = "Stratosphere", Fact = "Thunderstorms are just its hiccups." },
	{ Id = "disco_dragon", Name = "Disco Dragon", Rarity = "Mythic", Value = 450000, Color = rgb(255, 80, 200), Accent = rgb(80, 255, 255), Size = 1.8, Shape = "Dragon", Zone = "Stratosphere", Fact = "Only flies to 80s music." },
	-- v0.2: 8 weitere
	{ Id = "spark_puff", Name = "Spark Puff", Rarity = "Common", Value = 85, Color = rgb(255, 250, 200), Accent = rgb(255, 200, 40), Size = 0.9, Shape = "Cloud", Zone = "Stratosphere", Fact = "Crackles when it laughs." },
	{ Id = "hailbat", Name = "Hailbat", Rarity = "Common", Value = 95, Color = rgb(200, 230, 255), Accent = rgb(90, 120, 200), Size = 0.9, Shape = "Bird", Zone = "Stratosphere", Fact = "Throws hailstones at airplanes. Rude." },
	{ Id = "fizz_blob", Name = "Fizz Blob", Rarity = "Common", Value = 110, Color = rgb(150, 255, 230), Accent = rgb(40, 180, 160), Size = 0.85, Shape = "Blob", Zone = "Stratosphere", Fact = "Tastes like lightning soda." },
	{ Id = "neon_jelly", Name = "Neon Jelly", Rarity = "Uncommon", Value = 320, Color = rgb(255, 90, 220), Accent = rgb(90, 255, 255), Size = 1, Shape = "Jelly", Zone = "Stratosphere", Fact = "Brightest party guest in the sky." },
	{ Id = "gale_ray", Name = "Gale Ray", Rarity = "Uncommon", Value = 380, Color = rgb(110, 140, 220), Accent = rgb(220, 240, 255), Size = 1.2, Shape = "Ray", Zone = "Stratosphere", Fact = "Turns every breeze into a hurricane." },
	{ Id = "ion_whale", Name = "Ion Whale", Rarity = "Rare", Value = 2200, Color = rgb(60, 80, 160), Accent = rgb(120, 255, 255), Size = 1.6, Shape = "Whale", Zone = "Stratosphere", Fact = "Its songs mess up your Wi-Fi." },
	{ Id = "rumble_star", Name = "Rumble Star", Rarity = "Epic", Value = 15000, Color = rgb(255, 230, 80), Accent = rgb(120, 90, 255), Size = 1.3, Shape = "Star", Zone = "Stratosphere", Fact = "Every step sounds like thunder." },
	{ Id = "voltage_ufo", Name = "Voltage UFO", Rarity = "Legendary", Value = 95000, Color = rgb(90, 90, 140), Accent = rgb(255, 255, 90), Size = 1.7, Shape = "Ufo", Zone = "Stratosphere", Fact = "Charges itself by flying into storms." },
	-- Fabrik-Aliens
	{ Id = "spark_plug", Name = "Spark Plug", Rarity = "Common", Value = 120, Color = rgb(150, 155, 170), Accent = rgb(255, 230, 60), Size = 0.85, Shape = "Blob", Zone = "Stratosphere", Fact = "🏭 Factory only. Gets excited at 12 volts.", Factory = true },
	{ Id = "tesla_crab", Name = "Tesla Crab", Rarity = "Uncommon", Value = 420, Color = rgb(70, 90, 130), Accent = rgb(120, 230, 255), Size = 1.1, Shape = "Crab", Zone = "Stratosphere", Fact = "🏭 Factory only. Snaps sparks instead of claws.", Factory = true },
	{ Id = "mecha_hawk", Name = "Mecha Hawk", Rarity = "Epic", Value = 16000, Color = rgb(170, 175, 190), Accent = rgb(255, 80, 80), Size = 1.3, Shape = "Bird", Zone = "Stratosphere", Fact = "🏭 Factory only. Has a jetpack. Doesn't need it.", Factory = true },
	{ Id = "nebula_nugget", Name = "Nebula Nugget", Rarity = "Cosmic", Value = 6000000, Color = rgb(40, 20, 90), Accent = rgb(20, 255, 230), Size = 1.4, Shape = "Star", Zone = "Stratosphere", Fact = "Contains a whole tiny galaxy. Handle with care." },

	---------------- Zone 3: Junkyard Orbit (20) ----------------
	{ Id = "scrap_bunny", Name = "Scrap Bunny", Rarity = "Common", Value = 250, Color = rgb(160, 150, 140), Accent = rgb(255, 140, 60), Size = 1, Shape = "Bunny", Zone = "Orbit", Fact = "Built its ears from old antennas." },
	{ Id = "bolt_blob", Name = "Bolt Blob", Rarity = "Common", Value = 280, Color = rgb(140, 150, 165), Accent = rgb(90, 200, 255), Size = 0.9, Shape = "Blob", Zone = "Orbit", Fact = "Eats screws for breakfast." },
	{ Id = "sat_jelly", Name = "Satellite Jelly", Rarity = "Common", Value = 320, Color = rgb(220, 225, 235), Accent = rgb(60, 120, 255), Size = 1, Shape = "Jelly", Zone = "Orbit", Fact = "Picks up 400 TV channels. Watches none." },
	{ Id = "tin_tweety", Name = "Tin Tweety", Rarity = "Common", Value = 360, Color = rgb(190, 195, 200), Accent = rgb(255, 210, 60), Size = 0.9, Shape = "Bird", Zone = "Orbit", Fact = "Its chirp sounds like a dial-up modem." },
	{ Id = "junk_puff", Name = "Junk Puff", Rarity = "Common", Value = 400, Color = rgb(120, 115, 110), Accent = rgb(200, 90, 60), Size = 1, Shape = "Cloud", Zone = "Orbit", Fact = "A cloud of space dust that learned to smile." },
	{ Id = "rust_crab", Name = "Rust Crab", Rarity = "Uncommon", Value = 1200, Color = rgb(170, 90, 50), Accent = rgb(255, 200, 120), Size = 1.1, Shape = "Crab", Zone = "Orbit", Fact = "Collects bottle caps from 1987." },
	{ Id = "dish_ray", Name = "Dish Ray", Rarity = "Uncommon", Value = 1400, Color = rgb(230, 230, 240), Accent = rgb(90, 90, 110), Size = 1.3, Shape = "Ray", Zone = "Orbit", Fact = "Listens to aliens on other planets gossip." },
	{ Id = "orbit_squid", Name = "Orbit Squid", Rarity = "Uncommon", Value = 1600, Color = rgb(60, 70, 120), Accent = rgb(255, 120, 200), Size = 1.2, Shape = "Squid", Zone = "Orbit", Fact = "Has circled Earth 9,000 times. Still lost." },
	{ Id = "comet_worm", Name = "Comet Worm", Rarity = "Uncommon", Value = 1900, Color = rgb(120, 220, 255), Accent = rgb(255, 255, 255), Size = 1.3, Shape = "Worm", Zone = "Orbit", Fact = "Its tail is just 2 km of glitter." },
	{ Id = "space_whale", Name = "Space Whale", Rarity = "Rare", Value = 7000, Color = rgb(40, 50, 100), Accent = rgb(150, 200, 255), Size = 1.8, Shape = "Whale", Zone = "Orbit", Fact = "Swallowed a satellite. Now gets free Wi-Fi." },
	{ Id = "gyro_bot", Name = "Gyro Bot", Rarity = "Rare", Value = 8500, Color = rgb(200, 205, 215), Accent = rgb(80, 255, 150), Size = 1.2, Shape = "Robot", Zone = "Orbit", Fact = "Spins to stay awake." },
	{ Id = "astro_star", Name = "Astro Star", Rarity = "Rare", Value = 10000, Color = rgb(255, 245, 200), Accent = rgb(255, 120, 60), Size = 1.2, Shape = "Star", Zone = "Orbit", Fact = "Wants to be an astronaut when it grows up." },
	{ Id = "lost_probe", Name = "Lost Probe", Rarity = "Rare", Value = 12000, Color = rgb(220, 200, 120), Accent = rgb(90, 90, 100), Size = 1.3, Shape = "Ufo", Zone = "Orbit", Fact = "Sent from Earth in 1977. Never called home." },
	{ Id = "mecha_dragon", Name = "Mecha Dragon", Rarity = "Epic", Value = 55000, Color = rgb(110, 115, 130), Accent = rgb(255, 80, 40), Size = 1.7, Shape = "Dragon", Zone = "Orbit", Fact = "Breathes rocket exhaust." },
	{ Id = "asteroid_crab", Name = "Asteroid Crab", Rarity = "Epic", Value = 65000, Color = rgb(100, 90, 85), Accent = rgb(255, 180, 60), Size = 1.4, Shape = "Crab", Zone = "Orbit", Fact = "Lives inside a hollow asteroid. Pays no rent." },
	{ Id = "nebula_jelly", Name = "Nebula Jelly", Rarity = "Epic", Value = 80000, Color = rgb(150, 60, 220), Accent = rgb(255, 150, 230), Size = 1.4, Shape = "Jelly", Zone = "Orbit", Fact = "Made of 99% stardust, 1% jelly." },
	{ Id = "station_whale", Name = "Station Whale", Rarity = "Legendary", Value = 400000, Color = rgb(210, 215, 225), Accent = rgb(255, 90, 90), Size = 2.1, Shape = "Whale", Zone = "Orbit", Fact = "Has a tiny space station on its back." },
	{ Id = "rocket_bunny", Name = "Rocket Bunny", Rarity = "Legendary", Value = 500000, Color = rgb(255, 255, 255), Accent = rgb(255, 60, 60), Size = 1.4, Shape = "Bunny", Zone = "Orbit", Fact = "Hops so high it never comes down." },
	{ Id = "satellite_king", Name = "Satellite King", Rarity = "Mythic", Value = 2500000, Color = rgb(255, 215, 80), Accent = rgb(80, 160, 255), Size = 2, Shape = "Robot", Zone = "Orbit", Fact = "Rules every satellite. Controls your TV remote." },
	{ Id = "quasar_squid", Name = "Quasar Squid", Rarity = "Cosmic", Value = 25000000, Color = rgb(20, 10, 60), Accent = rgb(255, 255, 255), Size = 1.7, Shape = "Squid", Zone = "Orbit", Fact = "Shines brighter than 1,000 suns. Wear sunglasses." },
	-- Fabrik-Aliens
	{ Id = "drone_bunny", Name = "Drone Bunny", Rarity = "Common", Value = 450, Color = rgb(60, 65, 80), Accent = rgb(80, 255, 140), Size = 1, Shape = "Bunny", Zone = "Orbit", Fact = "🏭 Factory only. Delivers packages nobody ordered.", Factory = true },
	{ Id = "servo_squid", Name = "Servo Squid", Rarity = "Rare", Value = 13000, Color = rgb(180, 185, 200), Accent = rgb(255, 120, 40), Size = 1.2, Shape = "Squid", Zone = "Orbit", Fact = "🏭 Factory only. Eight arms, eight screwdrivers.", Factory = true },
	{ Id = "factory_titan", Name = "Factory Titan", Rarity = "Legendary", Value = 600000, Color = rgb(90, 95, 110), Accent = rgb(255, 200, 40), Size = 2.1, Shape = "Robot", Zone = "Orbit", Fact = "🏭 Factory only. Built the factory that built it.", Factory = true },

	---------------- Endziel (Zone kommt mit Update) ----------------
	{ Id = "tom", Name = "TOM", Rarity = "TOM", Value = 250000000, Color = rgb(227, 11, 92), Accent = rgb(120, 235, 80), Size = 2.2, Shape = "Berry", Zone = "BlackHole", Fact = "The rarest thing in the universe. Floats in a space suit. Nobody knows how he got here." },
} :: { AlienDef }

------------------------------------------------------------------------
-- Mutationen. Chance pro Fang. Events können Chancen erhöhen.
-- Zone gesetzt = nur in dieser Zone möglich.
------------------------------------------------------------------------
export type Mutation = { Id: string, Mult: number, Chance: number, Color: Color3?, Material: Enum.Material?, Zone: string? }

Config.Mutations = {
	{ Id = "Gold", Mult = 2, Chance = 0.05, Color = Color3.fromRGB(255, 205, 60), Material = Enum.Material.Foil },
	{ Id = "Diamond", Mult = 3, Chance = 0.02, Color = Color3.fromRGB(190, 240, 255), Material = Enum.Material.Glass },
	{ Id = "Frost", Mult = 3.5, Chance = 0, Color = Color3.fromRGB(200, 240, 255), Material = Enum.Material.Ice }, -- nur bei Events
	{ Id = "Firework", Mult = 4, Chance = 0, Color = Color3.fromRGB(255, 120, 60), Material = Enum.Material.Neon }, -- Silvester-Event
	{ Id = "Rainbow", Mult = 5, Chance = 0.005, Color = nil, Material = Enum.Material.Neon },
	{ Id = "Galaxy", Mult = 8, Chance = 0.0015, Color = Color3.fromRGB(70, 30, 160), Material = Enum.Material.Glacier },
	{ Id = "Shadow", Mult = 10, Chance = 0.003, Color = Color3.fromRGB(25, 10, 40), Material = Enum.Material.Neon, Zone = "BlackHole" },
} :: { Mutation }

------------------------------------------------------------------------
-- Raketen-Bauteile (Werkbank). Bleiben beim Rebirth NICHT erhalten.
-- Preis Stufe n -> n+1 = Cost * Growth ^ n. Wirkung = Stufe * Step.
------------------------------------------------------------------------
export type Part = { Id: string, Icon: string, Name: string, Text: string, Max: number, Cost: number, Growth: number, Step: number }

Config.Parts = {
	{ Id = "Engine", Icon = "🔥", Name = "Engine", Text = "+15% climb speed per level", Max = 10, Cost = 250, Growth = 2.6, Step = 0.15 },
	{ Id = "Tank", Icon = "⛽", Name = "Fuel Tank", Text = "+9s flight time per level", Max = 10, Cost = 200, Growth = 2.5, Step = 9 },
	{ Id = "Beam", Icon = "🛸", Name = "Catch Beam", Text = "+1 beam range and +8% luck per level", Max = 10, Cost = 350, Growth = 2.7, Step = 1 },
	{ Id = "Hull", Icon = "🛡️", Name = "Hull", Text = "-10% fuel lost on hits per level", Max = 8, Cost = 300, Growth = 2.6, Step = 0.1 },
	{ Id = "Steering", Icon = "🕹️", Name = "Steering", Text = "+10% side speed per level", Max = 8, Cost = 220, Growth = 2.4, Step = 0.1 },
} :: { Part }
Config.BeamLuckPerLevel = 0.08

------------------------------------------------------------------------
-- Raketen (Aussehen + leichte Boosts, höchstens ~10 %)
------------------------------------------------------------------------
export type Rocket = {
	Id: string,
	Name: string,
	Price: number?, -- nil = nicht im Geld-Shop
	Luck: number,
	Speed: number,
	Body: Color3,
	Trim: Color3,
	Flame: Color3,
	Source: string, -- "Shop", "Code", "Referral", "GamePass", "Award", "Leaderboard", "Starter"
}

Config.Rockets = {
	{ Id = "starter", Name = "Tin Can", Price = 0, Luck = 1, Speed = 1, Body = rgb(220, 220, 225), Trim = rgb(230, 70, 60), Flame = rgb(255, 150, 40), Source = "Shop" },
	{ Id = "bottle", Name = "Soda Rocket", Price = 2500, Luck = 1.02, Speed = 1.02, Body = rgb(90, 200, 120), Trim = rgb(240, 240, 240), Flame = rgb(255, 200, 80), Source = "Shop" },
	{ Id = "comet", Name = "Comet Cruiser", Price = 40000, Luck = 1.04, Speed = 1.03, Body = rgb(60, 120, 255), Trim = rgb(255, 255, 255), Flame = rgb(120, 200, 255), Source = "Shop" },
	{ Id = "lava", Name = "Lava Launcher", Price = 600000, Luck = 1.05, Speed = 1.05, Body = rgb(60, 30, 30), Trim = rgb(255, 100, 30), Flame = rgb(255, 80, 20), Source = "Shop" },
	{ Id = "candy", Name = "Candy Comet", Price = 8000000, Luck = 1.07, Speed = 1.05, Body = rgb(255, 150, 210), Trim = rgb(255, 255, 255), Flame = rgb(255, 120, 200), Source = "Shop" },
	-- Spezial-Raketen
	{ Id = "tiktok", Name = "TikTok Rocket", Price = nil, Luck = 1.05, Speed = 1.05, Body = rgb(20, 20, 25), Trim = rgb(255, 40, 90), Flame = rgb(40, 240, 240), Source = "Code" },
	{ Id = "friend", Name = "Crew Rocket", Price = nil, Luck = 1.06, Speed = 1.04, Body = rgb(255, 200, 80), Trim = rgb(255, 120, 200), Flame = rgb(255, 230, 120), Source = "Referral" },
	{ Id = "starter_pack", Name = "Space Cadet", Price = nil, Luck = 1.05, Speed = 1.05, Body = rgb(240, 240, 255), Trim = rgb(60, 140, 255), Flame = rgb(150, 220, 255), Source = "Starter" },
	{ Id = "garage_neon", Name = "Neon Racer", Price = nil, Luck = 1.06, Speed = 1.08, Body = rgb(30, 30, 40), Trim = rgb(0, 255, 160), Flame = rgb(0, 255, 160), Source = "GamePass" },
	{ Id = "garage_gold", Name = "Golden Shuttle", Price = nil, Luck = 1.08, Speed = 1.05, Body = rgb(255, 205, 60), Trim = rgb(255, 255, 255), Flame = rgb(255, 230, 120), Source = "GamePass" },
	{ Id = "garage_ufo", Name = "Saucer X", Price = nil, Luck = 1.07, Speed = 1.07, Body = rgb(170, 180, 200), Trim = rgb(120, 255, 120), Flame = rgb(120, 255, 120), Source = "GamePass" },
	{ Id = "cosmic", Name = "Cosmic Rocket", Price = nil, Luck = 1.1, Speed = 1.1, Body = rgb(40, 20, 90), Trim = rgb(20, 255, 230), Flame = rgb(255, 80, 255), Source = "GamePass" },
	{ Id = "collector", Name = "Collector's Rocket", Price = nil, Luck = 1.08, Speed = 1.06, Body = rgb(255, 245, 150), Trim = rgb(160, 90, 255), Flame = rgb(255, 245, 150), Source = "Award" },
	{ Id = "champion", Name = "Champion Rocket", Price = nil, Luck = 1.06, Speed = 1.06, Body = rgb(255, 215, 0), Trim = rgb(200, 40, 40), Flame = rgb(255, 255, 200), Source = "Leaderboard" },
} :: { Rocket }

-- Welche Raketen der Gamepass "Rocket Garage" freischaltet
Config.GarageRockets = { "garage_neon", "garage_gold", "garage_ufo" }

------------------------------------------------------------------------
-- Server-Events (laufen automatisch alle 20-30 Minuten)
------------------------------------------------------------------------
export type GameEvent = {
	Id: string,
	Name: string,
	Icon: string,
	Text: string,
	Luck: number,
	CashMult: number?,
	Mutation: string?,
	MutationChance: number?,
	ForcedMutation: { Zone: string, Mutation: string }?, -- z. B. Goldener Mond
	TomBoost: number?,
	Weight: number,
	Color: Color3,
}

Config.Events = {
	MinInterval = 1200, -- 20 Minuten
	MaxInterval = 1800, -- 30 Minuten
	Duration = 300, -- 5 Minuten
	List = {
		{ Id = "MeteorShower", Name = "METEOR SHOWER", Icon = "☄️", Text = "More obstacles – but 2x cash from catches!", Luck = 1, CashMult = 2, Weight = 30, Color = Color3.fromRGB(255, 140, 60) },
		{ Id = "CosmicStorm", Name = "COSMIC STORM", Icon = "🌌", Text = "Mutations are way more likely!", Luck = 1.25, Mutation = "Galaxy", MutationChance = 0.03, Weight = 30, Color = Color3.fromRGB(140, 90, 255) },
		{ Id = "GoldenSky", Name = "GOLDEN SKY", Icon = "✨", Text = "Every Cloud alien is GOLD!", Luck = 1.1, ForcedMutation = { Zone = "Clouds", Mutation = "Gold" }, Weight = 25, Color = Color3.fromRGB(255, 210, 60) },
		{ Id = "LuckyLaunch", Name = "LUCKY LAUNCH", Icon = "🍀", Text = "2x luck for everyone!", Luck = 2, Weight = 25, Color = Color3.fromRGB(90, 255, 120) },
		{ Id = "TomSighting", Name = "TOM SIGHTING", Icon = "👀", Text = "Someone saw TOM! 10x TOM chance!", Luck = 1, TomBoost = 10, Weight = 3, Color = Color3.fromRGB(255, 70, 160) },
	} :: { GameEvent },
}

-- Saison-Events mit fester Zeit (Unix-Sekunden, UTC). Mutation wird in dieser Zeit möglich.
Config.Seasons = {
	{ Id = "NewYear", Name = "NEW YEAR FIREWORKS", Starts = 1798675200, Ends = 1799020800, Mutation = "Firework", MutationChance = 0.03 }, -- 31.12.2026 – 04.01.2027
}

------------------------------------------------------------------------
-- Belohnungen
------------------------------------------------------------------------
-- Codes: Großschreibung egal. Expires = Unix-Zeit oder nil.
export type Reward = { Cash: number?, Rocket: string?, LuckMinutes: number?, MysteryCapsule: number?, FuelRefill: number? }

Config.Codes = {
	LAUNCH = { Cash = 2500, LuckMinutes = 15 },
	TIKTOK = { Rocket = "tiktok", Cash = 1000 },
	ZORP = { LuckMinutes = 20 },
	-- Geheimer Follower-Code (nur in einem TikTok verraten)
	SPACECREW = { MysteryCapsule = 2, Cash = 5000 },
} :: { [string]: Reward & { Expires: number? } }

-- Login-Serie: Tag 1 bis 7, wer einen Tag auslässt, fängt von vorn an
Config.DailyRewards = {
	{ Cash = 500 },
	{ Cash = 1500 },
	{ LuckMinutes = 15 },
	{ Cash = 5000 },
	{ MysteryCapsule = 1 },
	{ Cash = 15000 },
	{ MysteryCapsule = 2, LuckMinutes = 30 },
} :: { Reward }

-- Spielzeit-Geschenke pro Sitzung (Minuten)
Config.PlaytimeRewards = {
	{ Minutes = 5, Cash = 500 },
	{ Minutes = 15, LuckMinutes = 10 },
	{ Minutes = 30, Cash = 5000 },
	{ Minutes = 60, MysteryCapsule = 1 },
	{ Minutes = 120, Cash = 50000 },
}

-- Alien-Kapsel (nur fürs Spielgeld, Aufgaben und Codes – NICHT für Robux)
Config.CapsuleOdds = {
	{ Rarity = "Rare", Chance = 0.62 },
	{ Rarity = "Epic", Chance = 0.30 },
	{ Rarity = "Legendary", Chance = 0.07 },
	{ Rarity = "Mythic", Chance = 0.01 },
}

------------------------------------------------------------------------
-- Alien-Fabrik hinter der Station (passiv, Tycoon). Maschinen werden der Reihe
-- nach freigeschaltet (Bauplatte im Boden), danach mit Upgrade-Platten verbessert.
-- Upgrade-Preis Stufe n -> n+1 = Cost * UpgradeFactor * UpgradeGrowth ^ (n - 1)
-- Pos = lokale Position in der Fabrik (lx, lz); Fabrik reicht von lz 76 bis 136.
------------------------------------------------------------------------
export type Machine = {
	Id: string,
	Name: string,
	Icon: string,
	Text: string,
	Kind: string, -- Tower, Belt, Scanner, Sorter, Turbo, Lab, Packer, Core
	Cost: number,
	Max: number,
	Zone: string?, -- nur Türme
	Interval: number?, -- Sekunden pro Alien (Türme, Stufe 1)
	Pos: { X: number, Z: number },
	Color: Color3,
}

Config.Factory = {
	SellMult = 1, -- verkaufter Fabrik-Fang bringt Wert x SellMult (x Geld-Multiplikator)
	Luck = 0.8, -- Fabrik-Glück im Vergleich zum Flug
	KeepRank = 4, -- ohne Sortierer bleiben Epic+ immer erhalten (nie verkauft)
	UpgradeFactor = 0.5,
	UpgradeGrowth = 1.65,
	TowerSpeedPerLevel = 0.1, -- -10 % Zeit pro Turm-Stufe
	BeltSpeed = 1.4,
	TurboPerLevel = 0.15,
	ScannerPerLevel = 0.5, -- Mutations-Chance x (1 + 0.5 * Stufe)
	LabPerLevel = 0.1,
	PackerPerLevel = 0.2,
	CoreLuckPerLevel = 0.2,
	CoreMutationPerLevel = 0.5,
	Machines = {
		{ Id = "cloud_tower", Name = "Cloud Beam Tower", Icon = "☁️", Text = "Beams a Cloud alien down every few seconds", Kind = "Tower", Zone = "Clouds", Interval = 8, Cost = 100000, Max = 10, Pos = { X = -22, Z = 108 }, Color = rgb(120, 200, 255) },
		{ Id = "belt", Name = "Conveyor Belt", Icon = "➡️", Text = "+40% speed for all towers", Kind = "Belt", Cost = 300000, Max = 1, Pos = { X = 0, Z = 94 }, Color = rgb(255, 200, 60) },
		{ Id = "scanner", Name = "Mutation Scanner", Icon = "🧬", Text = "+50% mutation chance per level", Kind = "Scanner", Cost = 1000000, Max = 8, Pos = { X = 4, Z = 94 }, Color = rgb(90, 255, 220) },
		{ Id = "sorter", Name = "Smart Sorter", Icon = "🗂️", Text = "Keeps Rare+ aliens (Lv 2: Uncommon+) instead of selling", Kind = "Sorter", Cost = 3000000, Max = 2, Pos = { X = 17, Z = 94 }, Color = rgb(120, 255, 120) },
		{ Id = "storm_tower", Name = "Storm Tower", Icon = "⚡", Text = "Beams Stratosphere aliens", Kind = "Tower", Zone = "Stratosphere", Interval = 11, Cost = 10000000, Max = 10, Pos = { X = -8, Z = 108 }, Color = rgb(150, 120, 255) },
		{ Id = "turbo", Name = "Turbo Generator", Icon = "🔋", Text = "+15% speed for all towers per level", Kind = "Turbo", Cost = 30000000, Max = 10, Pos = { X = 22, Z = 126 }, Color = rgb(255, 150, 40) },
		{ Id = "lab", Name = "Luck Lab", Icon = "🍀", Text = "+10% factory luck per level", Kind = "Lab", Cost = 100000000, Max = 10, Pos = { X = -22, Z = 126 }, Color = rgb(120, 255, 150) },
		{ Id = "orbit_tower", Name = "Orbit Tower", Icon = "🛰️", Text = "Beams Junkyard Orbit aliens", Kind = "Tower", Zone = "Orbit", Interval = 15, Cost = 300000000, Max = 10, Pos = { X = 6, Z = 108 }, Color = rgb(255, 120, 200) },
		{ Id = "packer", Name = "Packing Robot", Icon = "🤖", Text = "+20% sell value per level", Kind = "Packer", Cost = 1000000000, Max = 10, Pos = { X = 24, Z = 108 }, Color = rgb(200, 205, 220) },
		{ Id = "core", Name = "Galaxy Core", Icon = "🌌", Text = "+20% luck and +50% mutations per level", Kind = "Core", Cost = 5000000000, Max = 5, Pos = { X = 0, Z = 126 }, Color = rgb(170, 80, 255) },
	} :: { Machine },
}

------------------------------------------------------------------------
-- Auszeichnungen. Stat siehe AlienLogic.AwardProgress.
------------------------------------------------------------------------
export type Award = { Id: string, Icon: string, Name: string, Text: string, Stat: string, Rarity: string?, Goal: number, Reward: Reward }

Config.Awards = {
	{ Id = "catch10", Icon = "🛸", Name = "First Contact", Text = "Catch 10 aliens", Stat = "Caught", Goal = 10, Reward = { Cash = 500 } },
	{ Id = "catch100", Icon = "🛸", Name = "Alien Wrangler", Text = "Catch 100 aliens", Stat = "Caught", Goal = 100, Reward = { Cash = 5000, LuckMinutes = 10 } },
	{ Id = "catch500", Icon = "🛸", Name = "Space Ranger", Text = "Catch 500 aliens", Stat = "Caught", Goal = 500, Reward = { Cash = 50000, MysteryCapsule = 2 } },
	{ Id = "catch2500", Icon = "🛸", Name = "Galaxy Legend", Text = "Catch 2,500 aliens", Stat = "Caught", Goal = 2500, Reward = { Cash = 500000, MysteryCapsule = 5 } },
	{ Id = "atlas10", Icon = "📖", Name = "Alien Fan", Text = "Discover 10 species", Stat = "Species", Goal = 10, Reward = { Cash = 5000 } },
	{ Id = "atlas20", Icon = "📖", Name = "Xenologist", Text = "Discover 20 species", Stat = "Species", Goal = 20, Reward = { Rocket = "collector" } },
	{ Id = "zoneClouds", Icon = "☁️", Name = "Cloud Collector", Text = "Complete the Cloud Kingdom page", Stat = "Zone", Rarity = "Clouds", Goal = 12, Reward = { Cash = 20000, MysteryCapsule = 1 } },
	{ Id = "zoneStratosphere", Icon = "⚡", Name = "Storm Chaser", Text = "Complete the Stratosphere page", Stat = "Zone", Rarity = "Stratosphere", Goal = 12, Reward = { Cash = 250000, MysteryCapsule = 3 } },
	{ Id = "zoneOrbit", Icon = "🛰️", Name = "Junk Collector", Text = "Complete the Junkyard Orbit page", Stat = "Zone", Rarity = "Orbit", Goal = 12, Reward = { Cash = 2500000, MysteryCapsule = 5 } },
	{ Id = "alt4000", Icon = "🛰️", Name = "In Orbit", Text = "Fly 4,000 high", Stat = "Altitude", Goal = 4000, Reward = { Cash = 1000000, LuckMinutes = 30 } },
	{ Id = "factory1", Icon = "🏭", Name = "Factory Owner", Text = "Build your first factory machine", Stat = "Factory", Goal = 1, Reward = { Cash = 25000, LuckMinutes = 15 } },
	{ Id = "factory5", Icon = "🏭", Name = "Industrialist", Text = "Build 5 factory machines", Stat = "Factory", Goal = 5, Reward = { Cash = 2000000, MysteryCapsule = 3 } },
	{ Id = "factory10", Icon = "🏭", Name = "Alien Tycoon", Text = "Build the whole factory", Stat = "Factory", Goal = 10, Reward = { Cash = 500000000, MysteryCapsule = 10 } },
	{ Id = "legendary1", Icon = "⭐", Name = "Living Legend", Text = "Catch a Legendary or better", Stat = "Rarity", Rarity = "Legendary", Goal = 1, Reward = { Cash = 10000, LuckMinutes = 15 } },
	{ Id = "mythic1", Icon = "🔥", Name = "Myth Hunter", Text = "Catch a Mythic or better", Stat = "Rarity", Rarity = "Mythic", Goal = 1, Reward = { Cash = 100000, MysteryCapsule = 2 } },
	{ Id = "cosmic1", Icon = "🌌", Name = "Touched the Cosmos", Text = "Catch a Cosmic alien", Stat = "Rarity", Rarity = "Cosmic", Goal = 1, Reward = { Cash = 5000000, MysteryCapsule = 10 } },
	{ Id = "steal1", Icon = "🦝", Name = "Sticky Fingers", Text = "Steal an alien", Stat = "Steals", Goal = 1, Reward = { Cash = 1000 } },
	{ Id = "steal25", Icon = "🦝", Name = "Master Thief", Text = "Steal 25 aliens", Stat = "Steals", Goal = 25, Reward = { Cash = 100000, LuckMinutes = 30 } },
	{ Id = "alt1000", Icon = "🚀", Name = "Above the Clouds", Text = "Fly 1,000 high", Stat = "Altitude", Goal = 1000, Reward = { Cash = 2000 } },
	{ Id = "alt2500", Icon = "🚀", Name = "Edge of Space", Text = "Fly 2,500 high", Stat = "Altitude", Goal = 2500, Reward = { Cash = 100000, LuckMinutes = 20 } },
	{ Id = "earn1m", Icon = "💰", Name = "Millionaire", Text = "Earn $1M in total", Stat = "Earned", Goal = 1000000, Reward = { Cash = 50000 } },
	{ Id = "earn1b", Icon = "💰", Name = "Billionaire", Text = "Earn $1B in total", Stat = "Earned", Goal = 1000000000, Reward = { Cash = 25000000, MysteryCapsule = 3 } },
	{ Id = "rebirth1", Icon = "♻️", Name = "Fresh Start", Text = "Rebirth once", Stat = "Rebirths", Goal = 1, Reward = { Cash = 5000, LuckMinutes = 15 } },
	{ Id = "build10", Icon = "🏗️", Name = "Station Builder", Text = "Build 10 pens", Stat = "Built", Goal = 10, Reward = { Cash = 25000, LuckMinutes = 15 } },
} :: { Award }

------------------------------------------------------------------------
-- Aussehen der Station nach gebauten Gehegen
------------------------------------------------------------------------
export type Look = { At: number, Name: string, Material: Enum.Material, Floor: Color3?, Trim: Color3? }

Config.BaseLooks = {
	{ At = 0, Name = "Scrap", Material = Enum.Material.DiamondPlate, Floor = nil, Trim = nil },
	{ At = 4, Name = "Steel", Material = Enum.Material.Metal, Floor = Color3.fromRGB(150, 160, 175), Trim = Color3.fromRGB(90, 200, 255) },
	{ At = 8, Name = "Chrome", Material = Enum.Material.Foil, Floor = Color3.fromRGB(200, 210, 220), Trim = Color3.fromRGB(120, 255, 200) },
	{ At = 12, Name = "Gold", Material = Enum.Material.Foil, Floor = Color3.fromRGB(235, 185, 70), Trim = Color3.fromRGB(255, 225, 110) },
	{ At = 14, Name = "Galaxy", Material = Enum.Material.Glacier, Floor = Color3.fromRGB(75, 45, 140), Trim = Color3.fromRGB(255, 120, 240) },
} :: { Look }

Config.Friends = {
	BoostPerFriend = 0.1, -- +10 % Geld pro Freund im Server
	MaxBoost = 0.4,
	ReferralInviteeCash = 1000, -- Willkommensgeschenk
	ReferralInviterCash = 5000, -- pro eingeladenem Freund
	ReferralInviterLuckMinutes = 15, -- Glücks-Trank pro eingeladenem Freund
	ReferralRocketAt = 3, -- ab 3 Freunden gibt es die Crew Rocket
}

------------------------------------------------------------------------
-- Robux (IDs kommen aus ProductIds.luau; 0 = noch nicht angelegt -> versteckt)
-- Where: an welchem Ort im Spiel das Angebot erscheint (zusätzlich im kleinen Shop).
------------------------------------------------------------------------
export type PassDef = { Key: string, Name: string, Description: string, Price: number, Icon: string, Where: string }
export type ProductDef = { Key: string, Name: string, Description: string, Price: number, Icon: string, Where: string }

Config.GamePasses = {
	{ Key = "VIP", Name = "VIP", Description = "+10% cash, +10% luck, VIP lounge and chat tag", Price = 349, Icon = "👑", Where = "Lobby" },
	{ Key = "DoubleCash", Name = "2x Cash", Description = "Double all cash forever", Price = 299, Icon = "💰", Where = "Collect" },
	{ Key = "DoubleLuck", Name = "2x Luck", Description = "2x luck forever", Price = 399, Icon = "🍀", Where = "NearMiss" },
	{ Key = "AutoCatch", Name = "Auto Catch", Description = "Bigger beam + the catch minigame plays itself", Price = 249, Icon = "🤖", Where = "Workbench" },
	{ Key = "TurboEngine", Name = "Turbo Engine", Description = "+50% climb speed forever", Price = 299, Icon = "🚀", Where = "Workbench" },
	{ Key = "ExtraPens", Name = "Extra Pens", Description = "+6 alien pens in your station", Price = 199, Icon = "🏗️", Where = "Station" },
	{ Key = "ProThief", Name = "Pro Thief", Description = "Run faster while carrying a stolen alien", Price = 199, Icon = "🦝", Where = "Caught" },
	{ Key = "RocketGarage", Name = "Rocket Garage", Description = "3 exclusive rockets with small boosts", Price = 349, Icon = "🛠️", Where = "Hangar" },
	{ Key = "CosmicRocket", Name = "Cosmic Rocket", Description = "The best rocket: 1.1x luck + 1.1x speed", Price = 999, Icon = "🌌", Where = "Hangar" },
} :: { PassDef }

Config.DevProducts = {
	{ Key = "LuckSmall", Name = "Mini Luck Potion", Description = "2x luck for 5 min", Price = 25, Icon = "🧪", Where = "NearMiss" },
	{ Key = "LuckPotion", Name = "Luck Potion", Description = "2x luck for 15 min", Price = 99, Icon = "🧪", Where = "NearMiss" },
	{ Key = "FuelRefill", Name = "Fuel Refill", Description = "Next flight: full tank + boost", Price = 49, Icon = "⛽", Where = "Launch" },
	{ Key = "ServerLuck", Name = "Server Luck", Description = "Everyone gets 2x luck for 10 min", Price = 199, Icon = "🌟", Where = "Lobby" },
	{ Key = "CashSmall", Name = "Cash Pack S", Description = "15 min of income (min $2.5K)", Price = 49, Icon = "💵", Where = "Collect" },
	{ Key = "CashMedium", Name = "Cash Pack M", Description = "1 hour of income (min $15K)", Price = 199, Icon = "💵", Where = "Collect" },
	{ Key = "CashLarge", Name = "Cash Pack L", Description = "5 hours of income (min $100K)", Price = 699, Icon = "💵", Where = "Collect" },
	{ Key = "InstantShield", Name = "Instant Shield", Description = "Nobody can steal from you for 10 min", Price = 79, Icon = "🛡️", Where = "Stolen" },
	{ Key = "RevengeRocket", Name = "Revenge Rocket", Description = "Teleport to your last thief's station", Price = 49, Icon = "😤", Where = "Stolen" },
	{ Key = "StarterPack", Name = "Space Cadet Pack", Description = "Sunbeam Sprite (Rare) + 2 luck potions + Space Cadet rocket + cash", Price = 49, Icon = "🎁", Where = "Starter" },
} :: { ProductDef }

Config.StarterPack = {
	Hours = 24, -- so lange nach dem ersten Fang sichtbar
	Rocket = "starter_pack",
	LuckMinutes = 30, -- "2 Glücks-Tränke"
	Cash = 5000,
	AlienId = "sunbeam_sprite", -- festes Rare-Alien (kein Zufall für Robux)
}

Config.CashPack = {
	CashSmall = { Minutes = 15, Min = 2500 },
	CashMedium = { Minutes = 60, Min = 15000 },
	CashLarge = { Minutes = 300, Min = 100000 },
}

Config.Luck = {
	VIP = 1.1,
	DoubleLuck = 2,
	ServerLuck = 2,
	ServerLuckMinutes = 10,
	PersonalPotion = 2,
	PotionMinutes = { LuckSmall = 5, LuckPotion = 15 },
	VIPCash = 1.1,
	TurboEngine = 1.5,
	AutoCatchRange = 3, -- zusätzliche Fangreichweite
	InstantShieldMinutes = 10,
	ProThiefSpeed = 6,
}

Config.ProductIds = ProductIds

------------------------------------------------------------------------
-- Schnellzugriffe
------------------------------------------------------------------------
Config.AlienById = {} :: { [string]: AlienDef }
for _, a in Config.Aliens do
	Config.AlienById[a.Id] = a
end
Config.RarityById = {} :: { [string]: Rarity }
Config.RarityRank = {} :: { [string]: number }
for i, r in Config.Rarities do
	Config.RarityById[r.Id] = r
	Config.RarityRank[r.Id] = i
end
Config.ZoneById = {} :: { [string]: Zone }
Config.ZoneIndex = {} :: { [string]: number }
for i, z in Config.Zones do
	Config.ZoneById[z.Id] = z
	Config.ZoneIndex[z.Id] = i
end
Config.RocketById = {} :: { [string]: Rocket }
for _, r in Config.Rockets do
	Config.RocketById[r.Id] = r
end
Config.MutationById = {} :: { [string]: Mutation }
for _, m in Config.Mutations do
	Config.MutationById[m.Id] = m
end
Config.PartById = {} :: { [string]: Part }
for _, p in Config.Parts do
	Config.PartById[p.Id] = p
end
Config.AwardById = {} :: { [string]: Award }
for _, a in Config.Awards do
	Config.AwardById[a.Id] = a
end

Config.MachineById = {} :: { [string]: Machine }
for _, m in Config.Factory.Machines do
	Config.MachineById[m.Id] = m
end

-- Zonen-Auszeichnung = ganze Atlas-Seite (inkl. Fabrik-Aliens)
for _, a in Config.Awards do
	if a.Stat == "Zone" and a.Rarity then
		local n = 0
		for _, def in Config.Aliens do
			if def.Zone == a.Rarity then
				n += 1
			end
		end
		a.Goal = n
	end
end

-- Anzahl Aliens in offenen Zonen (für "Atlas komplett")
Config.OpenAlienCount = 0
for _, a in Config.Aliens do
	if Config.ZoneById[a.Zone].Enabled then
		Config.OpenAlienCount += 1
	end
end

-- Kurze Sprechblasen von Professor Zorp (Einstieg ohne Text-Tutorial)
Config.Tutorial = {
	Start = "Quick, the aliens escaped! Jump in your rocket! 🚀",
	Launch = "Press LAUNCH!",
	Steer = "Steer into aliens – your beam catches them!",
	Back = "Nice catch! Your aliens earn cash in their pens.",
	Build = "Walk onto a glowing BUILD button to add more pens!",
}

return Config
