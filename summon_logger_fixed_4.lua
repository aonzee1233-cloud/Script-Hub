getgenv().SUMMON_WEBHOOK = "https://discord.com/api/webhooks/1574787374217568276/B_NBI0Hs9Mq-UJ4GAJhBIX-LTbZ8ucf3-EL0-c6mIOD3alumO5-Y0qrjSFopYCLTMl0k"
getgenv().SUMMON_IGNORE = {"Battle"}        -- spam remote, not summon results
getgenv().SUMMON_CAPTURE_INVOKE = true      -- read RemoteFunction return values (Roll result)
getgenv().SUMMON_ONLY = {"Roll"}            -- the real summon result remote

--[[
  Summon Logger v2  (Roblox, executor: Delta or any with request + hookmetamethod)
  - In-game MENU: toggle which rarities are sent to Discord
  - Discord: one colored embed per rarity  (🔵 Rare / 🟣 Epic / 🟡 Legendary / 🔴 Mythic / 💎 Secret / 🌈 ???)

  Run (set BEFORE loadstring, or paste this whole file under the settings):
    getgenv().SUMMON_WEBHOOK = "https://discord.com/api/webhooks/..."
    loadstring(game:HttpGet("<raw link to this file>"))()

  Menu:
    drag the title bar to move it, "-" collapses it.
    switch ON  = that rarity is sent to Discord        (the number = how many you got this session)
    ALL / NONE = turn every rarity on / off
    TEST       = sends a sample message of every rarity so you can see how they look
    Your choices are saved to  SummonLogger_settings.json  (executor workspace folder).
    Everything is still COUNTED for the stats even when its switch is off.

  Optional settings:
    SUMMON_MENU           = false    hide the menu window (settings file / defaults are used)
    SUMMON_DEBUG          = true     extra debug embeds (WIN / RAW dumps, index info)
    SUMMON_FLUSH          = 3        seconds between webhook batches (Legendary+ is sent instantly)
    SUMMON_SUMMARY        = 50       send a stats embed every N summons (0 = off; switch is in the menu)
    SUMMON_ONLY           = {"X"}    lock to exact remote name(s) once you know them
    SUMMON_IGNORE         = {"Y"}    remote names to ignore (inventory syncs etc.)
    SUMMON_CAPTURE_INVOKE = true     read RemoteFunction return values (set false if summoning breaks)

  Stop:  getgenv().SummonLoggerStop()
]]

local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local env = (getgenv and getgenv()) or _G
if env.SummonLoggerStop then pcall(env.SummonLoggerStop) end

local WEBHOOK = env.SUMMON_WEBHOOK
local DEBUG = env.SUMMON_DEBUG == true
local FLUSH_EVERY = env.SUMMON_FLUSH or 3
local SUMMARY_EVERY = env.SUMMON_SUMMARY or 50
local CAPTURE_INVOKE = env.SUMMON_CAPTURE_INVOKE ~= false
local SHOW_MENU = env.SUMMON_MENU ~= false
local SETTINGS_FILE = "SummonLogger_settings.json"

local req = (syn and syn.request) or (http and http.request) or http_request or request

local function notify(text)
	pcall(function()
		StarterGui:SetCore("SendNotification", {Title = "Summon Logger", Text = text, Duration = 6})
	end)
end

if type(WEBHOOK) ~= "string" or not string.find(WEBHOOK, "api/webhooks/", 1, true) then
	notify("Set getgenv().SUMMON_WEBHOOK first")
	return
end
if not req then
	notify("This executor has no request function")
	return
end

