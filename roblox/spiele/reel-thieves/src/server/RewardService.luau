--!strict
-- Belohnungen: Codes, tägliche Serie, Spielzeit-Geschenke, Freunde-Bonus und Einladungen.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Data = require(script.Parent.Data)
local State = require(script.Parent.State)
local Remotes = require(script.Parent.Remotes)
local ShopService = require(script.Parent.ShopService)

local RewardService = {}

local PINK = Color3.fromRGB(255, 140, 210)

local referralStore: DataStore? = nil
pcall(function()
	referralStore = DataStoreService:GetDataStore(Config.DataStoreName .. "_Referrals")
end)

export type Reward = Config.Reward

-- Gibt eine Belohnung und liefert einen kurzen Text dazu
function RewardService.Grant(player: Player, reward: Reward, scaleCash: boolean?): string
	local profile = Data.Get(player)
	if not profile then
		return ""
	end
	local parts = {}
	if reward.Cash then
		local amount = reward.Cash
		if scaleCash then
			amount *= 1 + profile.Rebirths
		end
		State.AddCash(player, amount, false)
		table.insert(parts, Format.Cash(amount))
	end
	if reward.Rod and Config.RodById[reward.Rod] then
		local isNew = not profile.Rods[reward.Rod]
		profile.Rods[reward.Rod] = true
		if isNew then
			profile.Rod = reward.Rod
			ShopService.GiveRodTool(player)
		end
		table.insert(parts, Config.RodById[reward.Rod].Name)
	end
	if reward.LuckMinutes then
		State.AddLuckMinutes(profile, reward.LuckMinutes)
		table.insert(parts, string.format("%dx Luck for %d min", Config.Luck.PersonalPotion, reward.LuckMinutes))
	end
	if reward.MysteryBait then
		profile.MysteryBait += reward.MysteryBait
		table.insert(parts, reward.MysteryBait .. "x Mystery Bait")
	end
	if reward.Snowflakes then
		profile.Snowflakes += reward.Snowflakes
		table.insert(parts, reward.Snowflakes .. " ❄️ Snowflakes")
	end
	if reward.FrostBait then
		profile.FrostBait += reward.FrostBait
		table.insert(parts, reward.FrostBait .. "x 🧊 Frost Bait")
	end
	State.MarkDirty(player)
	return table.concat(parts, " + ")
end

------------------------------------------------------------------------
-- Codes
------------------------------------------------------------------------
local function redeem(player: Player, raw: any): (boolean, string)
	local profile = Data.Get(player)
	if not profile or type(raw) ~= "string" then
		return false, "Invalid code"
	end
	local code = string.upper((string.gsub(raw, "%s", "")))
	if #code == 0 or #code > 30 then
		return false, "Invalid code"
	end
	local def = Config.Codes[code]
	if not def then
		return false, "Code not found 😕"
	end
	if def.Expires and os.time() > def.Expires then
		return false, "This code has expired"
	end
	if profile.Codes[code] then
		return false, "You already used this code"
	end
	profile.Codes[code] = true
	local text = RewardService.Grant(player, def, false)
	return true, "🎉 Code redeemed: " .. text
end

------------------------------------------------------------------------
-- Tägliche Belohnung
------------------------------------------------------------------------
local function today(): number
	return math.floor(os.time() / 86400)
end

