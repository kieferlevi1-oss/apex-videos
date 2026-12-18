--!nocheck
-- Prüft die gebaute Place-Datei: Skripte an der richtigen Stelle.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local path = process.args[1]
local game = roblox.deserializePlace(fs.readFile(path))
local counts = {}
for _, d in game:GetDescendants() do
	if d:IsA("LuaSourceContainer") then
		counts[d.ClassName] = (counts[d.ClassName] or 0) + 1
		print(string.format("%-14s %s", d.ClassName, d:GetFullName()))
	end
end
local function need(cond, msg)
	if not cond then
		print("FEHLER: " .. msg)
		process.exit(1)
	end
end
local sss = game:GetService("ServerScriptService")
local rs = game:GetService("ReplicatedStorage")
local sps = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
need(sss:FindFirstChild("Server") and sss.Server:FindFirstChildWhichIsA("Script"), "Server-Skript fehlt")
need(rs:FindFirstChild("Shared"), "Shared-Ordner fehlt")
need(sps and sps:FindFirstChild("Client") and sps.Client:FindFirstChildWhichIsA("LocalScript"), "Client-Skript fehlt")
print(string.format("OK: %d Script, %d LocalScript, %d ModuleScript", counts.Script or 0, counts.LocalScript or 0, counts.ModuleScript or 0))
