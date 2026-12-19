--!nocheck
-- Prüft per Roblox-Reflexion (Lune), ob Eigenschaften in Ui.new("Klasse", {...}) / part({...}) existieren.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local dir = (process.args[1] or "spiele/reel-thieves") .. "/src"
local files = {}
local function walk(path)
	for _, name in fs.readDir(path) do
		local full = path .. "/" .. name
		if fs.isDir(full) then
			walk(full)
		elseif string.sub(name, -5) == ".luau" then
			table.insert(files, full)
		end
	end
end
walk(dir)

local ok_ = 0
local bad = 0
local function checkProps(class, body, where)
	local ok, inst = pcall(roblox.Instance.new, class)
	if not ok then
		print("Unbekannte Klasse " .. class .. " in " .. where)
		bad += 1
		return
	end
	-- nur oberste Ebene: Schlüssel = Wert
	local depth = 0
	local i = 1
	local top = {}
	local buf = ""
	while i <= #body do
		local ch = string.sub(body, i, i)
		if ch == "{" or ch == "(" then depth += 1 elseif ch == "}" or ch == ")" then depth -= 1 end
		if depth == 0 and ch == "," then
			table.insert(top, buf)
			buf = ""
		else
			buf ..= ch
		end
		i += 1
	end
	table.insert(top, buf)
	for _, entry in top do
		local key = string.match(entry, "^%s*([%a_][%w_]*)%s*=")
		-- "Font" kennt Lunes Datenbank nicht (nur FontFace), in Roblox gibt es beides
		if key and key ~= "Parent" and key ~= "Font" then
			local okp = pcall(function()
				return inst[key]
			end)
			if okp then
				ok_ += 1
			else
				print(string.format("Eigenschaft %s.%s gibt es nicht (%s)", class, key, where))
				bad += 1
			end
		end
	end
end

local function findClose(s, start)
	local depth = 0
	for i = start, #s do
		local ch = string.sub(s, i, i)
		if ch == "{" then depth += 1 elseif ch == "}" then
			depth -= 1
			if depth == 0 then return i end
		end
	end
	return nil
end

for _, file in files do
	local src = fs.readFile(file)
	for pos, class in string.gmatch(src, '()Ui%.new%("(%w+)",%s*{') do
		local open = string.find(src, "{", pos, true)
		local close = open and findClose(src, open)
		if close then checkProps(class, string.sub(src, open + 1, close - 1), file) end
	end
	for pos in string.gmatch(src, "()[^%w_.]part%({") do
		local open = string.find(src, "{", pos, true)
		local close = findClose(src, open)
		if close then checkProps("Part", string.sub(src, open + 1, close - 1), file) end
	end
	for _, kind in { "label", "button" } do
		for pos in string.gmatch(src, "()Ui%." .. kind .. "%({") do
			local open = string.find(src, "{", pos, true)
			local close = findClose(src, open)
			if close then checkProps(if kind == "label" then "TextLabel" else "TextButton", string.sub(src, open + 1, close - 1), file) end
		end
	end
end
print(string.format("%d Eigenschaften geprüft, %d Fehler", ok_, bad))
if bad > 0 then process.exit(1) end
