--!strict
-- Automatische Server-Events (Lucky Tide, Golden Hour), damit Spieler bleiben.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(script.Parent.Remotes)
local State = require(script.Parent.State)

local EventService = {}

local function markAll()
	for _, p in Players:GetPlayers() do
		State.MarkDirty(p)
	end
end

function EventService.Start(eventId: string, duration: number)
	for _, e in Config.Events.List do
		if e.Id == eventId then
			Workspace:SetAttribute("EventId", e.Id)
			Workspace:SetAttribute("EventEnds", os.time() + duration)
			Remotes.NotifyAll("🌊 " .. e.Name .. " has started! " .. e.Luck .. "x luck + " .. e.Mutation .. " fish!", e.Color)
			markAll()
			return
		end
	end
end

function EventService.Init()
	Workspace:SetAttribute("EventId", "")
	Workspace:SetAttribute("EventEnds", 0)
	Workspace:SetAttribute("NextEventAt", os.time() + Config.Events.Interval)
	task.spawn(function()
		local i = 0
		while true do
			local nextAt = Workspace:GetAttribute("NextEventAt") :: number
			task.wait(math.max(1, nextAt - os.time()))
			i += 1
			local e = Config.Events.List[((i - 1) % #Config.Events.List) + 1]
			EventService.Start(e.Id, Config.Events.Duration)
			Workspace:SetAttribute("NextEventAt", os.time() + Config.Events.Interval)
			task.wait(Config.Events.Duration)
			Workspace:SetAttribute("EventId", "")
			Remotes.NotifyAll(e.Name .. " is over. Next event in " .. math.floor((Config.Events.Interval - Config.Events.Duration) / 60) .. " min!")
			markAll()
		end
	end)
end

return EventService
