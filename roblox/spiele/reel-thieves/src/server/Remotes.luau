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
	BigCatch = event("BigCatch"), -- Server -> alle: (playerName, fishName, rarity)
	Cast = func("Cast"), -- (power) -> result
	CatchResult = func("CatchResult"), -- (token, success) -> item?
	BagAction = func("BagAction"), -- (action, uid?) -> ok, message
	BuyRod = func("BuyRod"),
	EquipRod = func("EquipRod"),
	Rebirth = func("Rebirth"),
	Redeem = func("Redeem"),
	ClaimDaily = func("ClaimDaily"),
	ClaimPlaytime = func("ClaimPlaytime"),
	ClaimAward = func("ClaimAward"), -- (awardId) -> ok, message
	BuyUpgrade = func("BuyUpgrade"), -- (upgradeId) -> ok, message
	TutorialDone = event("TutorialDone"),
	ClaimCalendar = func("ClaimCalendar"), -- (door) -> ok, message
	WinterBuy = func("WinterBuy"), -- (itemId) -> ok, message
}

folder.Parent = ReplicatedStorage

function Remotes.NotifyPlayer(player: Player, text: string, color: Color3?)
	Remotes.Notify:FireClient(player, text, color)
end

function Remotes.NotifyAll(text: string, color: Color3?)
	Remotes.Notify:FireAllClients(text, color)
end

return Remotes