-- ===== rarity tiers (highest first) =====
-- rank   : higher = rarer      instant : flush to Discord right away
-- deco   : extra decoration around the title      big : unit names shown as big headers
local TIERS = {
	{key = "???",       label = "???",       emoji = "🌈", color = 0xFFFFFF, rank = 6, instant = true, big = true, deco = "🎉", default = true},
	{key = "SECRET",    label = "Secret",    emoji = "💎", color = 0x22D3EE, rank = 5, instant = true, big = true, deco = "🎉", default = true},
	{key = "MYTHIC",    label = "Mythic",    emoji = "🔴", color = 0xFF3B3B, rank = 4, instant = true, big = true, deco = "🎉", default = true},
	{key = "LEGENDARY", label = "Legendary", emoji = "🟡", color = 0xFFC62E, rank = 3, instant = true, deco = "✨", default = true},
	{key = "EPIC",      label = "Epic",      emoji = "🟣", color = 0xB35CFF, rank = 2, default = false},
	{key = "RARE",      label = "Rare",      emoji = "🔵", color = 0x4DA3FF, rank = 1, default = false},
	{key = "OTHER",     label = "Other",     emoji = "⚪", color = 0x99AAB5, rank = 0, default = true}, -- unknown / unmapped rarity
}
local TIER_BY_KEY, TIER_OTHER = {}, TIERS[#TIERS]
for _, t in ipairs(TIERS) do TIER_BY_KEY[t.key] = t end
local TIER_ALIAS = {MYTHICAL = "MYTHIC"}

-- ===== settings (menu state, saved to file) =====
local settings = {tally = true, tiers = {}}
for _, t in ipairs(TIERS) do settings.tiers[t.key] = t.default end

local function loadSettings()
	if not (isfile and readfile) then return end
	pcall(function()
		if not isfile(SETTINGS_FILE) then return end
		local data = HttpService:JSONDecode(readfile(SETTINGS_FILE))
		if type(data) ~= "table" then return end
		if type(data.tiers) == "table" then
			for k, v in pairs(data.tiers) do
				if settings.tiers[k] ~= nil and type(v) == "boolean" then settings.tiers[k] = v end
			end
		end
		if type(data.tally) == "boolean" then settings.tally = data.tally end
	end)
end

local function saveSettings()
	if not writefile then return end
	pcall(function() writefile(SETTINGS_FILE, HttpService:JSONEncode(settings)) end)
end

loadSettings()

-- ===== config tables =====
local function set(list)
	local s = {}
	for _, v in ipairs(list or {}) do s[string.lower(v)] = true end
	return s
end

local RARITY = set({"common", "uncommon", "rare", "epic", "legendary", "mythic", "mythical",
	"secret", "divine", "exclusive", "limited", "celestial", "godly", "ssr", "sss", "ur"})
local ONLY = env.SUMMON_ONLY and set(env.SUMMON_ONLY) or nil
local IGNORE = set(env.SUMMON_IGNORE or {"Battle"})
-- Roll returns the rarity as a number; names follow the odds panel (Rare ... Secret, hidden top tier)
local RARITY_NAMES = env.SUMMON_RARITY_NAMES or {["1"] = "Rare", ["2"] = "Epic", ["3"] = "Legendary",
	["4"] = "Mythic", ["5"] = "Secret", ["6"] = "???"}
local BANNER_NAMES = env.SUMMON_BANNER_NAMES or {cloverrivals = "Clover Rivals"}

local KEYWORDS = {"summon", "gacha", "roll", "draw", "pull", "banner", "egg", "hatch",
	"spin", "crate", "chest", "recruit", "wish", "lottery"}
local NAME_KEYS = set({"key", "name", "unitname", "heroname", "charactername", "character", "unit",
	"hero", "pet", "item", "itemname", "displayname", "id", "unitid", "heroid"})
local RARITY_KEYS = set({"rarity", "tier", "grade", "rank", "quality"})
local BANNER_KEYS = set({"banner", "bannername", "bannerid", "egg", "eggname", "chest",
	"gacha", "pool", "box", "summontype", "summon", "shop", "type"})

-- ===== helpers =====
local function hasKeyword(s)
	for _, kw in ipairs(KEYWORDS) do
		if string.find(s, kw, 1, true) then return true end
	end
	return false
end

local function fullName(inst)
	local parts, o, guard = {}, inst, 0
	while o and o ~= game and guard < 20 do
		table.insert(parts, 1, o.Name)
		o = o.Parent
		guard = guard + 1
	end
	return table.concat(parts, ".")
end

local function ser(v, depth)
	depth = depth or 0
	local t = typeof(v)
	if t == "string" then
		if #v > 40 then return '"' .. string.sub(v, 1, 40) .. '..."' end
		return '"' .. v .. '"'
	elseif t == "table" then
		if depth >= 3 then return "{...}" end
		local parts, n = {}, 0
		for k, val in pairs(v) do
			n = n + 1
			if n > 10 then parts[#parts + 1] = "..." break end
			parts[#parts + 1] = "[" .. tostring(k) .. "]=" .. ser(val, depth + 1)
		end
		return "{" .. table.concat(parts, ", ") .. "}"
	elseif t == "Instance" then
		return "<" .. v.ClassName .. ":" .. v.Name .. ">"
	end
	return tostring(v)
end

local function serArgs(args, limit)
	limit = limit or 90
	local parts = {}
	for i = 1, args.n do parts[i] = ser(args[i]) end
	local s = table.concat(parts, ", ")
	if #s > limit then s = string.sub(s, 1, limit) .. "..." end
	return s
end

-- ===== state =====
local alive = true
local conns = {}
local queue = {}          -- Discord embeds waiting to be sent
local stats = {total = 0, by = {}}
local seen = {}
local rawCount = {}
local winCount = {}
local recent = {}
local noise = setmetatable({}, {__mode = "k"})
local gui                 -- menu ScreenGui
local refreshUI = function() end

-- unit -> rarity index from ReplicatedStorage (folders named by rarity, Rarity attribute/value)
local rarityIndex = {}
task.spawn(function()
	pcall(function()
		local i = 0
		for _, o in ipairs(ReplicatedStorage:GetDescendants()) do
			i = i + 1
			if i % 400 == 0 then task.wait() end
			local lname = string.lower(o.Name)
			if o:IsA("Folder") and RARITY[lname] then
				for _, c in ipairs(o:GetChildren()) do
					rarityIndex[string.lower(c.Name)] = o.Name
				end
			end
			local attr = o:GetAttribute("Rarity")
			if attr ~= nil then rarityIndex[lname] = tostring(attr) end
			if o:IsA("StringValue") and lname == "rarity" and o.Parent then
				rarityIndex[string.lower(o.Parent.Name)] = o.Value
			end
		end
	end)
end)

local function lookupRarity(name)
	return rarityIndex[string.lower(tostring(name))]
end

-- ===== outgoing summon calls (to label the banner) =====
-- Roll(1, <limited banner key>, nil, <featured mythic>, <luck>)
local function describeOut(inst, args)
	if string.lower(inst.Name) == "roll" then
		local name
		if type(args[2]) == "string" then
			name = BANNER_NAMES[string.lower(args[2])] or args[2]
		else
			name = "Standard"
			if type(args[4]) == "string" then name = name .. " [" .. args[4] .. "]" end
		end
		if args[1] ~= 1 then name = name .. " arg1=" .. ser(args[1]) end
		if args[3] ~= nil then name = name .. " arg3=" .. ser(args[3]) end
		if type(args[5]) == "string" and string.lower(args[5]) ~= "normal" then
			name = name .. " luck=" .. args[5]
		end
		return name
	end
	return inst.Name .. "(" .. serArgs(args) .. ")"
end

local function noteOut(inst, args)
	if not hasKeyword(string.lower(fullName(inst))) then return end
	recent[#recent + 1] = {t = os.clock(), label = describeOut(inst, args)}
	if #recent > 10 then table.remove(recent, 1) end
end

local function lastOut()
	local now = os.clock()
	for i = #recent, 1, -1 do
		if now - recent[i].t <= 4 then return recent[i] end
	end
	return nil
end

-- ===== result extraction =====
local function scan(v, depth, ctx, out)
	if depth > 4 or #out > 300 or type(v) ~= "table" then return end
	local name, rarity, stars, evo, isNew, refund
	local kids = {}
	for k, val in pairs(v) do
		local lk = type(k) == "string" and string.lower(k) or nil
		local tv = typeof(val)
		if tv == "table" then
			kids[#kids + 1] = val
		else
			if lk == "stars" and tv == "number" then stars = val
			elseif lk == "evo" and tv == "boolean" then evo = val
			elseif lk == "new" and tv == "boolean" then isNew = val
			elseif lk == "refund" and tv == "number" then refund = val end
			if lk and RARITY_KEYS[lk] and (tv == "string" or tv == "number") then
				rarity = rarity or tostring(val)
			elseif lk and NAME_KEYS[lk] then
				if tv == "Instance" then name = name or val.Name
				elseif tv == "string" or tv == "number" then name = name or tostring(val) end
			elseif lk and BANNER_KEYS[lk] and (tv == "string" or tv == "number") then
				ctx.banner = ctx.banner or tostring(val)
			elseif tv == "string" and RARITY[string.lower(val)] then
				rarity = rarity or val
			end
		end
	end
	if name or rarity then
		out[#out + 1] = {name = name or "?", rarity = rarity, stars = stars, evo = evo, new = isNew, refund = refund}
		return
	end
	if ctx.matched and #v > 0 then
		local allStr = true
		for i = 1, #v do
			if type(v[i]) ~= "string" then allStr = false break end
		end
		if allStr then
			for i = 1, #v do
				if not RARITY[string.lower(v[i])] then out[#out + 1] = {name = v[i]} end
			end
			return
		end
	end
	for _, kid in ipairs(kids) do scan(kid, depth + 1, ctx, out) end
end

-- ===== Discord embeds =====
local MAX_LINES = 20

-- escape discord markdown in unit names
local function esc(s)
	return (tostring(s):gsub("([%*_~`|\\])", "\\%1"))
end

local function isoNow()
	return os.date("!%Y-%m-%dT%H:%M:%SZ")
end

local function flagText(e)
	local f = {}
	if e.stars then f[#f + 1] = "★" .. e.stars end
	if e.evo then f[#f + 1] = "EVO" end
	if e.new then f[#f + 1] = "🆕 NEW" end
	if e.refund then f[#f + 1] = "refund " .. e.refund end
	return table.concat(f, " · ")
end

-- one embed = one rarity of one summon.   tier: entry of TIERS   rarName: text shown in the title
local function buildEmbed(tier, rarName, list, banner, pulls, isTest)
	-- merge identical units  (Name ×3)
	local rows, idx = {}, {}
	for _, e in ipairs(list) do
		local flags = flagText(e)
		local name = (e.name == nil or e.name == "?") and "Unknown unit" or tostring(e.name)
		local key = name .. "|" .. flags
		local r = idx[key]
		if not r then
			r = {name = name, flags = flags, n = 0}
			idx[key] = r
			rows[#rows + 1] = r
		end
		r.n = r.n + 1
	end

	local lines = {}
	for i, r in ipairs(rows) do
		if i > MAX_LINES then
			lines[#lines + 1] = "…and " .. (#rows - MAX_LINES) .. " more"
			break
		end
		local cnt = r.n > 1 and ("  ×" .. r.n) or ""
		if tier.big then
			lines[#lines + 1] = "## " .. esc(r.name) .. cnt
			if r.flags ~= "" then lines[#lines + 1] = "`" .. r.flags .. "`" end
		else
			lines[#lines + 1] = "▸ **" .. esc(r.name) .. "**" .. cnt .. (r.flags ~= "" and ("   `" .. r.flags .. "`") or "")
		end
	end

	local count = #list
	local title = tier.emoji .. "  " .. string.upper(rarName) .. (count > 1 and ("  ×" .. count) or "")
	if tier.deco then title = tier.deco .. " " .. title .. " " .. tier.deco end

	banner = string.sub(tostring(banner), 1, 200)
	return {
		author = {name = (isTest and "🧪 TEST · " or "🎴 ") .. banner},
		title = title,
		description = table.concat(lines, "\n"),
		color = tier.color,
		footer = {text = isTest and "sample message" or ("Summon ×" .. pulls .. "  ·  total " .. stats.total)},
		timestamp = isoNow(),
	}
end

local function tallyEmbed()
	local fields = {}
	for _, t in ipairs(TIERS) do
		local c = stats.by[t.key] or 0
		if c > 0 then
			fields[#fields + 1] = {
				name = t.emoji .. " " .. t.label,
				value = "**" .. c .. "**  (" .. string.format("%.1f", c * 100 / stats.total) .. "%)",
				inline = true,
			}
		end
	end
	return {
		title = "📊 Summon stats",
		description = "**" .. stats.total .. "** summons this session",
		color = 0x7C5CFF,
		fields = fields,
		timestamp = isoNow(),
	}
end

local function embedSize(e)
	local n = #(e.title or "") + #(e.description or "")
	if e.footer then n = n + #e.footer.text end
	if e.author then n = n + #e.author.name end
	for _, f in ipairs(e.fields or {}) do n = n + #f.name + #f.value end
	return n
end

-- ===== queue + webhook =====
local function push(embed)
	queue[#queue + 1] = embed
	while #queue > 200 do table.remove(queue, 1) end
end

local function pushNote(text, color)
	push({description = text, color = color or 0x95A5A6})
end

local function pushDebug(text)
	if #text > 700 then text = string.sub(text, 1, 700) .. "..." end
	pushNote("```\n" .. text .. "\n```")
end

local function post(embeds)
	local ok, res = pcall(function()
		return req({
			Url = WEBHOOK,
			Method = "POST",
			Headers = {["Content-Type"] = "application/json"},
			Body = HttpService:JSONEncode({
				username = "Summon Logger",
				allowed_mentions = {parse = {}},
				embeds = embeds,
			}),
		})
	end)
	if not ok then return false end
	if type(res) == "table" and res.StatusCode and res.StatusCode >= 400 then
		return false, res.StatusCode
	end
	return true
end

local warned = false
local function sendQueue()
	local items = queue
	queue = {}

	-- Discord limits: 10 embeds per message, ~6000 characters in total
	local chunks, cur, size = {}, {}, 0
	for _, e in ipairs(items) do
		local s = embedSize(e)
		if #cur >= 10 or (#cur > 0 and size + s > 5500) then
			chunks[#chunks + 1] = cur
			cur, size = {}, 0
		end
		cur[#cur + 1] = e
		size = size + s
	end
	if #cur > 0 then chunks[#chunks + 1] = cur end

	for ci, chunk in ipairs(chunks) do
		local ok, code = post(chunk)
		if not ok then
			if code and code ~= 429 and code < 500 then
				-- Discord rejected the message itself (bad/deleted webhook...): retrying would loop forever
				if not warned then
					warned = true
					notify("Discord refused the message (HTTP " .. code .. ") - check the webhook")
				end
			else
				-- rate limit / network: put the unsent messages back and try later
				local back = {}
				for j = ci, #chunks do
					for _, e in ipairs(chunks[j]) do back[#back + 1] = e end
				end
				for _, e in ipairs(queue) do back[#back + 1] = e end
				queue = back
				task.wait(5)
				return
			end
		end
		if ci < #chunks then task.wait(1) end
	end
end

local flushing = false
local function flush()
	if flushing or #queue == 0 then return end
	flushing = true
	pcall(sendQueue)
	flushing = false
end

-- ===== summon results -> embeds =====
local tallyBucket = 0

local function tierOf(e)
	local rar = e.rarity or lookupRarity(e.name) or "?"
	rar = RARITY_NAMES[tostring(rar)] or tostring(rar)
	local key = string.upper(rar)
	key = TIER_ALIAS[key] or key
	return TIER_BY_KEY[key] or TIER_OTHER, rar
end

-- returns true when something worth sending instantly was queued
local function processFound(found, banner)
	local groups, order, instant = {}, {}, false
	for _, e in ipairs(found) do
		local tier, rar = tierOf(e)
		stats.total = stats.total + 1
		stats.by[tier.key] = (stats.by[tier.key] or 0) + 1

		if settings.tiers[tier.key] then
			local gkey = tier.key == "OTHER" and ("OTHER:" .. string.upper(rar)) or tier.key
			local g = groups[gkey]
			if not g then
				g = {tier = tier, name = tier.key == "OTHER" and rar or tier.label, list = {}}
				groups[gkey] = g
				order[#order + 1] = g
			end
			g.list[#g.list + 1] = e
			if tier.instant then instant = true end
		end
	end

	table.sort(order, function(a, b) return a.tier.rank > b.tier.rank end)
	for _, g in ipairs(order) do
		push(buildEmbed(g.tier, g.name, g.list, banner, #found))
	end

	if SUMMARY_EVERY > 0 then
		local b = math.floor(stats.total / SUMMARY_EVERY)
		if b > tallyBucket then
			tallyBucket = b
			if settings.tally then push(tallyEmbed()) end
		end
	end

	pcall(refreshUI)
	return instant
end

-- ===== incoming handler =====
local function handle(inst, args)
	if not alive then return end
	local lname = string.lower(inst.Name)
	if IGNORE[lname] then return end
	if ONLY and not ONLY[lname] then return end

	-- skip remotes that spam (damage numbers, ticks...)
	local now = os.clock()
	local n = noise[inst]
	if not n or now - n.t > 5 then
		n = {t = now, c = 0}
		noise[inst] = n
	end
	n.c = n.c + 1
	if n.c > 25 and not ONLY then return end

	local path = string.lower(fullName(inst))
	local named = hasKeyword(path)
	local outCall = lastOut()
	local matched = (ONLY ~= nil) or named or outCall ~= nil

	-- discovery: remotes that fire right after a summon call (first 2 each)
	if DEBUG and outCall and not named and not ONLY then
		winCount[inst] = (winCount[inst] or 0) + 1
		if winCount[inst] <= 2 then
			pushDebug("WIN <" .. fullName(inst) .. "> " .. serArgs(args, 300))
		end
	end

	local ctx = {matched = matched}
	local found = {}
	for i = 1, args.n do scan(args[i], 1, ctx, found) end

	if #found == 0 then
		if DEBUG and (named or ONLY) then
			rawCount[inst] = (rawCount[inst] or 0) + 1
			if rawCount[inst] <= 3 then pushDebug("RAW <" .. fullName(inst) .. "> " .. serArgs(args, 300)) end
		end
		return
	end
	if #found > (ONLY and 300 or 25) then return end -- looks like an inventory sync, not a summon
	if not matched then
		for _, e in ipairs(found) do
			if not e.rarity then return end
		end
	end

	local key = fullName(inst) .. "|" .. serArgs(args)
	if not ONLY and seen[key] and now - seen[key] < 1 then return end
	seen[key] = now

	local banner = ctx.banner or (outCall and outCall.label) or inst.Name
	if processFound(found, banner) then task.defer(flush) end
end

-- ===== hooks =====
local function hookRemote(inst)
	if inst:IsA("RemoteEvent") or inst:IsA("UnreliableRemoteEvent") then
		local ok, c = pcall(function()
			return inst.OnClientEvent:Connect(function(...)
				local args = table.pack(...)
				task.defer(function() pcall(handle, inst, args) end)
			end)
		end)
		if ok then conns[#conns + 1] = c end
	end
end

for _, inst in ipairs(game:GetDescendants()) do hookRemote(inst) end
conns[#conns + 1] = game.DescendantAdded:Connect(hookRemote)

if hookmetamethod and getnamecallmethod then
	local wrap = newcclosure or function(f) return f end
	local old
	old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
		if alive then
			local method = getnamecallmethod()
			if method == "FireServer" then
				local args = table.pack(...)
				task.defer(function() pcall(noteOut, self, args) end)
			elseif method == "InvokeServer" then
				local args = table.pack(...)
				if CAPTURE_INVOKE then
					local res = table.pack(old(self, ...))
					task.defer(function()
						pcall(noteOut, self, args)
						pcall(handle, self, res)
					end)
					return table.unpack(res, 1, res.n)
				end
				task.defer(function() pcall(noteOut, self, args) end)
			end
		end
		return old(self, ...)
	end))
else
	notify("No hookmetamethod: banner label falls back to remote name")
end

-- ===== rarity index from data ModuleScripts =====
local DATA_HINTS = {"unit", "fighter", "hero", "char", "rarity", "roster", "pool", "banner",
	"gacha", "summon", "data", "config", "stat", "info", "list", "def", "catalog", "shared"}

local function buildModuleIndex()
	local budget = 60000
	local mods, hits = 0, 0
	local visited = {}

	local function addIdx(name, r)
		if type(name) ~= "string" then return end
		local ln = string.lower(name)
		if rarityIndex[ln] == nil then
			rarityIndex[ln] = tostring(r)
			hits = hits + 1
		end
	end

	local function walk(t, depth, group)
		if depth > 5 or type(t) ~= "table" or visited[t] or budget <= 0 then return end
		visited[t] = true
		for k, v in pairs(t) do
			budget = budget - 1
			local lk = type(k) == "string" and string.lower(k) or nil
			local tv = type(v)
			if tv == "table" then
				local g = group
				if lk and RARITY[lk] then g = k end
				local own, nm
				for k2, v2 in pairs(v) do
					if type(k2) == "string" then
						local l2 = string.lower(k2)
						local t2 = type(v2)
						if RARITY_KEYS[l2] and (t2 == "string" or t2 == "number") then
							own = v2
						elseif NAME_KEYS[l2] and t2 == "string" then
							nm = nm or v2
						end
					end
				end
				if own ~= nil then
					if lk then addIdx(k, own) end
					if nm then addIdx(nm, own) end
				elseif g and lk and not RARITY[lk] then
					addIdx(k, g)
				end
				walk(v, depth + 1, g)
			elseif tv == "string" and group and type(k) == "number" then
				addIdx(v, group)
			end
		end
	end

	for _, o in ipairs(ReplicatedStorage:GetDescendants()) do
		if not alive then return end
		if o:IsA("ModuleScript") then
			local ln = string.lower(o.Name)
			local want = env.SUMMON_SCAN_ALL == true
			if not want then
				for _, h in ipairs(DATA_HINTS) do
					if string.find(ln, h, 1, true) then want = true break end
				end
			end
			if want then
				local ok, data = pcall(require, o)
				if ok and type(data) == "table" then
					mods = mods + 1
					walk(data, 1, nil)
				end
				task.wait()
			end
		end
	end
	if DEBUG then pushDebug("INDEX: " .. hits .. " rarity entries from " .. mods .. " modules") end
end

-- ===== TEST message: one sample embed per rarity =====
local function sendTest()
	for _, t in ipairs(TIERS) do
		local list = {
			{name = "Sample Unit A", stars = 5, new = true},
			{name = "Sample Unit B"},
		}
		push(buildEmbed(t, t.label, list, "Sample Banner", #list, true))
	end
	task.defer(flush)
	notify("Test message sent to Discord")
end

-- ===== menu =====
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

local function hexColor(h)
	return Color3.fromRGB(math.floor(h / 65536) % 256, math.floor(h / 256) % 256, h % 256)
end

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end

local function mountGui(sg)
	pcall(function() if syn and syn.protect_gui then syn.protect_gui(sg) end end)
	local targets = {
		function() return gethui and gethui() end,
		function() return game:GetService("CoreGui") end,
		function() return Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui") end,
	}
	for _, getParent in ipairs(targets) do
		local ok, parent = pcall(getParent)
		if ok and parent then
			local ok2 = pcall(function() sg.Parent = parent end)
			if ok2 and sg.Parent == parent then return true end
		end
	end
	return false
end

local function buildMenu()
	local W = 250
	local cam = game:GetService("Workspace").CurrentCamera
	local vh = cam and cam.ViewportSize.Y or 600
	local H = math.min(350, math.max(200, vh - 40))

	local COL_ON, COL_OFF = rgb(67, 181, 129), rgb(75, 75, 98)
	local paints = {}
	local rows = {}

	local sg = new("ScreenGui", {
		Name = "SummonLoggerMenu", ResetOnSpawn = false, DisplayOrder = 999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})

	local main = new("Frame", {
		Name = "Main", Size = UDim2.fromOffset(W, H), Position = UDim2.new(0, 12, 0.5, -math.floor(H / 2)),
		BackgroundColor3 = rgb(22, 22, 30), BorderSizePixel = 0, Active = true,
	}, sg)
	new("UICorner", {CornerRadius = UDim.new(0, 10)}, main)
	new("UIStroke", {Color = rgb(124, 92, 255), Thickness = 1.5}, main)

	-- title bar (drag handle)
	local bar = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = rgb(34, 32, 52), BorderSizePixel = 0}, main)
	new("UICorner", {CornerRadius = UDim.new(0, 10)}, bar)
	new("TextLabel", {
		Text = "Summon Logger", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = rgb(255, 255, 255),
		TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -50, 1, 0),
	}, bar)
	local collapse = new("TextButton", {
		Text = "-", Font = Enum.Font.GothamBold, TextSize = 20, TextColor3 = rgb(255, 255, 255),
		BackgroundTransparency = 1, Position = UDim2.new(1, -36, 0, 2), Size = UDim2.fromOffset(32, 30),
	}, bar)

	local body = new("Frame", {
		Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 1, -34), BackgroundTransparency = 1,
	}, main)

	new("TextLabel", {
		Text = "เลือกระดับที่จะส่งเข้า Discord", Font = Enum.Font.Gotham, TextSize = 12,
		TextColor3 = rgb(160, 160, 185), TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -24, 0, 18),
	}, body)

	local list = new("ScrollingFrame", {
		Position = UDim2.fromOffset(8, 26), Size = UDim2.new(1, -16, 1, -72),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, body)
	new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, list)

	local function makeRow(order, label, color, countKey, getState, setState)
		local row = new("Frame", {
			Size = UDim2.new(1, -6, 0, 30), BackgroundColor3 = rgb(32, 32, 44),
			BorderSizePixel = 0, LayoutOrder = order,
		}, list)
		new("UICorner", {CornerRadius = UDim.new(0, 6)}, row)

		local dot = new("Frame", {
			Size = UDim2.fromOffset(12, 12), Position = UDim2.new(0, 10, 0.5, -6),
			BackgroundColor3 = hexColor(color), BorderSizePixel = 0,
		}, row)
		new("UICorner", {CornerRadius = UDim.new(0, 6)}, dot)

		new("TextLabel", {
			Text = label, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = hexColor(color),
			TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1,
			Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -126, 1, 0),
		}, row)

		local count = new("TextLabel", {
			Text = countKey and "0" or "", Font = Enum.Font.Gotham, TextSize = 12,
			TextColor3 = rgb(150, 150, 170), TextXAlignment = Enum.TextXAlignment.Right,
			BackgroundTransparency = 1, Position = UDim2.new(1, -96, 0, 0), Size = UDim2.new(0, 44, 1, 0),
		}, row)
		if countKey then rows[countKey] = count end

		local sw = new("TextButton", {
			Text = "", AutoButtonColor = false, BackgroundColor3 = COL_OFF, BorderSizePixel = 0,
			Size = UDim2.fromOffset(40, 20), Position = UDim2.new(1, -48, 0.5, -10),
		}, row)
		new("UICorner", {CornerRadius = UDim.new(0, 10)}, sw)
		local knob = new("Frame", {
			Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(2, 2),
			BackgroundColor3 = rgb(255, 255, 255), BorderSizePixel = 0,
		}, sw)
		new("UICorner", {CornerRadius = UDim.new(0, 8)}, knob)

		local function paint(animate)
			local on = getState()
			local c = on and COL_ON or COL_OFF
			local p = on and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2)
			if animate then
				TweenService:Create(sw, TweenInfo.new(0.12), {BackgroundColor3 = c}):Play()
				TweenService:Create(knob, TweenInfo.new(0.12), {Position = p}):Play()
			else
				sw.BackgroundColor3 = c
				knob.Position = p
			end
		end
		sw.Activated:Connect(function()
			setState(not getState())
			paint(true)
		end)
		paint(false)
		paints[#paints + 1] = paint
	end

	for i, t in ipairs(TIERS) do
		makeRow(i, t.label, t.color, t.key,
			function() return settings.tiers[t.key] end,
			function(v) settings.tiers[t.key] = v; saveSettings() end)
	end
	if SUMMARY_EVERY > 0 then
		makeRow(100, "Stats / " .. SUMMARY_EVERY, 0x7C5CFF, nil,
			function() return settings.tally end,
			function(v) settings.tally = v; saveSettings() end)
	end

	-- footer buttons
	local footer = new("Frame", {
		Position = UDim2.new(0, 8, 1, -42), Size = UDim2.new(1, -16, 0, 34), BackgroundTransparency = 1,
	}, body)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, footer)

	local function makeButton(order, text, bg, cb)
		local b = new("TextButton", {
			Text = text, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = rgb(255, 255, 255),
			BackgroundColor3 = bg, BorderSizePixel = 0, LayoutOrder = order,
			Size = UDim2.new(1 / 3, -4, 1, 0),
		}, footer)
		new("UICorner", {CornerRadius = UDim.new(0, 6)}, b)
		b.Activated:Connect(cb)
	end

	local function setAll(v)
		for _, t in ipairs(TIERS) do settings.tiers[t.key] = v end
		saveSettings()
		for _, paint in ipairs(paints) do paint(true) end
	end
	makeButton(1, "ALL", rgb(67, 181, 129), function() setAll(true) end)
	makeButton(2, "NONE", rgb(190, 75, 75), function() setAll(false) end)
	makeButton(3, "TEST", rgb(124, 92, 255), sendTest)

	-- collapse / expand
	local collapsed = false
	collapse.Activated:Connect(function()
		collapsed = not collapsed
		body.Visible = not collapsed
		main.Size = collapsed and UDim2.fromOffset(W, 34) or UDim2.fromOffset(W, H)
		collapse.Text = collapsed and "+" or "-"
	end)

	-- drag by the title bar (mouse + touch)
	local dragging, dragStart, startPos
	bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, input.Position, main.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	conns[#conns + 1] = UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - dragStart
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)

	refreshUI = function()
		for key, label in pairs(rows) do
			label.Text = tostring(stats.by[key] or 0)
		end
	end

	if not mountGui(sg) then
		sg:Destroy()
		error("could not attach the menu to the screen")
	end
	gui = sg
end

-- ===== run =====
env.SummonLoggerStop = function()
	alive = false
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	if gui then pcall(function() gui:Destroy() end) end
end

task.spawn(function()
	while alive do
		task.wait(FLUSH_EVERY)
		pcall(flush)
		local now = os.clock()
		for k, t in pairs(seen) do
			if now - t > 30 then seen[k] = nil end
		end
	end
end)

if SHOW_MENU then
	local ok, err = pcall(buildMenu)
	if not ok then notify("Menu failed: " .. string.sub(tostring(err), 1, 80)) end
end

do
	local active = {}
	for _, t in ipairs(TIERS) do
		if settings.tiers[t.key] then active[#active + 1] = t.emoji .. " " .. t.label end
	end
	local lp = Players.LocalPlayer
	pushNote("✅ **Summon Logger online**\n"
		.. "Player: `" .. (lp and lp.Name or "?") .. "`  ·  Place: `" .. game.PlaceId .. "`\n"
		.. "Notifying: " .. (#active > 0 and table.concat(active, "  ") or "*nothing (all switches are off)*"),
		0x57F287)
end

task.spawn(function() pcall(buildModuleIndex) end)
task.spawn(function() pcall(flush) end)
notify("Logging summons to Discord")
