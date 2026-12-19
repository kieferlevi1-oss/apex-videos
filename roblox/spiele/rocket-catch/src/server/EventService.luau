--!strict
-- Automatische Server-Events alle 20-30 Minuten (zufällig nach Gewicht),
-- damit Spieler bleiben und TikToks etwas zu zeigen haben.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(script.Parent.Remotes)
local State = require(script.Parent.State)

local EventService = {}

local rng = Random.new()

local function markAll()
	for _, p in Players:GetPlayers() do
		State.MarkDirty(p)
	end
end

local function pick(): Config.GameEvent
	local total = 0
	for _, e in Config.Events.List do
		total += e.Weight
	end
	local roll = rng:NextNumber() * total
	for _, e in Config.Events.List do
		roll -= e.Weight
		if roll <= 0 then
			return e
		end
	end
	return Config.Events.List[1]
end

function EventService.Start(eventId: string, duration: number)
	for _, e in Config.Events.List do
		if e.Id == eventId then
			Workspace:SetAttribute("EventId", e.Id)
			Workspace:SetAttribute("EventEnds", os.time() + duration)
			Remotes.NotifyAll(e.Icon .. " " .. e.Name .. "! " .. e.Text, e.Color)
			markAll()
			return
		end
	end
end

local function nextInterval(): number
	return rng:NextInteger(Config.Events.MinInterval, Config.Events.MaxInterval)
end

function EventService.Init()
	Workspace:SetAttribute("EventId", "")
	Workspace:SetAttribute("EventEnds", 0)
	Workspace:SetAttribute("NextEventAt", os.time() + nextInterval())
	task.spawn(function()
		while true do
			local nextAt = Workspace:GetAttribute("NextEventAt") :: number
			task.wait(math.max(1, nextAt - os.time()))
			EventService.Start(pick().Id, Config.Events.Duration)
			Workspace:SetAttribute("NextEventAt", os.time() + Config.Events.Duration + nextInterval())
		end
	end)
	-- Event beenden, sobald seine Zeit abgelaufen ist
	task.spawn(function()
		while true do
			task.wait(1)
			local id = Workspace:GetAttribute("EventId")
			local ends = Workspace:GetAttribute("EventEnds")
			if type(id) == "string" and id ~= "" and type(ends) == "number" and ends <= os.time() then
				Workspace:SetAttribute("EventId", "")
				local name = id
				for _, e in Config.Events.List do
					if e.Id == id then
						name = e.Name
					end
				end
				local nextAt = Workspace:GetAttribute("NextEventAt")
				local minutes = if type(nextAt) == "number" then math.max(1, math.ceil((nextAt - os.time()) / 60)) else 20
				Remotes.NotifyAll(name .. " is over. Next event in about " .. minutes .. " min!")
				markAll()
			end
		end
	end)
end

return EventService
