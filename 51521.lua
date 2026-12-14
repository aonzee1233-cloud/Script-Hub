-- NDS Hub · Clean Edition (ไฟล์เดียว · Roblox Luau · Delta)
-- รวม:
--   1) จบรอบกลับหอปกติ (ไม่ดึงลงใต้ดิน) + เข้ากันได้กับโหมดหายตัว
--   2) เป้าตาย / กลับหอ -> สุ่มเป้าใหม่เฉพาะคนในแมพ (ไม่สุ่มคนบนหอ)
--   3) เมนู UI ใหม่ จัดหมวดกะทัดรัด สะอาดตา ใช้ง่าย ไม่รก
--   4) กล้องออโต้ + โหมดช่วยคน + หายตัว + วาปจุดมาร์ค

-- ===== 💾 จำค่าสวิตช์ข้ามการรัน (ไฟล์ NDS_mod_settings.json + _G) =====
_G.__NDSModCfg = (function()
    local FILE = "NDS_mod_settings.json"
    local Http = game:GetService("HttpService")
    local data = _G.__NDSModData
    if type(data) ~= "table" then
        data = {}
        if isfile and readfile then
            local ok, raw = pcall(function() return isfile(FILE) and readfile(FILE) or nil end)
            if ok and raw then
                local ok2, t = pcall(function() return Http:JSONDecode(raw) end)
                if ok2 and type(t) == "table" then data = t end
            end
        end
        _G.__NDSModData = data
    end
    local cfg = {}
    function cfg.get(key, default)
        local v = data[key]
        if v == nil then return default end
        return v
    end
    function cfg.set(key, value)
        if data[key] == value and type(value) ~= "table" then return end
        data[key] = value
        if writefile then pcall(function() writefile(FILE, Http:JSONEncode(data)) end) end
    end
    return cfg
end)()

