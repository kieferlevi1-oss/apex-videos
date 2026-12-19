--!strict
-- Körperformen der Fische. Alle Maße gelten für Größe 1, Kopf zeigt nach +X.
-- FishModel baut Körper, Augen und Krone; Extra ergänzt Flossen und Besonderheiten.

local FishShapes = {}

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
local DARK = Color3.fromRGB(20, 15, 25)
local LEAF = Color3.fromRGB(70, 190, 60)

local function turn(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local function belly(c: Ctx, size: Vector3, x: number, y: number)
	c.Add("Belly", "Ball", size, CFrame.new(x, y, 0), c.Accent)
end

-- Auf der Spitze stehendes Quadrat (Schwanz, Rückenflosse)
local function diamond(c: Ctx, name: string, x: number, y: number, size: number)
	c.Add(name, "Block", Vector3.new(size, size, 0.14), CFrame.new(x, y, 0) * turn(0, 0, 45), c.Accent, c.Glow)
end

-- Sichelschwanz aus zwei schrägen Blättern
local function crescent(c: Ctx, x: number, height: number)
	for _, side in { -1, 1 } do
		c.Add("Tail", "Block", Vector3.new(0.35, height, 0.13), CFrame.new(x, side * height * 0.38, 0) * turn(0, 0, side * 35), c.Accent, c.Glow)
	end
end

-- Dreieckige Flosse, vorne flach und hinten hoch
local function sail(c: Ctx, x: number, y: number, length: number, height: number)
	c.Add("Fin", "Wedge", Vector3.new(0.13, height, length), CFrame.new(x, y, 0) * turn(0, -90, 0), c.Accent, c.Glow)
end

local function sideFins(c: Ctx, x: number, y: number, z: number, size: number)
	for _, side in { -1, 1 } do
		c.Add("SideFin", "Block", Vector3.new(0.7 * size, 0.12, 0.5 * size), CFrame.new(x, y, side * z) * turn(side * 25, side * 30, 0), c.Accent, c.Glow)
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

local function serpentBody(c: Ctx)
	for i = -4, 2 do
		local size = if i < 0 then 0.85 + 0.12 * i else 0.82
		local x, y = i * 0.48, 0.35 * math.sin(i * 1.1)
		if i ~= 0 then
			c.Add("Skin", "Ball", Vector3.new(size * 1.1, size, size), CFrame.new(x, y, 0), c.Main)
		end
		c.Add("Fin", "Block", Vector3.new(0.32, 0.32, 0.1), CFrame.new(x, y + size * 0.5, 0) * turn(0, 0, 45), c.Accent, c.Glow)
	end
	c.Add("Skin", "Ball", Vector3.new(1.15, 0.9, 0.9), CFrame.new(1.45, 0.1, 0), c.Main)
	c.Add("Belly", "Ball", Vector3.new(0.7, 0.4, 0.6), CFrame.new(1.75, -0.08, 0), c.Accent)
	diamond(c, "Tail", -2.15, 0.35, 0.55)
end

FishShapes.List = {
	Classic = {
		Body = Vector3.new(3, 1.6, 1.1), Kind = "Ball", Eye = Vector3.new(0.95, 0.2, 0.45), EyeSize = 0.35, Crown = Vector3.new(0.5, 0.85, 0), Spots = true,
		Extra = function(c)
			belly(c, Vector3.new(2.4, 0.9, 1.15), 0.1, -0.35)
			diamond(c, "Tail", -1.65, 0, 1.1)
			diamond(c, "Fin", -0.1, 0.75, 0.8)
			sideFins(c, 0.3, -0.15, 0.65, 1)
		end,
	},
	-- Hecht, Aal-ähnlich
	Long = {
		Body = Vector3.new(3.5, 0.95, 0.85), Kind = "Ball", Eye = Vector3.new(1.15, 0.18, 0.28), EyeSize = 0.28, Crown = Vector3.new(0.7, 0.55, 0), Spots = true,
		Extra = function(c)
			belly(c, Vector3.new(3, 0.55, 0.88), 0.1, -0.2)
			c.Add("Skin", "Ball", Vector3.new(1, 0.4, 0.45), CFrame.new(1.55, -0.02, 0), c.Main)
			diamond(c, "Tail", -1.8, 0, 0.75)
			diamond(c, "Fin", -0.95, 0.4, 0.5)
			diamond(c, "Fin", -0.95, -0.4, 0.5)
			sideFins(c, 0.6, -0.15, 0.45, 0.7)
		end,
	},
	-- Hoch und schmal wie ein Skalar, mit Streifen
	Tall = {
		Body = Vector3.new(2.3, 2.3, 0.75), Kind = "Ball", Eye = Vector3.new(0.72, 0.25, 0.27), EyeSize = 0.34, Crown = Vector3.new(0.3, 1.2, 0), Spots = false,
		Extra = function(c)
			c.Add("Stripe", "Ball", Vector3.new(0.3, 2.25, 0.8), CFrame.new(0.25, 0, 0), c.Accent)
			c.Add("Stripe", "Ball", Vector3.new(0.28, 1.95, 0.72), CFrame.new(-0.5, 0, 0), c.Accent)
			for _, side in { -1, 1 } do
				c.Add("Fin", "Block", Vector3.new(0.45, 1.3, 0.12), CFrame.new(-0.7, side * 1.05, 0) * turn(0, 0, side * 40), c.Accent, c.Glow)
			end
			diamond(c, "Tail", -1.4, 0, 0.8)
			sideFins(c, 0.35, -0.25, 0.42, 0.7)
		end,
	},
	Round = {
		Body = Vector3.new(2.5, 2.05, 1.8), Kind = "Ball", Eye = Vector3.new(0.8, 0.35, 0.6), EyeSize = 0.45, Crown = Vector3.new(0.2, 1.1, 0), Spots = true,
		Extra = function(c)
			belly(c, Vector3.new(2.1, 1.3, 1.75), 0.1, -0.38)
			diamond(c, "Tail", -1.45, 0, 0.85)
			diamond(c, "Fin", -0.35, 0.95, 0.65)
			sideFins(c, 0.15, -0.2, 0.95, 1)
		end,
	},
	-- Kugelfisch mit Stacheln
	Puffer = {
		Body = Vector3.new(2.3, 2.1, 2), Kind = "Ball", Eye = Vector3.new(0.78, 0.4, 0.65), EyeSize = 0.5, Crown = Vector3.new(0.1, 1.15, 0), Spots = false,
		Extra = function(c)
			belly(c, Vector3.new(1.95, 1.35, 1.9), 0.08, -0.35)
			for _, p in spherePoints(22) do
				if p.X < 0.6 then
					local at = Vector3.new(p.X * 1.2, p.Y * 1.1, p.Z * 1.05)
					c.Add("Spike", "Block", Vector3.new(0.13, 0.13, 0.5), CFrame.lookAt(at, at * 2), c.Accent, c.Glow)
				end
			end
			diamond(c, "Tail", -1.45, 0, 0.7)
			sideFins(c, 0.2, -0.1, 1.1, 0.8)
		end,
	},
	-- Rochen: breite Flügel, langer Schwanz
	Ray = {
		Body = Vector3.new(2.5, 0.75, 1.5), Kind = "Ball", Eye = Vector3.new(0.85, 0.28, 0.35), EyeSize = 0.32, Crown = Vector3.new(0.2, 0.45, 0), Spots = false,
		Extra = function(c)
			belly(c, Vector3.new(2.2, 0.55, 1.4), 0.05, -0.15)
			for _, side in { -1, 1 } do
				c.Add("Skin", "Ball", Vector3.new(1.7, 0.22, 2), CFrame.new(-0.1, 0.28, side * 0.95) * turn(side * -28, 0, 0), c.Main)
				c.Add("Fin", "Ball", Vector3.new(0.7, 0.26, 0.7), CFrame.new(-0.2, 0.68, side * 1.65) * turn(side * -28, 0, 0), c.Accent, c.Glow)
				c.Add("Horn", "Block", Vector3.new(0.5, 0.14, 0.16), CFrame.new(1.3, 0, side * 0.4), c.Accent, c.Glow)
			end
			c.Add("Tail", "Block", Vector3.new(1.2, 0.1, 0.1), CFrame.new(-1.65, 0.08, 0) * turn(0, 0, -8), c.Accent, c.Glow)
			diamond(c, "Tail", -2.2, 0.16, 0.25)
		end,
	},
	Shark = {
		Body = Vector3.new(3.4, 1.25, 1.1), Kind = "Ball", Eye = Vector3.new(1.15, 0.18, 0.36), EyeSize = 0.24, Crown = Vector3.new(0.75, 0.65, 0), Spots = false,
		Extra = function(c)
			belly(c, Vector3.new(2.9, 0.75, 1.08), 0.12, -0.24)
			sail(c, -0.05, 0.9, 1, 0.85)
			crescent(c, -1.75, 1.1)
			for _, side in { -1, 1 } do
				c.Add("SideFin", "Block", Vector3.new(0.45, 0.1, 1), CFrame.new(0.2, -0.4, side * 0.75) * turn(side * 30, side * 35, 0), c.Accent, c.Glow)
				for i = 0, 2 do
					c.Add("Gill", "Block", Vector3.new(0.05, 0.35, 0.05), CFrame.new(0.72 - i * 0.14, 0.05, side * (0.48 + i * 0.02)), DARK)
				end
				for i = 0, 2 do
					c.Add("Tooth", "Block", Vector3.new(0.1, 0.1, 0.06), CFrame.new(1.45 - i * 0.16, -0.14, side * (0.24 + i * 0.07)) * turn(0, 0, 45), WHITE)
				end
			end
		end,
	},
	Whale = {
		Body = Vector3.new(3.1, 1.9, 1.7), Kind = "Ball", Eye = Vector3.new(1.05, 0, 0.6), EyeSize = 0.28, Crown = Vector3.new(0.75, 0.9, 0), Spots = true,
		Extra = function(c)
			belly(c, Vector3.new(2.75, 1.15, 1.68), 0.1, -0.4)
			c.Add("Skin", "Ball", Vector3.new(1.4, 0.65, 0.6), CFrame.new(-1.45, 0.2, 0) * turn(0, 0, -15), c.Main)
			for _, side in { -1, 1 } do
				c.Add("Tail", "Ball", Vector3.new(0.7, 0.18, 1.1), CFrame.new(-2.05, 0.5, side * 0.42) * turn(side * -20, side * 30, 0), c.Accent, c.Glow)
			end
			-- Wasserfontäne
			for i, p in { Vector3.new(0, 1.15, 0), Vector3.new(-0.18, 1.4, 0), Vector3.new(0.18, 1.4, 0) } do
				local size = if i == 1 then 0.2 else 0.28
				c.Add("Spout", "Ball", Vector3.one * size, CFrame.new(p), Color3.fromRGB(150, 225, 255), Enum.Material.Neon)
			end
			sideFins(c, 0.35, -0.45, 0.9, 1.2)
		end,
	},
	-- Schwertfisch mit Segel
	Sword = {
		Body = Vector3.new(2.8, 1.1, 0.85), Kind = "Ball", Eye = Vector3.new(0.85, 0.15, 0.32), EyeSize = 0.28, Crown = Vector3.new(0.75, 0.55, 0), Spots = false,
		Extra = function(c)
			belly(c, Vector3.new(2.4, 0.65, 0.88), 0.05, -0.22)
			c.Add("Bill", "Block", Vector3.new(1, 0.1, 0.1), CFrame.new(1.65, 0.02, 0), c.Accent, c.Glow)
			sail(c, -0.25, 0.85, 1.6, 0.95)
			crescent(c, -1.55, 1.2)
			sideFins(c, 0.3, -0.25, 0.5, 0.9)
		end,
	},
	Serpent = {
		Body = Vector3.new(0.95, 0.85, 0.85), Kind = "Ball", Eye = Vector3.new(1.65, 0.28, 0.34), EyeSize = 0.28, Crown = Vector3.new(1.3, 0.6, 0), Spots = false,
		Extra = serpentBody,
	},
	-- Schlange mit Hörnern, Bart und kleinen Flügeln
	Dragon = {
		Body = Vector3.new(0.95, 0.85, 0.85), Kind = "Ball", Eye = Vector3.new(1.65, 0.28, 0.34), EyeSize = 0.28, Crown = Vector3.new(1.4, 0.62, 0), Spots = false,
		Extra = function(c)
			serpentBody(c)
			for _, side in { -1, 1 } do
				c.Add("Horn", "Block", Vector3.new(0.12, 0.7, 0.12), CFrame.new(1.05, 0.7, side * 0.28) * turn(side * 15, 0, 40), c.Accent, c.Glow)
				c.Add("Whisker", "Block", Vector3.new(0.06, 0.6, 0.06), CFrame.new(1.9, -0.35, side * 0.25) * turn(side * 20, 0, -15), c.Accent, c.Glow)
				c.Add("Wing", "Block", Vector3.new(0.9, 0.1, 0.9), CFrame.new(0, 0.45, side * 0.7) * turn(side * -35, 45, 0), c.Accent, c.Glow)
			end
		end,
	},
	-- Anglerfisch: großes Maul und Leuchtköder
	Angler = {
		Body = Vector3.new(2.5, 1.95, 1.5), Kind = "Ball", Eye = Vector3.new(0.6, 0.45, 0.52), EyeSize = 0.42, Crown = Vector3.new(-0.15, 1.05, 0), Spots = true,
		Extra = function(c)
			belly(c, Vector3.new(2.1, 1.1, 1.48), 0, -0.4)
			c.Add("Mouth", "Ball", Vector3.new(0.7, 0.6, 1.05), CFrame.new(1, -0.22, 0), DARK)
			for i = -2, 2 do
				local x = 1.3 - math.abs(i) * 0.06
				c.Add("Tooth", "Block", Vector3.new(0.1, 0.22, 0.1), CFrame.new(x, 0, i * 0.18), WHITE)
				c.Add("Tooth", "Block", Vector3.new(0.1, 0.18, 0.1), CFrame.new(x, -0.42, i * 0.18), WHITE)
			end
			c.Add("Lure", "Block", Vector3.new(0.08, 0.95, 0.08), CFrame.new(0.95, 1.1, 0) * turn(0, 0, -45), c.Main)
			c.Add("Lure", "Ball", Vector3.one * 0.36, CFrame.new(1.32, 1.42, 0), Color3.fromRGB(255, 250, 150), Enum.Material.Neon)
			diamond(c, "Tail", -1.45, 0, 0.9)
			diamond(c, "Fin", -0.6, 0.85, 0.6)
			sideFins(c, -0.1, -0.2, 0.8, 0.9)
		end,
	},
	-- Krake: runder Kopf, Fangarme nach hinten
	Kraken = {
		Body = Vector3.new(2, 2, 1.8), Kind = "Ball", Eye = Vector3.new(0.7, 0.1, 0.62), EyeSize = 0.5, Crown = Vector3.new(0.1, 1.05, 0), Spots = true,
		Extra = function(c)
			for k = -2, 2 do
				for j = 1, 5 do
					local size = 0.58 - 0.07 * j
					local y = -0.45 - 0.1 * math.abs(k) + 0.22 * math.sin(j * 1.2 + k)
					local last = j >= 4
					c.Add(if last then "Tip" else "Skin", "Ball", Vector3.new(size * 1.2, size, size), CFrame.new(-0.5 - j * 0.33, y, k * (0.28 + j * 0.05)), if last then c.Accent else c.Main, if last then c.Glow else nil)
				end
			end
			for _, side in { -1, 1 } do
				c.Add("Fin", "Block", Vector3.new(0.6, 0.6, 0.14), CFrame.new(-0.4, 0.85, side * 0.5) * turn(side * 30, 0, 45), c.Accent, c.Glow)
			end
		end,
	},
	-- Eckiger Klotz-Fisch (Roboter, Toaster, Pixel)
	Pixel = {
		Body = Vector3.new(2, 1.4, 1), Kind = "Block", Eye = Vector3.new(1.15, 0.2, 0.48), EyeSize = 0.3, Crown = Vector3.new(0.2, 0.9, 0), Spots = false,
		Extra = function(c)
			c.Add("Skin", "Block", Vector3.new(0.5, 1, 0.9), CFrame.new(1.2, 0, 0), c.Main)
			c.Add("Belly", "Block", Vector3.new(2.04, 0.35, 1.04), CFrame.new(0, -0.54, 0), c.Accent)
			c.Add("Stripe", "Block", Vector3.new(0.25, 1.44, 1.06), CFrame.new(-0.45, 0, 0), c.Accent, c.Glow)
			c.Add("Skin", "Block", Vector3.new(0.35, 0.5, 0.5), CFrame.new(-1.15, 0, 0), c.Main)
			c.Add("Tail", "Block", Vector3.new(0.35, 1.3, 0.3), CFrame.new(-1.5, 0, 0), c.Accent, c.Glow)
			c.Add("Fin", "Block", Vector3.new(0.7, 0.35, 0.3), CFrame.new(-0.35, 0.85, 0), c.Accent, c.Glow)
			for _, side in { -1, 1 } do
				c.Add("SideFin", "Block", Vector3.new(0.5, 0.2, 0.35), CFrame.new(0.3, -0.15, side * 0.65), c.Accent, c.Glow)
			end
		end,
	},
	-- Tom Fisch: eine Himbeere mit Blättern und Flossen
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
			diamond(c, "Tail", -1.6, 0, 0.9)
			sideFins(c, 0.1, -0.15, 1.2, 1)
		end,
	},
} :: { [string]: Shape }

return FishShapes
