--!strict
-- Automatische Server-Events (Lucky Tide, Golden Hour, im Winter Blizzard), damit Spieler bleiben.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local FishLogic = require(ReplicatedStorage.Shared.FishLogic)
local Remotes = require(script.Parent.Remotes)
local State = require(script.Parent.State)

local EventService = {}

local function markAll()
	for _, p in Players:GetPlayers() do
		State.MarkDirty(p)
	end
end

-- Events, die gerade laufen dürfen (Saison-Events nur während ihrer Saison)
local function available(): { Config.GameEvent }
	local season = FishLogic.ActiveSeason(os.time())
	local list = {}
	for _, e in Config.Events.List do
		if e.Season == nil or e.Season == season then
			table.insert(list, e)
		end
	end
	return list
end

function EventService.Start(eventId: string, duration: number)
	for _, e in Config.Events.List do
		if e.Id == eventId then
			Workspace:SetAttribute("EventId", e.Id)
			Workspace:SetAttribute("EventEnds", os.time() + duration)
			local extra = if e.Snowflakes then " + " .. e.Snowflakes .. "x Snowflakes" else ""
			Remotes.NotifyAll((e.Icon or "🌊") .. " " .. e.Name .. " has started! " .. e.Luck .. "x luck + " .. e.Mutation .. " fish" .. extra .. "!", e.Color)
			markAll()
			return
		end
	end
end

local function eventEnds(): number
	local ends = Workspace:GetAttribute("EventEnds")
	return if type(ends) == "number" then ends else 0
end

function EventService.Init()
	Workspace:SetAttribute("EventId", "")
	Workspace:SetAttribute("EventEnds", 0)
	Workspace:SetAttribute("NextEventAt", os.time() + Config.Events.Interval)
	-- Planmäßige Events alle 15 Minuten
	task.spawn(function()
		local i = 0
		while true do
			local nextAt = Workspace:GetAttribute("NextEventAt") :: number
			task.wait(math.max(1, nextAt - os.time()))
			-- Läuft noch ein gekauftes Event (Blizzard Totem), erst danach starten
			while eventEnds() > os.time() do
				task.wait(eventEnds() - os.time() + 1)
			end
			i += 1
			local list = available()
			local e = list[((i - 1) % #list) + 1]
			EventService.Start(e.Id, Config.Events.Duration)
			Workspace:SetAttribute("NextEventAt", os.time() + Config.Events.Interval)
		end
	end)
	-- Beendet jedes Event (geplant oder gekauft), sobald seine Zeit abgelaufen ist
	task.spawn(function()
		while true do
			task.wait(1)
			local id = Workspace:GetAttribute("EventId")
			if type(id) == "string" and id ~= "" and eventEnds() <= os.time() then
				Workspace:SetAttribute("EventId", "")
				local name = id
				for _, e in Config.Events.List do
					if e.Id == id then
						name = e.Name
					end
				end
				local nextAt = Workspace:GetAttribute("NextEventAt")
				local minutes = if type(nextAt) == "number" then math.max(1, math.ceil((nextAt - os.time()) / 60)) else 10
				Remotes.NotifyAll(name .. " is over. Next event in " .. minutes .. " min!")
				markAll()
			end
		end
	end)
end

return EventService
