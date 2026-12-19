--!strict
-- Körperformen der Aliens. Alle Maße gelten für Größe 1, Gesicht zeigt nach +X.
-- AlienModel baut Körper, Augen und Krone; Extra ergänzt Tentakel, Flügel usw.

local AlienShapes = {}

-- kind: "Ball", "Block" oder "Wedge"
export type Add = (name: string, kind: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?) -> ()
export type Ctx = { Add: Add, Main: Color3, Accent: Color3, Glow: Enum.Material }
export type Shape = {
	Body: Vector3,
	Kind: string,
	Eye: Vector3,
	EyeSize: number,
	Crown: Vector3?,
	Spots: boolean,
	Extra: (Ctx) -> (),
}

local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(30, 30, 40)
local LEAF = Color3.fromRGB(70, 190, 60)

local function turn(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

-- Fühler mit leuchtender Kugel
local function antennas(c: Ctx, x: number, y: number, spread: number, height: number)
	for _, side in { -1, 1 } do
		c.Add("Antenna", "Block", Vector3.new(0.1, height, 0.1), CFrame.new(x, y + height / 2, side * spread) * turn(side * 15, 0, 0), c.Main)
		c.Add("AntennaTip", "Ball", Vector3.one * 0.32, CFrame.new(x, y + height, side * (spread + height * 0.26)), c.Accent, Enum.Material.Neon)
	end
end

local function wings(c: Ctx, x: number, y: number, z: number, length: number)
	for _, side in { -1, 1 } do
		c.Add("Wing", "Ball", Vector3.new(0.9, 0.16, length), CFrame.new(x, y, side * (z + length * 0.4)) * turn(side * -20, 0, 0), c.Accent, c.Glow)
	end
end

local function tentacles(c: Ctx, count: number, radius: number, y: number, length: number)
	for i = 1, count do
		local a = (i / count) * math.pi * 2
		c.Add("Tentacle", "Ball", Vector3.new(0.26, length, 0.26), CFrame.new(math.cos(a) * radius, y - length / 2, math.sin(a) * radius) * turn(math.sin(a) * 12, 0, math.cos(a) * -12), c.Accent, c.Glow)
	end
end

-- Punkte gleichmäßig auf einer Kugel verteilt
local function spherePoints(count: number): { Vector3 }
	local points = {}
	for i = 1, count do
		local y = 1 - 2 * (i - 0.5) / count
		local r = math.sqrt(1 - y * y)
		local a = i * 2.399963
		table.insert(points, Vector3.new(math.cos(a) * r, y, math.sin(a) * r))
	end
	return points
end

AlienShapes.List = {
	-- Wolke aus mehreren Kugeln
	Cloud = {
		Body = Vector3.new(2, 1.6, 1.8), Kind = "Ball", Eye = Vector3.new(0.92, 0.15, 0.35), EyeSize = 0.36, Crown = Vector3.new(0, 1.2, 0), Spots = false,
		Extra = function(c)
			for _, p in { Vector3.new(-0.7, 0.3, 0.5), Vector3.new(-0.7, 0.2, -0.5), Vector3.new(0.2, 0.7, 0), Vector3.new(-0.2, -0.3, 0.7), Vector3.new(-0.2, -0.3, -0.7) } do
				c.Add("Puff", "Ball", Vector3.new(1.2, 1.1, 1.2), CFrame.new(p), c.Main)
			end
			c.Add("Cheek", "Ball", Vector3.new(0.12, 0.25, 0.35), CFrame.new(0.95, -0.25, 0.55), c.Accent)
			c.Add("Cheek", "Ball", Vector3.new(0.12, 0.25, 0.35), CFrame.new(0.95, -0.25, -0.55), c.Accent)
		end,
	},
	-- Qualle: Kuppel + Tentakel
	Jelly = {
		Body = Vector3.new(1.8, 1.4, 1.8), Kind = "Ball", Eye = Vector3.new(0.78, 0.2, 0.35), EyeSize = 0.32, Crown = Vector3.new(0, 0.95, 0), Spots = true,
		Extra = function(c)
			c.Add("Rim", "Ball", Vector3.new(1.9, 0.3, 1.9), CFrame.new(0, -0.45, 0), c.Accent, c.Glow)
			tentacles(c, 6, 0.6, -0.5, 1.3)
		end,
	},
	-- Vogel/Fledermaus: runder Körper, große Flügel, Schnabel
	Bird = {
		Body = Vector3.new(1.6, 1.5, 1.4), Kind = "Ball", Eye = Vector3.new(0.65, 0.3, 0.32), EyeSize = 0.34, Crown = Vector3.new(0, 0.95, 0), Spots = false,
		Extra = function(c)
			wings(c, -0.1, 0.25, 0.55, 1.6)
			c.Add("Beak", "Wedge", Vector3.new(0.3, 0.25, 0.45), CFrame.new(0.85, 0, 0) * turn(0, 90, 0), c.Accent)
			c.Add("Tail", "Ball", Vector3.new(0.7, 0.18, 0.6), CFrame.new(-0.85, 0.1, 0) * turn(0, 0, 25), c.Accent, c.Glow)
		end,
	},
	-- Schleim-Klecks mit Fühlern
	Blob = {
		Body = Vector3.new(1.7, 1.4, 1.7), Kind = "Ball", Eye = Vector3.new(0.72, 0.25, 0.3), EyeSize = 0.4, Crown = Vector3.new(0, 0.95, 0), Spots = true,
		Extra = function(c)
			c.Add("Base", "Ball", Vector3.new(2, 0.5, 2), CFrame.new(0, -0.55, 0), c.Main)
			antennas(c, 0, 0.55, 0.3, 0.7)
			c.Add("Mouth", "Ball", Vector3.new(0.1, 0.18, 0.5), CFrame.new(0.82, -0.2, 0), DARK)
		end,
	},
	-- Tintenfisch: langer Kopf, Tentakel unten
	Squid = {
		Body = Vector3.new(1.3, 2, 1.3), Kind = "Ball", Eye = Vector3.new(0.55, -0.1, 0.3), EyeSize = 0.34, Crown = Vector3.new(0, 1.2, 0), Spots = true,
		Extra = function(c)
			c.Add("Fin", "Ball", Vector3.new(0.2, 0.7, 1.8), CFrame.new(0, 0.75, 0), c.Accent, c.Glow)
			tentacles(c, 8, 0.4, -0.8, 1.2)
		end,
	},
	-- Hase mit langen Ohren
	Bunny = {
		Body = Vector3.new(1.5, 1.4, 1.4), Kind = "Ball", Eye = Vector3.new(0.62, 0.2, 0.3), EyeSize = 0.34, Crown = Vector3.new(0, 1.6, 0), Spots = false,
		Extra = function(c)
			for _, side in { -1, 1 } do
				c.Add("Ear", "Ball", Vector3.new(0.3, 1.2, 0.45), CFrame.new(-0.1, 1.15, side * 0.35) * turn(side * 10, 0, 0), c.Main)
				c.Add("EarInside", "Ball", Vector3.new(0.12, 0.9, 0.28), CFrame.new(0.02, 1.15, side * 0.35) * turn(side * 10, 0, 0), c.Accent)
				c.Add("Foot", "Ball", Vector3.new(0.6, 0.3, 0.4), CFrame.new(0.3, -0.7, side * 0.4), c.Main)
			end
			c.Add("Nose", "Ball", Vector3.one * 0.2, CFrame.new(0.75, -0.05, 0), c.Accent)
			c.Add("Tail", "Ball", Vector3.one * 0.45, CFrame.new(-0.75, -0.2, 0), WHITE)
		end,
	},
	-- Flacher Rochen / Drachen
	Ray = {
		Body = Vector3.new(1.8, 0.5, 2.6), Kind = "Ball", Eye = Vector3.new(0.6, 0.22, 0.32), EyeSize = 0.28, Crown = Vector3.new(0.1, 0.5, 0), Spots = true,
		Extra = function(c)
			for _, side in { -1, 1 } do
				c.Add("Wing", "Wedge", Vector3.new(0.12, 1.4, 1.6), CFrame.new(-0.1, 0, side * 1.6) * turn(0, side * 90, 90), c.Accent, c.Glow)
			end
			c.Add("Tail", "Block", Vector3.new(2, 0.1, 0.1), CFrame.new(-1.8, 0, 0), c.Accent)
			c.Add("TailTip", "Ball", Vector3.one * 0.3, CFrame.new(-2.8, 0, 0), c.Accent, Enum.Material.Neon)
		end,
	},
	-- Stern mit fünf Zacken
	Star = {
		Body = Vector3.new(1.3, 1.3, 0.8), Kind = "Ball", Eye = Vector3.new(0.3, 0.15, 0.25), EyeSize = 0.3, Crown = Vector3.new(0, 1.5, 0), Spots = false,
		Extra = function(c)
			for i = 0, 4 do
				local a = math.rad(i * 72 + 90)
				c.Add("Point", "Wedge", Vector3.new(0.5, 0.9, 0.6), CFrame.new(0, math.sin(a) * 0.9, math.cos(a) * 0.9) * turn(math.deg(-a) + 90, 0, 0) * turn(0, 90, 0), c.Main, c.Glow)
			end
			c.Add("Core", "Ball", Vector3.one * 0.7, CFrame.new(0.2, 0, 0), c.Accent, Enum.Material.Neon)
		end,
	},
	-- Wal mit Fontäne
	Whale = {
		Body = Vector3.new(3, 1.7, 1.6), Kind = "Ball", Eye = Vector3.new(1, 0.1, 0.62), EyeSize = 0.3, Crown = Vector3.new(0.4, 1, 0), Spots = false,
		Extra = function(c)
			c.Add("Belly", "Ball", Vector3.new(2.4, 0.9, 1.5), CFrame.new(0.2, -0.45, 0), c.Accent)
			for _, side in { -1, 1 } do
				c.Add("Fluke", "Ball", Vector3.new(0.5, 0.15, 0.9), CFrame.new(-1.65, 0.15, side * 0.4) * turn(side * 20, 0, 0), c.Main)
				c.Add("Flipper", "Ball", Vector3.new(0.6, 0.15, 0.5), CFrame.new(0.4, -0.5, side * 0.85) * turn(side * 25, 0, 0), c.Main)
			end
			c.Add("Spout", "Ball", Vector3.new(0.25, 0.8, 0.25), CFrame.new(0.3, 1.2, 0), Color3.fromRGB(200, 235, 255), Enum.Material.Neon)
		end,
	},
	-- Wurm / Nudel / Schlange
	Worm = {
		Body = Vector3.new(1.1, 1, 1), Kind = "Ball", Eye = Vector3.new(0.42, 0.2, 0.25), EyeSize = 0.3, Crown = Vector3.new(0, 0.75, 0), Spots = false,
		Extra = function(c)
			for i = 1, 6 do
				local size = 1 - i * 0.08
				local color = if i % 2 == 0 then c.Accent else c.Main
				c.Add("Segment", "Ball", Vector3.one * size, CFrame.new(-i * 0.55, 0.35 * math.sin(i * 1.1), 0), color, if i % 2 == 0 then c.Glow else nil)
			end
			antennas(c, 0.1, 0.35, 0.2, 0.5)
		end,
	},
	-- Fliegende Untertasse mit Pilot-Kuppel
	Ufo = {
		Body = Vector3.new(2.8, 0.6, 2.8), Kind = "Ball", Eye = Vector3.new(0.45, 0.75, 0.22), EyeSize = 0.28, Crown = Vector3.new(0, 1.35, 0), Spots = false,
		Extra = function(c)
			c.Add("Dome", "Ball", Vector3.new(1.3, 1.1, 1.3), CFrame.new(0, 0.55, 0), Color3.fromRGB(170, 240, 255), Enum.Material.Glass)
			c.Add("Pilot", "Ball", Vector3.new(0.8, 0.8, 0.8), CFrame.new(0, 0.6, 0), Color3.fromRGB(140, 230, 120))
			for i = 1, 8 do
				local a = (i / 8) * math.pi * 2
				c.Add("Light", "Ball", Vector3.one * 0.25, CFrame.new(math.cos(a) * 1.3, -0.05, math.sin(a) * 1.3), c.Accent, Enum.Material.Neon)
			end
		end,
	},
	-- Krabbe mit Scheren
	Crab = {
		Body = Vector3.new(1.8, 1, 1.5), Kind = "Ball", Eye = Vector3.new(0.5, 0.75, 0.3), EyeSize = 0.3, Crown = Vector3.new(0, 0.7, 0), Spots = true,
		Extra = function(c)
			for _, side in { -1, 1 } do
				c.Add("Stalk", "Block", Vector3.new(0.1, 0.5, 0.1), CFrame.new(0.5, 0.45, side * 0.3), c.Main)
				c.Add("Claw", "Ball", Vector3.new(0.7, 0.45, 0.45), CFrame.new(0.9, 0, side * 0.95) * turn(0, side * 30, 0), c.Accent, c.Glow)
				for k = -1, 1 do
					c.Add("Leg", "Block", Vector3.new(0.12, 0.12, 0.6), CFrame.new(k * 0.4, -0.4, side * 0.85) * turn(side * 30, 0, 0), c.Main)
				end
			end
		end,
	},
	-- Roboter mit Block-Körper
	Robot = {
		Body = Vector3.new(1.4, 1.6, 1.4), Kind = "Block", Eye = Vector3.new(0.72, 0.35, 0.3), EyeSize = 0.3, Crown = Vector3.new(0, 1.55, 0), Spots = false,
		Extra = function(c)
			c.Add("Head", "Block", Vector3.new(1, 0.6, 1), CFrame.new(0, 1.05, 0), c.Main)
			c.Add("Visor", "Block", Vector3.new(0.1, 0.25, 0.8), CFrame.new(0.52, 1.05, 0), c.Accent, Enum.Material.Neon)
			c.Add("Panel", "Block", Vector3.new(0.1, 0.6, 0.6), CFrame.new(0.72, -0.1, 0), c.Accent, c.Glow)
			for _, side in { -1, 1 } do
				c.Add("Arm", "Block", Vector3.new(0.3, 1.1, 0.3), CFrame.new(0, -0.1, side * 0.9) * turn(side * 15, 0, 0), c.Main)
				c.Add("Leg", "Block", Vector3.new(0.4, 0.5, 0.4), CFrame.new(0, -1.05, side * 0.4), DARK)
			end
			antennas(c, 0, 1.35, 0.25, 0.4)
		end,
	},
	-- Kleiner Drache mit Flügeln und Hörnern
	Dragon = {
		Body = Vector3.new(2.2, 1.4, 1.3), Kind = "Ball", Eye = Vector3.new(1.25, 0.45, 0.28), EyeSize = 0.3, Crown = Vector3.new(1, 1.2, 0), Spots = true,
		Extra = function(c)
			c.Add("Head", "Ball", Vector3.new(1, 0.9, 0.9), CFrame.new(1.1, 0.35, 0), c.Main)
			c.Add("Snout", "Ball", Vector3.new(0.6, 0.45, 0.6), CFrame.new(1.6, 0.2, 0), c.Main)
			wings(c, -0.1, 0.5, 0.45, 1.8)
			for _, side in { -1, 1 } do
				c.Add("Horn", "Wedge", Vector3.new(0.15, 0.45, 0.25), CFrame.new(0.95, 0.9, side * 0.25) * turn(0, -90, 0), c.Accent)
			end
			for i = 1, 3 do
				c.Add("Tail", "Ball", Vector3.one * (0.6 - i * 0.12), CFrame.new(-1 - i * 0.45, -0.1 + i * 0.12, 0), c.Main)
			end
			c.Add("TailTip", "Wedge", Vector3.new(0.12, 0.45, 0.45), CFrame.new(-2.5, 0.35, 0) * turn(0, 90, 0), c.Accent, c.Glow)
		end,
	},
	-- TOM: eine Himbeere mit Blättern – im Raumanzug mit Glashelm
	Berry = {
		Body = Vector3.new(2.3, 2.1, 2), Kind = "Ball", Eye = Vector3.new(0.85, 0.3, 0.75), EyeSize = 0.52, Crown = nil, Spots = false,
		Extra = function(c)
			for i, p in spherePoints(54) do
				local tint = c.Main:Lerp(WHITE, (i % 3) * 0.09)
				c.Add("Skin", "Ball", Vector3.one * 0.54, CFrame.new(p.X * 1.1, p.Y * 1, p.Z * 0.95), tint)
			end
			for i = 1, 6 do
				local spin = CFrame.Angles(0, math.rad(i * 60), 0)
				c.Add("Leaf", "Ball", Vector3.new(1.05, 0.14, 0.42), CFrame.new(0, 1.2, 0) * spin * CFrame.new(0.5, 0, 0) * turn(0, 0, -14), LEAF)
			end
			c.Add("Stem", "Block", Vector3.new(0.16, 0.5, 0.16), CFrame.new(0, 1.45, 0) * turn(0, 0, 12), Color3.fromRGB(60, 140, 45))
			-- Raumanzug: Kragen, Glashelm, Rucksack
			c.Add("Collar", "Ball", Vector3.new(2.6, 0.5, 2.4), CFrame.new(0, -1.05, 0), WHITE)
			c.Add("Helmet", "Ball", Vector3.new(3.1, 3.2, 2.9), CFrame.new(0, 0.2, 0), Color3.fromRGB(200, 240, 255), Enum.Material.Glass)
			c.Add("Pack", "Block", Vector3.new(0.6, 1.4, 1.2), CFrame.new(-1.4, -0.5, 0), WHITE)
			c.Add("PackLight", "Ball", Vector3.one * 0.25, CFrame.new(-1.72, -0.2, 0), c.Accent, Enum.Material.Neon)
		end,
	},
} :: { [string]: Shape }

return AlienShapes
