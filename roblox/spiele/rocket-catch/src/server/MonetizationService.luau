--!strict
-- Robux: Gamepasses prüfen und Developer Products ausliefern (ProcessReceipt).

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Data = require(script.Parent.Data)
local State = require(script.Parent.State)
local Remotes = require(script.Parent.Remotes)
local BaseService = require(script.Parent.BaseService)
local ShopService = require(script.Parent.ShopService)
local RewardService = require(script.Parent.RewardService)

local MonetizationService = {}

local GOLD = Color3.fromRGB(255, 210, 70)

local passKeyById: { [number]: string } = {}
for key, id in Config.ProductIds.GamePasses do
	if id > 0 then
		passKeyById[id] = key
	end
end
local productKeyById: { [number]: string } = {}
for key, id in Config.ProductIds.DevProducts do
	if id > 0 then
		productKeyById[id] = key
	end
end

local function applyPass(player: Player, key: string)
	local rt = State.Get(player)
	local profile = Data.Get(player)
	if not rt or not profile then
		return
	end
	rt.Passes[key] = true
	if key == "CosmicRocket" then
		profile.Rockets.cosmic = true
		profile.Rocket = "cosmic"
		ShopService.RefreshRocket(player)
	elseif key == "RocketGarage" then
		for _, id in Config.GarageRockets do
			profile.Rockets[id] = true
		end
	elseif key == "VIP" then
		player:SetAttribute("VIP", true)
	end
	BaseService.Refresh(player)
	State.MarkDirty(player)
end

function MonetizationService.LoadPasses(player: Player)
	for key, id in Config.ProductIds.GamePasses do
		if id > 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
			end)
			if ok and owns then
				applyPass(player, key)
			end
		end
	end
end

-- Liefert ein Developer Product aus. true = erfolgreich.
local function grantProduct(player: Player, key: string): boolean
	local profile = Data.Get(player)
	local rt = State.Get(player)
	if not profile or not rt then
		return false
	end
	local pack = Config.CashPack[key]
	if pack then
		local amount = math.max(pack.Min * (1 + profile.Rebirths), rt.Income * 60 * pack.Minutes)
		amount = math.floor(amount)
		State.AddCash(player, amount, false)
		Remotes.NotifyPlayer(player, "💵 +" .. Format.Cash(amount) .. " – thanks for your support!", GOLD)
		return true
	elseif key == "ServerLuck" then
		local now = os.time()
		local current = Workspace:GetAttribute("ServerLuckEnds")
		local base = if type(current) == "number" and current > now then current else now
		Workspace:SetAttribute("ServerLuckEnds", base + Config.Luck.ServerLuckMinutes * 60)
		Remotes.NotifyAll("🌟 " .. player.DisplayName .. " activated 2x SERVER LUCK for everyone!", GOLD)
		for _, p in Players:GetPlayers() do
			State.MarkDirty(p)
		end
		return true
	elseif key == "LuckSmall" or key == "LuckPotion" then
		State.AddLuckMinutes(profile, Config.Luck.PotionMinutes[key])
		State.MarkDirty(player)
		Remotes.NotifyPlayer(player, "🧪 2x luck for " .. Config.Luck.PotionMinutes[key] .. " min!", GOLD)
		return true
	elseif key == "FuelRefill" then
		profile.FuelRefill += 1
		State.MarkDirty(player)
		Remotes.NotifyPlayer(player, "⛽ Full tank + boost on your next launch!", GOLD)
		return true
	elseif key == "InstantShield" then
		rt.ShieldUntil = math.max(rt.ShieldUntil, os.time()) + Config.Luck.InstantShieldMinutes * 60
		State.MarkDirty(player)
		Remotes.NotifyPlayer(player, "🛡️ Nobody can steal from you for " .. Config.Luck.InstantShieldMinutes .. " min!", GOLD)
		return true
	elseif key == "RevengeRocket" then
		local thief = rt.LastThief
		local thiefChar = if thief and thief.Parent == Players then thief.Character else nil
		local myChar = player.Character
		if thiefChar and myChar then
			myChar:PivotTo(thiefChar:GetPivot() * CFrame.new(0, 0, 6))
			Remotes.NotifyPlayer(player, "😤 Revenge time! You landed next to " .. (thief :: Player).DisplayName .. "!", GOLD)
		else
			-- Dieb ist weg: als Trost ein Glücks-Trank, damit nichts verloren geht
			State.AddLuckMinutes(profile, 5)
			Remotes.NotifyPlayer(player, "The thief left – you got 5 min of 2x luck instead!", GOLD)
		end
		State.MarkDirty(player)
		return true
	elseif key == "StarterPack" then
		local sp = Config.StarterPack
		local text = RewardService.Grant(player, { Cash = sp.Cash, LuckMinutes = sp.LuckMinutes, Rocket = sp.Rocket }, false)
		-- Festes Alien (kein Zufall bei Robux-Käufen – Roblox-Regel für bezahlte Zufallsinhalte)
		local id = sp.AlienId
		BaseService.Store(player, { Uid = Data.NewUid(profile), Id = id, W = Config.NormalSize, M = "", Fav = false })
		profile.Index[id] = true
		Remotes.NotifyPlayer(player, "🎁 Space Cadet Pack: " .. text .. " + " .. Config.AlienById[sp.AlienId].Name .. "!", GOLD)
		return true
	end
	return false
end

local function processReceipt(info: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local profile = Data.Get(player)
	if not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = tostring(info.PurchaseId)
	if Data.HasReceipt(profile, purchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local key = productKeyById[info.ProductId]
	if not key then
		warn("[Monetization] Unbekanntes Produkt", info.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok, granted = pcall(grantProduct, player, key)
	if not ok or not granted then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	Data.AddReceipt(profile, purchaseId)
	task.spawn(Data.Save, player)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function MonetizationService.Init()
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if purchased and passKeyById[passId] then
			applyPass(player, passKeyById[passId])
			Remotes.NotifyPlayer(player, "✅ Game pass unlocked! Thank you!", GOLD)
		end
	end)
end

return MonetizationService
