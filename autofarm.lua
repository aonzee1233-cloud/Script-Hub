local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CS = game:GetService("CollectionService")
local HS = game:GetService("HttpService")
local lp = Players.LocalPlayer
local Remotes = RS:WaitForChild("Remotes")
local Shared = RS:WaitForChild("Shared")

local Herd = require(Shared:WaitForChild("Herd"))
local ScopeReach = require(Shared:WaitForChild("ScopeReach"))
local Afk = require(Shared:WaitForChild("AfkStation"))
local Farm = require(Shared:WaitForChild("Farm"))
local GunShop = require(Shared:WaitForChild("GunShop"))
local CP = require(Shared:WaitForChild("ChristmasPass"))
local AnimalIndex = require(Shared:WaitForChild("AnimalIndex"))
local LuckySnipe = require(Shared:WaitForChild("LuckySnipe"))
local Creatures = require(Shared:WaitForChild("Creatures"))
local Eggs = require(Shared:WaitForChild("Eggs"))

local HerdShoot = Remotes:WaitForChild("HerdShoot")
local HerdKill = Remotes:WaitForChild("HerdKill")
local HerdRefused = Remotes:WaitForChild("HerdRefused")
local EggAction = Remotes:WaitForChild("EggAction")
local FarmUpgrade = Remotes:WaitForChild("FarmUpgrade")
local AfkUpgrade = Remotes:WaitForChild("AfkUpgrade")
local AfkLeave = Remotes:WaitForChild("AfkLeave")
local FreeChestClaim = Remotes:WaitForChild("FreeChestClaim")
local GunShopBuy = Remotes:WaitForChild("GunShopBuy")
local GunShopEquip = Remotes:WaitForChild("GunShopEquip")
local GunShopResult = Remotes:WaitForChild("GunShopResult")
local ChristmasPassRemote = Remotes:WaitForChild("ChristmasPass")
local ClaimTrail = Remotes:WaitForChild("ClaimTrail")
local EquipTrail = Remotes:WaitForChild("EquipTrail")

local LINE_X = 0
local LINE_Y = 4.3
local LINE_Z = 24
local SHOOT_GAP = 0.45
local RANGE_MARGIN = 3
local ZONE_RADIUS = 3.5
local AUTOEQUIP_EVERY = 20
local LOCK_BASE = 7.55
local LOCK_SLOPE = 0.2
local LOCK_MIN = 4
local LOCK_MAX = 12
local LOCK_MARGIN = 0.45
local WAIT_RETRY = 1.1
local LINE_LEAD = 0.9
local LINE_READY = 0.4
local PASS_CLAIM_GAP = 1.1
local PASS_REPLY_WAIT = 8
local PASS_MAX_TRIES = 4
local PASS_BACKOFF = 300
local TRAIL_CHECK_INTERVAL = 5
local TRAIL_CLAIM_RETRY = 12
local GUN_ACTION_GAP = 1.1
local GUN_BUY_BACKOFF = 30
local GUN_EQUIP_BACKOFF = 15
local GUN_TRIP_TIMEOUT = 14
local GUN_ARRIVE_WAIT = 0.5
local GUN_REPLY_WAIT = 4
local GUN_SHOP_FAR = 6
local UI_REFRESH_EVERY = 0.5

if getgenv().AUTOFARM then
	local old = getgenv().AUTOFARM
	old.stop = true
	if type(old.disconnect) == "function" then
		pcall(old.disconnect)
	end
	if type(old.destroyUI) == "function" then
		pcall(old.destroyUI)
	end
end

local state = {
	stop = false,
	mode = "idle",
	lockRemain = 0,
	stats = { shots = 0, kills = 0, refused = 0, equips = 0, afkBuys = 0, farmBuys = 0, afkLeft = 0, lockWaits = 0, passClaims = 0, trailClaims = 0, trailEquips = 0, gunBuys = 0, gunEquips = 0, gunFails = 0, reasons = {} },
	lastMsg = "",
	lastErr = "",
	zoneName = nil,
	targetName = nil,
	targetCash = 0,
}
getgenv().AUTOFARM = state

local gunList = {}
for _, gun in pairs(GunShop.ById) do
	table.insert(gunList, gun)
end
table.sort(gunList, function(a, b)
	return (a.Order or 999) < (b.Order or 999)
end)

local creatureStage = {}
local animalCash = {}
local stageIndexByName = {}
local stageNameByIndex = {}
local stageRanges = {}
do
	for _, a in ipairs(Creatures.index()) do
		if type(a.name) == "string" then
			creatureStage[a.name] = a.stage
			animalCash[a.name] = nil
		end
	end
	local stageFolder = workspace:FindFirstChild("Stages")
	if stageFolder then
		for _, s in ipairs(stageFolder:GetChildren()) do
			local idx = tonumber(s:GetAttribute("StageIndex")) or tonumber(string.match(s.Name, "^Stage(%d+)$"))
			local stageName = s:GetAttribute("StageName")
			if idx and type(stageName) == "string" then
				stageIndexByName[stageName] = idx
				stageNameByIndex[idx] = stageName
				local startZ = tonumber(s:GetAttribute("StartZ"))
				local endZ = tonumber(s:GetAttribute("EndZ"))
				if startZ and endZ then
					table.insert(stageRanges, { index = idx, minZ = math.min(startZ, endZ), maxZ = math.max(startZ, endZ) })
				end
			end
		end
	end
