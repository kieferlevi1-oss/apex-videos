--!strict
-- Legt alle Remotes an. Client findet sie unter ReplicatedStorage.Remotes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = Instance.new("Folder")
folder.Name = "Remotes"

local function event(name: string): RemoteEvent
	local e = Instance.new("RemoteEvent")
	e.Name = name
	e.Parent = folder
	return e
end

local function func(name: string): RemoteFunction
	local f = Instance.new("RemoteFunction")
	f.Name = name
	f.Parent = folder
	return f
end

local Remotes = {
	Sync = event("Sync"), -- Server -> Client: kompletter Spielstand
	Notify = event("Notify"), -- Server -> Client: (text, color?)
	BigCatch = event("BigCatch"), -- Server -> alle: (playerName, alienName, rarity)
	Alarm = event("Alarm"), -- Server -> Besitzer: (thiefName, alienName) jemand klaut gerade
	Launch = func("Launch"), -- () -> ok, plan | message
	Catch = func("Catch"), -- (token, index, minigameOk) -> ok, item?
	Land = func("Land"), -- (token, altitude, hits) -> summary
	BuildPen = func("BuildPen"), -- () -> ok, message
	BuyPart = func("BuyPart"), -- (partId) -> ok, message
	Stun = func("Stun"), -- (targetPlayer) -> ok, message
	BagAction = func("BagAction"), -- (action, uid?) -> ok, message
	BuyRocket = func("BuyRocket"),
	EquipRocket = func("EquipRocket"),
	Rebirth = func("Rebirth"),
	Redeem = func("Redeem"),
	ClaimDaily = func("ClaimDaily"),
	ClaimPlaytime = func("ClaimPlaytime"),
	ClaimAward = func("ClaimAward"), -- (awardId) -> ok, message
	OpenCapsule = func("OpenCapsule"), -- () -> ok, message
	TutorialDone = event("TutorialDone"),
	FactoryItem = event("FactoryItem"), -- Server -> alle: (plotIndex, towerId, alienId, w, m, kept, text)
}

folder.Parent = ReplicatedStorage

function Remotes.NotifyPlayer(player: Player, text: string, color: Color3?)
	Remotes.Notify:FireClient(player, text, color)
end

function Remotes.NotifyAll(text: string, color: Color3?)
	Remotes.Notify:FireAllClients(text, color)
end

return Remotes
