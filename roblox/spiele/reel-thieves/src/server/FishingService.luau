--!strict
-- Angeln: Auswerfen prüfen, Fang würfeln, Ergebnis des Minispiels annehmen.
-- Der Server entscheidet den Fisch, der Client spielt nur das Minispiel.

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local FishLogic = require(ReplicatedStorage.Shared.FishLogic)
local Data = require(script.Parent.Data)
local State = require(script.Parent.State)
local Remotes = require(script.Parent.Remotes)
local BaseService = require(script.Parent.BaseService)
local WinterService = require(script.Parent.WinterService)

type Pending = {
	Token: string,
	FishId: string,
	Weight: number,
	Mutation: string,
	CastAt: number,
	BiteDelay: number,
	UsedBait: boolean,
	UsedFrost: boolean,
}

local FishingService = {}

local pending: { [Player]: Pending } = {}
local rng = Random.new()

local function rand(): number
	return rng:NextNumber()
end

-- In welcher Angelzone steht der Spieler?
function FishingService.ZoneAt(position: Vector3): string?
	local best: string? = nil
	local bestLuck = -1
	for _, z in CollectionService:GetTagged("FishingZone") do
		if z:IsA("BasePart") then
			local localPos = z.CFrame:PointToObjectSpace(position)
			local half = z.Size / 2
			if math.abs(localPos.X) <= half.X and math.abs(localPos.Y) <= half.Y and math.abs(localPos.Z) <= half.Z then
				local id = z:GetAttribute("Zone")
				if type(id) == "string" and Config.Zones[id] and Config.Zones[id].Luck > bestLuck then
					best = id
					bestLuck = Config.Zones[id].Luck
				end
			end
		end
	end
	return best
end

local function cast(player: Player, power: any): any
	local profile = Data.Get(player)
	if not profile then
		return { Ok = false, Message = "Loading..." }
	end
	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if not root then
		return { Ok = false, Message = "No character" }
	end
	local zoneId = FishingService.ZoneAt(root.Position)
	if not zoneId then
		return { Ok = false, Message = "Walk onto a dock or pier to fish! 🎣" }
	end
	local zone = Config.Zones[zoneId]
	if profile.Rebirths < zone.Rebirths then
		return { Ok = false, Message = zone.Name .. " needs " .. zone.Rebirths .. " rebirth(s)! ♻️" }
	end
	if #profile.Bag >= Config.BagSize then
		return { Ok = false, Message = "Your bag is full! Sell fish or put them in your aquarium. 🎒" }
	end
	-- Abgebrochener Wurf mit Köder: Köder zurückgeben
	local previous = pending[player]
	if previous and previous.UsedBait then
		profile.MysteryBait += 1
	end
	if previous and previous.UsedFrost then
		profile.FrostBait += 1
	end
	pending[player] = nil
	local rod = Config.RodById[profile.Rod] or Config.RodById.twig
	local p = if type(power) == "number" then math.clamp(power, 0, 1) else 0.5

	local luck = State.Luck(player, profile) * zone.Luck
	local event = State.ActiveEvent()
	local usedBait = profile.MysteryBait > 0
	local season = FishLogic.ActiveSeason(os.time())
	-- Frost Bait wirkt nur im Event (sonst bleibt er für nächstes Jahr liegen)
	local usedFrost = season ~= nil and profile.FrostBait > 0
	local fishId, weight, mutation = FishLogic.Roll({
		Zone = zoneId,
		Luck = luck,
		EventMutation = if event then event.Mutation else nil,
		EventMutationChance = if event then event.MutationChance else nil,
		MutationMult = 1 + FishLogic.UpgradeBonus(profile.Upgrades, "Lab"),
		ForcedOdds = if usedBait then Config.MysteryBaitOdds else nil,
		Season = season,
		WinterOnly = usedFrost,
	}, rand)
	if usedBait then
		profile.MysteryBait -= 1
		State.MarkDirty(player)
	end
	if usedFrost then
		profile.FrostBait -= 1
		State.MarkDirty(player)
	end

	-- Gut geworfen = schneller Biss
	local base = Config.Fishing.MinBite + (Config.Fishing.MaxBite - Config.Fishing.MinBite) * rng:NextNumber()
	local speed = rod.Speed * (1 + FishLogic.UpgradeBonus(profile.Upgrades, "Current"))
	local biteDelay = base / speed * (1.15 - 0.3 * p)

	local token = HttpService:GenerateGUID(false)
	pending[player] = {
		Token = token,
		FishId = fishId,
		Weight = weight,
		Mutation = mutation,
		CastAt = os.clock(),
		BiteDelay = biteDelay,
		UsedBait = usedBait,
		UsedFrost = usedFrost,
	}
	local def = Config.FishById[fishId]
	return {
		Ok = true,
		Token = token,
		BiteDelay = biteDelay,
		Difficulty = FishLogic.Difficulty(fishId),
		Control = rod.Control,
		Auto = State.HasPass(player, "AutoFish"),
		-- Nur Seltenheits-Farbe verraten (Spannung beim Biss)
		RarityColor = Config.RarityById[def.Rarity].Color,
		Rank = Config.RarityRank[def.Rarity],
	}
end

local function result(player: Player, token: any, success: any): any
	local p = pending[player]
	if not p or p.Token ~= token then
		return nil
	end
	pending[player] = nil
	local profile = Data.Get(player)
	if not profile then
		return nil
	end
	local elapsed = os.clock() - p.CastAt
	-- Grobe Schummel-Bremse: Minispiel dauert mindestens 1 Sekunde nach dem Biss
	if elapsed < p.BiteDelay + 1 or elapsed > p.BiteDelay + 90 then
		return nil
	end
	if success ~= true then
		if p.UsedBait then
			profile.MysteryBait += 1 -- Köder nicht verlieren, wenn der Fisch entkommt
			State.MarkDirty(player)
		end
		if p.UsedFrost then
			profile.FrostBait += 1
			State.MarkDirty(player)
		end
		return { Escaped = true }
	end

	local item: FishLogic.Item = {
		Uid = Data.NewUid(profile),
		Id = p.FishId,
		W = p.Weight,
		M = p.Mutation,
		Fav = false,
	}
	local where = BaseService.Store(player, item)
	if not where then
		Remotes.NotifyPlayer(player, "No space! The fish swam away.", Color3.fromRGB(255, 90, 90))
		return { Escaped = true }
	end
	local isNew = not profile.Index[item.Id]
	profile.Index[item.Id] = true
	profile.Caught += 1
	profile.FishCount[item.Id] = (profile.FishCount[item.Id] or 0) + 1
	profile.FishBest[item.Id] = math.max(profile.FishBest[item.Id] or 0, item.W)
	State.MarkDirty(player)
	local snowflakes = WinterService.OnCatch(player, item)

	local def = Config.FishById[item.Id]
	local rank = Config.RarityRank[def.Rarity]
	if rank >= 5 or item.M == "Rainbow" or (def.Season ~= nil and rank >= 4) then
		Remotes.BigCatch:FireAllClients(player.DisplayName, FishLogic.DisplayName(item), def.Rarity)
	end
	return {
		Item = item,
		Value = FishLogic.Value(item),
		New = isNew,
		Where = where,
		ValueText = Format.Cash(FishLogic.Value(item)),
		Snowflakes = snowflakes,
	}
end

function FishingService.Init()
	Remotes.Cast.OnServerInvoke = cast
	Remotes.CatchResult.OnServerInvoke = result
	Players.PlayerRemoving:Connect(function(player)
		pending[player] = nil
	end)
end

return FishingService