end

local function cashOf(name)
	local c = animalCash[name]
	if c == nil then
		local ok, value = pcall(Eggs.petCash, name)
		c = ok and (tonumber(value) or 0) or 0
		animalCash[name] = c
	end
	return c
end

local function stageIndexFor(name, z)
	local idx = stageIndexByName[creatureStage[name] or ""]
	if idx then
		return idx
	end
	for _, r in ipairs(stageRanges) do
		if z >= r.minZ and z <= r.maxZ then
			return r.index
		end
	end
	return 0
end

local savedConfig = type(getgenv().AUTOFARM_CONFIG) == "table" and getgenv().AUTOFARM_CONFIG or {}
local config = {
	farm = savedConfig.farm ~= false,
	train = savedConfig.train ~= false,
	upgrades = savedConfig.upgrades ~= false,
	buyGuns = savedConfig.buyGuns ~= false,
	equipGun = savedConfig.equipGun ~= false,
	pets = savedConfig.pets ~= false,
	pass = savedConfig.pass ~= false,
	trails = savedConfig.trails ~= false,
	snipe = savedConfig.snipe ~= false,
	chest = savedConfig.chest ~= false,
}
getgenv().AUTOFARM_CONFIG = config
state.config = config

local function log(msg)
	state.lastMsg = msg
	print("[autofarm] " .. msg)
end

local shotCounter = 0
local lastShotAt = 0
local lockUntil = 0
local pending = {}
local blockedUntil = {}
local equipQueued = false
local lastEquipAt = 0
local lastAutoEquipAt = 0
local lastAfkBuyAt = 0
local lastFarmBuyAt = 0
local gunBlockedUntil = {}
local gunEquipBlockedUntil = 0
local gunShopCooldownUntil = 0
local gunTripActive = false
local gunTripStartedAt = 0
local gunTripTeleAt = 0
local gunPendingBuy = nil
local gunPendingBuyAt = 0
local gunPendingEquip = nil
local gunPendingEquipAt = 0
local gunLastActionAt = 0
local gunResultAt = 0
local gunResultOk = false
local gunResultText = ""
local lastLeaveAt = 0
local lastZoneTpAt = 0
local lineReadyAt = 0
local needLineRepos = false
local freeChestTried = false
local startedAt = os.clock()
local lastHudLog = 0
local lastZoneLogged = nil
local lastUiUpdateAt = 0
local updateUI = function() end
local refreshButtons = function() end
local passPending = {}
local passBackoff = {}
local lastPassClaimAt = 0
local lastTrailCheckAt = 0
local lastTrailEquipAt = 0
local trailPending = {}

local connKill = HerdKill.OnClientEvent:Connect(function(herdId, userId, animal, scale, mutation)
	if getgenv().AUTOFARM ~= state then
		return
	end
	pending[herdId] = nil
	blockedUntil[herdId] = os.clock() + 30
	if userId == lp.UserId and type(animal) == "string" then
		state.stats.kills = state.stats.kills + 1
		equipQueued = true
		local sc = tonumber(scale) or 1
		local lock = math.clamp(LOCK_BASE + LOCK_SLOPE * sc, LOCK_MIN, LOCK_MAX) + LOCK_MARGIN
		lockUntil = math.max(lockUntil, os.clock() + lock)
		log(("caught %s %s x%s (lock %.1fs)"):format(tostring(mutation or ""), animal, tostring(scale or 1), lock))
	end
end)

local connRefused = HerdRefused.OnClientEvent:Connect(function(herdId, reason)
	if getgenv().AUTOFARM ~= state then
		return
	end
	pending[herdId] = nil
	state.stats.refused = state.stats.refused + 1
	local reasons = state.stats.reasons
	reasons[reason] = (reasons[reason] or 0) + 1
	local now = os.clock()
	if reason == "Far" then
		blockedUntil[herdId] = now + 2.5
	elseif reason == "Line" then
		needLineRepos = true
	elseif reason == "Yours" then
		blockedUntil[herdId] = now + 60
	elseif reason == "Wait" then
		lockUntil = math.max(lockUntil, now + WAIT_RETRY)
		state.stats.lockWaits = state.stats.lockWaits + 1
	elseif reason == "Gone" then
		blockedUntil[herdId] = now + 60
	else
		log("refused: " .. tostring(reason))
	end
end)