-- ===== 📷 กล้องมองชัด (ออโต้ตอนมุดดิน) =====
_G.__NDSCam = [==[
;(function()
    if _G.__NDSFreeView then pcall(_G.__NDSFreeView) end
    if _G.__NDSCamStop then pcall(_G.__NDSCamStop) end

    local CFG = _G.__NDSModCfg or { get = function(_, d) return d end, set = function() end }
    local BIND = "NDSCam"
    local enabled, active = CFG.get("cam", true), false
    local yaw, pitch, dist = 0, math.rad(30), 60
    local focus, ground = nil, nil
    local faded, loose = {}, {}
    local lastScan, lastFade = 0, 0
    local drag, last = nil, nil
    local camTouches, touchOrder = {}, {}
    local pinchStartSep, pinchStartDist = nil, nil

    _G.__NDSCamActive = false

    local function restoreFade()
        for p in pairs(faded) do
            if p.Parent then p.LocalTransparencyModifier = 0 end
        end
        faded = {}
    end

    local function removeTouch(input)
        if not camTouches[input] then return end
        camTouches[input] = nil
        for i = #touchOrder, 1, -1 do
            if touchOrder[i] == input then
                table.remove(touchOrder, i)
                break
            end
        end
    end

    -- จางเศษที่หลุด + ของที่บังระหว่างกล้องกับจุดที่มอง
    local function updateFade(cam, look)
        if os.clock() - lastScan > 1 then
            lastScan = os.clock()
            loose = {}
            for _, p in ipairs(workspace:GetDescendants()) do
                if p:IsA("BasePart") and not p.Anchored and not isPlayerPart(p) then
                    local ok, grounded = pcall(function() return p:IsGrounded() end)
                    if p:FindFirstChild("__NDS_Align") or not (ok and grounded) then
                        loose[#loose + 1] = p
                    end
                end
            end
        end
        local want, chars = {}, {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Character then chars[#chars + 1] = plr.Character end
        end
        if _G.__NDSRealChar and _G.__NDSRealChar.Parent then
            chars[#chars + 1] = _G.__NDSRealChar
        end
        for _, p in ipairs(loose) do
            if p.Parent then want[p] = true end
        end
        for _, p in ipairs(cam:GetPartsObscuringTarget({ look }, chars)) do
            if p:IsA("BasePart") and not p:IsA("Terrain") then want[p] = true end
        end
        for p in pairs(faded) do
            if not want[p] and p.Parent then p.LocalTransparencyModifier = 0 end
        end
        for p in pairs(want) do p.LocalTransparencyModifier = 0.8 end
        faded = want
    end

    -- มองเป้าที่ล็อคอยู่ ถ้าไม่มีเป้าก็มองตำแหน่งพื้น/จุดมุดล่าสุดของเรา
    local function getFocus()
        local target = findTargetPlayer()
        if target then
            local r = getCharRootPart(target.Character)
            if r then return r.Position end
            if focus then return focus end
        end
        if CloakSavedCF then return CloakSavedCF.Position end
        if ground then return ground end
        local r = getCharRootPart(LocalPlayer.Character)
        return r and r.Position + Vector3.new(0, 15, 0)
    end

    local function render(dt)
        local cam = workspace.CurrentCamera
        if not cam then return end
        local goal = getFocus()
        if goal then
            focus = focus and focus:Lerp(goal, math.min(dt * 12, 1)) or goal
        end
        if not focus then return end
        local look = focus + Vector3.new(0, 3, 0)
        cam.CameraType = Enum.CameraType.Scriptable
        cam.CFrame = CFrame.new(look) * CFrame.fromEulerAnglesYXZ(-pitch, yaw, 0) * CFrame.new(0, 0, dist)
        cam.Focus = CFrame.new(look)
        if os.clock() - lastFade > 0.15 then
            lastFade = os.clock()
            updateFade(cam, look)
        end
    end

    local function start()
        active = true
        _G.__NDSCamActive = true
        local cam = workspace.CurrentCamera
        local lv = cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
        yaw = math.atan2(-lv.X, -lv.Z)
        focus = nil
        RunService:BindToRenderStep(BIND, Enum.RenderPriority.Last.Value, render)
    end

    local function stop()
        if not active then return end
        active = false
        _G.__NDSCamActive = false
        pcall(function() RunService:UnbindFromRenderStep(BIND) end)
        restoreFade()
        drag, last = nil, nil
        camTouches, touchOrder = {}, {}
        pinchStartSep, pinchStartDist = nil, nil
        syncCameraSubject()
    end
    _G.__NDSCamStop = stop

    -- เปิด/ปิดเอง: ทำงานเฉพาะตอนมุดดินและไม่ได้เปิดโหมดส่องเป้า
    trackConn(RunService.Heartbeat:Connect(function()
        if _G.__NDSRemoteTroll_RunId ~= MY_RUN_ID then stop() return end
        if not CloakActive then
            local char = LocalPlayer.Character
            local r = getCharRootPart(char)
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if r and hum and not hum.PlatformStand then ground = r.Position end
        end
        local want = enabled and CloakActive and (not State.SpectateTarget)
        if want and not active then start()
        elseif active and not want then stop() end
    end))

    -- ลากฝั่งขวา = หมุน, สองนิ้วฝั่งขวา = ซูม (ไม่ตีกับจอยเดินฝั่งซ้าย; คอม: คลิกขวาลาก + ลูกกลิ้ง)
    trackConn(UserInputService.InputBegan:Connect(function(input, processed)
        if processed or not active then return end
        local t = input.UserInputType
        if t == Enum.UserInputType.MouseButton2 then
            drag, last = input, input.Position
        elseif t == Enum.UserInputType.Touch then
            local cam = workspace.CurrentCamera
            local vx = cam and cam.ViewportSize.X or 800
            if input.Position.X > vx * 0.4 then
                if not camTouches[input] then
                    camTouches[input] = input.Position
                    touchOrder[#touchOrder + 1] = input
                end
                if #touchOrder == 1 then
                    drag, last = input, input.Position
                    pinchStartSep, pinchStartDist = nil, nil
                elseif #touchOrder >= 2 then
                    drag = nil
                    pinchStartSep = (camTouches[touchOrder[1]] - camTouches[touchOrder[2]]).Magnitude
                    pinchStartDist = dist
                end
            end
        end
    end))
    trackConn(UserInputService.InputChanged:Connect(function(input, processed)
        if not active then return end
        if input.UserInputType == Enum.UserInputType.MouseWheel then
            if not processed then dist = math.clamp(dist - input.Position.Z * 8, 8, 300) end
            return
        end
        if input.UserInputType == Enum.UserInputType.Touch and camTouches[input] then
            camTouches[input] = input.Position
            if #touchOrder >= 2 and pinchStartSep and pinchStartSep > 10 then
                local sep = (camTouches[touchOrder[1]] - camTouches[touchOrder[2]]).Magnitude
                if sep > 10 then dist = math.clamp(pinchStartDist * (pinchStartSep / sep), 8, 300) end
                return
            end
        end
        if not drag then return end
        local mouse = drag.UserInputType == Enum.UserInputType.MouseButton2
            and input.UserInputType == Enum.UserInputType.MouseMovement
        if input ~= drag and not mouse then return end
        local d = input.Position - last
        last = input.Position
        yaw = yaw - d.X * 0.006
        pitch = math.clamp(pitch + d.Y * 0.006, math.rad(-10), math.rad(85))
    end))
    trackConn(UserInputService.InputEnded:Connect(function(input)
        removeTouch(input)
        if input == drag or input.UserInputType == Enum.UserInputType.MouseButton2 then drag = nil end
        if #touchOrder < 2 then pinchStartSep, pinchStartDist = nil, nil end
        if #touchOrder == 1 and not drag then
            drag = touchOrder[1]
            last = camTouches[drag]
        end
    end))

    addSwitch(PageRemote, "📷 กล้องมองชัด (ออโต้)", "เปิดเองตอนมุดดิน · ลาก=หมุน · สองนิ้ว=ซูม",
        enabled, C.Cyan, true, function(on)
            enabled = on
            CFG.set("cam", on)
        end)
end)()
]==]

-- ===== 🛟 โหมดช่วยคน =====
_G.__NDSHelp = [==[
;(function()
    local CFG = _G.__NDSModCfg or { get = function(_, d) return d end, set = function() end }
    local FIX = {
        dome        = { count = 8,  min = 3,   max = 8 },
        ring        = { count = 8,  min = 2,   max = 6 },
        cage        = { count = 20, min = 2,   max = 10 },
        lift        = { count = 9,  min = 4,   max = 10 },
        heart       = { count = 14, min = 1,   max = 4 },
        halo        = { count = 6,  min = 1,   max = 5 },
        dtornado    = { count = 56,  min = 1,   max = 16 },
        dmeteor     = { count = 150, min = 1.5, max = 32 },
        dvolcano    = { count = 60,  min = 1,   max = 16 },
        dlightning  = { count = 58, min = 1,   max = 16 },
        dtsunami    = { count = 58, min = 1.5, max = 16 },
        dblizzard   = { count = 56, min = 1,   max = 15 },
        dearthquake = { count = 54, min = 1.5, max = 18 },
        dufo        = { count = 58, min = 1,   max = 15 },
        dblackhole  = { count = 62, min = 1,   max = 16 },
        dtentacle   = { count = 60, min = 1,   max = 15 },
        dnuke       = { count = 62, min = 1,   max = 16 },
        dhalo       = { count = 28, min = 1,   max = 12 },
    }
    local fixOn = CFG.get("fix", true)
    local disLethal = CFG.get("disLethal", true)
    local meteorMinParts = math.clamp(math.floor(tonumber(CFG.get("meteorMin", 35)) or 35), 5, 150)

    local SPEED, CSPEED, PSPEED, DSPEED, MSPEED, SOFT, TAU = 14, 30, 85, 65, 145, 5, math.pi * 2
    local RISE, DOWN, HIGH = 2, 2, 25
    local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
    local MODES = {
        HAUTO = "auto", HDOME = "dome", HRING = "ring", HCAGE = "cage", HLIFT = "lift", HHEART = "heart",
        PHOENIX = "phoenix",
        DAUTO = "dauto", DTORNADO = "dtornado", DMETEOR = "dmeteor", DVOLCANO = "dvolcano",
        DLIGHTNING = "dlightning", DTSUNAMI = "dtsunami", DBLIZZARD = "dblizzard", DEQUAKE = "dearthquake",
        DUFO = "dufo", DBLACKHOLE = "dblackhole", DTENTACLE = "dtentacle", DNUKE = "dnuke",
    }
    local IS_DISASTER = {
        dtornado = true, dmeteor = true, dvolcano = true, dlightning = true,
        dtsunami = true, dblizzard = true, dearthquake = true, dhalo = true,
        dufo = true, dblackhole = true, dtentacle = true, dnuke = true,
    }
    local NAMES = {
        dome = "ร่ม", ring = "กำแพง", cage = "กรงขังล็อคจุด", lift = "แท่นยก", heart = "หัวใจ", halo = "วงรอภัย",
        phoenix = "ฟีนิกซ์บินรอบเกาะ",
        dtornado = "ทอร์นาโดเดินแมพ", dmeteor = "อุกกาบาตยักษ์มาดาระ", dvolcano = "ภูเขาไฟกระจายแมพ",
        dlightning = "สายฟ้าสุ่มผ่า", dtsunami = "สึนามิกวาดตรง", dblizzard = "พายุหิมะทั้งแมพ",
        dearthquake = "แผ่นดินไหวทั้งแมพ", dhalo = "วงรอภัยทั้งแมพ",
        dufo = "เอเลี่ยนบุกแมพ", dblackhole = "หลุมดำกลืนแมพ",
        dtentacle = "หนวดยักษ์บุกเกาะ", dnuke = "นิวเคลียร์เห็ดยักษ์",
    }
    local TRAIL_COLORS = {
        cage        = ColorSequence.new(Color3.fromRGB(255, 200, 75),  Color3.fromRGB(255, 110, 60)),
        phoenix     = ColorSequence.new(Color3.fromRGB(255, 225, 90),  Color3.fromRGB(255, 65, 35)),
        dtornado    = ColorSequence.new(Color3.fromRGB(100, 235, 255), Color3.fromRGB(175, 130, 255)),
        dmeteor     = ColorSequence.new(Color3.fromRGB(255, 205, 80),  Color3.fromRGB(255, 75, 45)),
        dvolcano    = ColorSequence.new(Color3.fromRGB(255, 190, 60),  Color3.fromRGB(245, 65, 40)),
        dlightning  = ColorSequence.new(Color3.fromRGB(255, 240, 120), Color3.fromRGB(80, 220, 255)),
        dtsunami    = ColorSequence.new(Color3.fromRGB(50, 165, 255),  Color3.fromRGB(185, 245, 255)),
        dblizzard   = ColorSequence.new(Color3.fromRGB(235, 248, 255), Color3.fromRGB(110, 220, 255)),
        dearthquake = ColorSequence.new(Color3.fromRGB(255, 185, 80),  Color3.fromRGB(85, 225, 155)),
        dufo        = ColorSequence.new(Color3.fromRGB(110, 255, 135), Color3.fromRGB(40, 235, 255)),
        dblackhole  = ColorSequence.new(Color3.fromRGB(170, 70, 255),  Color3.fromRGB(255, 165, 60)),
        dtentacle   = ColorSequence.new(Color3.fromRGB(235, 65, 175),  Color3.fromRGB(45, 215, 210)),
        dnuke       = ColorSequence.new(Color3.fromRGB(255, 245, 140), Color3.fromRGB(255, 85, 35)),
    }
    local DEFAULT_TRAIL = ColorSequence.new(Color3.fromRGB(120, 230, 255), Color3.fromRGB(200, 140, 255))
    local slots, circle = {}, {}
    local seq, partyUntil, lastDisaster, shown, anchorFor = 0, 0, nil, nil, nil
    local spot, gatherAt, riseAt, height, lastStep = nil, 0, nil, 0, os.clock()
    local cageSpot, cageLocked, cageInsideAt, cageEscapeAt = nil, false, nil, nil
    local disTarget, huntSpot = nil, nil
    local mPhase, mStart, mEp, mReadyAt, mReadyCnt, mCoreCnt = "gather", 0, 0, nil, 0, 0
    local mMaxN, mGrowAt, mFallSpin, mBurstSpin, mHasImp, mImpOff = 0, 0, 0, 0, false, Vector3.zero
    local lastText = nil

    Fx.getMeteorMin = function() return meteorMinParts end
    Fx.setMeteorMin = function(v)
        meteorMinParts = math.clamp(math.floor((tonumber(v) or 35) + 0.5), 5, 150)
        CFG.set("meteorMin", meteorMinParts)
    end

    local function collectVictims()
        local out = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer then
                local ch = plr.Character
                local r = getCharRootPart(ch)
                local h = ch and ch:FindFirstChildOfClass("Humanoid")
                if r and h and h.Health > 0 then
                    local ok = Fx.isInMap and Fx.isInMap(plr) or (ch:FindFirstChild("SurvivalTag") ~= nil)
                    if ok then
                        out[#out + 1] = { plr = plr, root = r, pos = r.Position, vel = r.AssemblyLinearVelocity }
                    end
                end
            end
        end
        return out
    end

    local function cageRad(n)
        return (n <= 8) and 5.2 or 6.2
    end

    local function cageSplit(n)
        local roofN = (n >= 7) and math.min(6, math.max(2, math.floor(n * 0.25))) or 0
        return math.max(n - roofN, 1), roofN
    end

    local function meteorSplit(n)
        local ringN = math.min(27, n >= 15 and math.floor(n * 0.22) or 0)
        local coreN = math.max(n - ringN, 1)
        return coreN, ringN
    end

    local CELLS = {}
    for i = -2, 2 do
        for j = -2, 2 do
            if not (math.abs(i) == 2 and math.abs(j) == 2) then CELLS[#CELLS + 1] = { i, j } end
        end
    end
    table.sort(CELLS, function(a, b)
        local x, y = a[1] ^ 2 + a[2] ^ 2, b[1] ^ 2 + b[2] ^ 2
        if x ~= y then return x < y end
        if a[1] ~= b[1] then return a[1] < b[1] end
        return a[2] < b[2]
    end)

    if _G.__NDSHelpClean then pcall(_G.__NDSHelpClean) end

    Fx.helpModes = MODES

    local function disaster()
        for _, plr in ipairs(Players:GetPlayers()) do
            local tag = plr.Character and plr.Character:FindFirstChild("SurvivalTag")
            if tag and tag:IsA("StringValue") and tag.Value ~= "" then return tag.Value end
        end
        return nil
    end

    local function shapeFor(name)
        if not name then return nil end
        local s = name:lower()
        local function has(...)
            for _, w in ipairs({ ... }) do
                if s:find(w, 1, true) then return true end
            end
            return false
        end
        if has("flood", "tsunami") then return "lift" end
        if has("acid", "meteor", "volcan", "thunder", "lightning", "earthquake") then return "dome" end
        if has("tornado", "sand", "blizzard", "virus") then return "ring" end
        return nil
    end

    local function disasterShapeFor(name)
        if not name then return nil end
        local s = name:lower()
        local function has(...)
            for _, w in ipairs({ ... }) do
                if s:find(w, 1, true) then return true end
            end
            return false
        end
        if has("tornado") then return "dtornado" end
        if has("meteor", "acid") then return "dmeteor" end
        if has("volcan", "fire") then return "dvolcano" end
        if has("thunder", "lightning") then return "dlightning" end
        if has("tsunami", "flood") then return "dtsunami" end
        if has("blizzard", "sand", "virus") then return "dblizzard" end
        if has("earthquake") then return "dearthquake" end
        return "dtornado"
    end

    local function orient(size, longDir, midDir, thinDir)
        local d = { { size.X, 1 }, { size.Y, 2 }, { size.Z, 3 } }
        table.sort(d, function(a, b)
            if a[1] ~= b[1] then return a[1] > b[1] end
            return a[2] < b[2]
        end)
        local c = {}
        c[d[1][2]], c[d[2][2]], c[d[3][2]] = longDir, midDir, thinDir
        if c[1]:Cross(c[2]):Dot(c[3]) < 0 then c[d[2][2]] = -midDir end
        return CFrame.fromMatrix(Vector3.zero, c[1], c[2], c[3]), d[1][1], d[2][1]
    end

    local function orientAlong(size, fwd)
        local dir = fwd.Magnitude > 0.01 and fwd.Unit or X
        local ref = math.abs(dir.Y) < 0.92 and Y or X
        local right = dir:Cross(ref).Unit
        local upN = right:Cross(dir).Unit
        return orient(size, dir, right, upN)
    end

    local function makeLayout(pattern)
        local L = #pattern
        local cats, perCycle, rankIn, prefix = {}, {}, {}, { [0] = {} }
        local run = {}
        for s = 1, L do
            local c = pattern:sub(s, s)
            cats[s] = c
            run[c] = (run[c] or 0) + 1
            rankIn[s] = run[c] - 1
            perCycle[c] = run[c]
            local snap = {}
            for k, v in pairs(run) do snap[k] = v end
            prefix[s] = snap
        end
        return function(i, n)
            local s = (i - 1) % L + 1
            local cat = cats[s]
            local pre = prefix[n % L][cat] or 0
            local total = math.floor(n / L) * perCycle[cat] + pre
            return cat, math.floor((i - 1) / L) * perCycle[cat] + rankIn[s], math.max(total, 1)
        end
    end

    local phoenixLayout = makeLayout("WWBSWWHWWTWWETWWSWWHWWTWB")

    local function phoenixWorld(bx, by, bz, beatPhase, flare, orbitA, rho, heaveOff)
        local pitch = 0.16 * math.cos(beatPhase) + flare * 0.18
        local cp, sp = math.cos(pitch), math.sin(pitch)
        local x1, y1 = bx * cp - by * sp, bx * sp + by * cp
        local bank = 0.30 + 0.08 * math.sin(beatPhase)
        local cb, sb = math.cos(bank), math.sin(bank)
        local y2, z2 = y1 * cb + bz * sb, bz * cb - y1 * sb
        local heave = 36.0 + (heaveOff or 0) + math.sin(orbitA * 2.2) * 2.4 + math.sin(beatPhase + 0.9) * 1.4 + flare * 4.0
        local rad = rho or 46.0
        local ca, sa = math.cos(orbitA), math.sin(orbitA)
        return Vector3.new(ca * rad - sa * x1 + ca * z2, y2 + heave, sa * rad + ca * x1 + sa * z2)
    end

    local function phoenixSlot(i, n, t, size)
        local cat, r, tot = phoenixLayout(i, n)
        local flare = math.max(0, math.sin(t * 0.45)) ^ 4
        local beatPhase = t * (2.3 + flare * 1.0)
        local orbitA = t * 0.30
        local spawnU = math.clamp((t - gatherAt) / 2.4, 0, 1)
        local sEase = 1 - (1 - spawnU) ^ 2
        local rho = 8.0 + 38.0 * sEase
        local heaveOff = (1 - sEase) * -14.0

        if cat == "W" or cat == "S" then
            local side = (r % 2 == 0) and 1 or -1
            local Ws = math.max(math.ceil(tot / 2), 1)
            local isPrimary = (cat == "W")
            local Fn = math.max(2, math.min(isPrimary and 6 or 4, math.floor(Ws / 2)))
            local q = math.floor(r / 2)
            local f = q % Fn
            local m = math.floor(q / Fn)
            local Pm = math.max(math.ceil(Ws / Fn), 1)
            local fr = (Fn > 1) and (f / (Fn - 1)) or 0.5
            local psi = (isPrimary and -0.18 or 0.22) + (isPrimary and 1.22 or 1.02) * fr
            local baseLen = isPrimary and (18.0 + flare * 3.5) or 10.5
            local len = baseLen * (0.85 + 0.45 * math.sin(math.pi * (0.2 + 0.7 * fr)))
            local u0 = (isPrimary and 0.22 or 0.16) + (isPrimary and 0.78 or 0.48) * (m + 1) / Pm
            local function wingPt(uVal)
                local d = len * uVal
                local phaseLag = uVal * 1.35
                local e = 0.22 + (0.52 + 0.28 * uVal) * math.sin(beatPhase - phaseLag)
                local sweep = uVal * uVal * 3.2
                local z0 = d * math.cos(psi)
                local bx = 2.0 - d * math.sin(psi) - sweep
                local by = (isPrimary and 1.0 or 1.6) + z0 * math.sin(e)
                local bz = side * (1.5 + z0 * math.cos(e))
                return phoenixWorld(bx, by, bz, beatPhase, flare, orbitA, rho, heaveOff)
            end
            local p0 = wingPt(u0)
            local pTip = wingPt(u0 + 0.08)
            local dir = (pTip - p0)
            return p0, orientAlong(size, dir.Magnitude > 0.01 and dir or X)
        elseif cat == "B" then
            local u = (r + 0.5) / tot
            local function bodyPt(uVal)
                local neck = (uVal < 0.35) and ((0.35 - uVal) * 4.5) or 0
                local bx = 7.0 - uVal * 14.5
                local by = neck - math.sin(uVal * math.pi) * 1.1 + ((r % 2 == 0) and 0.7 or -0.55)
                local bz = ((r % 3) - 1) * 0.95 * math.sin(uVal * math.pi)
                return phoenixWorld(bx, by, bz, beatPhase, flare, orbitA, rho, heaveOff)
            end
            local p0 = bodyPt(u)
            local pFwd = bodyPt(u - 0.06)
            return p0, orientAlong(size, pFwd - p0)
        elseif cat == "H" then
            local function headPt(idx)
                local bx, by, bz
                if idx == 0 then
                    bx, by, bz = 8.6, 3.2, 0
                elseif idx == 1 then
                    bx, by, bz = 11.2, 2.7, 0
                else
                    local k = idx - 1
                    local plume = (k % 3) - 1
                    local dist = math.floor((k - 1) / 3) + 1
                    bx = 7.5 - dist * 1.7
                    by = 4.3 + dist * 0.9 + math.sin(beatPhase * 1.5 - dist) * 0.55
                    bz = plume * (0.6 + dist * 0.32)
                end
                return phoenixWorld(bx, by, bz, beatPhase, flare, orbitA, rho, heaveOff)
            end
            local p0 = headPt(r)
            local nose = phoenixWorld(12.4, 2.6, 0, beatPhase, flare, orbitA, rho, heaveOff)
            return p0, orientAlong(size, nose - p0)
        elseif cat == "T" then
            local sIdx = r % 3
            local per = math.max(math.ceil(tot / 3), 1)
            local u0 = (math.floor(r / 3) + 0.5) / per
            local tailLen = (sIdx == 1) and 28.0 or 21.0
            local function tailPt(uVal)
                local bx = -7.5 - uVal * tailLen
                local bz = (sIdx - 1) * (2.2 + uVal * 5.2) + math.sin(beatPhase * 0.9 - uVal * 3.4 + sIdx * 1.2) * (1.0 + uVal * 3.4)
                local by = -0.5 - uVal * uVal * 2.8 + math.sin(beatPhase * 1.1 - uVal * 4.0 + sIdx * 1.6) * (0.8 + uVal * 3.0)
                return phoenixWorld(bx, by, bz, beatPhase, flare, orbitA, rho, heaveOff)
            end
            local p0 = tailPt(u0)
            local pFwd = tailPt(u0 - 0.05)
            return p0, orientAlong(size, pFwd - p0)
        end
        -- ประกายไฟรอบปีกและหาง (ลูปปิดนุ่มนวล ไม่กระตุก)
        local function emberPt(uTime)
            local ph = (uTime * 0.55 + r * 0.37) % 1 * TAU
            local bx = -10.0 - 11.0 * (0.5 - 0.5 * math.cos(ph))
            local by = -2.0 + 4.8 * math.sin(ph)
            local bz = math.cos(r * 2.3 + uTime * 0.8) * (5.5 + (r % 3) * 4.2)
            return phoenixWorld(bx, by, bz, beatPhase, flare, orbitA, rho, heaveOff)
        end
        local p0 = emberPt(t)
        return p0, orientAlong(size, emberPt(t + 0.03) - p0)
    end

    local mapGroundCache, mapGroundAt = nil, 0
    local function getMapCenter()
        if State and State.HasMap then
            local m = Vector3.new(State.MapX, State.MapY, State.MapZ)
            local now = os.clock()
            if not mapGroundCache or now - mapGroundAt > 3 then
                local exclude = {}
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr.Character then exclude[#exclude + 1] = plr.Character end
                end
                if _G.__NDSRealChar and _G.__NDSRealChar.Parent then
                    exclude[#exclude + 1] = _G.__NDSRealChar
                end
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                params.IgnoreWater = true
                local y, origin = m.Y, m + Vector3.new(0, 3, 0)
                for _ = 1, 30 do
                    params.FilterDescendantsInstances = exclude
                    local res = workspace:Raycast(origin, Vector3.new(0, -250, 0), params)
                    if not res then break end
                    local hit = res.Instance
                    exclude[#exclude + 1] = hit
                    if hit == workspace.Terrain then y = math.min(y, res.Position.Y) break end
                    if hit:IsA("BasePart") and hit.Anchored and hit.CanCollide then
                        y = math.min(y, res.Position.Y)
                        if hit.Size.Y >= 8 then break end
                    end
                end
                mapGroundCache, mapGroundAt = y, now
            end
            return Vector3.new(m.X, mapGroundCache, m.Z)
        end
        local isl = workspace:FindFirstChild("Island")
        if isl then
            local ok, piv = pcall(function() return isl:GetPivot().Position end)
            if ok and piv then return piv end
        end
        local sum, cnt = Vector3.zero, 0
        for _, plr in ipairs(Players:GetPlayers()) do
            local ch = plr.Character
            local r = getCharRootPart(ch)
            if r and ch:FindFirstChild("SurvivalTag") then
                sum = sum + r.Position
                cnt = cnt + 1
            end
        end
        if cnt > 0 then return sum / cnt end
        return getFocusPos()
    end

    local function slot(kind, i, n, t, size, victims, anchorPos)
        if kind == "dome" then
            local R = math.clamp(3 + n * 0.25, 4, 11)
            local f = math.sqrt((i - 0.5) / n)
            local a = i * 2.39996
            local y = 10 - f * f * 3 + math.sin(t * 2 - f * 5) * 0.5
            return Vector3.new(math.cos(a) * R * f, y, math.sin(a) * R * f),
                CFrame.Angles(0, -a, 0) * orient(size, X, Z, Y)
        elseif kind == "ring" then
            local layer = math.floor((i - 1) / 12)
            local inLayer = math.min(12, n - layer * 12)
            local a = ((i - 1) % 12) / inLayer * TAU
            local r = 10 + math.sin(t * 0.8 + layer) * 0.3
            local y = layer * 3.5 + math.sin(t * 3 + a * 2) * 0.3
            return Vector3.new(math.cos(a) * r, y, math.sin(a) * r),
                CFrame.Angles(0, math.pi / 2 - a, 0) * orient(size, X, Y, Z)
        elseif kind == "cage" then
            -- กรงขังล็อคจุด (ดัดแปลงจากกำแพง: ล้อม 1-2 ชั้น + หลังคาปิดบน, ไม่มีแกว่ง, หยุดนิ่งเมื่อสร้างเสร็จ)
            local wallN, roofN = cageSplit(n)
            local r = cageRad(n)
            if i <= wallN then
                local a, y
                if wallN <= 9 then
                    a = ((i - 1) / math.max(wallN, 1)) * TAU
                    y = 0.5
                else
                    local nLow = math.ceil(wallN / 2)
                    local nHigh = math.max(wallN - nLow, 1)
                    if i <= nLow then
                        a = ((i - 1) / nLow) * TAU
                        y = -0.3
                    else
                        a = ((i - nLow - 0.5) / nHigh) * TAU
                        y = 3.5
                    end
                end
                return Vector3.new(math.cos(a) * r, y, math.sin(a) * r),
                    CFrame.Angles(0, math.pi / 2 - a, 0) * orient(size, X, Y, Z)
            end
            local k = i - wallN
            local y = 6.5 + (k % 2) * 0.2
            if k == 1 or roofN <= 1 then
                return Vector3.new(0, y, 0), orient(size, X, Z, Y)
            end
            local subN = math.max(roofN - 1, 1)
            local a = ((k - 2) / subN) * TAU
            return Vector3.new(math.cos(a) * 3.2, y, math.sin(a) * 3.2),
                CFrame.Angles(0, -a, 0) * orient(size, X, Z, Y)
        elseif kind == "halo" then
            local a = i / n * TAU
            return Vector3.new(math.cos(a) * 9, 12 + math.sin(t * 2 + a * 3) * 0.6, math.sin(a) * 9),
                CFrame.Angles(0, math.pi / 2 - a, 0) * orient(size, X, Y, Z)
        elseif kind == "phoenix" then
            return phoenixSlot(i, n, t, size)
        elseif kind == "dhalo" then
            local a = i / n * TAU + t * 0.25
            return Vector3.new(math.cos(a) * 42, 26 + math.sin(t * 1.6 + a * 3) * 2.2, math.sin(a) * 42),
                CFrame.Angles(0, math.pi / 2 - a, 0) * orient(size, X, Y, Z)
        elseif kind == "dtornado" then
            -- ทอร์นาโดใหญ่ไล่ล่าเป้าสุ่มในแมพ (แกนหมุนแคบตรงกลางครอบเป้า r=2.5..44.5, สูง 57.5m)
            local u = (i - 0.5) / n
            local r = 2.5 + (u ^ 1.3) * 42.0
            local y = -2.0 + u * 56.0
            local a = u * TAU * 3.2 + t * (1.45 - u * 0.45)
            return Vector3.new(math.cos(a) * r, y, math.sin(a) * r),
                CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(math.rad(22), 0, 0) * orient(size, X, Y, Z)
        elseif kind == "dmeteor" then
            -- อุกกาบาตยักษ์มาดาระ (State Machine): รวมบนฟ้าสูง (Y=165) รอกลมแน่น + ครบจำนวนที่ตั้ง -> พุ่งใส่เป้าพร้อมวงแหวนแหวกอากาศ 3 ชั้น -> แตกกระจายทั่วแมพ
            local coreN, ringN = meteorSplit(n)
            local R = math.clamp(11.0 + math.sqrt(coreN) * 2.15, 16.0, 38.0)
            local ang = Fx.hash01(mEp * 17.3 + 3.1) * TAU
            local rad = Fx.hash01(mEp * 29.7 + 7.9) * 16.0
            local ix0, iz0 = math.cos(ang) * rad, math.sin(ang) * rad
            local sA = Fx.hash01(mEp * 11.9 + 5.3) * TAU
            local sx, sz = ix0 + math.cos(sA) * 20.0, iz0 + math.sin(sA) * 20.0
            local ix = (mHasImp and mPhase ~= "gather") and mImpOff.X or ix0
            local iz = (mHasImp and mPhase ~= "gather") and mImpOff.Z or iz0
            local impactY = math.max(R * 0.78 + ((mHasImp and mPhase ~= "gather") and mImpOff.Y or 0), 14.0)

            local cen, spinAngle
            if mPhase == "gather" then
                cen = Vector3.new(sx, 165.0, sz)
                spinAngle = t * 0.08
            elseif mPhase == "fall" then
                local u = math.clamp((t - mStart) / 2.7, 0, 1)
                local g = u ^ 1.65
                cen = Vector3.new(sx + (ix - sx) * g, 165.0 - (165.0 - impactY) * g, sz + (iz - sz) * g)
                spinAngle = mFallSpin + (t - mStart) * 0.45
            else
                cen = Vector3.new(ix, impactY, iz)
                spinAngle = mBurstSpin
            end

            if i <= coreN or mPhase == "gather" then
                local shellIdx, shellTot, shellR
                if i <= coreN then
                    shellIdx, shellTot, shellR = i, coreN, R
                else
                    shellIdx, shellTot, shellR = i - coreN, math.max(ringN, 1), R * 0.76
                end
                local yU = 1 - ((shellIdx - 0.5) / shellTot) * 2
                local rXZ = math.sqrt(math.max(0, 1 - yU * yU))
                local th = shellIdx * 2.39996 + spinAngle
                local dir = Vector3.new(math.cos(th) * rXZ, yU, math.sin(th) * rXZ)
                if mPhase ~= "burst" then
                    local nrm = dir.Unit
                    local t1 = nrm:Cross(math.abs(nrm.Y) < 0.92 and Y or X).Unit
                    local t2 = t1:Cross(nrm).Unit
                    return cen + dir * shellR, orient(size, t1, t2, nrm)
                end
                local u = math.clamp((t - mStart) / 3.0, 0, 1)
                local impPt = cen + dir * shellR
                local outFlat = Vector3.new(dir.X, 0, dir.Z)
                local baseA = (outFlat.Magnitude > 0.05) and math.atan2(outFlat.Z, outFlat.X) or (shellIdx * 2.39996)
                local landA = baseA + (Fx.hash01(mEp * 31.1 + i * 2.3) - 0.5) * 0.9
                local landR = R * 0.55 + 14.0 + Fx.hash01(mEp * 43.7 + i * 5.9) * 58.0
                local tx, tz = math.cos(landA) * landR, math.sin(landA) * landR
                local hop = 4 * u * (1 - u) * (18.0 + Fx.hash01(mEp * 13.3 + i) * 22.0)
                local pNow = Vector3.new(impPt.X + (tx - impPt.X) * u, impPt.Y + (4.0 - impPt.Y) * u + hop, impPt.Z + (tz - impPt.Z) * u)
                local uN = math.clamp((t + 0.03 - mStart) / 3.0, 0, 1)
                local hopN = 4 * uN * (1 - uN) * (18.0 + Fx.hash01(mEp * 13.3 + i) * 22.0)
                local pNext = Vector3.new(impPt.X + (tx - impPt.X) * uN, impPt.Y + (4.0 - impPt.Y) * uN + hopN, impPt.Z + (tz - impPt.Z) * uN)
                return pNow, orientAlong(size, pNext - pNow)
            end

            -- 3 วงแหวนแหวกอากาศ (Mach cone shock rings) กางออกขณะพุ่งลง และแผ่กระจายตอนกระทบพื้น
            local j = i - coreN - 1
            local safeRingN = math.max(ringN, 1)
            local ringId = j % 3
            local per = math.max(math.ceil(safeRingN / 3), 1)
            local idx = math.floor(j / 3)
            local rRing = R + 5.0 + ringId * 9.5
            local dyRing = (ringId == 0 and -R * 0.35) or (ringId == 1 and R * 0.35) or (R * 1.05)
            local a = idx / per * TAU + t * (1.25 - ringId * 0.25)
            if mPhase == "fall" then
                local flare = math.clamp((t - mStart) / 0.45, 0, 1)
                local pulse = math.sin(t * 11.0 - ringId * 1.4) * 1.8
                local rStart = R * 0.76
                local rr = rStart + (rRing + pulse - rStart) * flare
                local dyNow = dyRing * flare
                return cen + Vector3.new(math.cos(a) * rr, dyNow, math.sin(a) * rr),
                    CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(math.rad(-32 * flare), 0, 0) * orient(size, X, Y, Z)
            end
            local u = math.clamp((t - mStart) / 3.0, 0, 1)
            local s = 1 - (1 - u) ^ 2
            local endR = 76.0 + ringId * 8.0
            local rNow = rRing + (endR - rRing) * s
            local yNow = (impactY + dyRing) + ((4.5 + ringId * 2.5) - (impactY + dyRing)) * s
            return Vector3.new(ix + math.cos(a) * rNow, yNow, iz + math.sin(a) * rNow),
                CFrame.Angles(0, math.pi / 2 - a, 0) * orient(size, X, Y, Z)
        elseif kind == "dvolcano" then
            -- ภูเขาไฟยักษ์ + ระเบิดลูกไฟสุ่มตกกระจายทั่วเกาะ (r=22..74m, สูง 68m)
            local craterN = math.max(math.floor(n * 0.35), 1)
            if i <= craterN then
                local tier = (i - 1) % 3
                local per = math.max(math.ceil(craterN / 3), 1)
                local idx = math.floor((i - 1) / 3)
                local a = idx / per * TAU + tier * 0.22 + t * 0.10
                local r = (tier == 0 and 42.0) or (tier == 1 and 29.0) or 16.0
                local y = (tier == 0 and 3.0) or (tier == 1 and 16.0) or 30.0
                return Vector3.new(math.cos(a) * r, y, math.sin(a) * r),
                    CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(math.rad(-38), 0, 0) * orient(size, X, Y, Z)
            end
            local m = math.max(n - craterN, 1)
            local j = i - craterN - 1
            local function randLand(ep)
                if disLethal and victims and #victims > 0 then
                    local v = victims[((ep * 7 + j) % #victims) + 1]
                    local rel = v.pos - (anchorPos or Vector3.zero)
                    local tx, tz = math.clamp(rel.X, -85, 85), math.clamp(rel.Z, -85, 85)
                    return math.atan2(tz, tx), tx, tz, rel.Y + 1.0
                end
                local ang = Fx.hash01(ep * 19.1 + j * 4.7) * TAU
                local rad = 22.0 + Fx.hash01(ep * 37.3 + j * 8.9) * 52.0
                return ang, math.cos(ang) * rad, math.sin(ang) * rad, 4.0
            end
            local function lavaPos(uTime)
                local ph = uTime * 0.34 + j / m
                local ep = math.floor(ph)
                local f = ph - ep
                local a1, tx, tz, ty = randLand(ep)
                local cx, cz = math.cos(a1) * 16.0, math.sin(a1) * 16.0
                if f < 0.65 then
                    local u = f / 0.65
                    return Vector3.new(cx + (tx - cx) * u, 30.0 + (ty - 30.0) * u + 4 * u * (1 - u) * 38.0, cz + (tz - cz) * u)
                end
                local a2 = randLand(ep + 1)
                local nx, nz = math.cos(a2) * 16.0, math.sin(a2) * 16.0
                local u = (f - 0.65) / 0.35
                local s = u * u * (3 - 2 * u)
                return Vector3.new(tx + (nx - tx) * s, ty + (30.0 - ty) * s, tz + (nz - tz) * s)
            end
            local p0 = lavaPos(t)
            return p0, orientAlong(size, lavaPos(t + 0.03) - p0)
        elseif kind == "dlightning" then
            -- เมฆพายุใหญ่ลอยเลื่อนทั่วเกาะ (R=68, Y=52..62) + สายฟ้า 6 สายล็อคผ่าเป้าในแมพ
            local cloudN = math.max(math.floor(n * 0.52), 1)
            local driftX, driftZ = math.sin(t * 0.14) * 18.0, math.cos(t * 0.11) * 18.0
            if i <= cloudN then
                local f = math.sqrt((i - 0.5) / cloudN)
                local a = i * 2.39996 + t * 0.20
                local y = 52.0 + math.sin(t * 1.5 + i * 0.7) * 2.5 + (1 - f) * 7.5
                return Vector3.new(driftX + math.cos(a) * 68.0 * f, y, driftZ + math.sin(a) * 68.0 * f),
                    CFrame.Angles(0, -a, 0) * orient(size, X, Z, Y)
            end
            local boltCount = 6
            local boltId = (i - cloudN - 1) % boltCount
            local segIdx = math.floor((i - cloudN - 1) / boltCount)
            local segTotal = math.max(math.ceil((n - cloudN) / boltCount), 1)
            local epoch = math.floor(t / 1.15 + boltId * 0.28)
            local tgtX, tgtY, tgtZ
            if disLethal and victims and #victims > 0 then
                local v = victims[((boltId + epoch) % #victims) + 1]
                local rel = v.pos - (anchorPos or Vector3.zero)
                tgtX, tgtY, tgtZ = math.clamp(rel.X, -85, 85), math.clamp(rel.Y, -10, 48), math.clamp(rel.Z, -85, 85)
            else
                local baseA = Fx.hash01(epoch * 17.3 + boltId * 9.1) * TAU
                local strikeR = 10.0 + math.sqrt(Fx.hash01(epoch * 31.7 + boltId * 5.3)) * 58.0
                tgtX, tgtY, tgtZ = math.cos(baseA) * strikeR, 4.0, math.sin(baseA) * strikeR
            end
            local function boltPt(sIdx)
                local u = sIdx / math.max(segTotal, 1)
                local zig = ((sIdx % 2 == 0) and 1 or -1) * 3.2 * (1 - u * 0.75)
                local y = 51.0 + (tgtY - 51.0) * u
                return Vector3.new(driftX * (1 - u) + tgtX * u + zig, y, driftZ * (1 - u) + tgtZ * u - zig * 0.6)
            end
            local p0 = boltPt(segIdx)
            return p0, orientAlong(size, boltPt(segIdx + 1) - p0)
        elseif kind == "dtsunami" then
            -- คลื่นสึนามิแนวตรงยักษ์กว้าง 136m กวาดตรงข้ามแมพจากขอบถึงขอบ (สูง 37m)
            local cols = math.max(math.min(math.ceil(n / 4), 14), 5)
            local col = (i - 1) % cols
            local row = math.floor((i - 1) / cols)
            local rows = math.max(math.ceil(n / cols), 1)
            local u = (cols > 1) and ((col / (cols - 1)) * 2 - 1) or 0
            local heading = t * 0.045
            local ch, sh = math.cos(heading), math.sin(heading)
            local surge = 72.0 * math.tanh(1.85 * math.sin(t * 0.28)) / math.tanh(1.85)
            local lateral = u * 68.0
            local function wavePt(vFrac)
                local theta = (vFrac % 1) * TAU
                local fwd = surge + 14.0 * math.sin(theta * 0.85) + math.max(0, math.sin(theta)) * 5.5
                if theta > math.pi then fwd = fwd - (theta - math.pi) / math.pi * 9.0 end
                local y = 20.0 - 17.0 * math.cos(theta) + math.cos(u * 1.1) * 2.5
                return Vector3.new(ch * fwd - sh * lateral, y, sh * fwd + ch * lateral)
            end
            local v0 = (t * 0.25 + row / rows) % 1
            local p0 = wavePt(v0)
            local p1 = wavePt(v0 + 0.03)
            local side = Vector3.new(-sh, 0, ch)
            local tangent = p1 - p0
            local tDir = tangent.Magnitude > 0.01 and tangent.Unit or Y
            local norm = side:Cross(tDir)
            norm = norm.Magnitude > 0.01 and norm.Unit or Z
            return p0, orient(size, side, tDir, norm)
        elseif kind == "dblizzard" then
            -- พายุหิมะ 4 สายใหญ่พัดส่ายครอบคลุมทั้งแมพ (r=26..72, สูง 6..46m)
            local band = (i - 1) % 4
            local function gustPos(uTime)
                local a = (i / n) * TAU * 3 + uTime * (0.68 + band * 0.14)
                local r = 48.0 + math.sin(uTime * 0.85 + band * 2.1 + a) * 22.0
                local dx = math.sin(uTime * 0.16) * 18.0
                local dz = math.cos(uTime * 0.19) * 18.0
                local raw = Vector3.new(math.cos(a) * r, math.sin(a * 2 + band * 1.6) * 13.0, math.sin(a) * r)
                local tilt = (band - 1.5) * 0.25
                return (CFrame.Angles(tilt, 0, tilt * 0.65) * raw) + Vector3.new(dx, 24.0, dz)
            end
            local p0 = gustPos(t)
            return p0, orientAlong(size, gustPos(t + 0.03) - p0)
        elseif kind == "dearthquake" then
            -- แผ่นดินไหวทั้งเกาะ: เปลือกโลก 3 วง (r=20, 42, 65) + ศูนย์กลางแผ่นดินไหวเคลื่อนที่ข้ามเกาะ
            local ring = (i - 1) % 3
            local per = math.max(math.ceil(n / 3), 1)
            local idx = math.floor((i - 1) / 3)
            local a = idx / per * TAU + ring * 0.35
            local baseR = (ring == 0 and 20.0) or (ring == 1 and 42.0) or 65.0
            local px, pz = math.cos(a) * baseR, math.sin(a) * baseR
            local epiX, epiZ = 34.0 * math.cos(t * 0.24), 34.0 * math.sin(t * 0.19)
            local dEpi = math.sqrt((px - epiX) ^ 2 + (pz - epiZ) ^ 2)
            local wave = math.sin(t * 4.5 - dEpi * 0.14)
            local r = baseR + wave * 1.8
            local y = 2.0 + math.max(0, wave) * 8.0
            local pitch = wave * math.rad(30)
            return Vector3.new(math.cos(a) * r, y, math.sin(a) * r),
                CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(pitch, 0, 0) * orient(size, X, Z, Y)
        elseif kind == "dufo" then
            -- เอเลี่ยนบุก: ยานแม่จานบินยักษ์ลอยคลุมหัวเป้าที่ล่า (สูง 34m) + ลำแสงดูด 2 ลำดูดขึ้นบน
            local uy = 34.0 + math.sin(t * 1.4) * 2.5
            local hullN = math.max(math.floor(n * 0.60), 1)
            if i <= hullN then
                if i % 4 == 0 then
                    local k = math.floor(i / 4)
                    local tot = math.max(math.floor(hullN / 4), 1)
                    local f = math.sqrt((k + 0.5) / tot)
                    local a = k * 2.39996 - t * 0.9
                    local dy = (1 - f * f) * 9.0
                    return Vector3.new(math.cos(a) * 16.0 * f, uy + 4.0 + dy, math.sin(a) * 16.0 * f),
                        CFrame.Angles(0, -a, 0) * orient(size, X, Z, Y)
                end
                local k = i - math.floor(i / 4)
                local tot = math.max(hullN - math.floor(hullN / 4), 1)
                local ring = k % 2
                local a = (k / tot) * TAU + t * (ring == 0 and 0.95 or -0.75)
                local r = ring == 0 and 34.0 or 23.0
                local dy = ring == 0 and 0 or 3.5
                return Vector3.new(math.cos(a) * r, uy + dy, math.sin(a) * r),
                    CFrame.Angles(0, math.pi / 2 - a, 0) * orient(size, X, Y, Z)
            end
            local m = math.max(n - hullN, 1)
            local j = i - hullN - 1
            local beam = j % 2
            local rank = math.floor(j / 2)
            local perBeam = math.max(math.ceil(m / 2), 1)
            local ph = (t * 0.55 + rank / perBeam) % 1
            local y = -2.0 + ph * (uy - 2.0)
            local r = 4.5 + (1 - ph) * 8.0
            local a = ph * TAU * 3.0 + beam * math.pi + t * 1.6
            return Vector3.new(math.cos(a) * r, y, math.sin(a) * r),
                CFrame.Angles(0, math.pi / 2 - a, 0) * orient(size, X, Y, Z)
        elseif kind == "dblackhole" then
            -- หลุมดำกลืนแมพ: แกนหลุมดำ + จานสะสมมวลเอียง (r=16..70) + ลำแสงพลาสมาบน-ล่าง
            local cx = 28.0 * math.cos(t * 0.15)
            local cz = 28.0 * math.sin(t * 0.12)
            local cy = 44.0
            local coreN = math.max(math.floor(n * 0.18), 1)
            local diskN = math.max(math.floor(n * 0.58), 1)
            if i <= coreN then
                local a = i * 2.39996 + t * 2.5
                local yU = 1 - ((i - 0.5) / coreN) * 2
                local rXZ = math.sqrt(math.max(0, 1 - yU * yU))
                local pt = Vector3.new(math.cos(a) * rXZ, yU, math.sin(a) * rXZ) * 12.0
                return Vector3.new(cx, cy, cz) + pt, orientAlong(size, Vector3.new(-pt.Z, 0, pt.X))
            elseif i <= coreN + diskN then
                local k = i - coreN - 1
                local f = (k + 0.5) / diskN
                local r = 18.0 + f * 52.0
                local a = k * 2.39996 + t * (1.8 - f * 1.1)
                local raw = Vector3.new(math.cos(a) * r, math.sin(t * 2 + k) * 1.8, math.sin(a) * r)
                local tilted = CFrame.Angles(0.38, t * 0.12, 0.22) * raw
                return Vector3.new(cx, cy, cz) + tilted,
                    orientAlong(size, CFrame.Angles(0.38, t * 0.12, 0.22) * Vector3.new(-math.sin(a), 0, math.cos(a)))
            end
            local k = i - coreN - diskN - 1
            local m = math.max(n - coreN - diskN, 1)
            local side = (k % 2 == 0) and 1 or -1
            local ph = (t * 0.5 + k / m) % 1
            local dist = 12.0 + ph * 28.0
            local a = k * 2.4 + t * 3.0
            local rad = 3.5 + ph * 4.5
            local pt = Vector3.new(cx + math.cos(a) * rad, cy + side * dist, cz + math.sin(a) * rad)
            return pt, orientAlong(size, Vector3.new(0, side, 0))
        elseif kind == "dtentacle" then
            -- หนวดยักษ์ 6 เส้นโผล่ขึ้นจากพื้นทั่วเกาะ บิดส่ายกวาดกลางอากาศ (r=22..58, สูงถึง 48m)
            local arms = 6
            local arm = (i - 1) % arms
            local seg = math.floor((i - 1) / arms)
            local perArm = math.max(math.ceil(n / arms), 1)
            local baseA = arm / arms * TAU + math.sin(t * 0.18 + arm) * 0.22
            local baseR = 44.0 + (arm % 2 == 0 and 10.0 or -12.0)
            local function tentPt(sIdx)
                local u = (sIdx + 0.5) / perArm
                local curl = u * 24.0 * (0.4 + 0.6 * math.sin(t * 1.2 + arm * 1.3))
                local sway = math.sin(t * 1.6 - u * 3.2 + arm * 1.7) * (6.0 + u * 16.0)
                local r = math.max(10.0, baseR - curl)
                local y = 2.0 + u * 46.0 - math.max(0, u - 0.65) * 14.0
                local ca, sa = math.cos(baseA), math.sin(baseA)
                return Vector3.new(ca * r - sa * sway, y, sa * r + ca * sway)
            end
            local p0 = tentPt(seg)
            return p0, orientAlong(size, tentPt(seg + 1) - p0)
        elseif kind == "dnuke" then
            -- ระเบิดนิวเคลียร์: เสาควันกลางเกาะ + ดอกเห็ดยักษ์ (r=56, สูง 68m) + คลื่นกระแทกกวาดทั่วเกาะ (r=14..76m)
            local stemN = math.max(math.floor(n * 0.24), 1)
            local capN = math.max(math.floor(n * 0.44), 1)
            if i <= stemN then
                local ph = (t * 0.35 + (i - 1) / stemN) % 1
                local y = 4.0 + ph * 40.0
                local r = 10.0 + math.sin(ph * math.pi) * 4.0
                local a = i * 2.39996 + t * 0.9
                return Vector3.new(math.cos(a) * r, y, math.sin(a) * r),
                    orientAlong(size, Vector3.new(-math.sin(a) * 0.3, 1, math.cos(a) * 0.3))
            elseif i <= stemN + capN then
                local k = i - stemN - 1
                local f = math.sqrt((k + 0.5) / capN)
                local a = k * 2.39996 + t * 0.35
                local r = 14.0 + f * 44.0
                local y = 44.0 + (1 - f * f) * 24.0 + math.sin(t * 2.0 - f * 5.0) * 2.0
                return Vector3.new(math.cos(a) * r, y, math.sin(a) * r),
                    CFrame.Angles(0, -a, 0) * orient(size, X, Z, Y)
            end
            local k = i - stemN - capN - 1
            local m = math.max(n - stemN - capN, 1)
            local ring = k % 2
            local per = math.max(math.ceil(m / 2), 1)
            local idx = math.floor(k / 2)
            local ph = (t * 0.28 + ring * 0.5) % 1
            local r = 16.0 + ph * 60.0
            local y = 4.0 + math.sin(ph * math.pi) * 7.0
            local a = idx / per * TAU + t * 0.4
            return Vector3.new(math.cos(a) * r, y, math.sin(a) * r),
                CFrame.Angles(0, math.pi / 2 - a, 0) * orient(size, X, Y, Z)
        end
        local u = (i - 1) / n * TAU
        local s = 0.4 * (1 + 0.06 * math.sin(t * 4))
        local hx = 16 * math.sin(u) ^ 3
        local hy = 13 * math.cos(u) - 5 * math.cos(2 * u) - 2 * math.cos(3 * u) - math.cos(4 * u)
        return Vector3.new(hx * s, 14 + hy * s, 0), orient(size, X, Y, Z)
    end

    local function make(class, parent, props)
        local o = Instance.new(class)
        for k, v in pairs(props) do o[k] = v end
        o.Parent = parent
        return o
    end

    local function forget(p)
        local s = slots[p]
        if not s then return end
        slots[p] = nil
        for _, o in ipairs(s.made) do o:Destroy() end
        if s.touched and p.Parent then
            if Controlled[p] then
                p.CanCollide = wantCollide()
            elseif s.data.origCollide ~= nil then
                p.CanCollide = s.data.origCollide
            end
        end
        for _, o in ipairs(s.off) do
            if o.Parent then o.Enabled = true end
        end
        local align = s.data.align
        if align and align.Parent then
            align.MaxVelocity = State.SafeNoFling and 220 or math.huge
            align.MaxForce = math.huge
        end
    end

    local function clear()
        for p in pairs(slots) do forget(p) end
        shown, anchorFor, riseAt, height, spot, lastText = nil, nil, nil, 0, nil, nil
        cageSpot, cageLocked, cageInsideAt, cageEscapeAt = nil, false, nil, nil
        disTarget, huntSpot = nil, nil
        if Fx.helpStatus then
            Fx.helpStatus = nil
            pcall(refreshStatus)
        end
        for _, a in ipairs(circle) do a.Adornee = nil end
    end

    _G.__NDSHelpClean = function()
        clear()
        Fx.helpModes = nil
        for _, a in ipairs(circle) do a:Destroy() end
    end

    local function adopt(p, data)
        seq = seq + 1
        local s = { data = data, seq = seq, off = {}, made = {} }
        for _, o in pairs(data) do
            if typeof(o) == "Instance" and (o:IsA("AngularVelocity") or o:IsA("AlignOrientation")) and o.Enabled then
                s.off[#s.off + 1] = o
            end
        end
        local att = data.align.Attachment0
        if att then
            local size = p.Size
            local big = math.max(size.X, size.Y, size.Z)
            local axis = (big == size.X and X) or (big == size.Y and Y) or Z
            local a0 = make("Attachment", p, { Name = "__NDSH", Position = axis * (big / 2) })
            local a1 = make("Attachment", p, { Name = "__NDSH", Position = axis * (-big / 2) })
            local trail = make("Trail", p, {
                Attachment0 = a0, Attachment1 = a1, Lifetime = 0.35, LightEmission = 1,
                Color = ColorSequence.new(Color3.fromRGB(120, 230, 255), Color3.fromRGB(200, 140, 255)),
                Transparency = NumberSequence.new(0.45, 1),
            })
            s.rot = make("AlignOrientation", p, {
                Mode = Enum.OrientationAlignmentMode.OneAttachment, Attachment0 = att,
                MaxTorque = 1e9, Responsiveness = 8,
            })
            s.trail = trail
            s.made = { s.rot, trail, a0, a1 }
        end
        slots[p] = s
    end

    local function area(size)
        return size.X * size.Y * size.Z / math.min(size.X, size.Y, size.Z)
    end

    local function sides(size)
        local d = { size.X, size.Y, size.Z }
        table.sort(d)
        return d[3], d[2], d[1]
    end

    local function avoid(pos, size, people, cageMode)
        local long, mid, thin = sides(size)
        local span = (cageMode == 1) and thin or (cageMode == 2 and mid or long)
        local hGap = (cageMode and 2.0 or 2.5) + span / 2
        local vGap = (cageMode == 2 and (2.2 + thin / 2)) or ((cageMode and 2.8 or 3.5) + mid / 2)
        for _, r in ipairs(people) do
            local d = pos - r
            local flat = Vector3.new(d.X, 0, d.Z)
            if math.abs(d.Y) < vGap and flat.Magnitude < hGap then
                local dir = flat.Magnitude > 0.05 and flat.Unit or X
                pos = Vector3.new(r.X, pos.Y, r.Z) + dir * hGap
            end
        end
        return pos
    end

    local function clearOfPlayers(part, ppl)
        local cf = part.CFrame
        local hs = part.Size * 0.5
        for _, rPos in ipairs(ppl) do
            local loc = cf:PointToObjectSpace(rPos)
            if math.abs(loc.X) < hs.X + 1.4 and math.abs(loc.Y) < hs.Y + 2.5 and math.abs(loc.Z) < hs.Z + 1.4 then
                return false
            end
        end
        return true
    end

    local function pick(list, cfg)
        if not (fixOn and cfg) then
            for _, p in ipairs(list) do slots[p].use = true end
            return list
        end
        local n, out = 0, {}
        for pass = 1, 2 do
            for _, p in ipairs(list) do
                local s = slots[p]
                local long = sides(p.Size)
                local fits = long >= cfg.min and long <= cfg.max
                if pass == 1 then
                    s.use = s.use and fits and n < cfg.count
                    if s.use then n = n + 1 end
                elseif not s.use and fits and n < cfg.count then
                    s.use, n = true, n + 1
                end
            end
        end
        for _, p in ipairs(list) do
            if slots[p].use then out[#out + 1] = p end
        end
        return out
    end

    local function drawCircle(root, now)
        local cam = workspace.CurrentCamera
        if not cam then return end
        for k = 1, 3 do
            circle[k] = circle[k] or make("CylinderHandleAdornment", cam, {
                Radius = 4.2, InnerRadius = 3.7, Height = 0.1, Angle = 80, Transparency = 0.2,
                Color3 = Color3.fromHSV(0.48 + k * 0.08, 0.55, 1),
            })
            if circle[k].Parent ~= cam then circle[k].Parent = cam end
            circle[k].Adornee = root or nil
            circle[k].CFrame = CFrame.new(0, -2.8, 0)
                * CFrame.Angles(0, k * TAU / 3 + now * 0.6, 0)
                * CFrame.Angles(math.pi / 2, 0, 0)
        end
    end

    local function pickLethalVictim(kind, j, n, t, partPos, formGoal, victims, huntVictim)
        if #victims == 0 then return nil, false end
        local nearV, nearD = nil, 9e9
        for _, v in ipairs(victims) do
            local d = (partPos - v.pos).Magnitude
            if d < nearD then nearD, nearV = d, v end
        end
        local allowContact = (kind ~= "dmeteor") or (mPhase ~= "gather")
        if allowContact and nearV and (nearD <= 15 or (formGoal - nearV.pos).Magnitude <= 14) then
            return nearV, true
        end
        local active = false
        if kind == "dmeteor" then
            active = (mPhase == "burst") and ((j % 4) == 1)
        elseif kind == "dufo" then
            local hullN = math.max(math.floor(n * 0.60), 1)
            active = (j > hullN) and ((j % 2) == 0)
        elseif kind == "dvolcano" then
            local craterN = math.max(math.floor(n * 0.35), 1)
            active = (j > craterN) and ((j % 3) == 0)
        elseif kind == "dlightning" then
            local cloudN = math.max(math.floor(n * 0.52), 1)
            active = (j > cloudN) and (((t * 2.2 + ((j - cloudN - 1) % 6) * 0.28) % 1) < 0.55)
        else
            local mod = (kind == "dtsunami") and 5 or (kind == "dhalo" and 3 or 4)
            active = ((j % mod) == 0) and (((t * 1.45 + j * 0.27) % 1) < 0.45)
        end
        if not active then return nil, false end
        local tgt = ((kind == "dufo" or kind == "dtornado") and huntVictim)
            or victims[((j + math.floor(t * 0.8)) % #victims) + 1]
        return tgt, true
    end

    trackConn(RunService.Stepped:Connect(function()
        local kind = MY_RUN_ID == _G.__NDSRemoteTroll_RunId and MODES[State.Mode]
        if not kind or (State.Carry and CloakActive) then
            if shown then clear() end
            return
        end
        local now = os.clock()
        local name = disaster()
        local target = findTargetPlayer()
        local root = target and getCharRootPart(target.Character)
        if kind == "auto" then
            kind = shapeFor(name)
            if kind then
                lastDisaster = name
            elseif lastDisaster and not name and not (shown == "lift" and height > 0) then
                lastDisaster, partyUntil = nil, now + 8
            end
            kind = kind or (now < partyUntil and "heart") or "halo"
        elseif kind == "dauto" then
            kind = disasterShapeFor(name) or "dhalo"
        end

        local isDis = IS_DISASTER[kind] == true
        local huntMode = (kind == "dufo" or kind == "dtornado")
        local useMap = isDis or (kind == "phoenix")
        local dt = math.min(now - lastStep, 0.1)
        lastStep = now
        local down = shown == "lift" and height > 0 and (kind ~= "lift" or target ~= anchorFor or not root)
        if down then
            kind, target = "lift", anchorFor
            root = target and getCharRootPart(target.Character)
        end
        if kind == "lift" and not down and not root then kind = "halo" end

        local victims, huntVictim = {}, nil
        if isDis and (huntMode or disLethal) then
            victims = collectVictims()
            if huntMode then
                if disTarget then
                    for _, v in ipairs(victims) do
                        if v.plr == disTarget then huntVictim = v break end
                    end
                end
                if not huntVictim then
                    huntVictim = (#victims > 0) and victims[math.random(1, #victims)] or nil
                    disTarget = huntVictim and huntVictim.plr or nil
                end
            end
        end

        local pos = useMap and getMapCenter() or ((root and root.Position) or (down and spot) or getFocusPos())
        if not pos then return end
        if huntMode then
            local wantPos = (huntVictim and huntVictim.pos) or pos
            huntSpot = huntSpot or wantPos
            local chaseSpd = (kind == "dufo") and 42 or 40
            local stepV = wantPos - huntSpot
            if stepV.Magnitude > chaseSpd * dt then
                huntSpot = huntSpot + stepV.Unit * (chaseSpd * dt)
            else
                huntSpot = wantPos
            end
            pos = huntSpot
        end

        for p, s in pairs(slots) do
            local d = Controlled[p]
            if d ~= s.data or not p.Parent or not d.align or not d.owned then forget(p) end
        end
        local list = {}
        for p, data in pairs(Controlled) do
            if p.Parent and data.align and data.owned then
                if not slots[p] then adopt(p, data) end
                list[#list + 1] = p
            end
        end
        table.sort(list, function(a, b)
            local x, y = area(a.Size), area(b.Size)
            if x ~= y then return x > y end
            return slots[a].seq < slots[b].seq
        end)

        local anchorKey = useMap and "__MAP__" or target
        if kind ~= shown or anchorKey ~= anchorFor then
            shown, anchorFor = kind, anchorKey
            gatherAt, riseAt, height = now, nil, 0
            cageSpot, cageLocked, cageInsideAt, cageEscapeAt = nil, false, nil, nil
            disTarget, huntSpot = nil, nil
            mPhase, mStart, mEp, mReadyAt, mReadyCnt, mCoreCnt = "gather", now, 0, nil, 0, 0
            mMaxN, mGrowAt, mFallSpin, mBurstSpin, mHasImp, mImpOff = 0, now, now * 0.08, 0, false, Vector3.zero
            for _, s in pairs(slots) do s.t0, s.pad, s.use, s.up, s.cmd, s.hold, s.goal, s.caged = nil, nil, nil, nil, nil, nil, nil, nil end
            lastText = nil
        end

        local pickCfg = FIX[kind]
        if kind == "dmeteor" and pickCfg and meteorMinParts > pickCfg.count then
            pickCfg = { count = meteorMinParts, min = pickCfg.min, max = pickCfg.max }
        end
        local picked = pick(list, pickCfg)

        local cageChasing = false
        if kind == "cage" then
            local rPos = (root and root.Position) or cageSpot or pos
            cageSpot = cageSpot or rPos
            local cRad = cageRad(#picked)
            if #picked == 0 then
                cageLocked, cageInsideAt, cageEscapeAt = false, nil, nil
                if root then cageSpot = root.Position end
            elseif cageLocked then
                if root then
                    local hEsc = Vector3.new(rPos.X - cageSpot.X, 0, rPos.Z - cageSpot.Z).Magnitude
                    local dy = rPos.Y - cageSpot.Y
                    local outNow = (hEsc > cRad + 2.0) or (dy > 8.8) or (dy < -5.2)
                    if outNow then
                        cageEscapeAt = cageEscapeAt or now
                        if hEsc > cRad + 4.0 or (now - cageEscapeAt >= 0.15) then
                            cageLocked, cageInsideAt, cageEscapeAt = false, nil, nil
                            for _, ss in pairs(slots) do ss.caged = nil end
                        end
                    else
                        cageEscapeAt = nil
                    end
                end
            else
                if root then
                    local hDiff = Vector3.new(rPos.X - cageSpot.X, 0, rPos.Z - cageSpot.Z)
                    local vDiff = rPos.Y - cageSpot.Y
                    if hDiff.Magnitude > 1.2 or math.abs(vDiff) > 2.0 then
                        local vel = root.AssemblyLinearVelocity
                        local fVel = Vector3.new(vel.X, 0, vel.Z)
                        local lead = (fVel.Magnitude > 3.0) and (fVel.Unit * math.min(fVel.Magnitude * 0.22, cRad * 0.42)) or Vector3.zero
                        local targetSpot = rPos + lead
                        local stepV = targetSpot - cageSpot
                        if stepV.Magnitude > CSPEED * dt then
                            cageSpot = cageSpot + stepV.Unit * (CSPEED * dt)
                        else
                            cageSpot = targetSpot
                        end
                    end
                    local hIn = Vector3.new(rPos.X - cageSpot.X, 0, rPos.Z - cageSpot.Z).Magnitude
                    local dyIn = rPos.Y - cageSpot.Y
                    cageChasing = (hIn > cRad * 0.68) or (dyIn < -3.5) or (dyIn > 4.5)
                    if not cageChasing then
                        cageInsideAt = cageInsideAt or now
                    else
                        cageInsideAt = nil
                    end
                    local rdy = 0
                    for _, pp in ipairs(picked) do
                        local ss = slots[pp]
                        if ss and ss.goal and (now >= (ss.t0 or 0)) and (pp.Position - ss.goal).Magnitude <= 2.0 then
                            rdy = rdy + 1
                        end
                    end
                    local need = math.max(1, math.floor(#picked * 0.85))
                    if cageInsideAt and (rdy >= need or (rdy >= math.min(#picked, 4) and (now - cageInsideAt) > 4.5)) then
                        cageLocked, cageEscapeAt = true, nil
                    end
                end
            end
            pos = cageSpot
        end

        if kind == "dmeteor" then
            if #picked < meteorMinParts then
                mPhase, mStart, mGrowAt, mReadyAt, mHasImp = "gather", now, now, nil, false
                mCoreCnt = #picked
                local rdy = 0
                for j = 1, #picked do
                    local pp = picked[j]
                    local ss = pp and slots[pp]
                    if ss and ss.goal and (pp.Position - ss.goal).Magnitude < 5.0 then rdy = rdy + 1 end
                end
                mReadyCnt = rdy
            elseif mPhase == "gather" then
                if #picked > mMaxN then
                    if #picked >= mMaxN + 3 then mReadyAt = nil end
                    mMaxN = #picked
                    mGrowAt = now
                end
                local checkN = #picked
                mCoreCnt = checkN
                local rdy = 0
                for j = 1, checkN do
                    local pp = picked[j]
                    local ss = pp and slots[pp]
                    if ss and ss.goal and (pp.Position - ss.goal).Magnitude < 5.0 then
                        rdy = rdy + 1
                    end
                end
                mReadyCnt = rdy
                local need = math.max(1, math.floor(checkN * 0.85))
                local readyRound = (rdy >= need) and (checkN >= 4 or now - mStart > 4.0)
                local timedOut = (checkN >= 6) and (now - mGrowAt > 10.0 or now - mStart > 18.0)
                if readyRound or timedOut then
                    mReadyAt = mReadyAt or now
                    if now - mReadyAt >= 1.4 then
                        mFallSpin = now * 0.08
                        if disLethal and #victims > 0 then
                            local pickV = victims[math.random(1, #victims)]
                            local off = pickV.pos - pos
                            local flatOff = Vector3.new(off.X, 0, off.Z)
                            if flatOff.Magnitude > 75 then flatOff = flatOff.Unit * 75 end
                            mImpOff = Vector3.new(flatOff.X, math.clamp(off.Y, -10, 45), flatOff.Z)
                            mHasImp = true
                        else
                            mHasImp = false
                        end
                        mPhase, mStart = "fall", now
                    end
                else
                    mReadyAt = nil
                end
            elseif mPhase == "fall" then
                if now - mStart >= 2.7 then
                    mBurstSpin = mFallSpin + 2.7 * 0.45
                    mPhase, mStart = "burst", now
                end
            elseif mPhase == "burst" then
                if now - mStart >= 3.0 then
                    mEp = mEp + 1
                    mPhase, mStart, mGrowAt, mMaxN, mReadyAt, mHasImp = "gather", now, now, #picked, nil, false
                end
            end
        end

        local prefix = isDis and "ภัยพิบัติ: " or (kind == "cage" and "ขังเป้า: " or "ช่วยคน: ")
        local text = prefix .. NAMES[kind] .. (name and (" · " .. name) or "")
        if kind == "dmeteor" then
            if #picked == 0 then
                text = text .. " · รอเศษ (" .. meteorMinParts .. " ชิ้น)"
            elseif #picked < meteorMinParts then
                text = text .. " · รอครบ " .. #picked .. "/" .. meteorMinParts .. " (กลม " .. mReadyCnt .. ")"
            elseif mPhase == "gather" then
                text = text .. (mReadyAt and (" · กลมพร้อมตก! (" .. #picked .. " ชิ้น)") or (" · รวมก้อน " .. mReadyCnt .. "/" .. mCoreCnt))
            elseif mPhase == "fall" then
                text = text .. " · พุ่งลง!"
            else
                text = text .. " · แตกกระจาย!"
            end
        elseif huntMode then
            text = text .. (huntVictim and (" · ล่า: " .. huntVictim.plr.Name) or " · รอคนในแมพ")
                .. " · " .. #picked .. " ชิ้น"
        elseif kind == "cage" then
            if #picked == 0 then
                text = text .. " · รอเศษตึก..."
            elseif cageLocked then
                text = text .. " · ล็อคขังนิ่ง! (" .. #picked .. " ชิ้น)"
            elseif cageChasing then
                text = text .. " · เป้าหนี! กำลังไล่ตาม..."
            else
                text = text .. " · กำลังก่อ " .. #picked .. " ชิ้น"
            end
        elseif fixOn and FIX[kind] then
            text = text .. " · " .. #picked .. "/" .. FIX[kind].count .. " ชิ้น"
        else
            text = text .. " · " .. #picked .. " ชิ้น"
        end
        if text ~= lastText then
            lastText = text
            Fx.helpStatus = text
            refreshStatus()
        end

        local used, step = {}, nil
        if kind == "lift" then
            if not riseAt then
                local hum = target.Character:FindFirstChildOfClass("Humanoid")
                local legs = (hum and hum.RigType == Enum.HumanoidRigType.R15) and hum.HipHeight or 2
                spot = root.Position - Y * (root.Size.Y / 2 + legs + 0.2)
                local ready, waited = 0, now - gatherAt
                for _, p in ipairs(picked) do
                    local s = slots[p]
                    if s.up and s.goal and (p.Position - s.goal).Magnitude < 2.5 then ready = ready + 1 end
                end
                local need = math.min(5, #picked)
                if need > 0 and ready >= need and (ready == #picked or waited > 12) then riseAt = now end
            elseif down then
                height = math.max(height - DOWN * dt, 0)
            else
                height = math.min(height + RISE * math.min((now - riseAt) / 1.5, 1) * dt, HIGH)
                local off = (root.Position - spot) * Vector3.new(1, 0, 1)
                if off.Magnitude > 10 or root.Position.Y < spot.Y + height - 8 then
                    shown = nil
                end
            end
            for _, s in pairs(slots) do
                if s.use and s.pad then used[s.pad] = true end
            end
            local mine = getCharRootPart(LocalPlayer.Character)
            if mine and not CloakActive and spot and mine.Position.Y > spot.Y + height - 1.5 then
                local best = 5
                for _, p in ipairs(picked) do
                    local ps = slots[p]
                    if ps.up and ps.pad and ps.pad <= #CELLS then
                        local d = ((p.Position - mine.Position) * Vector3.new(1, 0, 1)).Magnitude
                        if d < best then best, step = d, p end
                    end
                end
            end
        end

        local mine = getCharRootPart(LocalPlayer.Character)
        local myPos = mine and mine.Position or nil
        local people, cagePeople = {}, {}
        for _, plr in ipairs(Players:GetPlayers()) do
            local r = getCharRootPart(plr.Character)
            if r then
                cagePeople[#cagePeople + 1] = r.Position
                if not (kind == "lift" and (plr == target or r == mine))
                   and not (kind == "cage" and cageLocked and plr == target) then
                    people[#people + 1] = r.Position
                end
            end
        end

        local order = {}
        for j, p in ipairs(picked) do order[p] = j end

        local modeSpeed = (kind == "dmeteor") and MSPEED or (isDis and DSPEED or ((kind == "phoenix") and PSPEED or ((kind == "cage") and CSPEED or SPEED)))
        local stagger = (kind == "dmeteor") and 0.004 or (isDis and 0.025 or ((kind == "phoenix") and 0.025 or ((kind == "cage") and 0.04 or 0.1)))
        local rotResp = (kind == "dmeteor") and 45 or (isDis and 22 or ((kind == "phoenix" or kind == "cage") and 18 or 8))
        local cageWallN = (kind == "cage") and cageSplit(#picked) or 0
        local trailCol = TRAIL_COLORS[kind] or DEFAULT_TRAIL
        local free = 1
        for _, p in ipairs(list) do
            local s = slots[p]
            local j = order[p]
            local goal, rot, speed = nil, nil, modeSpeed
            local killing, killGoal = false, nil
            s.cmd = s.cmd or p.Position
            s.touched = true

            if not j then
                s.hold = s.hold or p.Position
                s.pad, s.up, s.t0, s.caged = nil, nil, nil, nil
                goal = s.hold
                p.CanCollide = false
            else
                s.hold = nil
                s.t0 = s.t0 or now + (j - 1) * stagger
                if kind == "lift" then
                    if not s.pad then
                        while used[free] do free = free + 1 end
                        s.pad, used[free] = free, true
                    end
                    local cell = CELLS[(s.pad - 1) % #CELLS + 1]
                    local layer = math.floor((s.pad - 1) / #CELLS)
                    local _, _, thick = sides(p.Size)
                    s.goal = spot + Vector3.new(cell[1] * 3, height - thick / 2 - layer, cell[2] * 3)
                    rot = orient(p.Size, X, Z, Y)
                    if s.up then
                        goal, speed = s.goal, SOFT
                    else
                        goal = s.goal - Y * 6
                        if (s.cmd - goal).Magnitude < 1.5 then s.up = true end
                    end
                    p.CanCollide = p == step
                else
                    goal, rot = slot(kind, j, #picked, now, p.Size, victims, pos)
                    goal = pos + goal
                    s.goal = goal
                    if kind == "cage" then
                        local arrived = (p.Position - goal).Magnitude <= 1.8 and (s.cmd - goal).Magnitude <= 1.5
                        if not s.caged and arrived and clearOfPlayers(p, cagePeople) then
                            s.caged = true
                        end
                        p.CanCollide = (s.caged == true)
                    elseif isDis and disLethal then
                        local tv, hit = nil, false
                        if #victims > 0 and now >= s.t0 then
                            tv, hit = pickLethalVictim(kind, j, #picked, now, p.Position, goal, victims, huntVictim)
                        end
                        if hit and tv then
                            local hitPt = tv.pos + tv.vel * (PingLead + 0.08)
                                + Vector3.new(math.cos(now * 20 + j) * 1.1, ((j % 3) - 1) * 0.8, math.sin(now * 20 + j) * 1.1)
                            local safeMe = (not myPos) or ((p.Position - myPos).Magnitude > 9 and (hitPt - myPos).Magnitude > 9)
                            if safeMe then
                                killing, killGoal = true, hitPt
                            end
                        end
                        if not killing then
                            local allowCol = (kind == "dmeteor" and mPhase ~= "gather")
                            local safeMe = (not myPos) or ((p.Position - myPos).Magnitude > 9 and (goal - myPos).Magnitude > 9)
                            p.CanCollide = allowCol and safeMe
                        end
                    else
                        p.CanCollide = false
                    end
                end
                if not killing and now < s.t0 then goal = s.cmd end
            end

            if killing and killGoal then
                s.cmd = killGoal
                p.CanCollide = true
                s.data.align.MaxForce = math.huge
                s.data.align.MaxVelocity = math.huge
                s.data.align.Position = killGoal
                if s.rot then s.rot.MaxTorque = 0 end
                local diff = killGoal - p.Position
                local skyBias = (kind == "dufo" or kind == "dtornado" or kind == "dearthquake" or kind == "dhalo")
                local fDir = (diff.Magnitude > 0.05 and diff.Unit or Y)
                if skyBias and diff.Magnitude < 12 then
                    fDir = (fDir + Vector3.new(0, 1.4, 0)).Unit
                end
                local spd = math.max(math.min(diff.Magnitude * 22, 380), (diff.Magnitude < 8) and 220 or 0)
                p.AssemblyLinearVelocity = fDir * spd
                p.AssemblyAngularVelocity = Vector3.new(5500, 5500, 5500)
            else
                local move = goal - s.cmd
                if move.Magnitude > speed * dt then
                    s.cmd = s.cmd + move.Unit * (speed * dt)
                else
                    s.cmd = goal
                end
                if isDis and disLethal then
                    if myPos then s.cmd = avoid(s.cmd, p.Size, { myPos }) end
                elseif not (kind == "cage" and cageLocked and s.caged) then
                    local cageMode = (kind == "cage" and j and (s.cmd - goal).Magnitude < 4.5)
                        and ((j <= cageWallN) and 1 or 2) or nil
                    s.cmd = avoid(s.cmd, p.Size, people, cageMode)
                end

                s.data.align.MaxForce = math.huge
                s.data.align.MaxVelocity = modeSpeed
                s.data.align.Position = s.cmd
                if s.rot then
                    s.rot.MaxTorque = 1e9
                    if s.rotResp ~= rotResp then
                        s.rot.Responsiveness = rotResp
                        s.rotResp = rotResp
                    end
                    if rot then s.rot.CFrame = rot end
                end
                local v = p.AssemblyLinearVelocity
                if v.Magnitude > modeSpeed then p.AssemblyLinearVelocity = v.Unit * modeSpeed end
                if p.AssemblyAngularVelocity.Magnitude > 2 then p.AssemblyAngularVelocity = Vector3.zero end
            end
            if s.trail and s.trailColor ~= trailCol then
                s.trail.Color = trailCol
                s.trailColor = trailCol
            end
            for _, o in ipairs(s.off) do o.Enabled = false end
        end
        drawCircle((huntMode and huntVictim and huntVictim.root) or (useMap and nil or root), now)
    end))

    addSwitch(PageRemote, "📏 ฟิคจำนวน/ขนาดเศษ", "ใช้เฉพาะโหมดช่วยคน",
        fixOn, C.Green, false, function(on)
            fixOn = on
            CFG.set("fix", on)
        end)
    addSwitch(PageRemote, "💀 ภัยพิบัติสังหาร (ชน/ดีดปลิวตาย)", "เปิดให้โหมดภัยพิบัติชน/ดีด/ฆ่าผู้เล่นในแมพได้จริง",
        disLethal, C.Red, false, function(on)
            disLethal = on
            CFG.set("disLethal", on)
        end)
end)()
]==]

-- ===== 👻 โหมดหายตัว (คนอื่นมองไม่เห็นเรา) =====
_G.__NDSInvis = [==[
;(function()
    if _G.__NDSInvisClean then pcall(_G.__NDSInvisClean) end

    local GHOST = 0.55
    local DEPTH = 12
    local TP_JUMP = 30

    local CFG = _G.__NDSModCfg or { get = function(_, d) return d end, set = function() end }
    local enabled, busy = CFG.get("vanish", false), false
    local godOn = CFG.get("godReal", true)
    local real, copy, deadConn, realDeadConn = nil, nil, nil, nil
    local realName, saved, realParts = nil, nil, {}
    local godConn, godChar, godOrig = nil, nil, {}
    local holdPos, pinPos, safeCF = nil, nil, nil
    local underY, underAt, underXZ = nil, 0, nil
    local retryAt, hideSeq = 0, 0
    local onDied

    local function stripHarmScripts(char)
        if not char then return end
        for _, d in ipairs(char:GetChildren()) do
            if d:IsA("BaseScript") then
                local low = string.lower(d.Name)
                if string.find(low, "fall", 1, true)
                    or string.find(low, "damage", 1, true)
                    or string.find(low, "hurt", 1, true) then
                    pcall(function()
                        d.Disabled = true
                        d:Destroy()
                    end)
                end
            end
        end
    end

    local function godUnbind(char)
        if godConn then
            pcall(function() godConn:Disconnect() end)
            godConn = nil
        end
        local c = char or godChar
        godChar = nil
        if c and c.Parent then
            for part, info in pairs(godOrig) do
                if part.Parent then
                    pcall(function()
                        part.CanTouch = info.touch
                        part.CanQuery = info.query
                    end)
                end
            end
            local h = c:FindFirstChildOfClass("Humanoid")
            if h then
                pcall(function()
                    h.BreakJointsOnDeath = true
                    h:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
                    h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
                    h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
                    h:SetStateEnabled(Enum.HumanoidStateType.Physics, true)
                    h:SetStateEnabled(Enum.HumanoidStateType.Swimming, true)
                end)
            end
        end
        godOrig = {}
    end

    local function godTick(char, isHiddenReal)
        if not godOn or not char or not char.Parent then return end
        if godChar ~= char then
            godUnbind(godChar)
            godChar = char
            local h = char:FindFirstChildOfClass("Humanoid")
            if h then
                godConn = h.HealthChanged:Connect(function(hp)
                    if godOn and godChar == char and hp < h.MaxHealth and h.MaxHealth > 0 then
                        h.Health = h.MaxHealth
                    end
                end)
            end
        end
        stripHarmScripts(char)
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("BasePart") then
                if not godOrig[d] then
                    godOrig[d] = { touch = d.CanTouch, query = d.CanQuery }
                end
                d.CanTouch = false
                d.CanQuery = false
                if isHiddenReal then d.CanCollide = false end
            end
        end
        local h = char:FindFirstChildOfClass("Humanoid")
        if h then
            pcall(function()
                h.BreakJointsOnDeath = false
                h:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
                h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                h:SetStateEnabled(Enum.HumanoidStateType.Physics, false)
                if isHiddenReal then
                    h:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)
                end
            end)
            if h.MaxHealth > 0 and h.Health < h.MaxHealth then
                h.Health = h.MaxHealth
            end
        end
    end

    local function flat(v) return Vector3.new(v.X, 0, v.Z) end
    local function flatDist(a, b) return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end

    local function restartAnimate(char)
        local an = char and char:FindFirstChild("Animate")
        if an then
            pcall(function()
                an.Disabled = true
                an.Disabled = false
            end)
        end
    end

    local function ghostify(char)
        if GHOST <= 0 then return end
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("BasePart") then
                if d.Name ~= "HumanoidRootPart" then d.Transparency = math.max(d.Transparency, GHOST) end
            elseif d:IsA("Decal") then
                d.Transparency = math.max(d.Transparency, GHOST)
            end
        end
    end

    local function mirrorTag()
        local a, b = real:FindFirstChild("SurvivalTag"), copy:FindFirstChild("SurvivalTag")
        if not a then
            if b then b:Destroy() end
        elseif not b then
            a:Clone().Parent = copy
        elseif a:IsA("StringValue") and b:IsA("StringValue") and a.Value ~= b.Value then
            b.Value = a.Value
        end
    end

    -- หาพื้นใต้จุดยืน (ถ้าอยู่บนหอคอย/แท่นสูงที่ด้านล่างเป็นอากาศโล่ง ให้หยุดแค่ใต้พื้นหอ ไม่ตกไปถึงก้นทะเล!)
    local function underFor(pos)
        local now = os.clock()
        if underY and now - underAt < 0.5 and (flat(pos) - underXZ).Magnitude < 15 then return underY end
        local exclude = {}
        if real then exclude[#exclude + 1] = real end
        if copy then exclude[#exclude + 1] = copy end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Character then exclude[#exclude + 1] = plr.Character end
        end
        local onTowerArea = false
        if State and State.HasTower and State.HasMap then
            local tPos = Vector3.new(State.TowerX, State.TowerY, State.TowerZ)
            local mPos = Vector3.new(State.MapX, State.MapY, State.MapZ)
            onTowerArea = flatDist(pos, mPos) >= flatDist(pos, tPos)
        end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.IgnoreWater = true
        local ground, origin = nil, pos + Vector3.new(0, 3, 0)
        for _ = 1, 30 do
            params.FilterDescendantsInstances = exclude
            local res = workspace:Raycast(origin, Vector3.new(0, -1000, 0), params)
            if not res then break end
            local hit = res.Instance
            exclude[#exclude + 1] = hit
            if hit == workspace.Terrain then
                if ground and (ground - res.Position.Y) > 40 then break end
                ground = ground and math.min(ground, res.Position.Y) or res.Position.Y
                break
            end
            if hit:IsA("BasePart") and hit.Anchored and hit.CanCollide then
                if ground and (ground - res.Position.Y) > 40 then break end
                ground = ground and math.min(ground, res.Position.Y) or res.Position.Y
                if onTowerArea or hit.Size.Y >= 8 then break end
            end
        end
        local depth = math.max(DEPTH, tonumber(State and State.UnderOffset) or 0)
        local y = (ground or pos.Y) - depth
        local void = -500
        pcall(function() void = workspace.FallenPartsDestroyHeight end)
        y = math.max(y, void + 14)
        underY, underAt, underXZ = y, now, flat(pos)
        return y
    end

    local function pinReal(afterPhysics)
        local rr = real and real.Parent and getCharRootPart(real)
        if not rr then return end
        local cr = copy and getCharRootPart(copy)
        if not afterPhysics and (not CloakActive) and (not ClaimingGhost) and pinPos and cr and (rr.Position - pinPos).Magnitude > TP_JUMP then
            cr.AssemblyLinearVelocity = Vector3.zero
            cr.CFrame = rr.CFrame
            safeCF = rr.CFrame
            underY = nil
        end
        if not afterPhysics then
            for _, p in ipairs(realParts) do
                if p.Parent then p.CanCollide = false end
            end
            local rh = real:FindFirstChildOfClass("Humanoid")
            if rh then
                rh.Sit = false
                rh.PlatformStand = true
            end
        end
        local base = cr and cr.Position or holdPos
        if not base then return end
        pinPos = Vector3.new(base.X, math.min(base.Y, underFor(base)), base.Z)
        rr.AssemblyLinearVelocity = Vector3.zero
        rr.AssemblyAngularVelocity = Vector3.zero
        -- นอนราบ 90 องศาใต้ดินไม่ให้หัว/ตัวโผล่ทะลุพื้นขึ้นไปโดนดาเมจ
        rr.CFrame = CFrame.new(pinPos) * CFrame.Angles(math.rad(90), 0, 0)
        if godOn then godTick(real, true) end
    end

    local function prep(char)
        saved = { parts = {}, touch = {}, query = {}, plat = false }
        realParts = {}
        local wasCloaked = CloakActive
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("BasePart") then
                realParts[#realParts + 1] = d
                if wasCloaked then
                    saved.parts[d] = (d.Name ~= "HumanoidRootPart" and not d:FindFirstAncestorOfClass("Accessory"))
                else
                    saved.parts[d] = d.CanCollide
                end
                saved.touch[d] = d.CanTouch
                saved.query[d] = d.CanQuery
                d.CanCollide = false
                if godOn then
                    d.CanTouch = false
                    d.CanQuery = false
                end
            end
        end
        local h = char:FindFirstChildOfClass("Humanoid")
        if h then
            saved.plat = (not wasCloaked) and h.PlatformStand or false
            h.Sit = false
            h.PlatformStand = true
        end
        if godOn then godTick(char, true) end
    end

    local function unprep(char)
        godUnbind(char)
        if not saved then return end
        for part, v in pairs(saved.parts) do
            if part.Parent then
                part.CanCollide = v
                if saved.touch and saved.touch[part] ~= nil then part.CanTouch = saved.touch[part] end
                if saved.query and saved.query[part] ~= nil then part.CanQuery = saved.query[part] end
            end
        end
        local h = char:FindFirstChildOfClass("Humanoid")
        if h and saved.plat ~= nil then h.PlatformStand = saved.plat end
        saved = nil
        realParts = {}
    end

    local function putBack(where, kill)
        local rl, cp = real, copy
        real, copy, pinPos = nil, nil, nil
        _G.__NDSRealChar = nil
        if deadConn then
            deadConn:Disconnect()
            deadConn = nil
        end
        if realDeadConn then
            realDeadConn:Disconnect()
            realDeadConn = nil
        end
        local cur = LocalPlayer.Character
        if rl and rl.Parent then
            if not kill then
                unprep(rl)
            else
                godUnbind(rl)
                saved = nil
                realParts = {}
            end
            if realName then rl.Name = realName end
            local rr = getCharRootPart(rl)
            if rr and where then
                rr.AssemblyLinearVelocity = Vector3.zero
                rr.CFrame = where
            end
            if cur == cp or cur == nil then
                LocalPlayer.Character = rl
                restartAnimate(rl)
            end
            local h = rl:FindFirstChildOfClass("Humanoid")
            if kill and h then
                pcall(function()
                    h.BreakJointsOnDeath = true
                    h:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
                    h:ChangeState(Enum.HumanoidStateType.Dead)
                end)
                h.Health = 0
                pcall(function() rl:BreakJoints() end)
            end
        else
            godUnbind(rl)
            saved = nil
            realParts = {}
        end
        if cp then cp:Destroy() end
        pcall(syncCameraSubject)
    end

    local function show()
        if not copy then return end
        local cr = getCharRootPart(copy)
        putBack(cr and cr.CFrame or safeCF or CFrame.new(0, 60, 0))
    end

    onDied = function()
        if busy then return end
        busy = true
        pcall(putBack, nil, true)
        busy = false
        retryAt = os.clock() + 0.5
    end

    local function hide()
        local char = LocalPlayer.Character
        local root = getCharRootPart(char)
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not (root and hum and hum.Health > 0 and char.Parent == workspace) then
            retryAt = os.clock() + 0.3
            return
        end
        if char.Name == "__NDS_real" then
            retryAt = os.clock() + 0.3
            return
        end
        if applyNoFallDamage then pcall(applyNoFallDamage) end
        if hum.Sit then
            hum.Sit = false
            task.wait()
            if not (enabled and LocalPlayer.Character == char and char.Parent == workspace) then
                retryAt = os.clock() + 0.3
                return
            end
        end
        pcall(godUnbind, char)
        char.Archivable = true
        local clone = char:Clone()
        if not clone then
            retryAt = os.clock() + 3
            return
        end

        hideSeq = hideSeq + 1
        local mySeq = hideSeq
        local cf = root.CFrame
        local cam = workspace.CurrentCamera
        local camType = cam and cam.CameraType
        if cam then cam.CameraType = Enum.CameraType.Scriptable end

        realName = char.Name
        real, holdPos, pinPos, underY = char, cf.Position, nil, nil
        _G.__NDSRealChar = char
        local ready, why = pcall(function()
            prep(char)
            char.Name = "__NDS_real"
            pinReal(true)
        end)
        if not ready then
            pcall(function()
                unprep(char)
                char.Name = realName
                local r = getCharRootPart(char)
                if r then r.CFrame = cf end
            end)
            real, pinPos, _G.__NDSRealChar = nil, nil, nil
            if cam and camType then cam.CameraType = camType end
            clone:Destroy()
            retryAt = os.clock() + 3
            warn("[NDS หายตัว] " .. tostring(why))
            return
        end
        task.wait(0.3)

        local ok, err = pcall(function()
            if hideSeq ~= mySeq or not (enabled and LocalPlayer.Character == char and char.Parent == workspace) then
                error("cancel", 0)
            end
            clone.Parent = workspace
            local cr = getCharRootPart(clone)
            if cr then cr.CFrame = cf end
            ghostify(clone)
            LocalPlayer.Character = clone
            copy, safeCF = clone, cf
            restartAnimate(clone)
            local ch = clone:FindFirstChildOfClass("Humanoid")
            if ch then
                if cam then cam.CameraSubject = ch end
                deadConn = ch.Died:Connect(onDied)
            end
            local rh = char:FindFirstChildOfClass("Humanoid")
            if rh then
                realDeadConn = rh.Died:Connect(function()
                    if not busy and real == char then
                        busy = true
                        pcall(putBack, nil, false)
                        busy = false
                        retryAt = os.clock() + 0.5
                    end
                end)
            end
        end)
        if cam and camType then cam.CameraType = camType end
        pcall(syncCameraSubject)

        if not ok then
            if hideSeq == mySeq and real == char then
                pcall(function()
                    if deadConn then deadConn:Disconnect(); deadConn = nil end
                    if realDeadConn then realDeadConn:Disconnect(); realDeadConn = nil end
                    copy, real, pinPos, _G.__NDSRealChar = nil, nil, nil, nil
                    if char.Parent then
                        unprep(char)
                        char.Name = realName
                        local r = getCharRootPart(char)
                        if r then
                            r.AssemblyLinearVelocity = Vector3.zero
                            r.CFrame = cf
                        end
                        local cur = LocalPlayer.Character
                        if cur == clone or cur == nil then LocalPlayer.Character = char end
                        restartAnimate(char)
                    end
                end)
            end
            clone:Destroy()
            retryAt = os.clock() + (err == "cancel" and 0.5 or 3)
            if err ~= "cancel" then warn("[NDS หายตัว] " .. tostring(err)) end
        end
    end

    _G.__NDSInvisClean = function()
        enabled = false
        godOn = false
        hideSeq = hideSeq + 1
        if copy and not busy then
            busy = true
            pcall(show)
            busy = false
        elseif real then
            pcall(putBack, holdPos and CFrame.new(holdPos) or nil)
        else
            pcall(godUnbind, godChar)
        end
    end

    trackConn(LocalPlayer.CharacterAdded:Connect(function()
        retryAt = math.max(retryAt, os.clock() + 0.15)
    end))

    trackConn(RunService.Stepped:Connect(function()
        pcall(pinReal, false)
        if _G.__NDSRemoteTroll_RunId == MY_RUN_ID and godOn and not real then
            pcall(godTick, LocalPlayer.Character, false)
        end
    end))
    trackConn(RunService.Heartbeat:Connect(function()
        pcall(pinReal, true)
        local want = enabled and _G.__NDSRemoteTroll_RunId == MY_RUN_ID
        if not want and not real and godOn and _G.__NDSRemoteTroll_RunId == MY_RUN_ID then
            pcall(godTick, LocalPlayer.Character, false)
        end
        if copy then
            if busy then return end
            if LocalPlayer.Character ~= copy or not (real and real.Parent) then
                local cr = getCharRootPart(copy)
                putBack(cr and cr.CFrame or nil)
                return
            end
            if not want then
                busy = true
                pcall(show)
                busy = false
                return
            end
            local r = getCharRootPart(copy)
            if r and not CloakActive and not ClaimingGhost then
                local void = -500
                pcall(function() void = workspace.FallenPartsDestroyHeight end)
                if r.Position.Y > void + 60 then
                    safeCF = r.CFrame
                elseif safeCF and r.Position.Y < void + 25 then
                    r.AssemblyLinearVelocity = Vector3.zero
                    r.CFrame = safeCF
                end
            end
            pcall(mirrorTag)
        elseif want and not busy and os.clock() >= retryAt then
            busy = true
            local ok, err = pcall(hide)
            busy = false
            if not ok then
                retryAt = os.clock() + 3
                warn("[NDS หายตัว] " .. tostring(err))
            end
        end
    end))

    addSwitch(PageRemote, "👻 หายตัว (คนอื่นมองไม่เห็น)",
        "เราเดินปกติ เห็นตัวเองโปร่ง ๆ · ตัวจริงซ่อนใต้ดินตามเรา",
        enabled, C.Violet, true, function(on)
            enabled = on
            CFG.set("vanish", on)
        end)
    addSwitch(PageRemote, "🛡️ อมตะตัวจริง (กันดาเมจฝั่งเรา)",
        "ปิดทริกเกอร์โดนดาเมจ/ล็อกเลือดเต็ม/กันตก (ใช้ได้ทั้งตอนหายตัวและปกติ)",
        godOn, C.Amber, true, function(on)
            godOn = on
            CFG.set("godReal", on)
            if on then
                if real then pcall(godTick, real, true)
                else pcall(godTick, LocalPlayer.Character, false) end
            else
                pcall(godUnbind, real or LocalPlayer.Character)
                if real then
                    for _, p in ipairs(realParts) do
                        if p.Parent then p.CanCollide = false end
                    end
                end
            end
        end)
end)()
]==]

-- ===== 🔁 ระบบรอบ & สุ่มเป้าในแมพ (จบรอบกลับหอปกติ + เป้าตายสุ่มในแมพไม่สุ่มบนหอ) =====
_G.__NDSRound = [==[
;(function()
    local CFG = _G.__NDSModCfg or { get = function(_, d) return d end, set = function() end }
    if not CFG.get("migratedAutoMap", false) then
        State.AutoMapTarget = true
        CFG.set("migratedAutoMap", true)
        saveConfig()
    end

    local waiting, held, badSince, lastTick, inCount = false, nil, nil, 0, 0
    local awaySince, resumeToken = nil, 0
    local tagAt, tagSig = 0, ""

    local function vecOf(k) return Vector3.new(State[k .. "X"], State[k .. "Y"], State[k .. "Z"]) end
    local function flat(a, b) return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end

    local groundCache, groundAt = nil, 0
    local function groundY()
        if groundCache and os.clock() - groundAt < 3 then return groundCache end
        local m = vecOf("Map")
        local exclude = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Character then exclude[#exclude + 1] = plr.Character end
        end
        if _G.__NDSRealChar and _G.__NDSRealChar.Parent then
            exclude[#exclude + 1] = _G.__NDSRealChar
        end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.IgnoreWater = true
        local y, origin = m.Y, m + Vector3.new(0, 3, 0)
        for _ = 1, 40 do
            params.FilterDescendantsInstances = exclude
            local res = workspace:Raycast(origin, Vector3.new(0, -300, 0), params)
            if not res then break end
            local hit = res.Instance
            exclude[#exclude + 1] = hit
            if hit == workspace.Terrain then y = math.min(y, res.Position.Y) break end
            if hit:IsA("BasePart") and hit.Anchored and hit.CanCollide then
                y = math.min(y, res.Position.Y)
                if hit.Size.Y >= 8 then break end
            end
        end
        groundCache, groundAt = y, os.clock()
        return y
    end

    local function isAlive(plr)
        local char = plr and plr.Character
        local root = getCharRootPart(char)
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not root or not hum or hum.Health <= 0 then return false, nil, nil end
        local ok, st = pcall(function() return hum:GetState() end)
        if ok and st == Enum.HumanoidStateType.Dead then return false, nil, nil end
        return true, root, hum
    end

    local function inMap(plr)
        local ok, root = isAlive(plr)
        if not ok then return false end
        if State.HasMap and State.HasTower then
            local p = root.Position
            return p.Y > groundY() - 8 and flat(p, vecOf("Map")) < flat(p, vecOf("Tower"))
        end
        -- Fallback ก่อนมาร์คหอ/แมพ: ใน NDS คนที่อยู่ในรอบบนเกาะจะมี SurvivalTag
        return plr.Character:FindFirstChild("SurvivalTag") ~= nil
    end
    Fx.isInMap = inMap

    Fx.where = function(plr)
        local ok, root = isAlive(plr)
        if not ok then return "[💀] " end
        if State.HasMap and State.HasTower then
            local p = root.Position
            if flat(p, vecOf("Map")) >= flat(p, vecOf("Tower")) then return "[🗼หอ] " end
            if p.Y <= groundY() - 8 then return "[⬇️ใต้ดิน] " end
            return "[🏝️แมพ] "
        end
        return plr.Character:FindFirstChild("SurvivalTag") and "[🏝️แมพ] " or ""
    end

    local function whereRank(plr)
        local ok, root = isAlive(plr)
        if not ok then return 4 end
        if State.HasMap and State.HasTower then
            local p = root.Position
            if flat(p, vecOf("Map")) >= flat(p, vecOf("Tower")) then return 3 end
            if p.Y <= groundY() - 8 then return 2 end
            return 1
        end
        return plr.Character:FindFirstChild("SurvivalTag") and 1 or 3
    end

    Fx.getSortedPlayers = function()
        local list = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer then list[#list + 1] = plr end
        end
        table.sort(list, function(a, b)
            local aSel = (State.SelectedPlayer == a.Name) and 0 or 1
            local bSel = (State.SelectedPlayer == b.Name) and 0 or 1
            if aSel ~= bSel then return aSel < bSel end
            local ra, rb = whereRank(a), whereRank(b)
            if ra ~= rb then return ra < rb end
            return a.Name < b.Name
        end)
        return list
    end

    local function pickInMap(skip)
        local list = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Name ~= skip and inMap(plr) then
                list[#list + 1] = plr
            end
        end
        if #list > 0 then return list[math.random(1, #list)] end
        return nil
    end

    Fx.pickTargetSafe = function(leaving)
        return pickInMap(leaving and leaving.Name or nil)
    end

    local function surface() return vecOf("Map") + Vector3.new(0, 4, 0) end

    local function setSwitchBySubstr(sub, val, silent)
        if not Fx.switches then return end
        for _, sw in ipairs(Fx.switches) do
            if string.find(sw.title, sub, 1, true) then
                sw.setState(val, silent)
            end
        end
    end

    local function selectTarget(plr, reason)
        State.SelectedPlayer = plr and plr.Name or nil
        LastTargetPos, LastTargetVel = nil, Vector3.zero
        Fx.cageCenter, Fx.liftBase, Fx.liftLastRise = nil, nil, nil
        Fx.blacklist = {}
        PeakMoving = 0
        bindTargetRespawn(plr)
        rebuildPlayerList()
        syncCameraSubject()
        if plr and State.Mode ~= "NONE" then
            claimNetworkEveryFrame()
            task.spawn(function()
                scanNDSDebrisFar()
                if State.AutoGhostClaim then
                    ghostClaimOwnership(function(msg) refreshStatus(msg) end)
                end
            end)
        end
        if reason then refreshStatus(reason) end
    end

    Fx.selectTargetRandomInMap = function()
        local nxt = pickInMap(State.SelectedPlayer) or pickInMap(nil)
        if nxt then
            selectTarget(nxt, "สุ่มเป้าในแมพ: " .. nxt.Name)
        else
            refreshStatus("ยังไม่มีคนอยู่ในแมพ")
        end
    end

    -- จบรอบ (คนกลับหอหมด) -> พักโหมด + กลับหอปกติ (ไม่ดึงลงใต้ดิน)
    local function enterTowerWait()
        if waiting then return end
        resumeToken = resumeToken + 1
        held = {
            target = (held and held.target) or State.SelectedPlayer,
            mode = (State.Mode ~= "NONE") and State.Mode or (held and held.mode) or "NONE",
            hard = State.HardClaim or (held and held.hard) or false,
            cloak = State.PermanentVoidCloak or (held and held.cloak) or false,
            cloaked = CloakActive or (held and held.cloaked) or false,
        }
        waiting = true
        _G.__NDSWaitHold = { HardClaim = held.hard, PermanentVoidCloak = held.cloak }
        State.SelectedPlayer = nil
        State.HardClaim, State.PermanentVoidCloak = false, false
        LastTargetPos, LastTargetVel = nil, Vector3.zero
        if Fx.setClaimSwitch then Fx.setClaimSwitch(false, true) end
        setSwitchBySubstr("ผีมุดใต้ดิน", false, true)
        if State.Mode ~= "NONE" then setMode("NONE") end

        local towerCF = CFrame.new(vecOf("Tower") + Vector3.new(0, 4, 0))
        if CloakActive then
            CloakSavedCF = towerCF
            CloakSavedCamCF = nil
            setPermanentVoidCloak(false)
        else
            local char = LocalPlayer.Character
            local myHRP = getCharRootPart(char)
            if myHRP then
                local p = myHRP.Position
                if flat(p, vecOf("Map")) < flat(p, vecOf("Tower")) or p.Y < groundY() - 2 then
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    if hum then hum.Sit = false end
                    myHRP.AssemblyLinearVelocity = Vector3.zero
                    myHRP.AssemblyAngularVelocity = Vector3.zero
                    myHRP.CFrame = towerCF
                end
            end
        end
        rebuildPlayerList()
        syncCameraSubject()
        refreshStatus("จบรอบ · กลับหอปกติ")
    end

    local function restoreSettings()
        _G.__NDSWaitHold = nil
        if not held then return end
        State.HardClaim, State.PermanentVoidCloak = held.hard, held.cloak
        if Fx.setClaimSwitch then Fx.setClaimSwitch(held.hard, true) end
        setSwitchBySubstr("ผีมุดใต้ดิน", held.cloak, true)
        local had = held.target
        local plr = had and Players:FindFirstChild(had)
        if plr and inMap(plr) then
            State.SelectedPlayer = had
        elseif State.AutoMapTarget then
            local nxt = pickInMap(had)
            State.SelectedPlayer = nxt and nxt.Name or nil
        end
    end

    local function exitTowerWait(restoreAction)
        if not waiting then return end
        waiting = false
        local saved = held
        restoreSettings()
        if State.SelectedPlayer then
            bindTargetRespawn(Players:FindFirstChild(State.SelectedPlayer))
        end
        rebuildPlayerList()
        syncCameraSubject()
        if not restoreAction or not saved then
            held = nil
            return
        end

        local tok = resumeToken
        task.delay(0.65, function()
            if MY_RUN_ID ~= _G.__NDSRemoteTroll_RunId or waiting or tok ~= resumeToken then return end
            if inCount == 0 then return end
            if (not State.SelectedPlayer) and State.AutoMapTarget then
                local nxt = pickInMap(nil)
                if nxt then selectTarget(nxt, "เริ่มรอบใหม่ → เป้า: " .. nxt.Name) end
            end
            if (saved.cloaked or saved.cloak or saved.hard) and State.HasMap then
                local myHRP = getCharRootPart(LocalPlayer.Character)
                if myHRP and flat(myHRP.Position, vecOf("Map")) >= flat(myHRP.Position, vecOf("Tower")) then
                    myHRP.AssemblyLinearVelocity = Vector3.zero
                    myHRP.CFrame = CFrame.new(surface())
                end
                setPermanentVoidCloak(true)
            end
            if saved.mode ~= "NONE" and State.Mode == "NONE" then
                setMode(saved.mode)
            end
            held = nil
        end)
    end

    local function handOver()
        if not waiting then return end
        waiting = false
        if held then
            if State.Mode == "NONE" and held.mode ~= "NONE" then
                held.mode = State.Mode
            end
            if held.hard and not State.HardClaim then
                State.HardClaim = held.hard
                if Fx.setClaimSwitch then Fx.setClaimSwitch(held.hard, true) end
            end
            if held.cloak and not State.PermanentVoidCloak then
                State.PermanentVoidCloak = held.cloak
                setSwitchBySubstr("ผีมุดใต้ดิน", held.cloak, true)
            end
        end
        _G.__NDSWaitHold = nil
    end

    local info = Instance.new("TextLabel")
    info.Name = "__NDSRoundInfo"
    info.Size = UDim2.new(1, -2, 0, 28)
    info.BackgroundColor3 = C.Surface
    info.TextColor3 = C.Cyan
    info.Font = Enum.Font.GothamBold
    info.TextSize = 10
    info.TextWrapped = true
    info.Parent = PageTune
    addCorner(info, 8)
    addStroke(info, C.Stroke, 1, 0.5)

    local markRow = Instance.new("Frame")
    markRow.Name = "__NDSMarkRow"
    markRow.Size = UDim2.new(1, -2, 0, 34)
    markRow.BackgroundTransparency = 1
    markRow.Parent = PageTune

    _G.__NDSBlockAutoCloak = function()
        return waiting or (not State.HasMap)
    end

    local function surfaceAbove(x, z, refY)
        local exclude = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Character then exclude[#exclude + 1] = plr.Character end
        end
        if _G.__NDSRealChar and _G.__NDSRealChar.Parent then
            exclude[#exclude + 1] = _G.__NDSRealChar
        end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.IgnoreWater = true
        local origin = Vector3.new(x, refY + 220, z)
        for _ = 1, 30 do
            params.FilterDescendantsInstances = exclude
            local res = workspace:Raycast(origin, Vector3.new(0, -450, 0), params)
            if not res then break end
            local hit = res.Instance
            exclude[#exclude + 1] = hit
            if hit == workspace.Terrain or (hit:IsA("BasePart") and hit.Anchored and hit.CanCollide) then
                return res.Position.Y
            end
        end
        return refY
    end

    local function findIslandCenter()
        local bestPart, bestArea = nil, 0
        local towerPos = State.HasTower and vecOf("Tower") or nil
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("BasePart") and obj.Anchored and obj.CanCollide then
                local sz, p = obj.Size, obj.Position
                if p.Y > 8 and p.Y < 115 and sz.X >= 24 and sz.Z >= 24 and sz.X < 450 and sz.Z < 450 then
                    if not towerPos or flat(p, towerPos) > 90 then
                        local a = sz.X * sz.Z
                        if a > bestArea then
                            bestArea = a
                            bestPart = obj
                        end
                    end
                end
            end
        end
        if bestPart then
            local p = bestPart.Position
            local topY = surfaceAbove(p.X, p.Z, p.Y + bestPart.Size.Y * 0.5)
            return Vector3.new(p.X, topY + 3, p.Z)
        end
        local isl = workspace:FindFirstChild("Island")
        if isl then
            local ok, piv = pcall(function() return isl:GetPivot().Position end)
            if ok and piv then
                local topY = surfaceAbove(piv.X, piv.Z, piv.Y)
                return Vector3.new(piv.X, topY + 3, piv.Z)
            end
        end
        local sum, cnt = Vector3.zero, 0
        for _, plr in ipairs(Players:GetPlayers()) do
            local ch = plr.Character
            local r = getCharRootPart(ch)
            if r and ch:FindFirstChild("SurvivalTag") then
                sum = sum + r.Position
                cnt = cnt + 1
            end
        end
        if cnt > 0 then
            local avg = sum / cnt
            local topY = surfaceAbove(avg.X, avg.Z, avg.Y)
            return Vector3.new(avg.X, topY + 3, avg.Z)
        end
        return nil
    end

    local function markButton(k, label, x, col)
        local b = makeGridBtn(markRow, "📍 มาร์ค" .. label .. (State["Has" .. k] and " ✅" or ""), x, 0, 0.5, col)
        if k == "Map" then Fx.mapMarkBtn = b end
        b.MouseButton1Click:Connect(function()
            local hrp = getCharRootPart(LocalPlayer.Character)
            if not hrp then refreshStatus("ไม่พบตัวละคร") return end
            if ClaimingGhost then refreshStatus("รอกวาดสิทธิ์เสร็จก่อนมาร์ค") return end
            local p = hrp.Position
            if CloakActive then
                local surfY = surfaceAbove(p.X, p.Z, p.Y)
                p = Vector3.new(p.X, surfY + 3, p.Z)
            end
            State[k .. "X"], State[k .. "Y"], State[k .. "Z"] = p.X, p.Y, p.Z
            State["Has" .. k] = true
            groundCache = nil
            b.Text = "📍 มาร์ค" .. label .. " ✅"
            saveConfig()
            refreshStatus("มาร์ค" .. label .. " แล้ว" .. (CloakActive and " (บนพื้น)" or ""))
        end)
    end
    markButton("Tower", "หอ", 0, C.Amber)
    markButton("Map", "แมพ", 0.5, C.Green)

    Fx.autoMarkMap = function()
        local center = findIslandCenter()
        if not center then
            refreshStatus("ยังไม่พบเกาะกลางแมพ (ลองกดตอนเริ่มรอบ)")
            return
        end
        State.MapX, State.MapY, State.MapZ = center.X, center.Y, center.Z
        State.HasMap = true
        groundCache = nil
        if Fx.mapMarkBtn then Fx.mapMarkBtn.Text = "📍 มาร์คแมพ ✅" end
        saveConfig()
        refreshStatus("🧭 จับกลางแมพอัตโนมัติแล้ว!")
    end

    addSwitch(PageTune, "จบรอบ: กลับหอปกติอัตโนมัติ", "คนกลับหอหมด = พักสคริปต์แล้วกลับหอ (เริ่มรอบค่อยลุยต่อ)", State.WaitEnd, C.Violet, false, function(on)
        State.WaitEnd = on
        if not on and waiting then exitTowerWait(false) end
    end)
    addSwitch(PageTune, "เป้าตาย/กลับหอ: สุ่มคนใหม่ในแมพ", "สุ่มเฉพาะคนที่ยังรอดอยู่ในแมพ ไม่สุ่มคนบนหอ", State.AutoMapTarget, C.Cyan, false, function(on)
        State.AutoMapTarget = on
    end)

    trackConn(RunService.Stepped:Connect(function()
        if MY_RUN_ID ~= _G.__NDSRemoteTroll_RunId then return end
        if os.clock() - tagAt > 1 then
            tagAt = os.clock()
            local sig = {}
            for _, plr in ipairs(Players:GetPlayers()) do sig[#sig + 1] = plr.Name .. Fx.where(plr) end
            sig = table.concat(sig, ",")
            if sig ~= tagSig then tagSig = sig; rebuildPlayerList() end
        end

        if waiting and (State.Mode ~= "NONE" or State.BodyTroll ~= "NONE") then
            handOver()
        end

        local now = os.clock()
        if now - lastTick > 0.25 then
            lastTick = now
            inCount = 0
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and inMap(plr) then inCount = inCount + 1 end
            end

            local name = State.SelectedPlayer
            if waiting and name then
                if not held then held = { mode = "NONE", hard = false, cloak = false, cloaked = false } end
                held.target, State.SelectedPlayer = name, nil
                name = nil
            end

            -- 1) เป้าตาย / กลับหอ -> สุ่มเป้าใหม่เฉพาะในแมพ (ไม่สุ่มบนหอ)
            if name and not waiting then
                local tPlr = Players:FindFirstChild(name)
                local alive = isAlive(tPlr)
                local away = (not tPlr) or (not inMap(tPlr))
                if away and inCount > 0 and State.AutoMapTarget then
                    awaySince = awaySince or now
                    if (not alive) or (now - awaySince >= 0.35) then
                        awaySince = nil
                        local nxt = pickInMap(name)
                        if nxt then
                            selectTarget(nxt, (not alive and "เป้าตาย" or "เป้ากลับหอ") .. " → สุ่มในแมพ: " .. nxt.Name)
                        end
                    end
                elseif away and inCount == 0 and State.BodyTroll == "NONE" and not (State.HasMap and State.HasTower and State.WaitEnd) then
                    if State.AutoMapTarget then
                        awaySince = awaySince or now
                        if (not alive) or (now - awaySince >= 0.8) then
                            awaySince = nil
                            selectTarget(nil, "ไม่มีคนในแมพ · ปลดเป้า")
                        end
                    end
                else
                    awaySince = nil
                end
            else
                awaySince = nil
            end

            if not (State.HasMap and State.HasTower) then
                if waiting then handOver() end
                badSince = nil
                info.Text = "⚠️ มาร์ค 'หอ' และ 'แมพ' ก่อน เพื่อกลับหอปกติและสุ่มเป้าในแมพแม่นยำ"
                return
            end

            -- 2) จบรอบ (คนกลับหอหมด) -> กลับหอปกติ
            if State.WaitEnd and State.BodyTroll == "NONE" then
                if inCount == 0 then
                    badSince = badSince or now
                    if (not waiting) and (now - badSince >= 1.2) then
                        enterTowerWait()
                    end
                else
                    badSince = nil
                    if waiting then exitTowerWait(true) end
                end
            else
                badSince = nil
                if waiting and not State.WaitEnd then exitTowerWait(false) end
            end

            info.Text = string.format("คนในแมพ %d | %s | พื้นแมพ Y %d",
                inCount,
                waiting and "รอที่หอ" or (State.WaitEnd and "กำลังเล่น (กลับหอปกติ ON)" or "ปิดกลับหอ"),
                math.floor(groundY()))
        end
    end))
end)()
]==]

-- ===== 🚀 วาปไปจุดที่มาร์ค =====
_G.__NDSTp = [==[
;(function()
    local CFG = _G.__NDSModCfg or { get = function(_, d) return d end, set = function() end }

    local function tpTo(pos, label)
        if CloakActive or ClaimingGhost then
            refreshStatus("ปิดมุดดินก่อนวาป")
            return
        end
        if State.BodyTroll ~= "NONE" then
            refreshStatus("ปิดโหมดแกล้งตัวก่อนวาป")
            return
        end
        local char = LocalPlayer.Character
        local root = getCharRootPart(char)
        if not root then return end
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then hum.Sit = false end
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) * root.CFrame.Rotation
        refreshStatus("วาปไป" .. label)
    end

    local function vecOf(k) return Vector3.new(State[k .. "X"], State[k .. "Y"], State[k .. "Z"]) end

    local function goPreset(k, label)
        if not State["Has" .. k] then
            refreshStatus("ยังไม่ได้มาร์ค" .. label)
            return
        end
        tpTo(vecOf(k), label)
    end

    local function markSlot(slot, label)
        if CloakActive or ClaimingGhost then
            refreshStatus("ปิดมุดดินก่อนมาร์ค")
            return
        end
        local root = getCharRootPart(LocalPlayer.Character)
        if not root then return end
        local p = root.Position
        CFG.set(slot, { p.X, p.Y, p.Z })
        refreshStatus("มาร์ค" .. label .. " แล้ว")
    end

    local function goSlot(slot, label)
        local v = CFG.get(slot, nil)
        if type(v) ~= "table" or #v < 3 then
            refreshStatus("ยังไม่ได้มาร์ค" .. label)
            return
        end
        tpTo(Vector3.new(v[1], v[2], v[3]), label)
    end

    local tpWrap = Instance.new("Frame")
    tpWrap.Name = "__NDSTpWrap"
    tpWrap.Size = UDim2.new(1, -2, 0, 114)
    tpWrap.BackgroundTransparency = 1
    tpWrap.Parent = PageTune

    local function newRow(y)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 34)
        row.Position = UDim2.new(0, 0, 0, y)
        row.BackgroundTransparency = 1
        row.Parent = tpWrap
        return row
    end
    local function button(row, text, x, col, fn)
        local b = makeGridBtn(row, text, x, 0, 0.5, col)
        b.MouseButton1Click:Connect(fn)
    end

    local r1 = newRow(0)
    button(r1, "🗼 วาปไปหอ", 0, C.Amber, function() goPreset("Tower", "หอ") end)
    button(r1, "🏝️ วาปไปแมพ", 0.5, C.Green, function() goPreset("Map", "แมพ") end)
    local r2 = newRow(38)
    button(r2, "📍 มาร์คจุด A", 0, C.Cyan, function() markSlot("mkA", "จุด A") end)
    button(r2, "🚀 วาปจุด A", 0.5, C.Violet, function() goSlot("mkA", "จุด A") end)
    local r3 = newRow(76)
    button(r3, "📍 มาร์คจุด B", 0, C.Pink, function() markSlot("mkB", "จุด B") end)
    button(r3, "🚀 วาปจุด B", 0.5, C.Violet, function() goSlot("mkB", "จุด B") end)
end)()
]==]

-- ===== ✨ จัดระเบียบเมนู UI ใหม่ให้สะอาดตา ใช้ง่าย ไม่รก =====
_G.__NDSCleanUI = [==[
;(function()
    local CFG = _G.__NDSModCfg or { get = function(_, d) return d end, set = function() end }

    -- 1) ปรับสัดส่วนหน้าต่างและหัวเมนูให้กะทัดรัด รองรับทั้งมือถือและคอม
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
    local W = math.clamp(vp.X - 24, 326, 396)
    local H = math.clamp(vp.Y - 24, 360, 486)
    Main.Size = UDim2.new(0, W, 0, H)
    Main.Position = UDim2.new(0.5, -math.floor(W / 2), 0.5, -math.floor(H / 2))
    TitleLbl.Text = "NDS Hub · Clean"
    TitleLbl.Size = UDim2.new(1, -92, 0, 18)
    SubLbl.Text = "หายตัว · กล้องชัด · ช่วยคน · กลับหอปกติ"
    SubLbl.Size = UDim2.new(1, -92, 0, 14)
    FloatTxt.Text = "NDS Hub"

    -- ปุ่มหยุดด่วน (⏹) บน Header ข้างปุ่มย่อ (–) กดหยุดได้ทันทีจากทุกแท็บ
    MinBtn.Position = UDim2.new(1, -36, 0.5, -14)
    local StopAllBtn = Instance.new("TextButton")
    StopAllBtn.Size = UDim2.new(0, 28, 0, 28)
    StopAllBtn.Position = UDim2.new(1, -68, 0.5, -14)
    StopAllBtn.BackgroundColor3 = C.SurfaceAlt
    StopAllBtn.Text = "⏹"
    StopAllBtn.TextColor3 = C.Red
    StopAllBtn.Font = Enum.Font.GothamBold
    StopAllBtn.TextSize = 13
    StopAllBtn.AutoButtonColor = false
    StopAllBtn.Parent = Header
    addCorner(StopAllBtn, 8)
    addStroke(StopAllBtn, C.Red, 1, 0.55)
    StopAllBtn.MouseButton1Click:Connect(function()
        if State.Mode ~= "NONE" then setMode("NONE") end
        if State.BodyTroll ~= "NONE" then stopBodyTroll(true) end
        refreshStatus("หยุดทั้งหมดแล้ว")
    end)

    StatusCard.Size = UDim2.new(1, -20, 0, 48)
    StatusCard.Position = UDim2.new(0, 10, 0, 46)
    StatusLbl.TextSize = 10
    TabBar.Size = UDim2.new(1, -20, 0, 30)
    TabBar.Position = UDim2.new(0, 10, 0, 99)
    addPad(TabBar, 2, 2, 3, 3)
    Body.Size = UDim2.new(1, -20, 1, -140)
    Body.Position = UDim2.new(0, 10, 0, 134)

    TabBtns.Remote.Text  = "🎮 คุมหลัก"
    TabBtns.Troll.Text   = "😈 แกล้งคน"
    TabBtns.Players.Text = "👥 เป้าหมาย"
    TabBtns.Tune.Text    = "⚙️ ตั้งค่า"
    for _, tb in pairs(TabBtns) do
        tb.Size = UDim2.new(0.25, -4, 1, 0)
        tb.TextSize = 10
        tb.TextTruncate = Enum.TextTruncate.AtEnd
    end

    -- แก้ป้ายชื่อ Stepper ทุกอันไม่ให้ล้นชนกล่องตัวเลขบนจอแคบ
    local function fixSteppersIn(container)
        for _, ch in ipairs(container:GetChildren()) do
            if ch:IsA("Frame") and ch.Size.Y.Offset == 36 then
                for _, d in ipairs(ch:GetChildren()) do
                    if d:IsA("TextLabel") and d.TextXAlignment == Enum.TextXAlignment.Left then
                        d.Size = UDim2.new(1, -142, 1, 0)
                        d.TextTruncate = Enum.TextTruncate.AtEnd
                    end
                end
            end
        end
    end

    local function findSwitch(sub, parentFilter)
        if not Fx.switches then return nil end
        for _, sw in ipairs(Fx.switches) do
            if (not parentFilter or sw.card.Parent == parentFilter) and string.find(sw.title, sub, 1, true) then
                return sw
            end
        end
        return nil
    end

    local function makePillTabs(parent, defs, defaultId, order, onChange)
        local multiRow = (#defs > 4)
        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(1, -2, 0, multiRow and 56 or 30)
        bar.BackgroundColor3 = C.Surface
        bar.LayoutOrder = order
        bar.Parent = parent
        addCorner(bar, 9)
        addStroke(bar, C.Stroke, 1, 0.5)
        addPad(bar, 3, 3, 3, 3)

        if multiRow then
            local cols = math.ceil(#defs / 2)
            local gl = Instance.new("UIGridLayout", bar)
            gl.CellSize = UDim2.new(1 / cols, -4, 0, 23)
            gl.CellPadding = UDim2.new(0, 4, 0, 4)
            gl.SortOrder = Enum.SortOrder.LayoutOrder
            gl.HorizontalAlignment = Enum.HorizontalAlignment.Center
            gl.VerticalAlignment = Enum.VerticalAlignment.Center
        else
            local lay = Instance.new("UIListLayout", bar)
            lay.FillDirection = Enum.FillDirection.Horizontal
            lay.Padding = UDim.new(0, 3)
            lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
            lay.VerticalAlignment = Enum.VerticalAlignment.Center
        end

        local btns, panels = {}, {}
        local wScale = 1 / #defs
        for idx, d in ipairs(defs) do
            local b = Instance.new("TextButton")
            b.Size = UDim2.new(wScale, -3, 1, 0)
            b.LayoutOrder = idx
            b.BackgroundColor3 = C.Surface
            b.BackgroundTransparency = 1
            b.Text = d.label
            b.TextColor3 = C.SubText
            b.Font = Enum.Font.GothamBold
            b.TextSize = 10
            b.TextTruncate = Enum.TextTruncate.AtEnd
            b.AutoButtonColor = false
            b.Parent = bar
            addCorner(b, 7)
            btns[d.id] = { btn = b, col = d.col or C.Cyan, txt = d.txt or C.Bg }

            local pnl = Instance.new("Frame")
            pnl.Size = UDim2.new(1, -2, 0, 0)
            pnl.AutomaticSize = Enum.AutomaticSize.Y
            pnl.BackgroundTransparency = 1
            pnl.Visible = false
            pnl.LayoutOrder = order + 1
            pnl.Parent = parent
            local pl = Instance.new("UIListLayout", pnl)
            pl.Padding = UDim.new(0, 6)
            pl.HorizontalAlignment = Enum.HorizontalAlignment.Center
            panels[d.id] = pnl

            b.MouseButton1Click:Connect(function()
                for k, info in pairs(btns) do
                    local act = (k == d.id)
                    panels[k].Visible = act
                    info.btn.BackgroundTransparency = act and 0 or 1
                    info.btn.BackgroundColor3 = act and info.col or C.Surface
                    info.btn.TextColor3 = act and info.txt or C.SubText
                end
                if parent:IsA("ScrollingFrame") then parent.CanvasPosition = Vector2.zero end
                if onChange then onChange(d.id) end
            end)
        end

        local startId = btns[defaultId] and defaultId or defs[1].id
        for k, info in pairs(btns) do
            local act = (k == startId)
            panels[k].Visible = act
            info.btn.BackgroundTransparency = act and 0 or 1
            info.btn.BackgroundColor3 = act and info.col or C.Surface
            info.btn.TextColor3 = act and info.txt or C.SubText
        end
        return panels
    end

    local function makeGridContainer(parent, order)
        local g = Instance.new("Frame")
        g.Size = UDim2.new(1, 0, 0, 0)
        g.AutomaticSize = Enum.AutomaticSize.Y
        g.BackgroundTransparency = 1
        g.LayoutOrder = order
        g.Parent = parent
        local gl = Instance.new("UIGridLayout", g)
        gl.CellSize = UDim2.new(0.5, -3, 0, 32)
        gl.CellPadding = UDim2.new(0, 6, 0, 6)
        gl.SortOrder = Enum.SortOrder.LayoutOrder
        return g
    end

    local function placeModeButtons(parent, ids, btnMap)
        local g = makeGridContainer(parent, 10)
        for i, id in ipairs(ids) do
            local btn = btnMap[id]
            if btn then
                btn.TextTruncate = Enum.TextTruncate.AtEnd
                btn.LayoutOrder = i
                btn.Parent = g
            end
        end
        return g
    end

    local function makeQuickPill(parent, title, col, sw, order)
        local b = Instance.new("TextButton")
        b.BackgroundColor3 = C.Surface
        b.Text = ""
        b.AutoButtonColor = false
        b.LayoutOrder = order
        b.Parent = parent
        addCorner(b, 9)
        local st = addStroke(b, C.Stroke, 1, 0.45)

        local dot = Instance.new("Frame")
        dot.Size = UDim2.new(0, 8, 0, 8)
        dot.Position = UDim2.new(1, -16, 0.5, -4)
        dot.BorderSizePixel = 0
        dot.Parent = b
        addCorner(dot, 4)

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -26, 1, 0)
        lbl.Position = UDim2.new(0, 10, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = title
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 11
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextTruncate = Enum.TextTruncate.AtEnd
        lbl.Parent = b

        local function sync(on)
            b.BackgroundColor3 = on and C.SurfaceAlt or C.Surface
            st.Color = on and col or C.Stroke
            st.Transparency = on and 0.15 or 0.5
            dot.BackgroundColor3 = on and col or C.SwitchOff
            lbl.TextColor3 = on and C.Text or C.SubText
        end

        if sw then
            sync(sw.get())
            sw.onChange[#sw.onChange + 1] = sync
            b.MouseButton1Click:Connect(function()
                sw.setState(not sw.get(), false)
            end)
        else
            sync(false)
        end
        return b
    end

    -- =========================================================================
    -- 2) TAB 1: 🎮 คุมหลัก
    -- =========================================================================
    do
        fixSteppersIn(PageRemote)
        local swInvis  = findSwitch("หายตัว", PageRemote)
        local swGod    = findSwitch("อมตะตัวจริง", PageRemote)
        local swCam    = findSwitch("กล้องมองชัด", PageRemote)
        local swSafe   = findSwitch("ห้ามชนคนตก", PageRemote)
        local swCloak  = findSwitch("ผีมุดใต้ดิน", PageRemote)
        local swFix    = findSwitch("ฟิคจำนวน", PageRemote)
        local swLethal = findSwitch("ภัยพิบัติสังหาร", PageRemote)
        local swClaim  = findSwitch("โหมดแย่งสิทธิ์", PageRemote)
        local swCarry  = findSwitch("หิ้วเศษ", PageRemote)
        local swAutoF  = findSwitch("เก็บครบแล้ว", PageRemote)
        local swSpec   = findSwitch("ส่องกล้อง", PageRemote)
        local swGhost  = findSwitch("เมื่อมีชิ้นเหลือง", PageRemote)
        local swSteal  = findSwitch("Anti-Steal", PageRemote)
        local swCol    = findSwitch("เศษตึกชนได้", PageRemote)

        local ghostBtn, wideBtn, stopBtn, formStepper
        for _, ch in ipairs(PageRemote:GetChildren()) do
            if ch:IsA("TextButton") and ch.AutoButtonColor then
                if string.find(ch.Text, "กวาดชิงสิทธิ์", 1, true) then ghostBtn = ch
                elseif string.find(ch.Text, "กวาดสิทธิ์ทั้งแมพ", 1, true) then wideBtn = ch
                elseif string.find(ch.Text, "ปล่อยเศษตึก", 1, true) then stopBtn = ch end
            elseif ch:IsA("Frame") then
                for _, d in ipairs(ch:GetChildren()) do
                    if d:IsA("TextLabel") and string.find(d.Text, "ขึ้นรูปเมื่อได้", 1, true) then
                        formStepper = ch
                        break
                    end
                end
            end
        end

        local keep = {}
        for _, sw in ipairs({ swInvis, swGod, swCam, swSafe, swCloak, swFix, swLethal, swClaim, swCarry, swAutoF, swSpec, swGhost, swSteal, swCol }) do
            if sw then keep[sw.card] = true; sw.card.Parent = nil end
        end
        if formStepper then keep[formStepper] = true; formStepper.Parent = nil end
        for _, b in ipairs({ ghostBtn, wideBtn, stopBtn }) do
            if b then keep[b] = true; b.Parent = nil end
        end
        for _, btn in pairs(ModeBtns) do btn.Parent = nil end

        for _, ch in ipairs(PageRemote:GetChildren()) do
            if not ch:IsA("UIListLayout") and not ch:IsA("UIPadding") and not keep[ch] then
                ch:Destroy()
            end
        end

        local quickGrid = Instance.new("Frame")
        quickGrid.Size = UDim2.new(1, -2, 0, 105)
        quickGrid.BackgroundTransparency = 1
        quickGrid.LayoutOrder = 1
        quickGrid.Parent = PageRemote
        local qLay = Instance.new("UIGridLayout", quickGrid)
        qLay.CellSize = UDim2.new(0.5, -3, 0, 31)
        qLay.CellPadding = UDim2.new(0, 6, 0, 6)
        qLay.SortOrder = Enum.SortOrder.LayoutOrder

        makeQuickPill(quickGrid, "👻 หายตัว",       C.Violet, swInvis, 1)
        makeQuickPill(quickGrid, "🛡️ อมตะตัวจริง",  C.Amber,  swGod,   2)
        makeQuickPill(quickGrid, "📷 กล้องออโต้",   C.Cyan,   swCam,   3)
        makeQuickPill(quickGrid, "🛡️ กันชนคน",      C.Green,  swSafe,  4)
        makeQuickPill(quickGrid, "🫥 ผีมุดใต้ดิน",  C.Violet, swCloak, 5)
        makeQuickPill(quickGrid, "⚔️ แย่งสิทธิ์",    C.Red,    swClaim, 6)

        local actRow = Instance.new("Frame")
        actRow.Size = UDim2.new(1, -2, 0, 32)
        actRow.BackgroundTransparency = 1
        actRow.LayoutOrder = 2
        actRow.Parent = PageRemote
        local aLay = Instance.new("UIGridLayout", actRow)
        aLay.CellSize = UDim2.new(0.333, -4, 0, 32)
        aLay.CellPadding = UDim2.new(0, 6, 0, 0)
        aLay.SortOrder = Enum.SortOrder.LayoutOrder

        if ghostBtn then ghostBtn.Text = "⚡ กวาด 3 จุด"; ghostBtn.TextSize = 10; ghostBtn.LayoutOrder = 1; ghostBtn.Parent = actRow end
        if wideBtn  then wideBtn.Text = "🌐 ทั้งแมพ";     wideBtn.TextSize = 10;  wideBtn.LayoutOrder = 2;  wideBtn.Parent = actRow end
        if stopBtn  then stopBtn.Text = "⏹ หยุดทรง";    stopBtn.TextSize = 10;  stopBtn.LayoutOrder = 3;  stopBtn.Parent = actRow end

        local savedCat = CFG.get("uiCatRemote", "help")
        local panels = makePillTabs(PageRemote, {
            { id = "help",     label = "🛟 ช่วยคน",    col = C.Green },
            { id = "disaster", label = "🌋 ภัยพิบัติ",  col = C.Red, txt = WHITE },
            { id = "art",      label = "🎨 อาร์ต",      col = C.Pink, txt = WHITE },
            { id = "fancy",    label = "✨ แฟนซี",     col = C.Amber },
            { id = "classic",  label = "🌪 คลาสสิก",  col = C.Cyan },
            { id = "claim",    label = "⚔️ ดูด/ส่อง",  col = C.Violet, txt = WHITE },
        }, savedCat, 3, function(id) CFG.set("uiCatRemote", id) end)

        if swFix or swLethal then
            if swFix then
                swFix.card.Size = UDim2.new(1, 0, 0, 42)
                swFix.card.LayoutOrder = 1
                swFix.card.Parent = panels.help
            end

            local rows = (swLethal and 1 or 0) + (swFix and 1 or 0)
            local dBar = Instance.new("Frame")
            dBar.Size = UDim2.new(1, 0, 0, rows * 34 - 4)
            dBar.BackgroundTransparency = 1
            dBar.LayoutOrder = 1
            dBar.Parent = panels.disaster
            local dLay = Instance.new("UIGridLayout", dBar)
            dLay.CellSize = UDim2.new(1, 0, 0, 30)
            dLay.CellPadding = UDim2.new(0, 0, 0, 4)
            dLay.SortOrder = Enum.SortOrder.LayoutOrder
            if swLethal then makeQuickPill(dBar, "💀 ภัยพิบัติสังหาร (เปิด=ฆ่าคนได้ · ปิด=โชว์ภาพสวย)", C.Red, swLethal, 1) end
            if swFix then makeQuickPill(dBar, "📏 ฟิคจำนวน/ขนาดเศษ (เปิด=เนียนพอดี · ปิด=ใช้ทั้งหมด)", C.Green, swFix, 2) end
        end

        -- กำหนดจำนวนเศษขั้นต่ำก่อนอุกกาบาตมาดาระจะตกลงมา
        do
            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, 0, 0, 36)
            row.BackgroundColor3 = C.Surface
            row.LayoutOrder = 2
            row.Parent = panels.disaster
            addCorner(row, 9)
            addStroke(row, C.Stroke, 1, 0.5)

            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1, -142, 1, 0)
            lbl.Position = UDim2.new(0, 12, 0, 0)
            lbl.BackgroundTransparency = 1
            lbl.TextColor3 = C.Text
            lbl.Font = Enum.Font.GothamMedium
            lbl.TextSize = 11
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.TextTruncate = Enum.TextTruncate.AtEnd
            lbl.Text = "☄️ เศษก่อนอุกกาบาตตก"
            lbl.Parent = row

            local badge = Instance.new("TextLabel")
            badge.Size = UDim2.new(0, 56, 0, 22)
            badge.Position = UDim2.new(1, -128, 0.5, -11)
            badge.BackgroundColor3 = C.Bg
            badge.TextColor3 = C.Amber
            badge.Font = Enum.Font.GothamBold
            badge.TextSize = 11
            badge.Parent = row
            addCorner(badge, 6)

            local function syncMin(v)
                if Fx.setMeteorMin then Fx.setMeteorMin(v) end
                local cur = Fx.getMeteorMin and Fx.getMeteorMin() or v
                badge.Text = tostring(cur) .. " ชิ้น"
            end
            syncMin(Fx.getMeteorMin and Fx.getMeteorMin() or 35)

            local function stepBtn(txt, xOff, delta)
                local b = Instance.new("TextButton")
                b.Size = UDim2.new(0, 28, 0, 24)
                b.Position = UDim2.new(1, xOff, 0.5, -12)
                b.BackgroundColor3 = C.SurfaceAlt
                b.Text = txt
                b.TextColor3 = C.Text
                b.Font = Enum.Font.GothamBold
                b.TextSize = 14
                b.AutoButtonColor = false
                b.Parent = row
                addCorner(b, 6)
                b.MouseButton1Click:Connect(function()
                    local cur = Fx.getMeteorMin and Fx.getMeteorMin() or 35
                    syncMin(cur + delta)
                end)
            end
            stepBtn("-", -66, -5)
            stepBtn("+", -34, 5)
        end
        placeModeButtons(panels.help, { "HAUTO", "HDOME", "HRING", "HCAGE", "HLIFT", "HHEART", "GUARD" }, ModeBtns)
        placeModeButtons(panels.disaster, {
            "DAUTO", "DTORNADO", "DMETEOR", "DVOLCANO",
            "DLIGHTNING", "DTSUNAMI", "DBLIZZARD", "DEQUAKE",
            "DUFO", "DBLACKHOLE", "DTENTACLE", "DNUKE",
        }, ModeBtns)

        placeModeButtons(panels.art, {
            "ROSEBOUQUET", "SUNBOUQUET", "MANTA",
            "AEGIS_HEX", "CYCLONE_VORTX", "METEOR_STRIKE", "ENERGY_GATE",
            "MOBIUS", "LOTUS", "KOI", "WHALE", "TESSERACT", "KNOT",
            "HOURGLASS", "PENDULUM", "PHOENIX", "SHIP", "SAKURA",
            "NAGA", "FOX", "KRAKEN", "KILL",
        }, ModeBtns)
        if ModeBtns.PHOENIX then ModeBtns.PHOENIX.Text = "🔥 ฟีนิกซ์บินรอบเกาะ" end

        placeModeButtons(panels.fancy, {
            "JELLYFISH", "MORPH", "EQUALIZER", "DOCOCK",
            "SOLAR", "PORTAL", "CROWN", "BUTTERFLY", "ATOM", "LANTERN",
            "UFO", "WINGS", "DRAGON", "OPHANIM", "GALAXY",
            "DNA", "PYRAMID", "FIREWORK", "WAVE", "SWARM",
        }, ModeBtns)

        placeModeButtons(panels.classic, {
            "TORNADO", "BLACKHOLE", "METEOR", "SNIPE", "CAGE",
            "LIFT", "RAIN", "SPIN", "SANDWICH", "HEART",
        }, ModeBtns)

        local o = 1
        for _, sw in ipairs({ swGod, swClaim, swCarry, swAutoF, swSpec, swGhost, swSteal, swCol }) do
            if sw then
                sw.card.Size = UDim2.new(1, 0, 0, 42)
                sw.card.LayoutOrder = o
                sw.card.Parent = panels.claim
                o = o + 1
                if sw == swAutoF and formStepper then
                    formStepper.Size = UDim2.new(1, 0, 0, 36)
                    formStepper.LayoutOrder = o
                    formStepper.Parent = panels.claim
                    o = o + 1
                end
            end
        end
    end

    -- =========================================================================
    -- 3) TAB 2: 😈 แกล้งคน
    -- =========================================================================
    do
        fixSteppersIn(PageTroll)
        local hitRunBtn, stopBodyBtn, powerStepper
        for _, ch in ipairs(PageTroll:GetChildren()) do
            if ch:IsA("TextButton") then
                if string.find(ch.Text, "Hit & Run", 1, true) then hitRunBtn = ch
                elseif string.find(ch.Text, "หยุดแกล้ง", 1, true) then stopBodyBtn = ch end
            elseif ch:IsA("Frame") then
                for _, d in ipairs(ch:GetChildren()) do
                    if d:IsA("TextLabel") and string.find(d.Text, "ความแรงชนปลิว", 1, true) then
                        powerStepper = ch
                        break
                    end
                end
            end
        end

        if hitRunBtn then hitRunBtn.Parent = nil end
        if stopBodyBtn then stopBodyBtn.Parent = nil end
        if powerStepper then powerStepper.Parent = nil end
        local rawTrollBtns = {}
        for id, info in pairs(BodyTrollBtns) do
            rawTrollBtns[id] = info.btn
            info.btn.Parent = nil
        end
        for _, ch in ipairs(PageTroll:GetChildren()) do
            if not ch:IsA("UIListLayout") and not ch:IsA("UIPadding") then ch:Destroy() end
        end

        local actRow = Instance.new("Frame")
        actRow.Size = UDim2.new(1, -2, 0, 32)
        actRow.BackgroundTransparency = 1
        actRow.LayoutOrder = 1
        actRow.Parent = PageTroll
        local aLay = Instance.new("UIGridLayout", actRow)
        aLay.CellSize = UDim2.new(0.5, -3, 0, 32)
        aLay.CellPadding = UDim2.new(0, 6, 0, 0)
        if hitRunBtn then hitRunBtn.Text = "⚡ Hit & Run"; hitRunBtn.TextSize = 11; hitRunBtn.LayoutOrder = 1; hitRunBtn.Parent = actRow end
        if stopBodyBtn then stopBodyBtn.Text = "⏹ หยุด & กลับจุดเดิม"; stopBodyBtn.TextSize = 10; stopBodyBtn.LayoutOrder = 2; stopBodyBtn.Parent = actRow end

        if powerStepper then
            powerStepper.LayoutOrder = 2
            powerStepper.Parent = PageTroll
        end

        local savedTroll = CFG.get("uiCatTroll", "stealth")
        local tPanels = makePillTabs(PageTroll, {
            { id = "stealth", label = "🥷 เนียน/ชน",    col = C.Red },
            { id = "mind",    label = "🧠 ปั่นหัว",     col = C.Pink },
            { id = "visual",  label = "🎭 ท่า/เกาะติด", col = C.Cyan },
        }, savedTroll, 3, function(id) CFG.set("uiCatTroll", id) end)

        placeModeButtons(tPanels.stealth, { "TOUCH_FLING", "STEALTH_TRIP", "FAKE_LAG", "BALLOON_HUNTER" }, rawTrollBtns)
        placeModeButtons(tPanels.mind,    { "BODY_MERGE", "DISASTER_HERDER", "HUMAN_MISSILE", "MARIO_STOMP" }, rawTrollBtns)
        placeModeButtons(tPanels.visual,  { "UPSIDE_DOWN", "AIR_SWIM", "RAGDOLL_SNAKE", "CEILING_STALKER", "MIMIC", "FACE_BLOCK", "HEAD_SIT", "BACKPACK" }, rawTrollBtns)
    end

    -- =========================================================================
    -- 4) TAB 3: 👥 เป้าหมาย (ค้นหา + ปุ่ม 3 ช่อง รวม 'สุ่มในแมพ' + สวิตช์ + รายชื่อ)
    -- =========================================================================
    do
        local swAutoMap = findSwitch("สุ่มคนใหม่ในแมพ", PageTune)
        local order = 1
        local searchBox, actRow, plist
        for _, ch in ipairs(PagePlayers:GetChildren()) do
            if ch:IsA("TextBox") then searchBox = ch
            elseif ch:IsA("TextLabel") then ch:Destroy()
            elseif ch:IsA("Frame") then
                if ch:FindFirstChildOfClass("UIListLayout") then plist = ch else actRow = ch end
            end
        end
        if searchBox then
            searchBox.PlaceholderText = "🔍 พิมพ์ชื่อผู้เล่นเพื่อกรอง..."
            searchBox.TextXAlignment = Enum.TextXAlignment.Left
            addPad(searchBox, 0, 0, 10, 10)
            searchBox.LayoutOrder = order
            order = order + 1
        end
        if actRow then
            local refBtn, unlBtn
            for _, b in ipairs(actRow:GetChildren()) do
                if b:IsA("TextButton") then
                    if string.find(b.Text, "รีเฟรช", 1, true) then refBtn = b
                    elseif string.find(b.Text, "ปลดล็อค", 1, true) then unlBtn = b end
                    b.Parent = nil
                end
            end
            local grid = Instance.new("UIGridLayout", actRow)
            grid.CellSize = UDim2.new(0.333, -4, 1, 0)
            grid.CellPadding = UDim2.new(0, 6, 0, 0)
            grid.SortOrder = Enum.SortOrder.LayoutOrder

            local rndBtn = Instance.new("TextButton")
            rndBtn.BackgroundColor3 = C.SurfaceAlt
            rndBtn.TextColor3 = C.Green
            rndBtn.Font = Enum.Font.GothamBold
            rndBtn.TextSize = 10
            rndBtn.Text = "🎲 สุ่มในแมพ"
            rndBtn.AutoButtonColor = false
            addCorner(rndBtn, 8)
            addStroke(rndBtn, C.Green, 1, 0.4)
            rndBtn.MouseButton1Click:Connect(function()
                if Fx.selectTargetRandomInMap then Fx.selectTargetRandomInMap() end
            end)

            if refBtn then refBtn.Text = "🔄 รีเฟรช"; refBtn.TextSize = 10; refBtn.LayoutOrder = 1; refBtn.Parent = actRow end
            rndBtn.LayoutOrder = 2; rndBtn.Parent = actRow
            if unlBtn then unlBtn.Text = "✖ ปลดล็อค"; unlBtn.TextSize = 10; unlBtn.LayoutOrder = 3; unlBtn.Parent = actRow end

            actRow.LayoutOrder = order
            order = order + 1
        end

        if swAutoMap then
            local bar = Instance.new("Frame")
            bar.Size = UDim2.new(1, -2, 0, 30)
            bar.BackgroundTransparency = 1
            bar.LayoutOrder = order
            bar.Parent = PagePlayers
            local bl = Instance.new("UIGridLayout", bar)
            bl.CellSize = UDim2.new(1, 0, 0, 30)
            makeQuickPill(bar, "🎯 เป้าตาย/กลับหอ → สุ่มเป้าในแมพอัตโนมัติ", C.Cyan, swAutoMap, 1)
            order = order + 1
        end
        if plist then plist.LayoutOrder = order end
    end

    -- =========================================================================
    -- 5) TAB 4: ⚙️ ตั้งค่า (3 หมวด: วาป & รอบ | ดูดสิทธิ์ | เอฟเฟกต์)
    -- =========================================================================
    do
        fixSteppersIn(PageTune)
        local roundInfo, markRow, tpWrap
        local claimItems, fxItems, roundSwitches = {}, {}, {}

        local function isClaimLabel(txt)
            for _, k in ipairs({ "ความลึกมุดใต้ดิน", "เวลาพัลส์", "จำนวนกองเศษ", "จำนวนเศษตึกสูงสุด", "รัศมีสแกน", "ขนาดชิ้นใหญ่สุด", "Auto-Prune", "Smart Swap", "เชื่อมติดแมพ" }) do
                if string.find(txt, k, 1, true) then return true end
            end
            return false
        end

        for _, ch in ipairs(PageTune:GetChildren()) do
            if ch.Name == "__NDSRoundInfo" then roundInfo = ch
            elseif ch.Name == "__NDSMarkRow" then markRow = ch
            elseif ch.Name == "__NDSTpWrap" then tpWrap = ch
            elseif ch:IsA("TextButton") then
                local lbl = ch:FindFirstChildOfClass("TextLabel")
                local txt = lbl and lbl.Text or ""
                if string.find(txt, "จบรอบ", 1, true) or string.find(txt, "สุ่มคนใหม่ในแมพ", 1, true) then
                    roundSwitches[#roundSwitches + 1] = ch
                elseif isClaimLabel(txt) then
                    claimItems[#claimItems + 1] = ch
                else
                    fxItems[#fxItems + 1] = ch
                end
            elseif ch:IsA("Frame") then
                local lbl = ch:FindFirstChildOfClass("TextLabel")
                local txt = lbl and lbl.Text or ""
                if isClaimLabel(txt) then
                    claimItems[#claimItems + 1] = ch
                else
                    fxItems[#fxItems + 1] = ch
                end
            elseif ch:IsA("TextLabel") then
                ch:Destroy()
            end
        end

        local markButtons = {}
        local function collectBtns(container)
            if not container then return end
            for _, d in ipairs(container:GetDescendants()) do
                if d:IsA("TextButton") then
                    markButtons[#markButtons + 1] = d
                    d.Parent = nil
                end
            end
        end
        collectBtns(markRow); if markRow then markRow:Destroy() end
        collectBtns(tpWrap);  if tpWrap then tpWrap:Destroy() end

        for _, c in ipairs(roundSwitches) do c.Parent = nil end
        for _, c in ipairs(claimItems)    do c.Parent = nil end
        for _, c in ipairs(fxItems)       do c.Parent = nil end
        if roundInfo then roundInfo.Parent = nil end

        local savedTune = CFG.get("uiCatTune", "round")
        local pTune = makePillTabs(PageTune, {
            { id = "round",  label = "🚀 วาป & รอบ", col = C.Amber },
            { id = "claim",  label = "🧲 ดูดสิทธิ์",  col = C.Violet },
            { id = "fx",     label = "🎨 เอฟเฟกต์",  col = C.Cyan },
        }, savedTune, 1, function(id) CFG.set("uiCatTune", id) end)

        if roundInfo then
            roundInfo.Size = UDim2.new(1, 0, 0, 28)
            roundInfo.LayoutOrder = 1
            roundInfo.Parent = pTune.round
        end
        local autoMapBtn = Instance.new("TextButton")
        autoMapBtn.Size = UDim2.new(1, 0, 0, 32)
        autoMapBtn.BackgroundColor3 = C.SurfaceAlt
        autoMapBtn.TextColor3 = C.Cyan
        autoMapBtn.Font = Enum.Font.GothamBold
        autoMapBtn.TextSize = 11
        autoMapBtn.Text = "🧭 จับกลางแมพอัตโนมัติ (กดได้แม้ยังมุดดิน/อยู่บนหอ)"
        autoMapBtn.TextTruncate = Enum.TextTruncate.AtEnd
        autoMapBtn.AutoButtonColor = false
        autoMapBtn.LayoutOrder = 2
        autoMapBtn.Parent = pTune.round
        addCorner(autoMapBtn, 8)
        addStroke(autoMapBtn, C.Cyan, 1, 0.35)
        autoMapBtn.MouseButton1Click:Connect(function()
            if Fx.autoMarkMap then Fx.autoMarkMap() end
        end)

        local mwGrid = makeGridContainer(pTune.round, 3)
        local desiredOrder = { "มาร์คหอ", "วาปไปหอ", "มาร์คแมพ", "วาปไปแมพ", "มาร์คจุด A", "วาปจุด A", "มาร์คจุด B", "วาปจุด B" }
        for i, key in ipairs(desiredOrder) do
            for _, b in ipairs(markButtons) do
                if string.find(b.Text, key, 1, true) then
                    b.TextTruncate = Enum.TextTruncate.AtEnd
                    b.LayoutOrder = i
                    b.Parent = mwGrid
                    break
                end
            end
        end
        for i, swCard in ipairs(roundSwitches) do
            swCard.Size = UDim2.new(1, 0, 0, 42)
            swCard.LayoutOrder = 3 + i
            swCard.Parent = pTune.round
        end

        for i, item in ipairs(claimItems) do
            item.Size = UDim2.new(1, 0, 0, item:IsA("TextButton") and 42 or 36)
            item.LayoutOrder = i
            item.Parent = pTune.claim
        end

        for i, item in ipairs(fxItems) do
            item.Size = UDim2.new(1, 0, 0, item:IsA("TextButton") and 42 or 36)
            item.LayoutOrder = i
            item.Parent = pTune.fx
        end
    end

    pcall(rebuildPlayerList)
    pcall(refreshStatus)
end)()
]==]

local patch = game:HttpGet("https://raw.githubusercontent.com/aonzee1233-cloud/Script-Hub/refs/heads/main/NDS_v45_patch.lua")
local at = patch:find("if writefile then pcall(writefile, OUT, src) end", 1, true)
assert(at, "สคิปหลักถูกแก้ไปแล้ว หาจุดต่อไม่เจอ")
local add = [==[
local wAt = src:find("-- ===== 🔁 จบรอบ", 1, true)
if wAt then src = src:sub(1, wAt - 1) end

swap("WaitEnd = true, AutoMapTarget = false,", "WaitEnd = true, AutoMapTarget = true,")
swap("grid.Size = UDim2.new(1, -2, 0, 380)", "grid.Size = UDim2.new(1, -2, 0, 722)")
swap('{ "GUARD",', [[{ "HAUTO",      "✨ ช่วยคนออโต้",    0.5, 342, C.Green,  C.Bg },
    { "HDOME",      "☂️ ร่มกันของตก",    0,   380, C.Cyan,   C.Bg },
    { "HRING",      "🧱 กำแพง",         0.5, 380, C.Violet, WHITE },
    { "HCAGE",      "🔒 กรงขังล็อคจุด",  0,   684, C.Amber,  C.Bg },
    { "HLIFT",      "⬆️ แท่นยกหนีน้ำ",   0,   418, C.Amber,  C.Bg },
    { "HHEART",     "💖 หัวใจฉลอง",      0.5, 418, C.Pink,   WHITE },
    { "DAUTO",      "🌋 ภัยพิบัติออโต้",  0,   456, C.Red,    WHITE },
    { "DTORNADO",   "🌪️ ทอร์นาโดเดินแมพ", 0.5, 456, C.Cyan,   C.Bg },
    { "DMETEOR",    "☄️ อุกกาบาตมาดาระ", 0,   494, C.Amber,  C.Bg },
    { "DVOLCANO",   "🌋 ภูเขาไฟกระจาย",  0.5, 494, C.Red,    WHITE },
    { "DLIGHTNING", "⚡ สายฟ้าสุ่มผ่า",    0,   532, C.Amber,  C.Bg },
    { "DTSUNAMI",   "🌊 สึนามิกวาดตรง",   0.5, 532, C.Blue,   C.Bg },
    { "DBLIZZARD",  "❄️ พายุหิมะทั้งแมพ", 0,   570, C.Cyan,   C.Bg },
    { "DEQUAKE",    "🌍 แผ่นดินไหวทั้งแมพ", 0.5, 570, C.Green,  C.Bg },
    { "DUFO",       "🛸 เอเลี่ยนบุกแมพ",  0,   608, C.Green,  C.Bg },
    { "DBLACKHOLE", "🕳️ หลุมดำกลืนแมพ",   0.5, 608, C.Violet, WHITE },
    { "DTENTACLE",  "🐙 หนวดยักษ์บุกเกาะ", 0,   646, C.Pink,   WHITE },
    { "DNUKE",      "☢️ นิวเคลียร์เห็ดยักษ์", 0.5, 646, C.Amber,  C.Bg },
    { "GUARD",]])
swap('    if State.PermanentVoidCloak or State.HardClaim then',
    '    if (State.PermanentVoidCloak or State.HardClaim) and not (_G.__NDSBlockAutoCloak and _G.__NDSBlockAutoCloak()) then')
swap('if Players:GetPlayerFromCharacter(m) then return true end',
    'if Players:GetPlayerFromCharacter(m) or m == _G.__NDSRealChar or m.Name == "__NDS_real" then return true end')
swap('if cam and (not State.SpectateTarget) and CloakSavedCamCF then',
    'if cam and (not State.SpectateTarget) and (not _G.__NDSCamActive) and CloakSavedCamCF then')
swap('    if State.Mode == "CAGE" then',
    '    if Fx.helpModes and Fx.helpModes[State.Mode] then return end\n    if State.Mode == "CAGE" then')
swap('    card.MouseButton1Click:Connect(function() setState(not st, false) end)',
    [[    Fx.switches = Fx.switches or {}
    local swEntry = { title = title, card = card, setState = setState, get = function() return st end, onChange = {} }
    Fx.switches[#Fx.switches + 1] = swEntry
    local origSetState = setState
    setState = function(nv, silent)
        origSetState(nv, silent)
        for _, fn in ipairs(swEntry.onChange) do pcall(fn, st) end
    end
    swEntry.setState = setState
    card.MouseButton1Click:Connect(function() setState(not st, false) end)]])
swap('local function pickRandomNextTarget(leaving)',
    'local function pickRandomNextTarget(leaving)\n    if Fx.pickTargetSafe then return Fx.pickTargetSafe(leaving) end')
swap('    local q = string.lower(State.PlayerFilter or "")\n    for _, plr in ipairs(Players:GetPlayers()) do',
    '    local q = string.lower(State.PlayerFilter or "")\n    for _, plr in ipairs(Fx.getSortedPlayers and Fx.getSortedPlayers() or Players:GetPlayers()) do')
swap('                row.Text = (isSel and "★ " or "") .. (Fx.where and Fx.where(plr) or "") .. disp',
    '                row.Text = (isSel and "★ " or "") .. (Fx.where and Fx.where(plr) or "") .. disp\n                row.TextXAlignment = Enum.TextXAlignment.Left\n                addPad(row, 0, 0, 10, 10)')
swap('    local text = string.format(" %s | %s%s", modeTxt, focusName, extra and (" (" .. extra .. ")") or "")',
    [[    if extra then
        Fx.statusNote, Fx.statusNoteUntil = extra, os.clock() + 2.5
    elseif Fx.statusNoteUntil and os.clock() < Fx.statusNoteUntil then
        extra = Fx.statusNote
    else
        Fx.statusNote = nil
    end
    local text = string.format(" %s | %s%s", modeTxt, focusName, extra and (" (" .. extra .. ")") or "")]])
swap('    StatusLbl.Text = text',
    [[    if Fx.helpStatus and active and Fx.helpModes and Fx.helpModes[State.Mode] then
        text = text .. "\n " .. Fx.helpStatus
    end
    StatusLbl.Text = text]])
src = src .. "\n" .. _G.__NDSCam .. "\n" .. _G.__NDSHelp .. "\n" .. _G.__NDSInvis .. "\n" .. _G.__NDSRound .. "\n" .. _G.__NDSTp .. "\n" .. _G.__NDSCleanUI
]==]
patch = patch:sub(1, at - 1) .. add .. patch:sub(at)
assert(loadstring(patch))()