local function claimDaily(player: Player): (boolean, string)
	local profile = Data.Get(player)
	if not profile then
		return false, "Loading..."
	end
	local day = today()
	if profile.DailyDay == day then
		return false, "Come back tomorrow!"
	end
	if profile.DailyDay == day - 1 then
		profile.DailyStreak += 1
	else
		profile.DailyStreak = 1
	end
	profile.DailyDay = day
	local reward = Config.DailyRewards[((profile.DailyStreak - 1) % #Config.DailyRewards) + 1]
	local text = RewardService.Grant(player, reward, true)
	return true, "📅 Day " .. profile.DailyStreak .. ": " .. text
end

------------------------------------------------------------------------
-- Spielzeit-Geschenke
------------------------------------------------------------------------
local function claimPlaytime(player: Player, index: any): (boolean, string)
	local rt = State.Get(player)
	if not rt or type(index) ~= "number" then
		return false, "Invalid"
	end
	local reward = Config.PlaytimeRewards[index]
	if not reward then
		return false, "Invalid"
	end
	if rt.PlaytimeClaimed[tostring(index)] then
		return false, "Already claimed"
	end
	if os.time() - rt.SessionStart < reward.Minutes * 60 then
		return false, "Not ready yet"
	end
	rt.PlaytimeClaimed[tostring(index)] = true
	local text = RewardService.Grant(player, reward, true)
	return true, "🎁 Gift: " .. text
end

------------------------------------------------------------------------
-- Freunde im Server
------------------------------------------------------------------------
local friendCache: { [string]: boolean } = {}

local function areFriends(a: Player, b: Player): boolean
	local key = if a.UserId < b.UserId then a.UserId .. "_" .. b.UserId else b.UserId .. "_" .. a.UserId
	local cached = friendCache[key]
	if cached ~= nil then
		return cached
	end
	local ok, result = pcall(function()
		return a:IsFriendsWith(b.UserId)
	end)
	local value = ok and result == true
	friendCache[key] = value
	return value
end

function RewardService.RecomputeFriends()
	local list = Players:GetPlayers()
	for _, p in list do
		local rt = State.Get(p)
		if rt then
			local count = 0
			for _, other in list do
				if other ~= p and areFriends(p, other) then
					count += 1
				end
			end
			local boost = math.min(count * Config.Friends.BoostPerFriend, Config.Friends.MaxBoost)
			if rt.FriendBoost ~= boost then
				rt.FriendBoost = boost
				State.MarkDirty(p)
				if boost > 0 then
					Remotes.NotifyPlayer(p, string.format("👫 Friend boost: +%d%% cash & luck", math.floor(boost * 100 + 0.5)), PINK)
				end
			end
		end
	end
end

------------------------------------------------------------------------
-- Einladungen (Roblox-Referral-System: GetJoinData().ReferredByPlayerId)
------------------------------------------------------------------------
local function referralKey(userId: number): string
	return "r_" .. userId
end

local function checkInviterRewards(player: Player)
	local profile = Data.Get(player)
	if not profile or not referralStore or profile.NoSave then
		return
	end
	local activeStore = referralStore :: DataStore
	local ok, count = pcall(function()
		return activeStore:GetAsync(referralKey(player.UserId))
	end)
	if not ok or type(count) ~= "number" then
		return
	end
	local newOnes = count - profile.ReferralsClaimed
	if newOnes <= 0 then
		return
	end
	profile.ReferralsClaimed = count
	local text = RewardService.Grant(player, {
		Cash = Config.Friends.ReferralInviterCash * newOnes,
		MysteryBait = newOnes,
		Rod = if count >= Config.Friends.ReferralRodAt then "friend" else nil,
	}, true)
	Remotes.NotifyPlayer(player, "💌 " .. newOnes .. " friend(s) joined from your invite! " .. text, PINK)
end

local function handleInvitee(player: Player)
	local profile = Data.Get(player)
	if not profile or profile.ReferredBy ~= 0 or not Data.IsNew(profile) then
		return
	end
	local ok, joinData = pcall(function()
		return player:GetJoinData()
	end)
	if not ok or type(joinData) ~= "table" then
		return
	end
	local inviter = joinData.ReferredByPlayerId
	if type(inviter) ~= "number" or inviter == 0 or inviter == player.UserId then
		return
	end
	profile.ReferredBy = inviter
	local text = RewardService.Grant(player, { Cash = Config.Friends.ReferralInviteeCash }, false)
	Remotes.NotifyPlayer(player, "💌 Welcome! Your friend invited you: " .. text, PINK)
	if referralStore and not profile.NoSave then
		local activeStore = referralStore :: DataStore
		task.spawn(function()
			pcall(function()
				activeStore:UpdateAsync(referralKey(inviter), function(old)
					return (if type(old) == "number" then old else 0) + 1
				end)
			end)
			local inviterPlayer = Players:GetPlayerByUserId(inviter)
			if inviterPlayer then
				checkInviterRewards(inviterPlayer)
			end
		end)
	end
end

function RewardService.OnJoin(player: Player)
	handleInvitee(player)
	task.spawn(checkInviterRewards, player)
	RewardService.RecomputeFriends()
end

function RewardService.Init()
	Remotes.Redeem.OnServerInvoke = redeem
	Remotes.ClaimDaily.OnServerInvoke = claimDaily
	Remotes.ClaimPlaytime.OnServerInvoke = claimPlaytime
	Players.PlayerRemoving:Connect(function()
		task.defer(RewardService.RecomputeFriends)
	end)
	-- Einladungs-Belohnungen regelmäßig prüfen (Freund kann in anderem Server sein)
	task.spawn(function()
		while true do
			task.wait(180)
			for _, p in Players:GetPlayers() do
				task.spawn(checkInviterRewards, p)
			end
		end
	end)
end

return RewardService