local connGunResult = GunShopResult.OnClientEvent:Connect(function(data)
	if getgenv().AUTOFARM ~= state then
		return
	end
	gunResultAt = os.clock()
	gunResultOk = type(data) == "table" and data.Ok == true
	if type(data) == "table" then
		gunResultText = tostring(data.Text or "")
	else
		gunResultText = tostring(data or "")
	end
	if gunPendingBuy or gunPendingEquip then
		log("gun shop reply: " .. (gunResultOk and "ok" or (gunResultText ~= "" and gunResultText or "failed")))
	end
end)

state.disconnect = function()
	pcall(function()
		connKill:Disconnect()
	end)
	pcall(function()
		connRefused:Disconnect()
	end)
	pcall(function()
		connGunResult:Disconnect()
	end)
end

local function getHrp()
	local c = lp.Character
	if not c then
		return nil
	end
	return c:FindFirstChild("HumanoidRootPart")
end

local function teleportTo(pos)
	local hrp = getHrp()
	if not hrp then
		return false
	end
	return pcall(function()
		hrp.CFrame = CFrame.new(pos)
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end)
end

local function equipBest(now)
	if now - lastEquipAt < 0.8 then
		return
	end
	lastEquipAt = now
	lastAutoEquipAt = now
	EggAction:FireServer("EquipBest")
	state.stats.equips = state.stats.equips + 1
end

local function stationOf()
	local a = workspace:FindFirstChild("AfkStations")
	if not a then
		return nil
	end
	return a:FindFirstChild(tostring(lp.UserId))
end

local function trainAt(st, hrp, now)
	if not st then
		return
	end
	local origin = st:GetAttribute("Origin")
	if typeof(origin) ~= "CFrame" then
		return
	end
	local d = ((hrp.Position - origin.Position) * Vector3.new(1, 0, 1)).Magnitude
	local training = lp:GetAttribute("AfkTraining") == true
	if d > ZONE_RADIUS or (not training and now - lastZoneTpAt > 1.2) then
		lastZoneTpAt = now
		teleportTo(origin.Position + Vector3.new(0, 4.2, 0))
	end
end

local function readPass()
	local raw = lp:GetAttribute("ChristmasPass")
	if type(raw) ~= "string" then
		return nil
	end
	local ok, data = pcall(HS.JSONDecode, HS, raw)
	if not ok or type(data) ~= "table" then
		return nil
	end
	return data
end

local function sendPassClaim(key, now, ...)
	local p = passPending[key]
	if p then
		if now - p.at < PASS_REPLY_WAIT then
			return false
		end
		if p.n >= PASS_MAX_TRIES then
			passPending[key] = nil
			passBackoff[key] = now + PASS_BACKOFF
			return false
		end
	end
	if (passBackoff[key] or 0) > now then
		return false
	end
	local n = p and p.n or 0
	ChristmasPassRemote:FireServer(...)
	passPending[key] = { at = now, n = n + 1 }
	lastPassClaimAt = now
	state.stats.passClaims = state.stats.passClaims + 1
	log("pass claim: " .. key)
	return true
end

local function stepPassClaims(now)
	if not state.config.pass or now - lastPassClaimAt < PASS_CLAIM_GAP then
		return
	end
	local data = readPass()
	if not data then
		return
	end
	for key, p in passPending do
		if now - p.at > PASS_REPLY_WAIT + PASS_BACKOFF then
			passPending[key] = nil
		end
	end
	local maxTier = CP.tier(tonumber(data.XP) or 0)
	for tier = 1, maxTier do
		if not CP.claimed(data.Free, tier) then
			if sendPassClaim("tier_free_" .. tier, now, "Tier", "Free", tier) then
				return
			end
		elseif CP.premiumOpen(tier, data) and not CP.claimed(data.Prem, tier) then
			if sendPassClaim("tier_prem_" .. tier, now, "Tier", "Premium", tier) then
				return
			end
		end
	end
	if type(data.Slots) == "table" then
		for i, slot in ipairs(data.Slots) do
			if type(slot) == "table" and slot.Claimed ~= true and (tonumber(slot.Got) or 0) >= (tonumber(slot.Goal) or 1) then
				local key = ("quest_%s_%d_%s"):format(tostring(data.Hour), i, tostring(slot.Id))
				if sendPassClaim(key, now, "Quest", i) then
					return
				end
			end
		end
	end
	if type(data.Daily) == "table" and type(data.Daily.Slots) == "table" then
		for i, slot in ipairs(data.Daily.Slots) do
			if type(slot) == "table" and slot.Claimed ~= true and (tonumber(slot.Got) or 0) >= (tonumber(slot.Goal) or 1) then
				local key = ("daily_%s_%d_%s"):format(tostring(data.Daily.Day), i, tostring(slot.Id))
				if sendPassClaim(key, now, "Daily", i) then
					return
				end
			end
		end
	end
end

