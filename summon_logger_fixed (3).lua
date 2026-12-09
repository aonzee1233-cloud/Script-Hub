getgenv().SUMMON_WEBHOOK = "https://discord.com/api/webhooks/1574787374217568276/B_NBI0Hs9Mq-UJ4GAJhBIX-LTbZ8ucf3-EL0-c6mIOD3alumO5-Y0qrjSFopYCLTMl0k"
getgenv().SUMMON_IGNORE = {"Battle"}        -- spam remote, not summon results
getgenv().SUMMON_CAPTURE_INVOKE = true      -- read RemoteFunction return values (Roll result)
getgenv().SUMMON_ONLY = {"Roll"}            -- the real summon result remote

--[[
  Summon Logger v1  (Roblox, executor: Delta or any with request + hookmetamethod)
  Logs every auto-summon result to a Discord webhook:  banner | rarity | unit

  Run (set BEFORE loadstring, or paste this whole file under the settings):
    getgenv().SUMMON_WEBHOOK = "https://discord.com/api/webhooks/..."
    loadstring(game:HttpGet("<raw link to this file>"))()

  Optional settings:
    SUMMON_DEBUG          = true     add source remote to each line + raw dumps (default true)
    SUMMON_FLUSH          = 8        seconds between webhook batches
    SUMMON_SUMMARY        = 50       send a rarity tally every N summons (0 = off)
    SUMMON_ONLY           = {"X"}    lock to exact remote name(s) once you know them
    SUMMON_IGNORE         = {"Y"}    remote names to ignore (inventory syncs etc.)
    SUMMON_HIGHLIGHT      = {"legendary","mythic"}   sent instantly with a star
    SUMMON_CAPTURE_INVOKE = true     read RemoteFunction return values (ON by default now;
                                     set false if summoning breaks)
    Battle remote is ignored by default. WIN/RAW lines show what fired after a summon.

  Stop:  getgenv().SummonLoggerStop()
]]

local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local env = (getgenv and getgenv()) or _G
if env.SummonLoggerStop then pcall(env.SummonLoggerStop) end

local WEBHOOK = env.SUMMON_WEBHOOK
local DEBUG = env.SUMMON_DEBUG ~= false
local FLUSH_EVERY = env.SUMMON_FLUSH or 8
local SUMMARY_EVERY = env.SUMMON_SUMMARY or 50
local CAPTURE_INVOKE = env.SUMMON_CAPTURE_INVOKE ~= false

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

-- ===== config tables =====
local function set(list)
	local s = {}
	for _, v in ipairs(list or {}) do s[string.lower(v)] = true end
	return s
end

local RARITY = set({"common", "uncommon", "rare", "epic", "legendary", "mythic", "mythical",
	"secret", "divine", "exclusive", "limited", "celestial", "godly", "ssr", "sss", "ur"})
local HIGHLIGHT = set(env.SUMMON_HIGHLIGHT or {"legendary", "mythic", "mythical", "secret",
	"divine", "exclusive", "celestial", "godly", "ssr", "sss", "ur", "???"})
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
local queue = {}
local stats = {total = 0, by = {}}
local seen = {}
local rawCount = {}
local winCount = {}
local recent = {}
local noise = setmetatable({}, {__mode = "k"})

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

-- ===== queue + webhook =====
local function tally()
	local items = {}
	for r, c in pairs(stats.by) do items[#items + 1] = {r, c} end
	table.sort(items, function(a, b) return a[2] > b[2] end)
	local parts = {}
	for _, it in ipairs(items) do parts[#parts + 1] = it[1] .. " " .. it[2] end
	return "== TALLY " .. stats.total .. " summons: " .. table.concat(parts, ", ")
end

local function push(line)
	queue[#queue + 1] = line
	while #queue > 400 do table.remove(queue, 1) end
end

local function post(text)
	local ok, res = pcall(req, {
		Url = WEBHOOK,
		Method = "POST",
		Headers = {["Content-Type"] = "application/json"},
		Body = HttpService:JSONEncode({embeds = {{
			title = "Summon log",
			description = "```\n" .. text .. "\n```",
			color = 0x7C5CFF,
		}}}),
	})
	if not ok then return false end
	if type(res) == "table" and res.StatusCode and res.StatusCode >= 400 then return false end
	return true
end

local flushing = false
local function flush()
	if flushing or #queue == 0 then return end
	flushing = true
	local lines = queue
	queue = {}

	local chunks, cur, len = {}, {}, 0
	for _, line in ipairs(lines) do
		if #line > 400 then line = string.sub(line, 1, 400) .. "..." end
		if len + #line + 1 > 1800 then
			chunks[#chunks + 1] = cur
			cur, len = {}, 0
		end
		cur[#cur + 1] = line
		len = len + #line + 1
	end
	if #cur > 0 then chunks[#chunks + 1] = cur end

	for ci, chunk in ipairs(chunks) do
		if not post(table.concat(chunk, "\n")) then
			-- webhook refused (rate limit / network): put the unsent lines back
			local back = {}
			for j = ci, #chunks do
				for _, l in ipairs(chunks[j]) do back[#back + 1] = l end
			end
			for _, l in ipairs(queue) do back[#back + 1] = l end
			queue = back
			task.wait(5)
			break
		end
		task.wait(1)
	end
	flushing = false
end

local function addEntry(e, banner, src)
	local rar = e.rarity or lookupRarity(e.name) or "?"
	rar = RARITY_NAMES[tostring(rar)] or rar
	local rk = string.upper(rar)
	stats.total = stats.total + 1
	stats.by[rk] = (stats.by[rk] or 0) + 1

	local extra = ""
	if e.stars then extra = extra .. " *" .. e.stars end
	if e.evo then extra = extra .. " EVO" end
	if e.new then extra = extra .. " NEW" end
	if e.refund then extra = extra .. " refund=" .. e.refund end
	local line = string.format("[%s] %s | %s | %s%s", os.date("%H:%M:%S"), banner, rk, tostring(e.name), extra)
	if DEBUG then line = line .. "  <" .. src .. ">" end
	local hot = HIGHLIGHT[string.lower(rar)] == true
	if hot then line = "⭐ " .. line end
	push(line)
	if SUMMARY_EVERY > 0 and stats.total % SUMMARY_EVERY == 0 then push(tally()) end
	return hot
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
			push("WIN <" .. fullName(inst) .. "> " .. serArgs(args, 300))
		end
	end

	local ctx = {matched = matched}
	local found = {}
	for i = 1, args.n do scan(args[i], 1, ctx, found) end

	if #found == 0 then
		if DEBUG and (named or ONLY) then
			rawCount[inst] = (rawCount[inst] or 0) + 1
			if rawCount[inst] <= 3 then push("RAW <" .. fullName(inst) .. "> " .. serArgs(args, 300)) end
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
	local hot = false
	for _, e in ipairs(found) do
		if addEntry(e, banner, inst.Name) then hot = true end
	end
	if hot then task.defer(flush) end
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
	push("INDEX: " .. hits .. " rarity entries from " .. mods .. " modules")
end

-- ===== run =====
env.SummonLoggerStop = function()
	alive = false
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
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

push("Summon Logger started - PlaceId " .. game.PlaceId)
task.spawn(function() pcall(buildModuleIndex) end)
task.spawn(function() pcall(flush) end)
notify("Logging summons to Discord")