local function stepTrails(now)
	if not state.config.trails or now - lastTrailCheckAt < TRAIL_CHECK_INTERVAL then
		return
	end
	lastTrailCheckAt = now
	local okC, claimable = pcall(AnimalIndex.claimable, lp)
	if okC and type(claimable) == "table" then
		for stageName in pairs(claimable) do
			if type(stageName) == "string" and now - (trailPending[stageName] or 0) >= TRAIL_CLAIM_RETRY then
				trailPending[stageName] = now
				ClaimTrail:FireServer(stageName)
				state.stats.trailClaims = state.stats.trailClaims + 1
				log("claim trail: " .. stageName)
				return
			end
		end
	end
	local okD, claimed = pcall(AnimalIndex.claimed, lp)
	if not okD or type(claimed) ~= "table" then
		return
	end
	local current = AnimalIndex.trail(lp)
	local desired = nil
	local okS, stages = pcall(AnimalIndex.stages, lp)
	if okS and type(stages) == "table" then
		for _, s in ipairs(stages) do
			local name = type(s) == "table" and s.Name or s
			if type(name) == "string" and claimed[name] then
				desired = name
			end
		end
	end
	if desired and desired ~= current and now - lastTrailEquipAt >= 2.5 then
		lastTrailEquipAt = now
		EquipTrail:FireServer(desired)
		state.stats.trailEquips = state.stats.trailEquips + 1
		log("equip trail: " .. desired)
	end
end

local function findGunShopPad()
	local pads = CS:GetTagged("GunShopPad")
	for _, pad in ipairs(pads) do
		if pad:IsA("BasePart") then
			return pad
		end
	end
	return nil
end

local function stepGunShop(now, hrp, tut, budget)
	if gunPendingBuy then
		local gun = gunPendingBuy
		if GunShop.owned(lp)[gun.Id] then
			gunPendingBuy = nil
			state.stats.gunBuys = state.stats.gunBuys + 1
			log("bought gun: " .. gun.Name)
			return true
		end
		local resultFresh = gunResultAt >= gunPendingBuyAt
		local failed = resultFresh and not gunResultOk
		if failed or now - gunPendingBuyAt >= GUN_REPLY_WAIT then
			local why = failed and (gunResultText ~= "" and gunResultText or "refused") or "timeout"
			gunPendingBuy = nil
			gunBlockedUntil[gun.Id] = now + GUN_BUY_BACKOFF
			gunTripActive = false
			gunShopCooldownUntil = now + 5
			state.stats.gunFails = state.stats.gunFails + 1
			log(("gun buy failed: %s (%s)"):format(gun.Name, why))
		end
		return true
	end

	if gunPendingEquip then
		local gun = gunPendingEquip
		if tonumber(lp:GetAttribute("GunId")) == gun.Id then
			gunPendingEquip = nil
			state.stats.gunEquips = state.stats.gunEquips + 1
			log("equipped gun: " .. gun.Name)
			return true
		end
		local resultFresh = gunResultAt >= gunPendingEquipAt
		local failed = resultFresh and not gunResultOk
		if failed or now - gunPendingEquipAt >= GUN_REPLY_WAIT then
			local why = failed and (gunResultText ~= "" and gunResultText or "refused") or "timeout"
			gunPendingEquip = nil
			gunEquipBlockedUntil = now + GUN_EQUIP_BACKOFF
			gunTripActive = false
			gunShopCooldownUntil = now + 3
			state.stats.gunFails = state.stats.gunFails + 1
			log(("gun equip failed: %s (%s)"):format(gun.Name, why))
		end
		return true
	end

	if type(tut) ~= "number" or tut < 6 then
		gunTripActive = false
		return false
	end
	if now < gunShopCooldownUntil then
		return false
	end
	if gunTripActive and now - gunTripStartedAt > GUN_TRIP_TIMEOUT then
		gunTripActive = false
		gunShopCooldownUntil = now + 10
		state.stats.gunFails = state.stats.gunFails + 1
		log("gun shop trip timeout")
		return false
	end

	local owned = GunShop.owned(lp)
	local best = GunShop.best(lp)
	local bestOrder = best and (tonumber(best.Order) or 0) or 0
	local candidate = nil
	if state.config.buyGuns then
		for _, gun in ipairs(gunList) do
			local order = tonumber(gun.Order) or 0
			if order > bestOrder and not owned[gun.Id] then
				local price = GunShop.price(lp, gun)
				if price > budget then
					break
				end
				if now >= (gunBlockedUntil[gun.Id] or 0) then
					candidate = gun
				end
			end
		end
	end
	local equipTarget = nil
	if state.config.equipGun and best and now >= gunEquipBlockedUntil then
		if tonumber(lp:GetAttribute("GunId")) ~= best.Id then
			equipTarget = best
		end
	end

	if not candidate and not equipTarget then
		gunTripActive = false
		return false
	end

	if not gunTripActive then
		gunTripActive = true
		gunTripStartedAt = now
		gunTripTeleAt = 0
		if lp:GetAttribute("AfkTraining") == true and now - lastLeaveAt > 0.8 then
			lastLeaveAt = now
			AfkLeave:FireServer()
			state.stats.afkLeft = state.stats.afkLeft + 1
		end
	end
	state.mode = "shop"

	local pad = findGunShopPad()
	if not pad then
		gunTripActive = false
		gunShopCooldownUntil = now + GUN_BUY_BACKOFF
		log("gun shop pad not found")
		return false
	end
	local dest = pad.Position + Vector3.new(0, 4, 0)
	local flat = (hrp.Position - dest) * Vector3.new(1, 0, 1)
	if flat.Magnitude > GUN_SHOP_FAR then
		if now - gunTripTeleAt > 0.5 then
			gunTripTeleAt = now
			teleportTo(dest)
		end
		return true
	end
	if gunTripTeleAt == 0 then
		gunTripTeleAt = now
	end
	if now - gunTripTeleAt < GUN_ARRIVE_WAIT then
		return true
	end
	if now - gunLastActionAt < GUN_ACTION_GAP then
		return true
	end

	if candidate then
		local price = GunShop.price(lp, candidate)
		gunLastActionAt = now
		gunPendingBuy = candidate
		gunPendingBuyAt = now
		gunResultAt = 0
		gunResultOk = false
		gunResultText = ""
		GunShopBuy:FireServer(candidate.Id)
		log(("buy gun sent: %s ($%s)"):format(candidate.Name, tostring(price)))
		return true
	end
	if equipTarget then
		gunLastActionAt = now
		gunPendingEquip = equipTarget
		gunPendingEquipAt = now
		gunResultAt = 0
		gunResultOk = false
		gunResultText = ""
		GunShopEquip:FireServer(equipTarget.Id)
		log("equip gun sent: " .. equipTarget.Name)
		return true
	end
	return false
end

local function tick()
	local now = os.clock()
	for id, t in pending do
		if now - t > 4 then
			pending[id] = nil
		end
	end

	if state.config.chest and not freeChestTried and now - startedAt > 2 then
		freeChestTried = true
		if lp:GetAttribute("FreeChestClaimed") ~= true then
			FreeChestClaim:FireServer()
			log("free chest claim sent")
		end
	end

	stepPassClaims(now)
	stepTrails(now)

	local money = tonumber(lp:GetAttribute("Money")) or 0
	local afkLevel = Afk.level(lp)

	if state.config.upgrades then
		local nextAfk = Afk.after(afkLevel)
		if nextAfk and money >= nextAfk.Price and now - lastAfkBuyAt > 1.5 then
			lastAfkBuyAt = now
			money = money - nextAfk.Price
			AfkUpgrade:FireServer()
			state.stats.afkBuys = state.stats.afkBuys + 1
			log(("afk upgrade -> %s ($%s)"):format(nextAfk.Name, tostring(nextAfk.Price)))
		end

		local farmLevel = lp:GetAttribute("FarmLevel") or 1
		local farmPrice = Farm.Prices[farmLevel + 1]
		if farmPrice and money >= farmPrice and now - lastFarmBuyAt > 2 then
			lastFarmBuyAt = now
			money = money - farmPrice
			FarmUpgrade:FireServer()
			state.stats.farmBuys = state.stats.farmBuys + 1
			log(("farm upgrade -> level %d ($%s)"):format(farmLevel + 1, tostring(farmPrice)))
		end
	end

	if state.config.pets and (equipQueued or now - lastAutoEquipAt > AUTOEQUIP_EVERY) then
		equipQueued = false
		equipBest(now)
	end

	local hrp = getHrp()
	if not hrp then
		return
	end

	local tut = lp:GetAttribute("Tutorial")
	if stepGunShop(now, hrp, tut, money) then
		return
	end

	local edge = ScopeReach.edge(ScopeReach.zoomOf(lp))
	local targets = {}
	state.zoneName = nil
	state.targetName = nil
	state.targetCash = 0
	local hv = workspace:FindFirstChild("HerdView")
	if state.config.farm and hv and edge then
		local limit = edge - RANGE_MARGIN
		local activeStage = tonumber(lp:GetAttribute("ReachStage")) or 0
		if activeStage <= 0 then
			local okStage, _, idx = pcall(ScopeReach.stageAt, edge)
			if okStage then
				activeStage = tonumber(idx) or 0
			end
		end
		if activeStage > 0 then
			state.zoneName = stageNameByIndex[activeStage] or ScopeReach.stageName(activeStage)
			for _, m in hv:GetChildren() do
				if m:IsA("Model") then
					local id = m:GetAttribute("HerdId")
					if type(id) == "number" then
						local pz = m:GetPivot().Position.Z
						if pz < limit then
							local name = tostring(m:GetAttribute("Creature") or m.Name)
							if stageIndexFor(name, pz) == activeStage then
								local stud = tonumber(m:GetAttribute("Stud")) or 0
								table.insert(targets, { id = id, z = pz, stud = stud, name = name, cash = cashOf(name), stage = activeStage })
							end
						end
					end
				end
			end
			table.sort(targets, function(a, b)
				if a.cash ~= b.cash then
					return a.cash > b.cash
				end
				if a.stud ~= b.stud then
					return a.stud > b.stud
				end
				if a.z ~= b.z then
					return a.z < b.z
				end
				return a.id < b.id
			end)
			if targets[1] then
				state.targetName = targets[1].name
				state.targetCash = targets[1].cash
			end
		end
	end
	if state.zoneName and state.zoneName ~= lastZoneLogged then
		lastZoneLogged = state.zoneName
		log("zone -> " .. state.zoneName)
	end

	local st = stationOf()
	local remaining = lockUntil - now
	state.lockRemain = math.max(0, remaining)

	if remaining > LINE_LEAD then
		state.mode = "cooldown"
		if state.config.train and afkLevel >= 1 and remaining > 1.5 then
			trainAt(st, hrp, now)
		end
	elseif #targets > 0 then
		state.mode = "hunt"
		local p = hrp.Position
		local onLine = math.abs(p.Z - LINE_Z) <= 3.5 and math.abs(p.X) <= 39 and p.Y > -2 and p.Y < 12
		local training = lp:GetAttribute("AfkTraining") == true
		if not onLine or needLineRepos or training then
			needLineRepos = false
			if st then
				local origin = st:GetAttribute("Origin")
				if typeof(origin) == "CFrame" and (p - origin.Position).Magnitude < 25 and now - lastLeaveAt > 0.8 then
					lastLeaveAt = now
					AfkLeave:FireServer()
					state.stats.afkLeft = state.stats.afkLeft + 1
				end
			end
			teleportTo(Vector3.new(LINE_X, LINE_Y, LINE_Z))
			lineReadyAt = now + LINE_READY
		elseif now >= lineReadyAt and now >= lockUntil and now >= lastShotAt + SHOOT_GAP then
			local snipe = false
			if state.config.snipe and LuckySnipe.owned(lp) > 0 then
				snipe = LuckySnipe.isOn(lp) == true
			end
			for _, t in targets do
				local bl = blockedUntil[t.id]
				if not pending[t.id] and (not bl or bl < now) then
					pending[t.id] = now
					lastShotAt = now
					shotCounter = shotCounter + 1
					state.targetName = t.name
					state.targetCash = t.cash
					HerdShoot:FireServer(t.id, snipe, shotCounter)
					state.stats.shots = state.stats.shots + 1
					break
				end
			end
		end
	else
		if state.config.train then
			state.mode = "train"
			if afkLevel >= 1 then
				trainAt(st, hrp, now)
			end
		else
			state.mode = "idle"
		end
	end

	if now - lastHudLog > 15 then
		lastHudLog = now
		local rs = {}
		for k, v in state.stats.reasons do
			rs[#rs + 1] = k .. "=" .. v
		end
		local z = ScopeReach.zoomOf(lp)
		log(("mode=%s lock=%.1f money=%s income=%s zoom=%.2f edge=%.0f points=%s shots=%d kills=%d refused=%d pass=%d trail=%d gun=%d/%d/%d [%s]"):format(
			state.mode,
			math.max(0, remaining),
			tostring(lp:GetAttribute("Money")),
			tostring(lp:GetAttribute("PetIncome")),
			z,
			ScopeReach.edge(z),
			tostring(lp:GetAttribute("ScopePoints")),
			state.stats.shots,
			state.stats.kills,
			state.stats.refused,
			state.stats.passClaims,
			state.stats.trailClaims,
			state.stats.gunBuys,
			state.stats.gunEquips,
			state.stats.gunFails,
			table.concat(rs, ",")
		))
	end
end

local UIS = game:GetService("UserInputService")

local toggleDefs = {
	{ key = "farm", label = "Farm" },
	{ key = "train", label = "Train" },
	{ key = "upgrades", label = "Upgrade" },
	{ key = "buyGuns", label = "Buy Gun" },
	{ key = "equipGun", label = "Equip Gun" },
	{ key = "pets", label = "Pets" },
	{ key = "pass", label = "Pass" },
	{ key = "trails", label = "Trails" },
	{ key = "snipe", label = "Snipe" },
	{ key = "chest", label = "Chest" },
}
local toggleButtons = {}
local uiConns = {}
local ON_COLOR = Color3.fromRGB(31, 143, 88)
local OFF_COLOR = Color3.fromRGB(47, 51, 64)

local function formatNumber(n)
	n = tonumber(n) or 0
	local neg = n < 0
	n = math.abs(n)
	local units = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
	local i = 1
	while n >= 1000 and i < #units do
		n = n / 1000
		i = i + 1
	end
	local text
	if i == 1 then
		text = tostring(math.floor(n + 0.5))
	else
		text = string.format("%.2f%s", n, units[i])
	end
	if neg then
		return "-" .. text
	end
	return text
end

local function getGuiParent()
	local okPg, pg = pcall(function()
		return lp:WaitForChild("PlayerGui", 5)
	end)
	if okPg and pg then
		return pg
	end
	local okCore, core = pcall(function()
		return game:GetService("CoreGui")
	end)
	if okCore and core then
		return core
	end
	return nil
end

local function buildUI()
	local parent = getGuiParent()
	if not parent then
		log("ui parent unavailable")
		return
	end
	local oldUi = getgenv().AUTOFARM_UI
	if oldUi then
		pcall(function()
			oldUi:Destroy()
		end)
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "AutoFarmMobileUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 999999
	gui.Enabled = true
	gui.Parent = parent
	getgenv().AUTOFARM_UI = gui

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0, 0)
	panel.Position = UDim2.fromOffset(16, 96)
	panel.Size = UDim2.fromOffset(236, 304)
	panel.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
	panel.BorderSizePixel = 0
	panel.ClipsDescendants = true
	panel.Parent = gui

	local panelCorner = Instance.new("UICorner")
	panelCorner.CornerRadius = UDim.new(0, 12)
	panelCorner.Parent = panel

	local panelStroke = Instance.new("UIStroke")
	panelStroke.Color = Color3.fromRGB(62, 68, 84)
	panelStroke.Thickness = 1
	panelStroke.Transparency = 0.25
	panelStroke.Parent = panel

	local header = Instance.new("TextButton")
	header.Name = "DragHeader"
	header.Text = ""
	header.AutoButtonColor = false
	header.Size = UDim2.new(1, 0, 0, 32)
	header.BackgroundColor3 = Color3.fromRGB(28, 31, 41)
	header.BorderSizePixel = 0
	header.Parent = panel

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Text = "AUTOFARM  v5"
	title.Font = Enum.Font.GothamBold
	title.TextSize = 14
	title.TextColor3 = Color3.fromRGB(240, 244, 250)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(12, 0)
	title.Size = UDim2.new(1, -54, 1, 0)
	title.Parent = header

	local minBtn = Instance.new("TextButton")
	minBtn.Name = "Minimize"
	minBtn.Text = "-"
	minBtn.Font = Enum.Font.GothamBold
	minBtn.TextSize = 16
	minBtn.TextColor3 = Color3.fromRGB(225, 230, 240)
	minBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 64)
	minBtn.AutoButtonColor = false
	minBtn.BorderSizePixel = 0
	minBtn.Size = UDim2.fromOffset(28, 24)
	minBtn.Position = UDim2.new(1, -34, 0.5, -12)
	minBtn.Parent = header
	local minCorner = Instance.new("UICorner")
	minCorner.CornerRadius = UDim.new(0, 6)
	minCorner.Parent = minBtn

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.Position = UDim2.fromOffset(0, 32)
	body.Size = UDim2.new(1, 0, 1, -32)
	body.Parent = panel

	local BtnW = 105
	local BtnH = 34
	local StartX = 10
	local StartY = 8
	local GapX = 6
	local GapY = 6
	for i, def in ipairs(toggleDefs) do
		local col = (i - 1) % 2
		local row = math.floor((i - 1) / 2)
		local btn = Instance.new("TextButton")
		btn.Name = def.key
		btn.Text = def.label
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 11
		btn.TextColor3 = Color3.fromRGB(244, 247, 252)
		btn.AutoButtonColor = false
		btn.BorderSizePixel = 0
		btn.Position = UDim2.fromOffset(StartX + col * (BtnW + GapX), StartY + row * (BtnH + GapY))
		btn.Size = UDim2.fromOffset(BtnW, BtnH)
		btn.BackgroundColor3 = ON_COLOR
		btn.Parent = body
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = btn
		toggleButtons[def.key] = btn
		table.insert(uiConns, btn.Activated:Connect(function()
			config[def.key] = not config[def.key]
			getgenv().AUTOFARM_CONFIG = config
			refreshButtons()
			log("toggle " .. def.key .. " = " .. tostring(config[def.key]))
		end))
	end

	local statusBox = Instance.new("Frame")
	statusBox.Name = "StatusBox"
	statusBox.Position = UDim2.fromOffset(10, 208)
	statusBox.Size = UDim2.new(1, -20, 0, 54)
	statusBox.BackgroundColor3 = Color3.fromRGB(25, 28, 36)
	statusBox.BorderSizePixel = 0
	statusBox.Parent = body
	local statusCorner = Instance.new("UICorner")
	statusCorner.CornerRadius = UDim.new(0, 8)
	statusCorner.Parent = statusBox

	local status = Instance.new("TextLabel")
	status.Name = "Status"
	status.BackgroundTransparency = 1
	status.Position = UDim2.fromOffset(7, 3)
	status.Size = UDim2.new(1, -14, 1, -6)
	status.Font = Enum.Font.GothamMedium
	status.TextSize = 9.5
	status.TextColor3 = Color3.fromRGB(176, 188, 204)
	status.TextXAlignment = Enum.TextXAlignment.Left
	status.TextYAlignment = Enum.TextYAlignment.Top
	status.TextWrapped = true
	status.Text = ""
	status.Parent = statusBox

	local dragging = false
	local dragStart = Vector3.zero
	local startPos = Vector2.zero
	local minimized = false

	local function viewportSize()
		local cam = workspace.CurrentCamera
		if cam then
			return cam.ViewportSize
		end
		return Vector2.new(1280, 720)
	end

	local function clampPanel()
		local vp = viewportSize()
		local size = panel.AbsoluteSize
		local w = size.X > 0 and size.X or 236
		local h = size.Y > 0 and size.Y or (minimized and 32 or 304)
		local pos = panel.Position
		local x = math.clamp(pos.X.Offset, 0, math.max(0, vp.X - w))
		local y = math.clamp(pos.Y.Offset, 0, math.max(0, vp.Y - h))
		panel.Position = UDim2.fromOffset(x, y)
	end

	local function beginDrag(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = Vector2.new(panel.Position.X.Offset, panel.Position.Y.Offset)
		end
	end

	local function moveDrag(input)
		if not dragging then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local vp = viewportSize()
		local size = panel.AbsoluteSize
		local w = size.X > 0 and size.X or 236
		local h = size.Y > 0 and size.Y or (minimized and 32 or 304)
		local x = math.clamp(startPos.X + (input.Position.X - dragStart.X), 0, math.max(0, vp.X - w))
		local y = math.clamp(startPos.Y + (input.Position.Y - dragStart.Y), 0, math.max(0, vp.Y - h))
		panel.Position = UDim2.fromOffset(x, y)
	end

	local function endDrag(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end

	table.insert(uiConns, header.InputBegan:Connect(beginDrag))
	table.insert(uiConns, UIS.InputChanged:Connect(moveDrag))
	table.insert(uiConns, UIS.TouchMoved:Connect(moveDrag))
	table.insert(uiConns, UIS.InputEnded:Connect(endDrag))
	table.insert(uiConns, minBtn.Activated:Connect(function()
		minimized = not minimized
		body.Visible = not minimized
		panel.Size = UDim2.fromOffset(236, minimized and 32 or 304)
		minBtn.Text = minimized and "+" or "-"
		clampPanel()
	end))

	refreshButtons = function()
		for _, def in ipairs(toggleDefs) do
			local btn = toggleButtons[def.key]
			if btn then
				local on = config[def.key] == true
				btn.BackgroundColor3 = on and ON_COLOR or OFF_COLOR
				btn.Text = def.label .. "  " .. (on and "ON" or "OFF")
			end
		end
	end
	refreshButtons()

	updateUI = function()
		if not gui.Parent then
			return
		end
		local money = tonumber(lp:GetAttribute("Money")) or 0
		local income = tonumber(lp:GetAttribute("PetIncome")) or 0
		local z = ScopeReach.zoomOf(lp)
		local reach = ScopeReach.edge(z) or 0
		local st = state.stats
		status.Text = table.concat({
			("mode=%s  money=%s"):format(tostring(state.mode), formatNumber(money)),
			("zone=%s  target=%s"):format(tostring(state.zoneName or "-"), state.targetName and (state.targetName .. " $" .. formatNumber(state.targetCash)) or "-"),
			("income=%s/s  reach=%d"):format(formatNumber(income), math.floor(reach)),
			("shots=%d kills=%d refused=%d"):format(st.shots, st.kills, st.refused),
			("pass=%d trail=%d  gun b/e/f=%d/%d/%d"):format(st.passClaims, st.trailClaims, st.gunBuys, st.gunEquips, st.gunFails),
		}, "\n")
	end
	updateUI()

	state.destroyUI = function()
		if getgenv().AUTOFARM_UI == gui then
			getgenv().AUTOFARM_UI = nil
		end
		for _, conn in ipairs(uiConns) do
			pcall(function()
				conn:Disconnect()
			end)
		end
		uiConns = {}
		pcall(function()
			gui:Destroy()
		end)
		refreshButtons = function() end
		updateUI = function() end
	end
end

local okUI, errUI = pcall(buildUI)
if not okUI then
	log("ui error: " .. tostring(errUI))
end

log("autofarm v5 starting")

task.spawn(function()
	while not state.stop do
		local ok, err = pcall(tick)
		if not ok then
			state.lastErr = tostring(err)
			log("tick error: " .. tostring(err))
			task.wait(0.5)
		end
		local now = os.clock()
		if now - lastUiUpdateAt >= UI_REFRESH_EVERY then
			lastUiUpdateAt = now
			local okUi, errUi = pcall(updateUI)
			if not okUi then
				state.lastErr = tostring(errUi)
			end
		end
		task.wait(0.08)
	end
	if type(state.disconnect) == "function" then
		pcall(state.disconnect)
	end
	state.mode = "stopped"
	if type(state.destroyUI) == "function" then
		pcall(state.destroyUI)
	end
	log("autofarm stopped")
end)

return state
