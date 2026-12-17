-- NDS Hub · Clean Edition (ไฟล์เดียว · Roblox Luau · Delta)
-- รวม:
--   1) จบรอบกลับหอปกติ (ไม่ดึงลงใต้ดิน) + เข้ากันได้กับโหมดหายตัว
--   2) เป้าตาย / กลับหอ -> สุ่มเป้าใหม่เฉพาะคนในแมพ (ไม่สุ่มคนบนหอ)
--   3) เมนู UI ใหม่ จัดหมวดกะทัดรัด สะอาดตา ใช้ง่าย ไม่รก
--   4) กล้องออโต้ + โหมดช่วยคน + หายตัว + วาปจุดมาร์ค
--   5) [v14] ปุ่ม 🎲 สุ่มภัยพิบัติ (สุ่มจริงจากทุกภัยพิบัติของสคริปต์ ไม่ตามแมพ) + ป้ายบอกภัยพิบัติรอบนี้
--   6) [v15] เริ่มรอบใหม่/เข้าแมพ ไม่เปิดโหมดภัยพิบัติ/รูปทรงรอบก่อนให้เอง (ต้องกดเปิดเอง)
--   7) [v16] ปุ่ม ☠️ โหมดฆ่า ใหญ่ๆ เด่นๆ บนสุดของแท็บ 🎮 คุมหลัก
--   8) [v17] ป้ายภัยพิบัติขึ้นตลอด (แม้ไม่เปิดโหมด) + โหมดสุ่มโชว์ "ต่อไป (รอบหน้า)"
--   9) [v18] อัปเกรดคิรินยักษ์+คัดขนาด/รูปทรงเศษลงอวัยวะ + อุกกาบาตอัดแน่นไม่กลวง ตกเร็วเท่าคิริน ระเบิดกว้างและทำลายล้างขั้นสุด
--  10) [v18.1] แก้บั๊กคิรินไม่ขึ้นร่าง (ย้ายประกาศ sides ขึ้นก่อน prepareKirinFrame) + ปรับมุมเชื่อมเฟส soar->aim ให้เนียน
--  11) [v18.2] อัปเกรดทอร์นาโดใหญ่ตามจำนวนเศษ+หมุนไวดุดัน & ภูเขาไฟยักษ์ 6 ชั้น + ลูกไฟล็อคเป้า/ระเบิดพื้น/คลื่นลาวากวาดเกาะ
--  12) [v19] Dual-Anchor หายตัว+คุมเศษต่อเนื่อง (ตัวปลอมเดินอิสระ ตัวจริงเกาะกองเศษ) + Event-Driven LoosePool + Smart ESP + Anti-Sleep
--      + แก้บั๊ก SKYRAFT/DKIRIN/DVOLCANO/DMETEOR/collectVictims + หน้า UI Dashboard ใหม่กะทัดรัดไม่รก (Bottom Nav + ลิ้นชักตั้งค่า)
--  13) [v20] เปลี่ยนอุกกาบาตเป็น 🌑 คาถาจิบาคุเท็นเซ 6 เฟส (แกนหลุมดำขึ้นฟ้า -> แรงดึงดูดเกลียวดูดพิภพ -> บีบอัดดวงจันทร์ -> พุ่งถล่ม -> มหาวิบัติ 3 คลื่น)
--      + อัปเกรด ⚡ มังกรสายฟ้าคิริน v2 (เมฆอัสนี 2 ชั้น+ฟ้าแลบเตือน, เขากิเลนแตกกิ่ง+เขี้ยวคำราม, ลำตัวเกลียว 6 เหลี่ยม, เส้นทางเลื้อยพุ่ง 3 มิติต่อเนื่อง + เสาฟ้าผ่าเชื่อมฟ้าดิน)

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

    local function isPartGrounded(p)
        return p:IsGrounded()
    end

    -- จางเศษที่หลุด + ของที่บังระหว่างกล้องกับจุดที่มอง
    local function updateFade(cam, look)
        if os.clock() - lastScan > 1.5 then
            lastScan = os.clock()
            loose = {}
            local pool = (Fx.getLoosePool and Fx.getLoosePool()) or workspace:GetDescendants()
            for i = 1, #pool do
                local p = pool[i]
                if p and p.Parent and p:IsA("BasePart") and not p.Anchored and not isPlayerPart(p) then
                    if Controlled[p] or p:FindFirstChild("__NDS_Align") then
                        loose[#loose + 1] = p
                    else
                        local ok, grounded = pcall(isPartGrounded, p)
                        if not (ok and grounded) then
                            loose[#loose + 1] = p
                        end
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
        local dualFree = (_G.__NDSRealChar and _G.__NDSRealChar.Parent) ~= nil
        local want = enabled and CloakActive and (not State.SpectateTarget) and (not dualFree)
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
        dtornado    = { count = 180, min = 1.0, max = 36 },
        dmeteor     = { count = 220, min = 1.0, max = 38 },
        dvolcano    = { count = 200, min = 1.0, max = 36 },
        dlightning  = { count = 58, min = 1,   max = 16 },
        dtsunami    = { count = 58, min = 1.5, max = 16 },
        dblizzard   = { count = 56, min = 1,   max = 15 },
        dearthquake = { count = 54, min = 1.5, max = 18 },
        dufo        = { count = 58, min = 1,   max = 15 },
        dblackhole  = { count = 62, min = 1,   max = 16 },
        dtentacle   = { count = 60,  min = 1,   max = 15 },
        dnuke       = { count = 110, min = 1.5, max = 28 },
        dkirin      = { count = 170, min = 1.0, max = 36 },
        dfirework   = { count = 200, min = 1.0, max = 32 },
        dhalo       = { count = 28,  min = 1,   max = 12 },
    }
    local fixOn = CFG.get("fix", true)
    local disLethal = CFG.get("disLethal", true)
    local meteorMinParts = math.clamp(math.floor(tonumber(CFG.get("meteorMin", 35)) or 35), 5, 200)
    local huntMinParts = math.clamp(math.floor(tonumber(CFG.get("huntMin", 25)) or 25), 5, 100)
    local raftSpan = math.clamp(math.floor(tonumber(CFG.get("raftSpan", 180)) or 180), 0, 400)
    local fwMinParts = math.clamp(math.floor(tonumber(CFG.get("fwMin", 45)) or 45), 5, 200)

    local SPEED, CSPEED, PSPEED, DSPEED, MSPEED, SOFT, TAU = 14, 30, 85, 65, 160, 5, math.pi * 2
    local RISE, DOWN, HIGH = 2, 2, 25
    local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
    local MODES = {
        HAUTO = "auto", HDOME = "dome", HRING = "ring", HCAGE = "cage", HLIFT = "lift", HHEART = "heart",
        PHOENIX = "phoenix", SKYRAFT = "skyraft",
        DAUTO = "dauto", DTORNADO = "dtornado", DMETEOR = "dmeteor", DVOLCANO = "dvolcano",
        DLIGHTNING = "dlightning", DTSUNAMI = "dtsunami", DBLIZZARD = "dblizzard", DEQUAKE = "dearthquake",
        DUFO = "dufo", DBLACKHOLE = "dblackhole", DTENTACLE = "dtentacle", DNUKE = "dnuke", DKIRIN = "dkirin", DFIREWORK = "dfirework", DRANDOM = "drandom",
    }
    local IS_DISASTER = {
        dtornado = true, dmeteor = true, dvolcano = true, dlightning = true,
        dtsunami = true, dblizzard = true, dearthquake = true, dhalo = true,
        dufo = true, dblackhole = true, dtentacle = true, dnuke = true, dkirin = true, dfirework = true,
    }
    local NAMES = {
        dome = "ร่ม", ring = "กำแพง", cage = "กรงขังล็อคจุด", lift = "แท่นยก", heart = "หัวใจ", halo = "วงรอภัย",
        phoenix = "ฟีนิกซ์บินรอบเกาะ", skyraft = "แพแผ่นยักษ์บนฟ้า",
        dtornado = "ทอร์นาโดเดินแมพ", dmeteor = "คาถาจิบาคุเท็นเซ (ดาราสวรรค์)", dvolcano = "ภูเขาไฟกระจายแมพ",
        dlightning = "สายฟ้าสุ่มผ่า", dtsunami = "สึนามิกวาดตรง", dblizzard = "พายุหิมะทั้งแมพ",
        dearthquake = "แผ่นดินไหวทั้งแมพ", dhalo = "วงรอภัยทั้งแมพ",
        dufo = "เอเลี่ยนบุกแมพ", dblackhole = "หลุมดำกลืนแมพ",
        dtentacle = "หนวดยักษ์บุกเกาะ", dnuke = "นิวเคลียร์เห็ดยักษ์", dkirin = "มังกรสายฟ้าคิริน (อัสนีบาต)", dfirework = "พลุยักษ์ทั้งแมพ",
    }
    -- ===== 🎲 สุ่มภัยพิบัติจริง + ป้ายบอกภัยพิบัติรอบนี้ (เก็บใน Fx.rnd ไม่เพิ่มตัวแปร local ระดับบน) =====
    Fx.rnd = {}
    do
        local R = Fx.rnd
        R.pool = {
            "dtornado", "dmeteor", "dvolcano", "dlightning", "dtsunami", "dblizzard", "dearthquake",
            "dufo", "dblackhole", "dtentacle", "dnuke", "dkirin", "dfirework",
        }
        R.rng = Random.new(math.floor(os.clock() * 1000) + os.time() * 7919)
        R.on, R.kind, R.seen, R.at, R.key = false, nil, nil, 0, nil

        R.pick = function() return R.pool[R.rng:NextInteger(1, #R.pool)] end
        -- ขึ้นรอบใหม่: ใช้ตัวที่โชว์ไว้ว่า "ต่อไป" แล้วสุ่มตัวถัดไปเตรียมไว้
        R.roll = function()
            R.kind = R.nextKind or R.pick()
            R.nextKind = R.pick()
            R.at = os.clock()
            R.key = nil
            return R.kind
        end
        -- ปุ่มสุ่มใหม่: เปลี่ยนเฉพาะตัวปัจจุบัน ไม่แตะตัว "ต่อไป"
        R.reroll = function()
            R.kind = R.pick()
            R.at = os.clock()
            R.key = nil
            return R.kind
        end
        R.nameOf = function(k) return NAMES[k] or tostring(k) end

        local MAP_TH = {
            { "tornado", "ทอร์นาโด" }, { "earthquake", "แผ่นดินไหว" }, { "tsunami", "สึนามิ" },
            { "flood", "น้ำท่วม" }, { "meteor", "ฝนอุกกาบาต" }, { "volcan", "ภูเขาไฟระเบิด" },
            { "acid", "ฝนกรด" }, { "blizzard", "พายุหิมะ" }, { "thunder", "พายุฟ้าผ่า" },
            { "lightning", "ฟ้าผ่า" }, { "sand", "พายุทราย" }, { "virus", "ไวรัส" }, { "fire", "ไฟป่า" },
        }
        R.mapThai = function(name)
            if not name then return nil end
            local low = name:lower()
            for _, e in ipairs(MAP_TH) do
                if low:find(e[1], 1, true) then return e[2] end
            end
            return nil
        end

        R.hideBanner = function()
            R.key = nil
            if R.gui and R.gui.Enabled then R.gui.Enabled = false end
        end

        R.setBanner = function(text, accent)
            if R.key == text and R.gui and R.gui.Parent then
                if not R.gui.Enabled then R.gui.Enabled = true end
                return
            end
            R.key = text
            if not (R.gui and R.gui.Parent) then
                if _G.__NDSBannerGui then pcall(function() _G.__NDSBannerGui:Destroy() end) end
                local parent
                local okH, hui = pcall(function() return gethui and gethui() end)
                if okH and typeof(hui) == "Instance" then parent = hui end
                if not parent then
                    local okC, cg = pcall(function() return game:GetService("CoreGui") end)
                    if okC and typeof(cg) == "Instance" then parent = cg end
                end
                parent = parent or LocalPlayer:FindFirstChildOfClass("PlayerGui")
                if not parent then return end
                local gui = Instance.new("ScreenGui")
                gui.Name = "NDS_DisasterBanner"
                gui.ResetOnSpawn = false
                gui.IgnoreGuiInset = true
                gui.DisplayOrder = 50
                local lbl = Instance.new("TextLabel")
                lbl.Name = "Text"
                lbl.AnchorPoint = Vector2.new(0.5, 0)
                lbl.Position = UDim2.new(0.5, 0, 0, 42)
                lbl.Size = UDim2.new(0, 290, 0, 44)
                lbl.BackgroundColor3 = Color3.fromRGB(14, 16, 24)
                lbl.BackgroundTransparency = 0.18
                lbl.TextColor3 = Color3.new(1, 1, 1)
                lbl.Font = Enum.Font.GothamBold
                lbl.TextSize = 13
                lbl.TextWrapped = true
                lbl.Parent = gui
                local cr = Instance.new("UICorner")
                cr.CornerRadius = UDim.new(0, 10)
                cr.Parent = lbl
                local st = Instance.new("UIStroke")
                st.Thickness = 1.5
                st.Parent = lbl
                gui.Parent = parent
                R.gui, R.lbl, R.stroke = gui, lbl, st
                _G.__NDSBannerGui = gui
            end
            R.gui.Enabled = true
            R.lbl.Text = text
            local _, nl = text:gsub("\n", "")
            R.lbl.Size = UDim2.new(0, 290, 0, 14 + 17 * (nl + 1))
            if accent then R.stroke.Color = accent end
        end

        R.mapBanner = function(name)
            if not name then R.hideBanner() return end
            local th = R.mapThai(name)
            R.setBanner("🌋 ภัยพิบัติรอบนี้ → " .. (th or name) .. (th and (" (" .. name .. ")") or ""), Color3.fromRGB(255, 120, 90))
        end

        R.destroy = function()
            R.on, R.kind, R.nextKind, R.key = false, nil, nil, nil
            if R.gui then pcall(function() R.gui:Destroy() end) end
            if _G.__NDSBannerGui then pcall(function() _G.__NDSBannerGui:Destroy() end); _G.__NDSBannerGui = nil end
            R.gui, R.lbl, R.stroke = nil, nil, nil
        end
    end

    local TRAIL_COLORS = {
        cage        = ColorSequence.new(Color3.fromRGB(255, 200, 75),  Color3.fromRGB(255, 110, 60)),
        phoenix     = ColorSequence.new(Color3.fromRGB(255, 225, 90),  Color3.fromRGB(255, 65, 35)),
        skyraft     = ColorSequence.new(Color3.fromRGB(115, 225, 255), Color3.fromRGB(230, 245, 255)),
        dtornado    = ColorSequence.new(Color3.fromRGB(100, 235, 255), Color3.fromRGB(175, 130, 255)),
        dmeteor     = ColorSequence.new(Color3.fromRGB(155, 85, 255),  Color3.fromRGB(255, 95, 35)),
        dvolcano    = ColorSequence.new(Color3.fromRGB(255, 190, 60),  Color3.fromRGB(245, 65, 40)),
        dlightning  = ColorSequence.new(Color3.fromRGB(255, 240, 120), Color3.fromRGB(80, 220, 255)),
        dtsunami    = ColorSequence.new(Color3.fromRGB(50, 165, 255),  Color3.fromRGB(185, 245, 255)),
        dblizzard   = ColorSequence.new(Color3.fromRGB(235, 248, 255), Color3.fromRGB(110, 220, 255)),
        dearthquake = ColorSequence.new(Color3.fromRGB(255, 185, 80),  Color3.fromRGB(85, 225, 155)),
        dufo        = ColorSequence.new(Color3.fromRGB(110, 255, 135), Color3.fromRGB(40, 235, 255)),
        dblackhole  = ColorSequence.new(Color3.fromRGB(170, 70, 255),  Color3.fromRGB(255, 165, 60)),
        dtentacle   = ColorSequence.new(Color3.fromRGB(235, 65, 175),  Color3.fromRGB(45, 215, 210)),
        dnuke       = ColorSequence.new(Color3.fromRGB(255, 245, 140), Color3.fromRGB(255, 85, 35)),
        dkirin      = ColorSequence.new(Color3.fromRGB(85, 225, 255),  Color3.fromRGB(240, 250, 255)),
        dfirework   = ColorSequence.new(Color3.fromRGB(255, 110, 210), Color3.fromRGB(255, 235, 110)),
    }
    local DEFAULT_TRAIL = ColorSequence.new(Color3.fromRGB(120, 230, 255), Color3.fromRGB(200, 140, 255))
    local slots, circle = {}, {}
    local seq, partyUntil, lastDisaster, shown, anchorFor = 0, 0, nil, nil, nil
    local spot, gatherAt, riseAt, height, lastStep = nil, 0, nil, 0, os.clock()
    local cageSpot, cageLocked, cageInsideAt, cageEscapeAt = nil, false, nil, nil
    local disTarget, huntSpot, huntFormed, huntWaitAt = nil, nil, false, nil
    local mPhase, mStart, mEp, mReadyAt, mReadyCnt, mCoreCnt = "orb", 0, 0, nil, 0, 0
    local mMaxN, mGrowAt, mFallSpin, mBurstSpin, mFallStartY, mHasImp, mImpOff = 0, 0, 0, 0, 152.0, false, Vector3.zero
    local mRayParams, mLandCache, mGroundOffY, mImpactAt = nil, {}, 0, nil
    local kPhase, kStart, kEp, kReadyAt, kReadyCnt, kCoreCnt = "clouds", 0, 0, nil, 0, 0
    local kMaxN, kGrowAt, kHasImp, kImpOff, kLandCache, kGroundOffY, kGroundAt, kImpactAt = 0, 0, false, Vector3.zero, {}, 0, 0, nil
    local kTargetPlr, kMorphStart, kAimAngle, kAimFlyT = nil, 0, 0, 0
    local kRayBudget, trailCount, MAX_TRAILS = 10, 0, 48
    local K_SPINE_N = 40
    local kSpinePos, kSpineTan, kSpineRight, kSpineUp = {}, {}, {}, {}
    local kF = {}
    local fwPhase, fwStart, fwEp, fwReadyAt, fwReadyCnt, fwCoreCnt = "gather", 0, 0, nil, 0, 0
    local fwMaxN, fwGrowAt, fwSpin0 = 0, 0, 0
    local raftSlots, raftW, raftL = {}, 0, 0
    local perf = { vicAt = 0, vicCache = {}, mRayAt = 0, raftSpan = -1, raftN = -1, raftParts = {} }
    local lastText = nil

    Fx.getMeteorMin = function() return meteorMinParts end
    Fx.setMeteorMin = function(v)
        meteorMinParts = math.clamp(math.floor((tonumber(v) or 35) + 0.5), 5, 200)
        CFG.set("meteorMin", meteorMinParts)
    end
    Fx.getHuntMin = function() return huntMinParts end
    Fx.setHuntMin = function(v)
        huntMinParts = math.clamp(math.floor((tonumber(v) or 25) + 0.5), 5, 100)
        CFG.set("huntMin", huntMinParts)
    end
    Fx.getRaftSpan = function() return raftSpan end
    Fx.setRaftSpan = function(v)
        raftSpan = math.clamp(math.floor((tonumber(v) or 180) + 0.5), 0, 400)
        CFG.set("raftSpan", raftSpan)
    end
    Fx.getFwMin = function() return fwMinParts end
    Fx.setFwMin = function(v)
        fwMinParts = math.clamp(math.floor((tonumber(v) or 45) + 0.5), 5, 200)
        CFG.set("fwMin", fwMinParts)
    end

    local function collectVictims()
        local now = os.clock()
        if now - perf.vicAt >= 0.10 then
            perf.vicAt = now
            local raw = {}
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer then
                    local ch = plr.Character
                    local r = getCharRootPart(ch)
                    local h = ch and ch:FindFirstChildOfClass("Humanoid")
                    if r and h and h.Health > 0 then
                        local ok = Fx.isInMap and Fx.isInMap(plr) or (ch:FindFirstChild("SurvivalTag") ~= nil)
                        if ok then
                            raw[#raw + 1] = { plr = plr, root = r, hum = h }
                        end
                    end
                end
            end
            perf.vicCache = raw
        end
        local out = {}
        local raw = perf.vicCache
        for i = 1, #raw do
            local e = raw[i]
            local r, h = e.root, e.hum
            if r and r.Parent and h and h.Parent and h.Health > 0 then
                out[#out + 1] = { plr = e.plr, root = r, pos = r.Position, vel = r.AssemblyLinearVelocity }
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
        local outerN = (n > 28) and math.ceil(n * 0.78) or n
        return outerN, math.max(n - outerN, 0)
    end

    local function buildMeteorRayParams(reuse)
        local now = os.clock()
        if reuse and mRayParams and (now - perf.mRayAt) < 0.6 then
            return mRayParams
        end
        local exclude = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Character then exclude[#exclude + 1] = plr.Character end
        end
        if _G.__NDSRealChar and _G.__NDSRealChar.Parent then
            exclude[#exclude + 1] = _G.__NDSRealChar
        end
        for p in pairs(Controlled) do
            exclude[#exclude + 1] = p
        end
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.IgnoreWater = true
        rp.FilterDescendantsInstances = exclude
        mRayParams = rp
        perf.mRayAt = now
        return rp
    end

    local function probeGroundSurfaceY(mapPos, ox, oz)
        local exclude = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Character then exclude[#exclude + 1] = plr.Character end
        end
        if _G.__NDSRealChar and _G.__NDSRealChar.Parent then
            exclude[#exclude + 1] = _G.__NDSRealChar
        end
        for p in pairs(Controlled) do
            exclude[#exclude + 1] = p
        end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.IgnoreWater = true
        local origin = Vector3.new(mapPos.X + ox, mapPos.Y + 180, mapPos.Z + oz)
        local bestY = nil
        for _ = 1, 24 do
            params.FilterDescendantsInstances = exclude
            local res = workspace:Raycast(origin, Vector3.new(0, -340, 0), params)
            if not res then break end
            local hit = res.Instance
            exclude[#exclude + 1] = hit
            if hit == workspace.Terrain then
                bestY = bestY and math.min(bestY, res.Position.Y) or res.Position.Y
                break
            end
            if hit:IsA("BasePart") and hit.Anchored and hit.CanCollide then
                bestY = bestY and math.min(bestY, res.Position.Y) or res.Position.Y
                if hit.Size.Y >= 8 then break end
            end
        end
        if bestY and bestY > mapPos.Y - 35 then
            return bestY
        end
        return mapPos.Y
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

    local function safeUnit(v, fallback)
        local m = v.Magnitude
        if m > 1e-4 and m == m then
            return v / m
        end
        return fallback or X
    end

    local function orient(size, longDir, midDir, thinDir)
        local sx, sy, sz = size.X, size.Y, size.Z
        local c1, c2, c3, l1, l2
        if sx >= sy and sx >= sz then
            l1 = sx
            if sy >= sz then
                l2 = sy
                c1, c2, c3 = longDir, midDir, thinDir
                if c1:Cross(c2):Dot(c3) < 0 then c2 = -c2 end
            else
                l2 = sz
                c1, c2, c3 = longDir, thinDir, midDir
                if c1:Cross(c2):Dot(c3) < 0 then c3 = -c3 end
            end
        elseif sy >= sx and sy >= sz then
            l1 = sy
            if sx >= sz then
                l2 = sx
                c1, c2, c3 = midDir, longDir, thinDir
                if c1:Cross(c2):Dot(c3) < 0 then c1 = -c1 end
            else
                l2 = sz
                c1, c2, c3 = thinDir, longDir, midDir
                if c1:Cross(c2):Dot(c3) < 0 then c3 = -c3 end
            end
        else
            l1 = sz
            if sx >= sy then
                l2 = sx
                c1, c2, c3 = midDir, thinDir, longDir
                if c1:Cross(c2):Dot(c3) < 0 then c1 = -c1 end
            else
                l2 = sy
                c1, c2, c3 = thinDir, midDir, longDir
                if c1:Cross(c2):Dot(c3) < 0 then c2 = -c2 end
            end
        end
        return CFrame.fromMatrix(Vector3.zero, c1, c2, c3), l1, l2
    end

    local function orientAlong(size, fwd)
        local dir = safeUnit(fwd, X)
        local ref = math.abs(dir.Y) < 0.92 and Y or X
        local right = safeUnit(dir:Cross(ref), Z)
        local upN = safeUnit(right:Cross(dir), Y)
        return orient(size, dir, right, upN)
    end

    local function sampleKirinSpine(u)
        local cu = math.clamp(u, 0, 1) * K_SPINE_N
        local idx = math.floor(cu)
        local frac = cu - idx
        if idx >= K_SPINE_N then
            return kSpinePos[K_SPINE_N], kSpineTan[K_SPINE_N], kSpineRight[K_SPINE_N], kSpineUp[K_SPINE_N]
        end
        local p = kSpinePos[idx]:Lerp(kSpinePos[idx + 1], frac)
        local t = safeUnit(kSpineTan[idx]:Lerp(kSpineTan[idx + 1], frac), X)
        local r = safeUnit(kSpineRight[idx]:Lerp(kSpineRight[idx + 1], frac), Z)
        local up = safeUnit(kSpineUp[idx]:Lerp(kSpineUp[idx + 1], frac), Y)
        return p, t, r, up
    end

    local function sides(size)
        local a, b, c = size.X, size.Y, size.Z
        if a < b then a, b = b, a end
        if b < c then b, c = c, b end
        if a < b then a, b = b, a end
        return a, b, c
    end

    local function prepareKirinFrame(picked, t)
        local n = #picked
        kF.n = n
        local sc = math.clamp(0.75 + math.sqrt(math.max(n, 8)) * 0.15, 1.10, 2.60)
        kF.sc = sc
        local ang = Fx.hash01(kEp * 19.7 + 2.3) * TAU
        local rad = Fx.hash01(kEp * 31.3 + 6.1) * 24.0
        local ix0, iz0 = math.cos(ang) * rad, math.sin(ang) * rad
        kF.ix0, kF.iz0 = ix0, iz0
        kF.ix = (kHasImp and (kPhase == "aim" or kPhase == "strike" or kPhase == "shockwave" or kPhase == "rest")) and kImpOff.X or ix0
        kF.iz = (kHasImp and (kPhase == "aim" or kPhase == "strike" or kPhase == "shockwave" or kPhase == "rest")) and kImpOff.Z or iz0
        kF.impY = ((kPhase ~= "clouds" and kPhase ~= "morph" and kPhase ~= "soar") and kGroundOffY or 0) + 1.5
        kF.cloudSc = math.clamp(sc * 0.85, 0.95, 2.15)
        if kPhase == "clouds" or kPhase == "shockwave" or kPhase == "rest" then return end

        -- แบ่งสัดส่วนอวัยวะมังกรญี่ปุ่น
        local bodyN, headN, tailN, legN, maneRidgeN, hwN = 0, 0, 0, 0, 0, 0
        if n < 10 then
            headN = math.min(3, math.max(1, math.floor(n * 0.35)))
            bodyN = n - headN
        else
            bodyN = math.max(5, math.floor(n * 0.40 + 0.5))
            local rem = n - bodyN
            headN = math.min(rem, math.max(4, math.floor(n * 0.16 + 0.5)))
            rem = rem - headN
            tailN = math.min(rem, math.max(3, math.floor(n * 0.11 + 0.5)))
            rem = rem - tailN
            hwN = math.min(rem, (n >= 14) and math.max(4, math.floor(n * 0.13 + 0.5)) or 2)
            if hwN % 2 == 1 and hwN > 1 then hwN = hwN - 1 end
            rem = rem - hwN
            legN = (rem >= 4 and n >= 18) and math.min(rem, math.max(4, math.floor(n * 0.11 + 0.5))) or 0
            rem = rem - legN
            maneRidgeN = rem
        end
        local hornN = (hwN >= 2) and math.min(hwN, math.max(2, math.floor(hwN * 0.5 / 2) * 2)) or hwN
        local whiskN = hwN - hornN

        kF.bodyN, kF.headN, kF.tailN, kF.legN, kF.maneRidgeN, kF.hwN = bodyN, headN, tailN, legN, maneRidgeN, hwN
        kF.hornN, kF.whiskN = hornN, whiskN
        kF.c1 = bodyN
        kF.c2 = bodyN + headN
        kF.c3 = kF.c2 + tailN
        kF.c4 = kF.c3 + legN
        kF.c5 = kF.c4 + maneRidgeN

        -- คัดและเรียงชิ้นส่วนตามขนาด + ความเรียวลงแต่ละอวัยวะ (คำนวณใหม่เฉพาะตอนรายการเศษเปลี่ยน)
        local sameParts = (kF.lastN == n) and (kF.map ~= nil)
        if sameParts then
            local lp = kF.lastParts
            for idx = 1, n do
                if lp[idx] ~= picked[idx] then sameParts = false break end
            end
        end
        if not sameParts then
            local info = {}
            local lp = {}
            for idx = 1, n do
                local p = picked[idx]
                lp[idx] = p
                local l, m, th = sides(p.Size)
                info[idx] = {
                    long = l,
                    mid = m,
                    thin = th,
                    ar = l * m,
                    vol = l * m * th,
                    slender = l / math.max(m, 0.25),
                }
            end
            local used = {}
            local map = {}

            local function takeBest(cnt, scoreFn)
                local cand = {}
                for idx = 1, n do
                    if not used[idx] then
                        cand[#cand + 1] = { i = idx, s = scoreFn(info[idx]) }
                    end
                end
                table.sort(cand, function(a, b)
                    if a.s ~= b.s then return a.s > b.s end
                    return a.i < b.i
                end)
                local out = {}
                local lim = math.min(cnt, #cand)
                for k = 1, lim do
                    local bi = cand[k].i
                    used[bi] = true
                    out[k] = bi
                end
                table.sort(out, function(a, b)
                    if info[a].ar ~= info[b].ar then return info[a].ar > info[b].ar end
                    return a < b
                end)
                return out
            end

            local function assignRange(pool, startSlot)
                for k = 1, #pool do
                    map[pool[k]] = startSlot + k - 1
                end
            end

            -- 1) หนวด: เล็กและบางที่สุด (ไม่เอาแผ่นใหญ่มาบังหน้า)
            if whiskN > 0 then
                local pool = takeBest(whiskN, function(d)
                    return -d.ar * 2.0 - d.long * 2.0 - d.mid * 5.0 + math.min(d.slender, 3.0) * 1.5
                end)
                assignRange(pool, kF.c5 + hornN + 1)
            end

            -- 2) เขาคู่: เล็ก-กลางที่เรียวยาว (โคนหนา -> ปลายแหลม)
            if hornN > 0 then
                local pool = takeBest(hornN, function(d)
                    return math.min(d.slender, 5.0) * 12.0 - d.mid * 5.0 - math.abs(d.long - 7.0) * 1.5 - d.ar * 0.25
                end)
                assignRange(pool, kF.c5 + 1)
            end

            -- 3) ลำตัวหลัก: ใหญ่และหนาสุด (อกใหญ่ -> เอวเรียว)
            if bodyN > 0 then
                local pool = takeBest(bodyN, function(d)
                    return d.ar + d.vol * 0.15
                end)
                assignRange(pool, 1)
            end

            -- 4) หัวและขากรรไกร: ใหญ่รองลงมา เน้นทรงตันเป็นกะโหลก
            if headN > 0 then
                local pool = takeBest(headN, function(d)
                    return d.ar - math.max(0, d.slender - 2.8) * 6.0
                end)
                assignRange(pool, kF.c1 + 1)
            end

            -- 5) 4 ขา + กรงเล็บ: ชิ้นกลาง-เรียว (ต้นขาใหญ่ -> กรงเล็บเล็ก สมมาตรซ้าย-ขวา)
            if legN > 0 then
                local pool = takeBest(legN, function(d)
                    return math.min(d.slender, 4.5) * 10.0 - math.abs(d.ar - 22.0) * 0.4
                end)
                assignRange(pool, kF.c3 + 1)
            end

            -- 6) หาง + พู่ปลายหาง: กลาง-เล็ก (โคนหางใหญ่ -> ปลายหางและพู่เล็ก)
            if tailN > 0 then
                local pool = takeBest(tailN, function(d)
                    return d.ar * 0.5 + math.min(d.slender, 4.0) * 5.0
                end)
                assignRange(pool, kF.c2 + 1)
            end

            -- 7) แผงคอฟู + ครีบสันหลัง: เศษที่เหลือเรียงจากกลางลงเล็ก
            if maneRidgeN > 0 then
                local remPool = {}
                for idx = 1, n do
                    if not used[idx] then remPool[#remPool + 1] = idx end
                end
                table.sort(remPool, function(a, b)
                    if info[a].ar ~= info[b].ar then return info[a].ar > info[b].ar end
                    return a < b
                end)
                assignRange(remPool, kF.c4 + 1)
            end

            kF.map = map
            kF.lastParts = lp
            kF.lastN = n
        end

        local aimU = (kPhase == "aim") and math.clamp((t - kStart) / 1.05, 0, 1) or ((kPhase == "strike") and 1 or 0)
        local aimE = aimU * aimU * (3 - 2 * aimU)
        local strikeU = (kPhase == "strike") and math.clamp((t - kStart) / 1.22, 0, 1) or 0
        local jawSnap = (kPhase == "strike" and strikeU > 0.68) and (1 - math.clamp((strikeU - 0.68) / 0.24, 0, 0.88)) or 1
        kF.aimU, kF.strikeU = aimU, strikeU
        kF.diveTuck = (kPhase == "strike") and 1 or (aimU * 0.45)
        kF.aimSpread = (kPhase == "aim") and math.sin(aimU * math.pi * 0.75) or 0
        kF.jawOpen = (2.8 + aimE * 4.5 + math.sin(t * 6.0) * 0.5) * jawSnap * sc

        local flyT, headAngle
        if kPhase == "aim" then
            flyT = kAimFlyT + (t - kStart)
            headAngle = kAimAngle + 0.16 * aimE
        elseif kPhase == "strike" then
            flyT = kAimFlyT + 1.05
            headAngle = kAimAngle + 0.16
        else
            flyT = math.max(0, t - (kMorphStart or t))
            headAngle = flyT * 0.56 + kEp * 1.7
        end
        kF.flyT = flyT
        local slitherT = flyT * 3.2
        local bodyLen = 72.0 + 50.0 * sc
        local orbitR = math.clamp(46.0 + 19.0 * sc, 56.0, 96.0)
        local arcSpan = math.clamp(bodyLen / orbitR, 1.28, 2.60)
        kF.bodyLen = bodyLen

        local dest = Vector3.new(kF.ix, kF.impY, kF.iz)
        local hWaveR0 = math.sin(-slitherT) * (6.2 * sc)
        local hSwoop0 = 84.0 + math.cos(headAngle) * 18.0 + math.sin(headAngle * 2.0 + 0.7) * 7.5
        local hWaveY0 = math.sin(-slitherT * 0.88 + 1.1) * (4.6 * sc) + 7.2 * sc
        local headOrbitPos = Vector3.new(math.cos(headAngle) * (orbitR + hWaveR0), hSwoop0 + hWaveY0, math.sin(headAngle) * (orbitR + hWaveR0))
        local aimDir = safeUnit(dest - headOrbitPos, Vector3.new(0, -1, 0))
        local aimRight = safeUnit(aimDir:Cross(math.abs(aimDir.Y) < 0.92 and Y or X), Z)
        local aimUp = safeUnit(aimRight:Cross(aimDir), Y)
        local pullBack = aimE * 16.0 * sc
        local diveHeadPos = headOrbitPos - aimDir * pullBack + Y * (aimE * 8.0 * sc)
        local diveDist = math.max((dest - diveHeadPos).Magnitude, 14.0)
        local coilSpan = bodyLen * 0.84
        local travel = (kPhase == "strike") and ((strikeU ^ 1.48) * (diveDist + coilSpan * 0.82)) or 0
        kF.dest, kF.aimDir, kF.aimRight, kF.aimUp = dest, aimDir, aimRight, aimUp
        kF.diveHeadPos, kF.diveDist, kF.travel = diveHeadPos, diveDist, travel

        -- คำนวณแนวกระดูกสันหลังมังกร 41 จุดแบบต่อเนื่อง 3 มิติ (โฉบต่ำ-สูง + เอียงตัวเลี้ยว + พุ่งเลื้อยต่อเนื่องหัวจรดหาง)
        for k = 0, K_SPINE_N do
            local u = k / K_SPINE_N
            if kPhase == "strike" then
                local sDist = travel - u * coilSpan
                if sDist <= 0 then
                    local remU = (-sDist) / math.max(coilSpan, 1)
                    local ramp = math.min(remU * 4.0, 1.0)
                    local coilR = math.sin(remU * 9.2 - slitherT * 1.15) * (6.5 + remU * 5.0) * sc * ramp
                    local coilU = (math.cos(remU * 7.4 - slitherT) * (5.2 + remU * 4.2) + math.sin(math.min(remU, 1) * math.pi) * 8.5) * sc * ramp
                    kSpinePos[k] = diveHeadPos - aimDir * (-sDist) + aimRight * coilR + aimUp * coilU
                elseif sDist < diveDist then
                    local dFrac = sDist / diveDist
                    local env = math.sin(dFrac * math.pi)
                    local wR = math.sin(dFrac * 13.0 - t * 23.0) * (4.4 * sc) * env
                    local wU = math.cos(dFrac * 11.0 - t * 19.0) * (3.4 * sc) * env
                    kSpinePos[k] = diveHeadPos + aimDir * sDist + aimRight * wR + aimUp * wU
                else
                    local over = sDist - diveDist
                    local gAng = headAngle + over * 0.085
                    local gRad = math.min(over * 0.58, 24.0 * sc)
                    kSpinePos[k] = Vector3.new(dest.X + math.cos(gAng) * gRad, dest.Y + math.min(over * 0.05, 1.8), dest.Z + math.sin(gAng) * gRad)
                end
            else
                local a = headAngle - u * arcSpan
                local wR = math.sin(u * 7.5 - slitherT) * (6.2 + u * 6.8) * sc
                local swoopY = 84.0 + math.cos(a) * 18.0 + math.sin(a * 2.0 + 0.7) * 7.5
                local wY = math.sin(u * 5.8 - slitherT * 0.88 + 1.1) * (4.6 + u * 5.0) * sc
                local neckLift = math.exp(-((u) / 0.16) ^ 2) * 7.2 * sc
                local r = orbitR + wR
                local orbP = Vector3.new(math.cos(a) * r, swoopY + wY + neckLift, math.sin(a) * r)

                if aimE > 0 then
                    local ramp = math.min(u * 4.0, 1.0)
                    local coilR = math.sin(u * 9.2 - slitherT * 1.15) * (6.5 + u * 5.0) * sc * ramp
                    local coilU = (math.cos(u * 7.4 - slitherT) * (5.2 + u * 4.2) + math.sin(u * math.pi) * 8.5) * sc * ramp
                    local aimCoilP = diveHeadPos - aimDir * (u * coilSpan) + aimRight * coilR + aimUp * coilU
                    kSpinePos[k] = orbP:Lerp(aimCoilP, aimE)
                else
                    kSpinePos[k] = orbP
                end
            end
        end

        for k = 0, K_SPINE_N do
            local prevP = kSpinePos[math.max(0, k - 1)]
            local nextP = kSpinePos[math.min(K_SPINE_N, k + 1)]
            local tan = safeUnit(prevP - nextP, aimDir)
            local ref = math.abs(tan.Y) < 0.92 and Y or X
            local rt0 = safeUnit(tan:Cross(ref), Z)
            local up0 = safeUnit(rt0:Cross(tan), Y)
            local u = k / K_SPINE_N
            local bank = (kPhase == "soar" or kPhase == "morph") and (math.sin(u * 5.2 - slitherT) * 0.28) or 0
            if bank ~= 0 then
                local cb, sb = math.cos(bank), math.sin(bank)
                local rt = safeUnit(rt0 * cb + up0 * sb, rt0)
                local up = safeUnit(rt:Cross(tan), up0)
                kSpineTan[k], kSpineRight[k], kSpineUp[k] = tan, rt, up
            else
                kSpineTan[k], kSpineRight[k], kSpineUp[k] = tan, rt0, up0
            end
        end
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
        elseif kind == "skyraft" then
            local off = raftSlots[i]
            if off then
                return off, orient(size, X, Z, Y)
            end
            return Vector3.new(0, 165.0, 0), orient(size, X, Z, Y)
        elseif kind == "dhalo" then
            local a = i / n * TAU + t * 0.25
            return Vector3.new(math.cos(a) * 42, 26 + math.sin(t * 1.6 + a * 3) * 2.2, math.sin(a) * 42),
                CFrame.Angles(0, math.pi / 2 - a, 0) * orient(size, X, Y, Z)
        elseif kind == "dtornado" then
            -- ทอร์นาโดใหญ่ตามจำนวนเศษ + หมุนไวดุดัน (เศษเล็กอยู่แกนล่าง เศษใหญ่อยู่กรวยบน)
            local u = (n - i + 0.5) / math.max(n, 1)
            local sc = math.clamp(0.55 + math.sqrt(math.max(n, 4)) * 0.14, 0.70, 2.55)
            local baseR = 3.0 * (0.7 + 0.3 * sc)
            local r = baseR + (u ^ 1.35) * (36.0 * sc)
            local y = -2.0 + (u ^ 1.18) * (54.0 * sc)
            local sway = (u ^ 1.6) * (6.0 * sc)
            local ox, oz = math.cos(t * 1.1) * sway, math.sin(t * 0.9) * sway
            local turns = 3.2 + sc * 1.1
            local a = u * TAU * turns + t * (4.6 - u * 1.6)
            return Vector3.new(ox + math.cos(a) * r, y, oz + math.sin(a) * r),
                CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(math.rad(24), 0, 0) * orient(size, X, Y, Z)
        elseif kind == "dmeteor" then
            -- 🌑 คาถาจิบาคุเท็นเซ (ดาราสวรรค์ระเบิดพิภพ 6 เฟส):
            -- 1) orb: ยิงแกนหลุมดำแรงดึงดูดสีดำหมุนเร็วขึ้นสู่ท้องฟ้า + แผ่นดินข้างล่างสั่นลอยตัว
            -- 2) pull: แรงดึงดูดดูดเศษจากพื้นเป็นสายเกลียว 3 แขนขึ้นไปพอกทับแกนหลุมดำเป็นดวงจันทร์หินยักษ์ + วงแหวนบริวารโคจร
            -- 3) compress: ประสานมือบีบอัดดวงจันทร์ยักษ์ให้แน่นสะท้านฟ้าและล็อคพิกัดถล่ม
            -- 4) fall: ทิ้งดวงจันทร์ดาราสวรรค์พุ่งถล่มเกาะพร้อมหางพลาสมาเสียดสีชั้นบรรยากาศ
            -- 5) burst: มหาวิบัติ 3 คลื่น (เสาหินปากหลุมปะทุเฉียง + สะเก็ดดาวตกถล่มรอบแมพ + คลื่นกระแทก 3 วงกวาดเรียบพื้นเกาะ)
            -- 6) rest: ซากดาราสวรรค์กระจายทั่วหลุมอุกกาบาตก่อนกำเนิดแกนหลุมดำลูกใหม่
            local coreY = 152.0
            local R = math.clamp(3.2 + (math.max(n, 1) ^ (1 / 3)) * 3.85, 7.5, 31.0)
            local ang = Fx.hash01(mEp * 17.3 + 3.1) * TAU
            local rad = Fx.hash01(mEp * 29.7 + 7.9) * 14.0
            local ix0, iz0 = math.cos(ang) * rad, math.sin(ang) * rad
            local sA = Fx.hash01(mEp * 11.9 + 5.3) * TAU
            local sx, sz = ix0 + math.cos(sA) * 14.0, iz0 + math.sin(sA) * 14.0
            local ix = (mHasImp and (mPhase == "compress" or mPhase == "fall" or mPhase == "burst" or mPhase == "rest")) and mImpOff.X or ix0
            local iz = (mHasImp and (mPhase == "compress" or mPhase == "fall" or mPhase == "burst" or mPhase == "rest")) and mImpOff.Z or iz0
            local impY = mGroundOffY + 1.5
            local impactY = mGroundOffY + math.clamp(R * 0.36, 4.5, 11.5)
            local thinPart = math.min(size.X, size.Y, size.Z)
            local floorMinY = mGroundOffY + thinPart * 0.5
            local coreN = math.clamp(math.ceil(n * 0.14), 2, 14)
            local isCore = (i > n - coreN)

            -- พิกัดทรงกลมตันบนดวงจันทร์ (ชิ้นเล็กสุดอยู่แกนหลุมดำใจกลาง ชิ้นใหญ่อยู่เปลือกหินด้านนอก)
            local vFrac = (n - i + 0.5) / math.max(n, 1)
            local shellR = math.max(0, R * (vFrac ^ (1 / 3)) - thinPart * 0.28)
            local yU = 1 - ((i - 0.5) / math.max(n, 1)) * 2
            local rXZ = math.sqrt(math.max(0, 1 - yU * yU))
            local spinA = ((mPhase == "compress") and (t * 0.65) or (t * 0.28)) + Fx.hash01(mEp * 7.7 + 1.3) * TAU
            local th = i * 2.39996323 + spinA
            local dir = Vector3.new(math.cos(th) * rXZ, yU, math.sin(th) * rXZ)

            -- เฟส 1: ยิงแกนหลุมดำแรงดึงดูดขึ้นสู่ฟ้า + เศษหินบนเกาะเริ่มสั่นสะเทือนลอยขึ้นจากพื้น
            if mPhase == "orb" then
                local u = math.clamp((t - mStart) / 1.55, 0, 1)
                local eOrb = 1 - (1 - u) ^ 2.4
                local orbY = 12.0 + (coreY - 12.0) * eOrb
                if isCore then
                    local cIdx = i - (n - coreN)
                    local cA = cIdx * 2.39996 + t * 11.0
                    local cP = math.sin(t * 9.0 + cIdx * 1.7) * 0.85
                    local cR = 1.4 + (cIdx % 3) * 0.55 + math.sin(t * 16.0 + cIdx) * 0.35
                    local pt = Vector3.new(sx + math.cos(cA) * cR, orbY + cP, sz + math.sin(cA) * cR)
                    return pt, CFrame.Angles(t * 14.0 + cIdx, cA, t * 11.0) * orient(size, X, Y, Z)
                end
                local fG = math.sqrt((i - 0.5) / math.max(n - coreN, 1))
                local gA = i * 2.39996 + mEp * 1.9 + u * 0.35
                local gR = 14.0 + fG * 78.0
                local liftH = 2.8 + (u * u) * (11.0 + (i % 6) * 2.6) + math.sin(t * 24.0 + i * 1.9) * (0.6 + u * 0.8)
                local pGround = Vector3.new(sx * 0.35 + math.cos(gA) * gR, liftH, sz * 0.35 + math.sin(gA) * gR)
                local toOrb = safeUnit(Vector3.new(sx, orbY, sz) - pGround, Y)
                return pGround, orientAlong(size, toOrb)
            end

            -- เฟส 2: แรงดึงดูดจิบาคุเท็นเซ ดูดหินจากพื้นหมุนเกลียว 3 สายพุ่งขึ้นไปอัดแน่นรอบแกนหลุมดำ
            if mPhase == "pull" then
                local cen = Vector3.new(sx, coreY, sz)
                if isCore then
                    local cIdx = i - (n - coreN)
                    local cA = cIdx * 2.39996 + t * 10.0
                    local cR = 1.6 + (cIdx % 3) * 0.5
                    return cen + Vector3.new(math.cos(cA) * cR, math.sin(t * 10.0 + cIdx) * 0.9, math.sin(cA) * cR),
                        CFrame.Angles(t * 13.0 + cIdx, cA, t * 9.0) * orient(size, X, Y, Z)
                end
                local nrm = safeUnit(dir, Y)
                local t1 = safeUnit(nrm:Cross(math.abs(nrm.Y) < 0.92 and Y or X), X)
                local t2 = safeUnit(t1:Cross(nrm), Z)
                local lockPos = cen + dir * shellR
                local lockRot = orient(size, t1, t2, nrm)

                local waitingMore = (n < meteorMinParts)
                -- ระหว่างรอเศษครบ: ให้เศษรอบนอก 30% หมุนวนเป็นสายเกลียวดูดจากพื้นขึ้นสู่แกนหลุมดำต่อเนื่อง!
                if waitingMore and (i % 3 == 0) then
                    local cyc = ((t * 0.62) + (i * 0.137)) % 1
                    local eUp = cyc * cyc
                    local arm = (i % 3) * (TAU / 3)
                    local spA = arm + i * 0.45 + cyc * TAU * 1.45 + t * 1.2
                    local spR = (1 - eUp) * (26.0 + (i % 7) * 9.5) + eUp * (R * 1.15)
                    local spY = 4.0 + (coreY - 4.0) * (cyc ^ 1.35)
                    local vPt = Vector3.new(sx + math.cos(spA) * spR, spY, sz + math.sin(spA) * spR)
                    return vPt, orientAlong(size, cen - vPt)
                elseif waitingMore and i <= math.max(2, math.floor(n * 0.18)) then
                    -- วงแหวนบริวารหินโคจรรอบดวงจันทร์ที่กำลังก่อตัว
                    local oA = i * 2.39996 + t * 1.75
                    local oR = R * 1.48 + (i % 3) * 2.4
                    local tiltY = math.sin(oA + mEp) * (R * 0.36)
                    local oPt = cen + Vector3.new(math.cos(oA) * oR, tiltY, math.sin(oA) * oR)
                    return oPt, CFrame.Angles(t * 3.5 + i, -oA, 0) * orient(size, X, Y, Z)
                end

                local streamDelay = ((i - 1) % 16) * 0.055
                local pU = math.clamp(((t - mStart) - streamDelay) / 1.20, 0, 1)
                if pU >= 0.999 then
                    return lockPos, lockRot
                end
                local arm = (i % 3) * (TAU / 3)
                local sAng = arm + i * 0.618 * TAU + pU * TAU * 1.35
                local startR = 22.0 + ((i * 11) % 62)
                local curR = (1 - pU * pU) * startR
                local curY = 8.0 + (lockPos.Y - 8.0) * (1 - (1 - pU) ^ 2.1)
                local spiralPt = Vector3.new(
                    sx + math.cos(sAng) * curR + (lockPos.X - sx) * (pU * pU),
                    curY,
                    sz + math.sin(sAng) * curR + (lockPos.Z - sz) * (pU * pU)
                )
                return spiralPt:Lerp(lockPos, pU * pU * pU), orientAlong(size, lockPos - spiralPt + nrm * 2.0)
            end

            -- เฟส 3: ประสานมือบีบอัดดาราสวรรค์ (บีบอัดแน่นเข้าแกนกลาง + สั่นสะเทือนพลังแรงดึงดูดก่อนทิ้งตัว)
            if mPhase == "compress" then
                local uC = math.clamp((t - mStart) / 1.20, 0, 1)
                local squeeze = 1.0 - 0.14 * math.sin(math.min(uC * 1.3, 1) * math.pi * 0.5)
                local vib = (1 - uC * 0.55) * 1.05
                local jitter = Vector3.new(
                    math.sin(t * 46.0 + i * 1.9) * vib,
                    math.cos(t * 42.0 + i * 2.3) * vib,
                    math.sin(t * 44.0 + i * 3.1) * vib
                )
                local cen = Vector3.new(sx + (ix - sx) * (uC * 0.22), coreY, sz + (iz - sz) * (uC * 0.22))
                local nrm = safeUnit(dir, Y)
                local t1 = safeUnit(nrm:Cross(math.abs(nrm.Y) < 0.92 and Y or X), X)
                local t2 = safeUnit(t1:Cross(nrm), Z)
                return cen + dir * (shellR * squeeze) + jitter, orient(size, t1, t2, nrm)
            end

            -- เฟส 4: ทิ้งดวงจันทร์จิบาคุเท็นเซถล่มเกาะ (ลูกกลมตันขนาดมหึมาหมุนพุ่งลง + หางพลาสมาเสียดสีบรรยากาศด้านหลัง)
            if mPhase == "fall" then
                local u = math.clamp((t - mStart) / 1.28, 0, 1)
                local g = u ^ 1.62
                local startX, startZ = sx + (ix - sx) * 0.22, sz + (iz - sz) * 0.22
                local cen = Vector3.new(startX + (ix - startX) * g, mFallStartY - (mFallStartY - impactY) * g, startZ + (iz - startZ) * g)
                local fallDir = safeUnit(Vector3.new(ix - startX, impactY - mFallStartY, iz - startZ), Vector3.new(0, -1, 0))
                local wakeN = (n >= 18) and math.max(2, math.floor(n * 0.14)) or 0
                if wakeN > 0 and i <= wakeN then
                    local wk = i / wakeN
                    local wA = i * 2.39996 + t * 9.5
                    local wR = R * (0.45 + wk * 0.72)
                    local trailBack = -fallDir * (R * 0.75 + wk * (24.0 + R * 0.85))
                    local side1 = safeUnit(fallDir:Cross(X), Z)
                    local side2 = safeUnit(fallDir:Cross(side1), X)
                    local pt = cen + trailBack + (side1 * math.cos(wA) + side2 * math.sin(wA)) * wR
                    if pt.Y < floorMinY then pt = Vector3.new(pt.X, floorMinY, pt.Z) end
                    return pt, orientAlong(size, fallDir)
                end
                local nrm = safeUnit(dir, Y)
                local t1 = safeUnit(nrm:Cross(math.abs(nrm.Y) < 0.92 and Y or X), X)
                local t2 = safeUnit(t1:Cross(nrm), Z)
                local pt = cen + dir * (shellR * 0.88)
                if pt.Y < floorMinY then
                    pt = Vector3.new(pt.X, floorMinY, pt.Z)
                end
                return pt, orient(size, t1, t2, nrm)
            end

            -- เฟส 5: มหาวิบัติจิบาคุเท็นเซถล่มพิภพ 3 ชั้น (เสาหินปากหลุมปะทุเฉียง + สะเก็ดดาวตกโค้งถล่มแมพ + คลื่นกระแทก 3 วงกวาดเกาะ)
            if mPhase == "burst" then
                local uW = math.clamp((t - mStart) / 2.35, 0, 1)
                local eW = 1 - (1 - uW) ^ 3.0
                local swSc = math.clamp(1.22 + (math.max(n, 6) ^ (1 / 3)) * 0.16, 1.42, 2.25)
                local spireN = math.max(math.floor(n * 0.22), 1)
                local shrapN = math.max(math.floor(n * 0.24), 1)
                if i <= spireN then
                    -- เสาหินเปลือกโลกปะทุเฉียงขึ้นรอบปากหลุมอุกกาบาต 10 ทิศ
                    local spIdx = (i - 1) % 10
                    local spSeg = math.floor((i - 1) / 10)
                    local perSp = math.max(math.ceil(spireN / 10), 1)
                    local hU = (spSeg + 0.5) / perSp
                    local bA = spIdx / 10 * TAU + mEp * 0.9
                    local tiltOut = (14.0 + eW * (32.0 + hU * 54.0)) * swSc
                    local hY = impY + eW * hU * (118.0 * (1 - uW * 0.18))
                    local dirOut = safeUnit(Vector3.new(math.cos(bA) * 0.58, 0.82, math.sin(bA) * 0.58), Y)
                    return Vector3.new(ix + math.cos(bA) * tiltOut, math.max(floorMinY, hY), iz + math.sin(bA) * tiltOut),
                        orientAlong(size, dirOut)
                elseif i <= spireN + shrapN then
                    -- สะเก็ดดาวตกกระเด็นโค้งพาราโบลาปูพรมถล่มทั่วทั้งเกาะ
                    local sk = i - spireN
                    local sA = sk * 2.39996 + mEp * 1.7
                    local maxDist = (26.0 + Fx.hash01(mEp * 31.1 + sk * 4.3) * 115.0) * swSc
                    local curR = 8.0 + uW * maxDist
                    local peakArc = (46.0 + (sk % 6) * 12.0) * swSc
                    local arcY = impY + 4.0 * uW * (1 - uW) * peakArc
                    local pt = Vector3.new(ix + math.cos(sA) * curR, math.max(floorMinY, arcY), iz + math.sin(sA) * curR)
                    return pt, CFrame.Angles(t * 18.0 + sk, sA, t * 14.0) * orient(size, X, Y, Z)
                else
                    -- คลื่นกระแทกพื้นดิน 3 วงซ้อน กวาดเรียบระดับตัวผู้เล่นทั่วทั้งแมพ
                    local k = i - spireN - shrapN
                    local m = math.max(n - spireN - shrapN, 1)
                    local ring = k % 3
                    local rA = (k / m) * TAU * 2.0 + t * ((ring == 0 and 2.8) or (ring == 1 and -2.3) or 1.9)
                    local baseR = (ring == 0 and 18.0) or (ring == 1 and 11.0) or 5.0
                    local maxExp = (ring == 0 and 195.0) or (ring == 1 and 140.0) or 92.0
                    local rRad = (baseR + eW * maxExp) * swSc
                    local rY = impY + ((ring == 0 and 2.2) or (ring == 1 and 5.2) or 1.6) + math.sin(uW * math.pi + ring) * 9.5
                    return Vector3.new(ix + math.cos(rA) * rRad, rY, iz + math.sin(rA) * rRad),
                        CFrame.Angles(0, math.pi / 2 - rA, t * 12.0) * orient(size, X, Y, Z)
                end
            end

            -- เฟส 6 (rest): ซากดาราสวรรค์กระจายทั่วหลุมกว้าง (ทยอย Raycast วางบนพื้นเกาะจริง)
            local land = mLandCache[i]
            if not land then
                local mapPos = anchorPos or Vector3.zero
                local landA = i * 2.39996 + mEp * 2.7
                local landR = 22.0 + Fx.hash01(mEp * 43.7 + i * 5.9) * 158.0
                local ox = ix * 0.4 + math.cos(landA) * landR
                local oz = iz * 0.4 + math.sin(landA) * landR
                local restRot = CFrame.Angles(
                    math.rad((Fx.hash01(mEp * 7.1 + i * 3.3) - 0.5) * 42),
                    Fx.hash01(mEp * 11.7 + i * 5.9) * TAU,
                    math.rad((Fx.hash01(mEp * 19.3 + i * 7.7) - 0.5) * 42)
                ) * orient(size, X, Z, Y)
                if kRayBudget > 0 then
                    kRayBudget = kRayBudget - 1
                    local rp = buildMeteorRayParams(true)
                    local res = workspace:Raycast(Vector3.new(mapPos.X + ox, mapPos.Y + 150, mapPos.Z + oz), Vector3.new(0, -280, 0), rp)
                    local surfY = (res and res.Position.Y > mapPos.Y - 14) and res.Position.Y or (mapPos.Y + 0.5)
                    land = { ox = ox, oy = (surfY - mapPos.Y) + thinPart * 0.45, oz = oz, rot = restRot }
                    mLandCache[i] = land
                else
                    return Vector3.new(ox, 0.5 + thinPart * 0.45, oz), restRot
                end
            end
            return Vector3.new(land.ox, land.oy, land.oz), land.rot
        elseif kind == "dfirework" then
            -- พลุยักษ์ทั้งแมพ (สูตร FIREWORK เดิมสเกลทั้งแมพ): อัดแน่นจุดเดียว -> ระเบิดกระจายทรงกลม (1.35 วิ) -> ค้างกลางฟ้า 10 วิ -> วนรวมใหม่
            local peakY = 165.0
            local maxR = 125.0
            local golden = 2.39996323
            local yUnit = 1 - ((i - 0.5) / math.max(n, 1)) * 2
            local radXZ = math.sqrt(math.max(0, 1 - yUnit * yUnit))

            if fwPhase == "gather" then
                local theta = i * golden + t * 0.45
                local dir = Vector3.new(math.cos(theta) * radXZ, yUnit, math.sin(theta) * radXZ)
                local nrm = dir.Unit
                local t1 = nrm:Cross(math.abs(nrm.Y) < 0.92 and Y or X).Unit
                local t2 = t1:Cross(nrm).Unit
                return Vector3.new(0, peakY, 0), orient(size, t1, t2, nrm)
            end

            local expand, droop, theta
            if fwPhase == "burst" then
                local b = math.clamp((t - fwStart) / 1.35, 0, 1)
                expand = (1 - (1 - b) ^ 3) * maxR
                droop = -10.0 * (b * b)
                theta = i * golden + fwSpin0 + (t - fwStart) * 0.15
            else
                -- ค้างกลางฟ้า 10 วินาที หมุนเอื่อยๆ + ย้อยปลายเบาๆ
                local h = math.clamp((t - fwStart) / 10.0, 0, 1)
                expand = maxR + h * 10.0
                droop = -10.0 - 12.0 * (h * h)
                theta = i * golden + fwSpin0 + 1.35 * 0.15 + (t - fwStart) * 0.15
            end

            local dir = Vector3.new(math.cos(theta) * radXZ, yUnit, math.sin(theta) * radXZ)
            local nrm = dir.Unit
            local t1 = nrm:Cross(math.abs(nrm.Y) < 0.92 and Y or X).Unit
            local t2 = t1:Cross(nrm).Unit
            return Vector3.new(0, peakY + droop, 0) + dir * expand, orient(size, t1, t2, nrm)
        elseif kind == "dvolcano" then
            -- ภูเขาไฟมหึมา 6 ชั้น + ลูกไฟแมกมาล็อคเป้าดักหน้า/ระเบิดพื้น + คลื่นลาวากวาดเกาะ
            local vSc = math.clamp(1.15 + math.sqrt(math.max(n, 10)) * 0.09, 1.35, 2.30)
            local baseR = math.min(72.0 * vSc, 125.0)
            local craterR = math.min(24.0 * vSc, 46.0)
            local peakY = math.min(62.0 * vSc, 128.0)

            local coneN = math.max(math.floor(n * 0.42), 1)
            if i <= coneN then
                local tiers = 6
                local tier = (i - 1) % tiers
                local per = math.max(math.ceil(coneN / tiers), 1)
                local idx = math.floor((i - 1) / tiers)
                local frac = tier / (tiers - 1)
                local a = (idx / per) * TAU + tier * 0.31 + t * (0.06 + frac * 0.05)
                local r = baseR + (craterR - baseR) * (frac ^ 0.88)
                local y = 2.0 + frac * peakY + math.sin(t * 9.0 + idx * 1.7 + tier) * 0.85
                return Vector3.new(math.cos(a) * r, y, math.sin(a) * r),
                    CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(math.rad(-44), 0, 0) * orient(size, X, Y, Z)
            end

            local atkN = math.max(n - coneN, 1)
            local bombN = math.max(math.floor(atkN * 0.70), 1)
            local j = i - coneN - 1

            -- ชั้นทำลายที่ 1: ลูกไฟแมกมายิงล็อคเป้า + ระเบิดคลื่นพื้น
            if j < bombN then
                local function randLand(ep)
                    if disLethal and victims and #victims > 0 then
                        local v = victims[((ep * 7 + j * 3) % #victims) + 1]
                        local leadPos = v.pos + (v.vel or Vector3.zero) * 0.18
                        local rel = leadPos - (anchorPos or Vector3.zero)
                        local sA = Fx.hash01(ep * 13.7 + j * 5.1) * TAU
                        local sR = Fx.hash01(ep * 29.1 + j * 3.7) * 2.8
                        local tx = math.clamp(rel.X + math.cos(sA) * sR, -145, 145)
                        local tz = math.clamp(rel.Z + math.sin(sA) * sR, -145, 145)
                        return math.atan2(tz, tx), tx, tz, rel.Y - 1.5
                    end
                    local ang = Fx.hash01(ep * 19.1 + j * 4.7) * TAU
                    local rad = craterR + 12.0 + Fx.hash01(ep * 37.3 + j * 8.9) * 95.0
                    return ang, math.cos(ang) * rad, math.sin(ang) * rad, 2.5
                end
                local function lavaPosAt(ep, f)
                    local a1, tx, tz, ty = randLand(ep)
                    local cx, cz = math.cos(a1) * (craterR * 0.75), math.sin(a1) * (craterR * 0.75)
                    if f < 0.62 then
                        local u = f / 0.62
                        local arc = 55.0 + Fx.hash01(ep * 11.3 + j * 2.9) * 40.0
                        return Vector3.new(
                            cx + (tx - cx) * u,
                            peakY + (ty - peakY) * u + 4 * u * (1 - u) * arc,
                            cz + (tz - cz) * u
                        )
                    elseif f < 0.78 then
                        -- ระเบิดกระจายออกข้างบนพื้น (Splash Shockwave)
                        local u = (f - 0.62) / 0.16
                        local bAng = a1 + (Fx.hash01(ep * 41.7 + j * 9.3) - 0.5) * TAU
                        local bRad = (18.0 + Fx.hash01(ep * 17.9 + j * 6.1) * 10.0) * (1 - (1 - u) ^ 2)
                        return Vector3.new(
                            tx + math.cos(bAng) * bRad,
                            ty + 1.8 + math.sin(u * math.pi) * 4.5,
                            tz + math.sin(bAng) * bRad
                        )
                    end
                    local a2 = randLand(ep + 1)
                    local nx, nz = math.cos(a2) * (craterR * 0.75), math.sin(a2) * (craterR * 0.75)
                    local u = (f - 0.78) / 0.22
                    local s = u * u * (3 - 2 * u)
                    return Vector3.new(tx + (nx - tx) * s, ty + (peakY - ty) * s, tz + (nz - tz) * s)
                end
                local ph0 = t * 0.58 + j / bombN
                local ep0 = math.floor(ph0)
                local f0 = ph0 - ep0
                local p0 = lavaPosAt(ep0, f0)
                local tangent = (f0 <= 0.98) and (lavaPosAt(ep0, f0 + 0.015) - p0) or (p0 - lavaPosAt(ep0, f0 - 0.015))
                return p0, orientAlong(size, tangent)
            end

            -- ชั้นทำลายที่ 2: คลื่นลาวาไพโรคลาสติกพุ่งกวาดเลียดพื้นรอบเกาะ
            local surgeN = math.max(atkN - bombN, 1)
            local sj = j - bombN
            local function surgePosAt(wave, ph)
                local a = (sj / surgeN) * TAU + wave * 0.85 + ph * 1.35
                local r = 14.0 + ph * 122.0
                local y = 2.0 + math.sin(ph * math.pi) * 4.5
                return Vector3.new(math.cos(a) * r, y, math.sin(a) * r)
            end
            local rawS = t * 0.72 + sj / surgeN
            local w0 = math.floor(rawS)
            local phS = rawS - w0
            local sp0 = surgePosAt(w0, phS)
            local sTan = (phS <= 0.98) and (surgePosAt(w0, phS + 0.015) - sp0) or (sp0 - surgePosAt(w0, phS - 0.015))
            return sp0, orientAlong(size, sTan)
        elseif kind == "dlightning" then
            -- เมฆพายุใหญ่ลอยเลื่อนทั่วเกาะ + สายฟ้า 6 สายล็อคโซนเป้าในแมพ (มีช่วงเผื่อวิ่งหลบ)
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
            local epoch = math.floor(t / 1.65 + boltId * 0.28)
            local tgtX, tgtY, tgtZ
            if disLethal and victims and #victims > 0 then
                local v = victims[((boltId + epoch) % #victims) + 1]
                local rel = v.pos - (anchorPos or Vector3.zero)
                local sA = Fx.hash01(epoch * 11.3 + boltId * 7.7) * TAU
                local sR = 2.0 + Fx.hash01(epoch * 23.1 + boltId * 4.3) * 6.5
                tgtX = math.clamp(rel.X + math.cos(sA) * sR, -90, 90)
                tgtY = math.clamp(rel.Y, -10, 48)
                tgtZ = math.clamp(rel.Z + math.sin(sA) * sR, -90, 90)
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
            -- ระเบิดนิวเคลียร์ยักษ์: เสาควันใหญ่ (r=16..24, สูง 68m) + ดอกเห็ดยักษ์คลุมเกาะ (r=90 / กว้าง 180m, สูง 112m) + คลื่นอัดแรง (r=16..112m)
            local stemN = math.max(math.floor(n * 0.22), 1)
            local capN = math.max(math.floor(n * 0.46), 1)
            if i <= stemN then
                local ph = (t * 0.32 + (i - 1) / stemN) % 1
                local y = 3.0 + ph * 65.0
                local r = 16.0 + math.sin(ph * math.pi) * 8.0
                local a = i * 2.39996 + t * 0.85
                return Vector3.new(math.cos(a) * r, y, math.sin(a) * r),
                    orientAlong(size, Vector3.new(-math.sin(a) * 0.3, 1, math.cos(a) * 0.3))
            elseif i <= stemN + capN then
                local k = i - stemN - 1
                local f = math.sqrt((k + 0.5) / capN)
                local a = k * 2.39996 + t * 0.32
                local r = 18.0 + f * 72.0
                local y = 66.0 + (1 - f * f) * 46.0 + math.sin(t * 2.0 - f * 5.0) * 3.0
                return Vector3.new(math.cos(a) * r, y, math.sin(a) * r),
                    CFrame.Angles(0, -a, 0) * orient(size, X, Z, Y)
            end
            local k = i - stemN - capN - 1
            local m = math.max(n - stemN - capN, 1)
            local ring = k % 2
            local per = math.max(math.ceil(m / 2), 1)
            local idx = math.floor(k / 2)
            local ph = (t * 0.26 + ring * 0.5) % 1
            local r = 16.0 + ph * 96.0
            local y = 3.0 + math.sin(ph * math.pi) * 15.0
            local a = idx / per * TAU + t * 0.38
            return Vector3.new(math.cos(a) * r, y, math.sin(a) * r),
                CFrame.Angles(0, math.pi / 2 - a, 0) * orient(size, X, Y, Z)
        elseif kind == "dkirin" then
            -- ⚡ มังกรสายฟ้าคิริน v2 (Thunder God):
            -- เมฆอัสนี 2 ชั้น+สายฟ้าแลบเตือน -> เขากิเลนแตกกิ่ง+เขี้ยวคำราม+ลำตัวเกลียว 6 เหลี่ยม+กรงเล็บกาง -> โฉบต่ำ-สูง 3 มิติ -> พุ่งเลื้อยต่อเนื่อง -> เสาฟ้าผ่าพิพากษา 4 ชั้น
            local sc = kF.sc or 1.4
            local ix0, iz0 = kF.ix0 or 0, kF.iz0 or 0
            local ix, iz, impY = kF.ix or 0, kF.iz or 0, kF.impY or 2.5

            -- เฟส 1: เมฆพายุอัสนีบาต 2 ชั้นหมุนสวนทาง + สายฟ้าแลบฟาดเตือนลงมาจากใต้เมฆ
            local cSc = kF.cloudSc or 1
            local arcCut = (n >= 16) and math.max(n - math.floor(n * 0.16), 1) or (n + 1)
            local cloudPos, cloudRot
            if i > arcCut then
                local ak = i - arcCut - 1
                local aTot = math.max(n - arcCut, 1)
                local boltId = ak % 4
                local bSeg = math.floor(ak / 4)
                local perB = math.max(math.ceil(aTot / 4), 1)
                local hFrac = (bSeg + 0.5) / perB
                local flashEp = math.floor(t * 4.4 + boltId * 0.37)
                local bAng = (kPhase == "clouds" and kReadyAt) and (boltId * (TAU / 4) + t * 3.0)
                    or (Fx.hash01(flashEp * 19.3 + boltId * 7.1) * TAU)
                local topR = ((kPhase == "clouds" and kReadyAt) and 6.0 or (10.0 + Fx.hash01(flashEp * 11.7 + boltId) * 28.0)) * cSc
                local zig1 = math.sin(hFrac * 19.0 + flashEp * 5.0) * (5.2 * cSc)
                local zig2 = math.cos(hFrac * 15.0 + flashEp * 3.7) * (4.5 * cSc)
                local bY = 122.0 - hFrac * ((kPhase == "clouds" and kReadyAt) and 92.0 or 62.0)
                cloudPos = Vector3.new(ix0 + math.cos(bAng) * topR + zig1, bY, iz0 + math.sin(bAng) * topR + zig2)
                cloudRot = orientAlong(size, Vector3.new(zig1 * 0.25, -1, zig2 * 0.25))
            else
                local tier = i % 2
                local fCloud = math.sqrt((i - 0.5) / math.max(arcCut, 1))
                local dirMul = (tier == 0) and 1 or -0.68
                local cAng = i * 2.39996 + t * dirMul * (0.48 + (1 - fCloud) * 0.38)
                local cRad = ((tier == 0 and 12.0 or 20.0) + fCloud * (tier == 0 and 46.0 or 58.0)) * cSc
                local cY = (tier == 0 and 115.0 or 129.0) + math.sin(t * 2.1 + i * 0.6) * 5.2 + (1 - fCloud) * 10.0
                if kPhase == "clouds" and kReadyAt then
                    cRad = cRad * 0.88 + math.sin((t - kReadyAt) * 20.0 + i) * 2.8
                end
                cloudPos = Vector3.new(ix0 + math.cos(cAng) * cRad, cY, iz0 + math.sin(cAng) * cRad)
                cloudRot = CFrame.Angles(0, math.pi / 2 - cAng, 0) * orient(size, X, Z, Y)
            end
            if kPhase == "clouds" then
                return cloudPos, cloudRot
            end

            -- เฟส 6: เสาฟ้าผ่าคิรินพิพากษา 4 ชั้น (เสาอัสนีหลักเชื่อมเมฆสู่พื้น + สายฟ้าเลื้อยพื้น 8 สาย + โดมพลาสมา + คลื่นอัดอัสนี)
            if kPhase == "shockwave" then
                local uW = math.clamp((t - kStart) / 1.95, 0, 1)
                local eW = 1 - (1 - uW) ^ 3.0
                local swSc = math.clamp(sc * 0.85, 1.0, 1.88)
                local colN = math.max(math.floor(n * 0.26), 1)
                local serpN = math.max(math.floor(n * 0.26), 1)
                local domeN = math.max(math.floor(n * 0.20), 1)
                if i <= colN then
                    -- ชั้น 1: เสาฟ้าผ่าคิรินขนาดยักษ์ผ่าตรงจากเมฆ (Y=138) ปักลงจุดตกกระทบ
                    local strand = (i - 1) % 3
                    local seg = math.floor((i - 1) / 3)
                    local perS = math.max(math.ceil(colN / 3), 1)
                    local hU = (seg + 0.5) / perS
                    local hAng = strand * (TAU / 3) + hU * TAU * 2.2 - t * 14.0
                    local colR = (3.5 + math.sin(hU * math.pi) * 6.5 + eW * 5.0) * swSc * (1 - uW * 0.35)
                    local zigX = math.sin(hU * 24.0 + t * 42.0 + strand * 2.1) * (4.8 * swSc)
                    local zigZ = math.cos(hU * 21.0 + t * 38.0 + strand * 1.7) * (4.8 * swSc)
                    local yCol = impY + hU * (138.0 * (1 - uW * 0.15))
                    return Vector3.new(ix + math.cos(hAng) * colR + zigX, yCol, iz + math.sin(hAng) * colR + zigZ),
                        orientAlong(size, Vector3.new(zigX * 0.22, 1, zigZ * 0.22))
                elseif i <= colN + serpN then
                    -- ชั้น 2: สายฟ้าเลื้อยพื้น 8 สายพุ่งซิกแซกออกรอบทิศระดับตัวคน
                    local sk = i - colN - 1
                    local boltId = sk % 8
                    local bSeg = math.floor(sk / 8)
                    local perB = math.max(math.ceil(serpN / 8), 1)
                    local rFrac = (bSeg + 0.5) / perB
                    local baseA = boltId / 8 * TAU + kEp * 0.85
                    local zigA = math.sin(rFrac * 16.0 - t * 28.0 + boltId) * 0.18
                    local rDist = (6.0 + rFrac * eW * 132.0) * swSc
                    local a = baseA + zigA
                    local yS = impY + 1.6 + math.abs(math.sin(rFrac * 12.0 - t * 22.0 + boltId)) * 5.5
                    local tangent = Vector3.new(math.cos(a) - math.sin(a) * zigA * 2.0, 0.15, math.sin(a) + math.cos(a) * zigA * 2.0)
                    return Vector3.new(ix + math.cos(a) * rDist, yS, iz + math.sin(a) * rDist),
                        orientAlong(size, tangent)
                elseif i <= colN + serpN + domeN then
                    -- ชั้น 3: โดมประจุสายฟ้าระเบิดครอบปากหลุม
                    local dk = i - colN - serpN
                    local dA = dk * 2.39996 + t * 5.2
                    local dR = (6.0 + eW * 44.0) * swSc
                    local dY = impY + eW * (62.0 + (dk % 5) * 11.0) * (1 - uW * 0.28)
                    return Vector3.new(ix + math.cos(dA) * dR, dY, iz + math.sin(dA) * dR),
                        CFrame.Angles(t * 18 + dk, dA, t * 14) * orient(size, X, Y, Z)
                else
                    -- ชั้น 4: วงคลื่นกระแทกอัสนีกวาดรอบเกาะ
                    local k = i - colN - serpN - domeN
                    local m = math.max(n - colN - serpN - domeN, 1)
                    local ring = k % 2
                    local rA = (k / m) * TAU * 2.0 + t * (ring == 0 and 2.5 or -2.0)
                    local rRad = ((ring == 0 and 16.0 or 9.0) + eW * (ring == 0 and 152.0 or 104.0)) * swSc
                    local rY = impY + 1.8 + math.sin(uW * math.pi + ring) * 9.5
                    return Vector3.new(ix + math.cos(rA) * rRad, rY, iz + math.sin(rA) * rRad),
                        CFrame.Angles(0, math.pi / 2 - rA, t * 10) * orient(size, X, Y, Z)
                end
            end

            -- เฟส 7: นอนพักบนพื้น
            if kPhase == "rest" then
                local land = kLandCache[i]
                if not land then
                    local mapPos = anchorPos or Vector3.zero
                    local landA = i * 2.39996 + kEp * 2.7
                    local landR = 20.0 + Fx.hash01(kEp * 41.3 + i * 4.7) * 108.0
                    local ox, oz = ix * 0.5 + math.cos(landA) * landR, iz * 0.5 + math.sin(landA) * landR
                    local thin = math.min(size.X, size.Y, size.Z)
                    local rot = CFrame.Angles(0, landA, 0) * orient(size, X, Z, Y)
                    if kRayBudget > 0 then
                        kRayBudget = kRayBudget - 1
                        local rp = buildMeteorRayParams(true)
                        local res = workspace:Raycast(Vector3.new(mapPos.X + ox, mapPos.Y + 150, mapPos.Z + oz), Vector3.new(0, -280, 0), rp)
                        local surfY = (res and res.Position.Y > mapPos.Y - 14) and res.Position.Y or (mapPos.Y + 0.5)
                        land = { ox = ox, oy = (surfY - mapPos.Y) + thin * 0.45, oz = oz, rot = rot }
                        kLandCache[i] = land
                    else
                        return Vector3.new(ox, 0.5 + thin * 0.45, oz), rot
                    end
                end
                return Vector3.new(land.ox, land.oy, land.oz), land.rot
            end

            -- ประกอบร่างมังกรยักษ์คิริน v2 ตามตำแหน่งที่จัดเรียงขนาดชิ้นไว้ใน kF.map
            local vi = (kF.map and kF.map[i]) or i
            local bodyN, headN, tailN, legN, maneRidgeN, hwN = kF.bodyN, kF.headN, kF.tailN, kF.legN, kF.maneRidgeN, kF.hwN
            local c1, c2, c3, c4, c5 = kF.c1, kF.c2, kF.c3, kF.c4, kF.c5
            local jawOpen, diveTuck, flyT = kF.jawOpen, kF.diveTuck, kF.flyT
            local aimSpread = kF.aimSpread or 0
            local dragonPos, dragonRot, segU

            if vi <= c1 then
                -- 1. ลำตัวเกราะเกล็ดสายฟ้าเกลียว 6 เหลี่ยม 3 มิติ (กล้ามอกแน่น u≈0.20 -> เอวเพรียวทรงพลัง)
                local bi = vi - 1
                local u = 0.04 + ((bi + 0.5) / math.max(bodyN, 1)) * 0.72
                segU = u
                local sp, tan, rt, up = sampleKirinSpine(u)
                local chestSwell = math.exp(-((u - 0.20) / 0.14) ^ 2) * 1.15
                local girth = (4.4 + chestSwell - u * 2.35) * sc
                if bodyN >= 12 then
                    local ribs = (bodyN >= 24) and 6 or 4
                    local ra = (bi % ribs) * (TAU / ribs) + math.floor(bi / ribs) * 0.52
                    local outV = safeUnit(up * math.sin(ra) + rt * math.cos(ra), up)
                    local sideV = safeUnit(tan:Cross(outV), rt)
                    local scaleFlare = safeUnit(tan - outV * 0.14, tan)
                    dragonPos = sp + outV * (girth * 0.66)
                    dragonRot = orient(size, scaleFlare, sideV, safeUnit(sideV:Cross(scaleFlare), outV))
                else
                    dragonPos = sp + up * (((bi % 2) - 0.5) * girth * 0.45)
                    dragonRot = orient(size, tan, rt, up)
                end

            elseif vi <= c2 then
                -- 2. หัวมังกรกิเลนอัสนี: สันจมูกคม + โหนกคิ้วดุ + เขี้ยวสายฟ้าคู่บน + กรามล่างคำรามงับเป้า
                local hk = vi - c1 - 1
                segU = 0.0
                local sp, tan, rt, up = sampleKirinSpine(0.0)
                local fangN = (headN >= 7) and 2 or 0
                local upperN = math.max(1, math.ceil((headN - fangN) * 0.62))
                if hk < upperN then
                    local f = (upperN > 1) and (hk / (upperN - 1)) or 0
                    local side = (hk == 0 or (hk == upperN - 1 and upperN >= 3)) and 0 or ((hk % 2 == 1) and 1 or -1)
                    local brow = (f > 0.14 and f < 0.58) and (1.8 * sc) or 0
                    dragonPos = sp + tan * ((1.2 + f * 14.2) * sc)
                        + up * (jawOpen * (0.28 + f * 0.16) + (3.8 - f * 2.7) * sc + brow)
                        + rt * (side * (4.8 - f * 3.1) * sc)
                    local dir = safeUnit(tan - up * 0.06 - rt * (side * 0.17), tan)
                    local upH = safeUnit(rt:Cross(dir), up)
                    dragonRot = (side == 0) and orient(size, dir, rt, upH) or orient(size, dir, upH, rt)
                elseif hk < upperN + fangN then
                    -- เขี้ยวสายฟ้าคู่หน้าแทงลงจากขากรรไกรบน
                    local side = ((hk - upperN) % 2 == 0) and 1 or -1
                    dragonPos = sp + tan * (11.8 * sc) + up * ((jawOpen * 0.18 - 0.6) * sc) + rt * (side * 2.1 * sc)
                    dragonRot = orientAlong(size, tan * 0.35 - up * 0.92 + rt * (side * 0.12))
                else
                    local jk = hk - upperN - fangN
                    local jTot = math.max(headN - upperN - fangN, 1)
                    local f = (jTot > 1) and (jk / (jTot - 1)) or 0.5
                    local side = (jk == jTot - 1 or jTot == 1) and 0 or ((jk % 2 == 0) and 1 or -1)
                    dragonPos = sp + tan * ((1.2 + f * 11.8) * sc)
                        - up * (jawOpen * (0.36 + f * 0.72) + (0.6 + f * 0.4) * sc)
                        + rt * (side * (3.5 - f * 2.3) * sc)
                    local dir = safeUnit(tan - up * (0.28 + (kF.aimU or 0) * 0.24), tan)
                    local upJ = safeUnit(rt:Cross(dir), up)
                    dragonRot = orient(size, dir, rt, upJ)
                end

            elseif vi <= c3 then
                -- 3. หางอัสนีสะบัดพลิ้ว + พู่สายฟ้า 3 ง่ามปลายหาง
                local tk = vi - c2 - 1
                local fanN = (tailN >= 5) and math.min(6, math.max(3, math.floor(tailN * 0.45))) or 0
                local shaftN = math.max(1, tailN - fanN)
                if tk < shaftN then
                    local u = 0.76 + ((tk + 0.5) / shaftN) * 0.24
                    segU = u
                    local sp, tan, rt, up = sampleKirinSpine(u)
                    dragonPos = sp
                    dragonRot = orient(size, tan, rt, up)
                else
                    local fk = tk - shaftN
                    segU = 1.0
                    local sp, tan, rt, up = sampleKirinSpine(1.0)
                    local prong = (fk % 3) - 1
                    local layer = math.floor(fk / 3) + 1
                    local lFrac = layer / math.max(1, math.ceil(fanN / 3))
                    local whip = math.sin(flyT * 5.0 + prong) * (1.8 * sc)
                    local off = -tan * ((5.5 + lFrac * 8.5) * sc)
                        + up * (((1 - math.abs(prong) * 0.35) * 3.6 + whip * 0.25) * sc)
                        + rt * ((prong * (5.2 + lFrac * 4.8) + whip * 0.4) * sc)
                    dragonPos = sp + off
                    dragonRot = orientAlong(size, off)
                end

            elseif vi <= c4 then
                -- 4. 4 ขามังกรกิเลน + กรงเล็บสายฟ้า (กางขู่ตอนคำราม aim -> ลู่ลมพุ่งชนตอน strike)
                local lk = vi - c3 - 1
                local legId = lk % 4
                local seg = math.floor(lk / 4)
                local perLeg = math.max(1, math.floor((legN + 3 - legId) / 4))
                local isFront = (legId < 2)
                local side = (legId % 2 == 0) and 1 or -1
                local uAtt = isFront and 0.21 or 0.61
                segU = uAtt
                local sp, tan, rt, up = sampleKirinSpine(uAtt)
                local swim = math.sin(flyT * 3.0 + (isFront and 0 or 2.4) + (side > 0 and 0 or math.pi)) * (1 - diveTuck)
                local roarReach = isFront and (aimSpread * 5.5) or 0
                local base = sp - up * (2.6 * sc) + rt * (side * 4.0 * sc)
                local knee = base + tan * ((-2.2 - diveTuck * 5.5 + roarReach * 0.5 + swim * 3.4) * sc)
                    - up * ((5.8 - roarReach * 0.35) * sc)
                    + rt * (side * (4.4 + roarReach * 0.45) * sc)
                local clawSpread = ((seg % 2 == 0) and 1.2 or -0.8) * side
                local claw = knee + tan * ((7.6 - diveTuck * 8.0 + roarReach + swim * 4.0) * sc)
                    - up * ((5.0 - diveTuck * 1.5) * sc)
                    + rt * ((side * (1.8 + roarReach * 0.35) + clawSpread) * sc)
                local lf = (seg + 0.5) / perLeg
                if lf < 0.5 then
                    dragonPos = base:Lerp(knee, lf * 2.0)
                    dragonRot = orientAlong(size, knee - base)
                else
                    dragonPos = knee:Lerp(claw, (lf - 0.5) * 2.0)
                    dragonRot = orientAlong(size, claw - knee)
                end

            elseif vi <= c5 then
                -- 5. แผงคอสายฟ้าแผ่รอบคอ + ครีบหนามอัสนีซิกแซกตลอดแนวสันหลัง
                local mk = vi - c4 - 1
                local maneN = (maneRidgeN >= 6) and math.min(12, math.floor(maneRidgeN * 0.44 / 2) * 2) or 0
                if mk < maneN then
                    segU = 0.04
                    local sp, tan, rt, up = sampleKirinSpine(0.04)
                    local side = (mk % 2 == 0) and 1 or -1
                    local mf = (math.floor(mk / 2) + 0.5) / math.max(1, math.floor(maneN / 2))
                    local fanA = (mf - 0.45) * 2.1
                    dragonPos = sp - tan * ((2.0 + mf * 6.0) * sc)
                        + up * ((math.cos(fanA) * 6.5 - 0.4) * sc)
                        + rt * (side * (5.0 + math.sin(mf * math.pi) * 5.2) * sc)
                    dragonRot = orientAlong(size, -tan * 0.9 + up * (math.cos(fanA) * 0.75) + rt * (side * 0.80))
                else
                    local rk = mk - maneN
                    local rTot = math.max(maneRidgeN - maneN, 1)
                    local u = 0.06 + ((rk + 0.5) / rTot) * 0.86
                    segU = u
                    local sp, tan, rt, up = sampleKirinSpine(u)
                    local hFin = (6.0 * (1 - u * 0.40) + ((rk % 2 == 0) and 2.8 or 0.4)) * sc
                    local zigSide = ((rk % 3) - 1) * 0.85 * sc
                    dragonPos = sp + up * hFin - tan * (1.4 * sc) + rt * zigSide
                    dragonRot = orientAlong(size, -tan * 0.72 + up * 0.95 + rt * (zigSide * 0.06))
                end

            else
                -- 6. เขากิเลนคู่แตกกิ่งสายฟ้า (มีกิ่งแง่งสายฟ้าแยกออก) + หนวดอัสนีคู่พลิ้วไหว
                local wk = vi - c5 - 1
                segU = 0.02
                local sp, tan, rt, up = sampleKirinSpine(0.0)
                local hornN = kF.hornN or math.max(2, math.floor(hwN * 0.5 / 2) * 2)
                if wk < hornN then
                    local side = (wk % 2 == 0) and 1 or -1
                    local step = math.floor(wk / 2) + 1
                    local maxS = math.max(1, math.floor((hornN + 1) / 2))
                    local hf = step / maxS
                    local isTine = (maxS >= 3 and step % 2 == 0 and step < maxS)
                    local tineUp = isTine and (3.2 * sc) or 0
                    local tineOut = isTine and (2.6 * sc) or 0
                    dragonPos = sp + tan * ((1.8 - hf * 16.0) * sc)
                        + up * ((4.8 + (hf ^ 0.82) * 13.0) * sc + tineUp)
                        + rt * (side * ((2.4 + hf * 6.8) * sc + tineOut))
                    local hDir = isTine and (-tan * 0.45 + up * 1.15 + rt * (side * 0.75))
                        or (-tan * 0.88 + up * 0.94 + rt * (side * 0.48))
                    dragonRot = orientAlong(size, hDir)
                else
                    local vk = wk - hornN
                    local vTot = math.max(hwN - hornN, 1)
                    local side = (vk % 2 == 0) and 1 or -1
                    local step = math.floor(vk / 2) + 1
                    local maxS = math.max(1, math.floor((vTot + 1) / 2))
                    local vf = step / maxS
                    local wFlut = math.sin(flyT * 4.8 - vf * 3.2 + side) * (3.4 * vf * sc)
                    dragonPos = sp + tan * ((12.5 - vf * 22.0) * sc)
                        + up * ((0.5 + wFlut) * sc)
                        + rt * (side * (3.6 + vf * 11.5) * sc)
                    dragonRot = orientAlong(size, -tan * 0.85 + rt * (side * 0.58) + up * (wFlut * 0.12))
                end
            end

            -- เฟส 2: จุติร่างจากเมฆอัสนีบาตเป็นมังกรสายฟ้าคิรินไล่จากหัวจรดหาง
            if kPhase == "morph" then
                local rawU = math.clamp(((t - kStart) / 2.9) * 1.35 - segU * 0.35, 0, 1)
                local e = rawU * rawU * (3 - 2 * rawU)
                return cloudPos:Lerp(dragonPos, e), cloudRot:Lerp(dragonRot, e)
            end

            -- เฟส 3: โฉบคำรามเหนือเกาะ (มีประจุสายฟ้าสั่นริกๆ เบาๆ ตลอดตัวให้ดูมีชีวิต)
            if kPhase == "soar" then
                local spark = 0.22 * sc
                return dragonPos + Vector3.new(
                    math.sin(t * 36.0 + i * 2.1) * spark,
                    math.cos(t * 32.0 + i * 1.7) * spark,
                    math.sin(t * 34.0 + i * 2.9) * spark
                ), dragonRot
            end

            -- เฟส 4: ขดตัวง้างชาร์จสายฟ้าแรงสูง + สั่นสะเทือนประจุอัสนีก่อนพุ่ง
            if kPhase == "aim" then
                local vib = (0.55 + kF.aimU * 2.35) * math.clamp(sc * 0.75, 0.9, 1.5)
                return dragonPos + Vector3.new(
                    math.sin(t * 50.0 + i * 1.7) * vib,
                    math.cos(t * 45.0 + i * 2.3) * vib,
                    math.sin(t * 47.0 + i * 3.1) * vib
                ), dragonRot
            end

            -- เฟส 5: พุ่งสายฟ้าลงปักพื้นทั้งตัวตามแนวกระดูกสันหลังต่อเนื่อง 3 มิติ (ไม่ย่นตัว ไม่หลุดทรง!)
            if dragonPos.Y < impY then
                dragonPos = Vector3.new(dragonPos.X, impY, dragonPos.Z)
            end
            return dragonPos, dragonRot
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
        if s.trail then trailCount = math.max(0, trailCount - 1) end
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
            if s.origResp then align.Responsiveness = s.origResp end
        end
    end

    local function clear()
        for p in pairs(slots) do forget(p) end
        shown, anchorFor, riseAt, height, spot, lastText = nil, nil, nil, 0, nil, nil
        cageSpot, cageLocked, cageInsideAt, cageEscapeAt = nil, false, nil, nil
        disTarget, huntSpot, huntFormed, huntWaitAt = nil, nil, false, nil
        mLandCache, mRayParams, kLandCache = {}, nil, {}
        kTargetPlr = nil
        kF.map, kF.lastParts, kF.lastN = nil, nil, nil
        raftSlots, raftW, raftL = {}, 0, 0
        if Fx.rnd then Fx.rnd.hideBanner() end
        if Fx.helpStatus then
            Fx.helpStatus = nil
            pcall(refreshStatus)
        end
        for _, a in ipairs(circle) do a.Adornee = nil end
    end

    _G.__NDSHelpClean = function()
        clear()
        if Fx.rnd then Fx.rnd.destroy() end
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
            s.rot = make("AlignOrientation", p, {
                Mode = Enum.OrientationAlignmentMode.OneAttachment, Attachment0 = att,
                MaxTorque = 1e9, Responsiveness = 8,
            })
            if trailCount < MAX_TRAILS then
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
                trailCount = trailCount + 1
                s.trail = trail
                s.made = { s.rot, trail, a0, a1 }
            else
                s.made = { s.rot }
            end
        end
        slots[p] = s
    end

    local function area(size)
        return size.X * size.Y * size.Z / math.min(size.X, size.Y, size.Z)
    end

    -- จัดเรียงทุกเศษเป็นแผ่นแพขนาดใหญ่เรียบเนียนบนท้องฟ้าที่ความสูงเท่าอุกกาบาต (Y = 165) พร้อมปรับขยายความกว้าง (raftSpan)
    local function buildSkyRaft(pickedList)
        local n = #pickedList
        if perf.raftSpan == raftSpan and perf.raftN == n then
            local same = true
            local prev = perf.raftParts
            for idx = 1, n do
                if prev[idx] ~= pickedList[idx] then same = false break end
            end
            if same then return end
        end
        perf.raftSpan, perf.raftN = raftSpan, n
        local snap = {}
        for idx = 1, n do snap[idx] = pickedList[idx] end
        perf.raftParts = snap
        if n == 0 then
            raftSlots, raftW, raftL = {}, 0, 0
            return
        end
        local GAP = 0.3
        local totalArea = 0
        local dims = {}
        for idx, p in ipairs(pickedList) do
            local long, mid, thin = sides(p.Size)
            dims[idx] = { long = long, mid = mid, thin = thin }
            totalArea = totalArea + (long + GAP) * (mid + GAP)
        end
        local targetW = math.max(12, math.sqrt(totalArea * 1.18))
        local rows = {}
        local curRow = { items = {}, w = 0, h = 0 }
        for idx = 1, n do
            local dm = dims[idx]
            if #curRow.items > 0 and (curRow.w + GAP + dm.long) > targetW then
                rows[#rows + 1] = curRow
                curRow = { items = {}, w = 0, h = 0 }
            end
            local xStart = (#curRow.items > 0) and (curRow.w + GAP) or 0
            curRow.items[#curRow.items + 1] = {
                idx = idx, x = xStart + dm.long * 0.5,
                long = dm.long, mid = dm.mid, thin = dm.thin,
            }
            curRow.w = xStart + dm.long
            if dm.mid > curRow.h then curRow.h = dm.mid end
        end
        if #curRow.items > 0 then rows[#rows + 1] = curRow end

        local totalZ = 0
        for rIdx, row in ipairs(rows) do
            totalZ = totalZ + row.h + ((rIdx > 1) and GAP or 0)
        end

        local raw = {}
        local minCX, maxCX, minCZ, maxCZ = 1e9, -1e9, 1e9, -1e9
        local maxHalfX, maxHalfZ = 0, 0
        local curZ = -totalZ * 0.5
        for rIdx, row in ipairs(rows) do
            if rIdx > 1 then curZ = curZ + GAP end
            local rowCenterZ = curZ + row.h * 0.5
            local halfW = row.w * 0.5
            for _, item in ipairs(row.items) do
                local cx, cz = item.x - halfW, rowCenterZ
                raw[#raw + 1] = {
                    idx = item.idx, cx = cx, cz = cz,
                    long = item.long, mid = item.mid, thin = item.thin,
                }
                if cx < minCX then minCX = cx end
                if cx > maxCX then maxCX = cx end
                if cz < minCZ then minCZ = cz end
                if cz > maxCZ then maxCZ = cz end
                if item.long * 0.5 > maxHalfX then maxHalfX = item.long * 0.5 end
                if item.mid * 0.5 > maxHalfZ then maxHalfZ = item.mid * 0.5 end
            end
            curZ = curZ + row.h
        end

        local spanCX, spanCZ = maxCX - minCX, maxCZ - minCZ
        local sx, sz = 1, 1
        if raftSpan > 0 then
            if spanCX > 0.01 then sx = math.max(1, (raftSpan - maxHalfX * 2) / spanCX) end
            if spanCZ > 0.01 then sz = math.max(1, (raftSpan - maxHalfZ * 2) / spanCZ) end
        end

        local out = {}
        local minX, maxX, minZ, maxZ = 1e9, -1e9, 1e9, -1e9
        for _, it in ipairs(raw) do
            local px = it.cx * sx
            local pz = it.cz * sz
            out[it.idx] = Vector3.new(px, 165.0 - it.thin * 0.5, pz)
            local lx, rx = px - it.long * 0.5, px + it.long * 0.5
            local lz, rz = pz - it.mid * 0.5, pz + it.mid * 0.5
            if lx < minX then minX = lx end
            if rx > maxX then maxX = rx end
            if lz < minZ then minZ = lz end
            if rz > maxZ then maxZ = rz end
        end
        raftSlots, raftW, raftL = out, maxX - minX, maxZ - minZ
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

    local function findCloseHazardVictim(kind, partPos, victims)
        if #victims == 0
            or (kind == "dmeteor" and (mPhase == "orb" or mPhase == "compress" or mPhase == "rest"))
            or (kind == "dkirin" and kPhase ~= "strike" and kPhase ~= "shockwave")
            or (kind == "dfirework" and (fwPhase ~= "burst" or (os.clock() - fwStart) < 0.35)) then
            return nil, 9e9
        end
        if kind == "dkirin" and kPhase == "strike" and kTargetPlr then
            for _, v in ipairs(victims) do
                if v.plr == kTargetPlr then
                    local d = (partPos - v.pos).Magnitude
                    if d <= 26.0 then return v, d end
                end
            end
        end
        local nearV, nearD = nil, 9e9
        for _, v in ipairs(victims) do
            local d = (partPos - v.pos).Magnitude
            if d < nearD then nearD, nearV = d, v end
        end
        return nearV, nearD
    end

    trackConn(RunService.Stepped:Connect(function()
        local kind = MY_RUN_ID == _G.__NDSRemoteTroll_RunId and MODES[State.Mode]
        local R = Fx.rnd
        if kind == "drandom" then
            if not R.on then R.on, R.kind, R.seen = true, nil, nil end
        elseif R.on then
            R.on, R.kind, R.seen, R.nextKind = false, nil, nil, nil
        end
        if not kind or (State.Carry and CloakActive) then
            if shown then clear() end
            -- v17: ไม่มีโหมดทำงาน ก็ยังบอกภัยพิบัติของแมพรอบนี้ให้ดู
            local nowI = os.clock()
            if nowI - (R.infoAt or 0) >= 0.5 then
                R.infoAt = nowI
                R.mapBanner(disaster())
            end
            return
        end
        local now = os.clock()
        local name = disaster()
        if kind == "drandom" then
            if not R.kind then
                R.roll()
                R.seen = name
            elseif name ~= R.seen then
                if name ~= nil then R.roll() end
                R.seen = name
            end
        end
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
        elseif kind == "drandom" then
            kind = R.kind or "dhalo"
        end

        local isDis = IS_DISASTER[kind] == true
        local huntMode = (kind == "dufo" or kind == "dtornado")
        local useMap = isDis or (kind == "phoenix") or (kind == "skyraft")
        local dt = math.min(now - lastStep, 0.1)
        lastStep = now
        local down = shown == "lift" and height > 0 and (kind ~= "lift" or target ~= anchorFor or not root)
        if down then
            kind, target = "lift", anchorFor
            root = target and getCharRootPart(target.Character)
        end
        if kind == "lift" and not down and not root then kind = "halo" end

        local victims, huntVictim = {}, nil
        if isDis and (huntMode or disLethal or kind == "dkirin") then
            victims = collectVictims()
        end

        local pos = useMap and getMapCenter() or ((root and root.Position) or (down and spot) or getFocusPos())
        if not pos then return end

        for p, s in pairs(slots) do
            local d = Controlled[p]
            if d ~= s.data or not p.Parent or not d.align or not d.owned then forget(p) end
        end
        kRayBudget = 10
        local adoptBudget = 14
        local list = {}
        for p, data in pairs(Controlled) do
            if p.Parent and data.align and data.owned then
                if not slots[p] then
                    if adoptBudget > 0 then
                        adopt(p, data)
                        adoptBudget = adoptBudget - 1
                    end
                end
                if slots[p] then
                    list[#list + 1] = p
                end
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
            disTarget, huntSpot, huntFormed, huntWaitAt = nil, nil, false, now
            mPhase, mStart, mEp, mReadyAt, mReadyCnt, mCoreCnt = "orb", now, 0, nil, 0, 0
            mMaxN, mGrowAt, mFallSpin, mBurstSpin, mFallStartY, mHasImp, mImpOff = 0, now, now * 0.22, 0, 152.0, false, Vector3.zero
            mLandCache, mRayParams, mGroundOffY, mImpactAt = {}, nil, 0, nil
            kPhase, kStart, kEp, kReadyAt, kReadyCnt, kCoreCnt = "clouds", now, 0, nil, 0, 0
            kMaxN, kGrowAt, kHasImp, kImpOff, kLandCache, kGroundOffY, kGroundAt, kImpactAt = 0, now, false, Vector3.zero, {}, 0, 0, nil
            kTargetPlr, kMorphStart, kAimAngle, kAimFlyT = nil, now, 0, 0
            kF.map, kF.lastParts, kF.lastN = nil, nil, nil
            perf.raftN, perf.mRayAt = -1, 0
            fwPhase, fwStart, fwEp, fwReadyAt, fwReadyCnt, fwCoreCnt = "gather", now, 0, nil, 0, 0
            fwMaxN, fwGrowAt, fwSpin0 = 0, now, now * 0.15
            for _, s in pairs(slots) do s.t0, s.pad, s.use, s.up, s.cmd, s.hold, s.goal, s.caged = nil, nil, nil, nil, nil, nil, nil, nil end
            lastText = nil
        end

        local pickCfg = FIX[kind]
        if pickCfg then
            local minCap = (kind == "dfirework") and fwMinParts
                or ((kind == "dmeteor" or kind == "dkirin") and meteorMinParts)
                or (huntMode and huntMinParts)
                or nil
            if minCap and minCap > pickCfg.count then
                pickCfg = { count = minCap, min = pickCfg.min, max = pickCfg.max }
            end
        end
        local picked = pick(list, pickCfg)
        if kind == "skyraft" then buildSkyRaft(picked) end

        if huntMode then
            if #picked < math.min(huntMinParts, math.max(3, math.floor(huntMinParts * 0.75))) then
                huntFormed, huntWaitAt, disTarget = false, now, nil
            end
            if not huntFormed then
                disTarget = nil
                huntSpot = pos
                if #picked >= huntMinParts then
                    local rdy = 0
                    for _, pp in ipairs(picked) do
                        local ss = slots[pp]
                        if ss and ss.goal and (pp.Position - ss.goal).Magnitude < (kind == "dtornado" and 24.0 or 14.0) then
                            rdy = rdy + 1
                        end
                    end
                    local need = math.max(1, math.floor(#picked * 0.72))
                    if (rdy >= need) or (now - (huntWaitAt or now) > 3.5) then
                        huntFormed = true
                    end
                else
                    huntWaitAt = now
                end
            end
            if huntFormed then
                if disTarget then
                    for _, v in ipairs(victims) do
                        if v.plr == disTarget then huntVictim = v break end
                    end
                end
                if not huntVictim then
                    huntVictim = (#victims > 0) and victims[math.random(1, #victims)] or nil
                    disTarget = huntVictim and huntVictim.plr or nil
                end
                local wantPos = (huntVictim and huntVictim.pos) or pos
                huntSpot = huntSpot or wantPos
                local chaseSpd = (kind == "dtornado") and 18.5 or ((kind == "dufo") and 15.5 or 14.5)
                local stepV = wantPos - huntSpot
                if stepV.Magnitude > chaseSpd * dt then
                    huntSpot = huntSpot + stepV.Unit * (chaseSpd * dt)
                else
                    huntSpot = wantPos
                end
                pos = huntSpot
            end
        end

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
            if mPhase == "orb" then
                mCoreCnt = #picked
                if #picked >= 4 and (now - mStart >= 1.55) then
                    mPhase, mStart, mGrowAt, mMaxN, mReadyAt, mHasImp = "pull", now, now, #picked, nil, false
                elseif #picked < 4 and (now - mStart > 1.55) then
                    mStart = now - 1.25
                end
            elseif mPhase == "pull" and #picked < meteorMinParts then
                mGrowAt, mReadyAt, mHasImp = now, nil, false
                mCoreCnt = #picked
                local rdy = 0
                for j = 1, #picked do
                    local pp = picked[j]
                    local ss = pp and slots[pp]
                    if ss and ss.goal and (pp.Position - ss.goal).Magnitude < 6.5 then rdy = rdy + 1 end
                end
                mReadyCnt = rdy
            elseif mPhase == "pull" then
                if mMaxN < meteorMinParts then
                    -- เพิ่งเก็บเศษครบขั้นต่ำ: รีเซ็ตเวลาเริ่มดูดล็อคเข้าดวงจันทร์รอบสุดท้ายให้เกลียววิ่งเข้าทรงเนียน
                    mStart = now
                end
                if #picked > mMaxN then
                    if #picked >= mMaxN + 4 then mReadyAt = nil end
                    mMaxN = #picked
                    mGrowAt = now
                end
                local checkN = #picked
                mCoreCnt = checkN
                local rdy = 0
                for j = 1, checkN do
                    local pp = picked[j]
                    local ss = pp and slots[pp]
                    if ss and ss.goal and (pp.Position - ss.goal).Magnitude < 6.5 then
                        rdy = rdy + 1
                    end
                end
                mReadyCnt = rdy
                local need = math.max(1, math.floor(checkN * 0.84))
                local readySphere = (now - mStart >= 1.15) and (rdy >= need) and (checkN >= 4 or now - mStart > 3.5)
                local timedOut = (checkN >= 6) and (now - mGrowAt > 11.0 or now - mStart > 18.0)
                if readySphere or timedOut then
                    mReadyAt = mReadyAt or now
                    if now - mReadyAt >= 0.45 then
                        if disLethal and #victims > 0 then
                            local pickV = victims[math.random(1, #victims)]
                            local off = (pickV.pos + (pickV.vel or Vector3.zero) * 0.25) - pos
                            local flatOff = Vector3.new(off.X, 0, off.Z)
                            if flatOff.Magnitude > 85 then flatOff = flatOff.Unit * 85 end
                            mImpOff = Vector3.new(flatOff.X, math.clamp(off.Y, -10, 48), flatOff.Z)
                            mHasImp = true
                        else
                            mHasImp = false
                        end
                        local ang = Fx.hash01(mEp * 17.3 + 3.1) * TAU
                        local rad = Fx.hash01(mEp * 29.7 + 7.9) * 14.0
                        local tx = mHasImp and mImpOff.X or (math.cos(ang) * rad)
                        local tz = mHasImp and mImpOff.Z or (math.sin(ang) * rad)
                        mGroundOffY = probeGroundSurfaceY(pos, tx, tz) - pos.Y
                        mReadyAt = nil
                        mPhase, mStart = "compress", now
                    end
                else
                    mReadyAt = nil
                end
            elseif mPhase == "compress" then
                if now - mStart >= 1.20 then
                    mFallStartY = 152.0
                    mImpactAt = nil
                    mPhase, mStart = "fall", now
                end
            elseif mPhase == "fall" then
                local elapsed = now - mStart
                if elapsed >= 0.90 then
                    local groundWorldY = pos.Y + mGroundOffY
                    local ang = Fx.hash01(mEp * 17.3 + 3.1) * TAU
                    local rad = Fx.hash01(mEp * 29.7 + 7.9) * 14.0
                    local tx = pos.X + (mHasImp and mImpOff.X or (math.cos(ang) * rad))
                    local tz = pos.Z + (mHasImp and mImpOff.Z or (math.sin(ang) * rad))
                    local hitR = math.clamp(3.2 + (math.max(#picked, 1) ^ (1 / 3)) * 3.85, 7.5, 31.0) + 30.0
                    local hitR2 = hitR * hitR
                    local touched, cnt = 0, #picked
                    for j = 1, cnt do
                        local pp = picked[j]
                        if pp and pp.Position.Y <= groundWorldY + 13.0 then
                            local dx, dz = pp.Position.X - tx, pp.Position.Z - tz
                            if dx * dx + dz * dz <= hitR2 then
                                touched = touched + 1
                            end
                        end
                    end
                    if touched >= math.max(1, math.floor(cnt * 0.24)) then
                        mImpactAt = mImpactAt or now
                    end
                    if (mImpactAt and (now - mImpactAt >= 0.07)) or elapsed >= 1.48 then
                        mImpactAt = nil
                        mPhase, mStart = "burst", now
                    end
                end
            elseif mPhase == "burst" then
                if now - mStart >= 2.35 then
                    mLandCache = {}
                    mRayParams = buildMeteorRayParams()
                    mPhase, mStart = "rest", now
                end
            elseif mPhase == "rest" then
                if now - mStart >= 3.6 then
                    mEp = mEp + 1
                    mLandCache, mRayParams, mImpactAt = {}, nil, nil
                    mPhase, mStart, mGrowAt, mMaxN, mReadyAt, mHasImp = "orb", now, now, 0, nil, false
                end
            end
        end

        local kTargetVictim = nil
        if kind == "dkirin" then
            local function trackKirinVictim(leadSec)
                if kTargetPlr then
                    for _, v in ipairs(victims) do
                        if v.plr == kTargetPlr then
                            kTargetVictim = v
                            local aimPos = v.pos + (leadSec > 0 and (v.vel * leadSec) or Vector3.zero)
                            local off = aimPos - pos
                            local flatOff = Vector3.new(off.X, 0, off.Z)
                            if flatOff.Magnitude > 115 then flatOff = flatOff.Unit * 115 end
                            local prevX, prevZ = kImpOff.X, kImpOff.Z
                            kImpOff = Vector3.new(flatOff.X, math.clamp(off.Y, -10, 55), flatOff.Z)
                            kHasImp = true
                            local moved = (flatOff.X - prevX) ^ 2 + (flatOff.Z - prevZ) ^ 2
                            if now - kGroundAt >= 0.16 or moved >= 14.0 then
                                kGroundOffY = probeGroundSurfaceY(pos, flatOff.X, flatOff.Z) - pos.Y
                                kGroundAt = now
                            end
                            return true
                        end
                    end
                end
                return false
            end

            if kPhase == "clouds" and #picked < meteorMinParts then
                kGrowAt, kReadyAt, kHasImp, kTargetPlr = now, nil, false, nil
                kCoreCnt = #picked
                local rdy = 0
                for j = 1, #picked do
                    local pp = picked[j]
                    local ss = pp and slots[pp]
                    if ss and ss.goal and (pp.Position - ss.goal).Magnitude < 12.0 then rdy = rdy + 1 end
                end
                kReadyCnt = rdy
            elseif kPhase == "clouds" then
                if #picked > kMaxN then
                    if #picked >= kMaxN + 3 then kReadyAt = nil end
                    kMaxN, kGrowAt = #picked, now
                end
                kCoreCnt = #picked
                local rdy = 0
                for j = 1, #picked do
                    local pp = picked[j]
                    local ss = pp and slots[pp]
                    if ss and ss.goal and (pp.Position - ss.goal).Magnitude < 12.0 then rdy = rdy + 1 end
                end
                kReadyCnt = rdy
                local need = math.max(1, math.floor(#picked * 0.80))
                local readyCloud = (rdy >= need) and (#picked >= 6 or now - kStart > 4.0)
                local timedOut = (#picked >= 6) and (now - kGrowAt > 10.0 or now - kStart > 18.0)
                if readyCloud or timedOut then
                    kReadyAt = kReadyAt or now
                    if now - kReadyAt >= 1.1 then
                        kMorphStart = now
                        kPhase, kStart = "morph", now
                    end
                else
                    kReadyAt = nil
                end
            elseif kPhase == "morph" then
                if now - kStart >= 2.9 then
                    kPhase, kStart = "soar", now
                end
            elseif kPhase == "soar" then
                if now - kStart >= 5.2 then
                    local flyElapsed = math.max(0, now - (kMorphStart or now))
                    kAimAngle = flyElapsed * 0.56 + kEp * 1.7
                    kAimFlyT = flyElapsed
                    if #victims > 0 then
                        local pickV = victims[math.random(1, #victims)]
                        kTargetPlr = pickV.plr
                        trackKirinVictim(0)
                    else
                        kTargetPlr, kHasImp = nil, false
                        local ang = Fx.hash01(kEp * 19.7 + 2.3) * TAU
                        local rad = Fx.hash01(kEp * 31.3 + 6.1) * 24.0
                        kGroundOffY = probeGroundSurfaceY(pos, math.cos(ang) * rad, math.sin(ang) * rad) - pos.Y
                        kGroundAt = now
                    end
                    kImpactAt = nil
                    kPhase, kStart = "aim", now
                end
            elseif kPhase == "aim" then
                if not trackKirinVictim(0.16) and #victims > 0 then
                    kTargetPlr = victims[math.random(1, #victims)].plr
                    kGroundAt = 0
                    trackKirinVictim(0.16)
                end
                if now - kStart >= 1.05 then
                    local tx = kHasImp and kImpOff.X or (kF.ix0 or 0)
                    local tz = kHasImp and kImpOff.Z or (kF.iz0 or 0)
                    kGroundOffY = probeGroundSurfaceY(pos, tx, tz) - pos.Y
                    kGroundAt = now
                    kImpactAt = nil
                    kPhase, kStart = "strike", now
                end
            elseif kPhase == "strike" then
                local elapsed = now - kStart
                if elapsed < 0.40 then
                    trackKirinVictim(0.16)
                end
                local groundWorldY = pos.Y + kGroundOffY
                local tx = pos.X + (kF.ix or 0)
                local tz = pos.Z + (kF.iz or 0)
                local lowHits, groundHits, cnt = 0, 0, #picked
                for j = 1, cnt do
                    local pp = picked[j]
                    if pp then
                        local py = pp.Position.Y
                        if py <= groundWorldY + 11.0 then
                            lowHits = lowHits + 1
                        end
                        if py <= groundWorldY + 15.0 then
                            local dx, dz = pp.Position.X - tx, pp.Position.Z - tz
                            if dx * dx + dz * dz <= 32.0 * 32.0 then
                                groundHits = groundHits + 1
                            end
                        end
                    end
                end
                local impacted = (elapsed >= 0.72) and (
                    (lowHits >= math.max(1, math.floor(cnt * 0.24)) and groundHits >= math.max(2, math.floor(cnt * 0.36)))
                    or (elapsed >= 1.25 and groundHits >= math.max(1, math.floor(cnt * 0.22)))
                )
                if impacted then
                    kImpactAt = kImpactAt or now
                end
                if (kImpactAt and (now - kImpactAt >= 0.08)) or elapsed >= 2.2 then
                    kImpactAt = nil
                    kPhase, kStart = "shockwave", now
                end
            elseif kPhase == "shockwave" then
                if now - kStart >= 1.95 then
                    kLandCache = {}
                    mRayParams = buildMeteorRayParams()
                    kPhase, kStart = "rest", now
                end
            elseif kPhase == "rest" then
                if now - kStart >= 3.0 then
                    kEp = kEp + 1
                    kLandCache, mRayParams, kTargetPlr, kImpactAt = {}, nil, nil, nil
                    kPhase, kStart, kGrowAt, kMaxN, kReadyAt, kHasImp = "clouds", now, now, #picked, nil, false
                end
            end
        end

        if kind == "dfirework" then
            if fwPhase == "gather" and #picked < fwMinParts then
                fwStart, fwGrowAt, fwReadyAt = now, now, nil
                fwCoreCnt = #picked
                local rdy = 0
                for j = 1, #picked do
                    local pp = picked[j]
                    local ss = pp and slots[pp]
                    if ss and ss.goal and (pp.Position - ss.goal).Magnitude < 4.5 then rdy = rdy + 1 end
                end
                fwReadyCnt = rdy
            elseif fwPhase == "gather" then
                if #picked > fwMaxN then
                    if #picked >= fwMaxN + 3 then fwReadyAt = nil end
                    fwMaxN = #picked
                    fwGrowAt = now
                end
                local checkN = #picked
                fwCoreCnt = checkN
                local rdy = 0
                for j = 1, checkN do
                    local pp = picked[j]
                    local ss = pp and slots[pp]
                    if ss and ss.goal and (pp.Position - ss.goal).Magnitude < 4.5 then rdy = rdy + 1 end
                end
                fwReadyCnt = rdy
                local need = math.max(1, math.floor(checkN * 0.88))
                local readyTight = (rdy >= need) and (checkN >= 4 or now - fwStart > 3.0)
                local timedOut = (checkN >= 5) and (now - fwGrowAt > 10.0 or now - fwStart > 18.0)
                if readyTight or timedOut then
                    fwReadyAt = fwReadyAt or now
                    if now - fwReadyAt >= 0.8 then
                        fwSpin0 = now * 0.15
                        fwPhase, fwStart = "burst", now
                    end
                else
                    fwReadyAt = nil
                end
            elseif fwPhase == "burst" then
                if now - fwStart >= 1.35 then
                    fwPhase, fwStart = "hold", now
                end
            elseif fwPhase == "hold" then
                if now - fwStart >= 10.0 then
                    fwEp = fwEp + 1
                    fwPhase, fwStart, fwGrowAt, fwMaxN, fwReadyAt = "gather", now, now, #picked, nil
                end
            end
        end

        if isDis and kind ~= "dhalo" then
            local fresh = R.on and (os.clock() - R.at) < 4
            local head = R.on and (fresh and "🎲 สุ่มได้! ภัยพิบัติที่จะเกิด → " or "🎲 ภัยพิบัติที่สุ่มไว้ → ") or "🌋 ภัยพิบัติที่จะเกิด → "
            local mapTh = R.mapThai(name)
            local line2 = name and ("แมพรอบนี้: " .. name .. (mapTh and (" (" .. mapTh .. ")") or "")) or "แมพรอบนี้: ยังไม่เริ่ม"
            local tc = TRAIL_COLORS[kind]
            local nextLine = (R.on and R.nextKind) and ("\nต่อไป (รอบหน้า) → " .. NAMES[R.nextKind]) or ""
            R.setBanner(head .. NAMES[kind] .. "\n" .. line2 .. nextLine, tc and tc.Keypoints[1].Value or Color3.fromRGB(255, 120, 90))
        else
            R.mapBanner(name)
        end
        local prefix = isDis and (R.on and "🎲 สุ่มได้: " or "ภัยพิบัติ: ") or (kind == "cage" and "ขังเป้า: " or (kind == "skyraft" and "บนฟ้า: " or "ช่วยคน: "))
        local text = prefix .. NAMES[kind] .. (name and (" · " .. name) or "")
        if kind == "dmeteor" then
            if #picked == 0 then
                text = text .. " · รอเศษ (" .. meteorMinParts .. " ชิ้น)"
            elseif mPhase == "orb" then
                text = text .. " · ยิงแกนหลุมดำแรงดึงดูดขึ้นฟ้า!"
            elseif mPhase == "pull" and #picked < meteorMinParts then
                text = text .. " · แรงดึงดูดดูดกลืนพิภพ " .. #picked .. "/" .. meteorMinParts .. " ชิ้น"
            elseif mPhase == "pull" then
                text = text .. (mReadyAt and (" · ดวงจันทร์เต็มดวง! (" .. #picked .. " ชิ้น)") or (" · พอกพูนดวงจันทร์หิน " .. mReadyCnt .. "/" .. mCoreCnt))
            elseif mPhase == "compress" then
                text = text .. " · ประสานมือบีบอัดดาราสวรรค์! (" .. #picked .. " ชิ้น)"
            elseif mPhase == "fall" then
                text = text .. " · ทิ้งดวงจันทร์ถล่มพิภพ!"
            elseif mPhase == "burst" then
                text = text .. " · มหาวิบัติคลื่นกระแทกถล่มเกาะ!"
            else
                text = text .. " · ซากดาราสวรรค์ " .. string.format("%.1f", math.max(0, 3.6 - (now - mStart))) .. " วิ"
            end
        elseif kind == "dkirin" then
            if #picked == 0 then
                text = text .. " · รอเศษ (" .. meteorMinParts .. " ชิ้น)"
            elseif kPhase == "clouds" and #picked < meteorMinParts then
                text = text .. " · ก่อเมฆอัสนีบาต " .. #picked .. "/" .. meteorMinParts .. " (พร้อม " .. kReadyCnt .. ")"
            elseif kPhase == "clouds" then
                text = text .. (kReadyAt and (" · ฟ้าแลบพร้อมจุติ! (" .. #picked .. " ชิ้น)") or (" · สะสมประจุสายฟ้า " .. kReadyCnt .. "/" .. kCoreCnt))
            elseif kPhase == "morph" then
                text = text .. " · จุติร่างมังกรสายฟ้าคิริน!"
            elseif kPhase == "soar" then
                text = text .. " · โฉบคำรามเหนือเกาะ " .. string.format("%.1f", math.max(0, 5.2 - (now - kStart))) .. " วิ"
            elseif kPhase == "aim" then
                text = text .. (kTargetPlr and (" · ขดร่างล็อคเป้า: " .. kTargetPlr.Name .. "!") or " · ขดร่างชาร์จอัสนี!")
            elseif kPhase == "strike" then
                text = text .. (kTargetPlr and (" · ทะยานฟาดสายฟ้าใส่ " .. kTargetPlr.Name .. "!") or " · ทะยานฟาดสายฟ้า!")
            elseif kPhase == "shockwave" then
                text = text .. " · เสาฟ้าผ่าคิรินพิพากษา!"
            else
                text = text .. " · สลายประจุ " .. string.format("%.1f", math.max(0, 3.0 - (now - kStart))) .. " วิ"
            end
        elseif kind == "dfirework" then
            if #picked == 0 then
                text = text .. " · รอเศษ (" .. fwMinParts .. " ชิ้น)"
            elseif fwPhase == "gather" and #picked < fwMinParts then
                text = text .. " · อัดแกนแน่น " .. #picked .. "/" .. fwMinParts .. " (เข้าจุด " .. fwReadyCnt .. ")"
            elseif fwPhase == "gather" then
                text = text .. (fwReadyAt and (" · อัดแน่นพร้อมระเบิด! (" .. #picked .. " ชิ้น)") or (" · ดูดอัดแกน " .. fwReadyCnt .. "/" .. fwCoreCnt))
            elseif fwPhase == "burst" then
                text = text .. " · ระเบิดพลุยักษ์ทั้งแมพ!"
            else
                text = text .. " · ค้างกลางฟ้า " .. string.format("%.1f", math.max(0, 10.0 - (now - fwStart))) .. " วิ"
            end
        elseif huntMode then
            if not huntFormed then
                text = text .. " · ก่อตัวกลางแมพ " .. #picked .. "/" .. huntMinParts
            else
                text = text .. (huntVictim and (" · ล่า: " .. huntVictim.plr.Name) or " · รอคนในแมพ")
                    .. " · " .. #picked .. " ชิ้น"
            end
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
        elseif kind == "skyraft" then
            text = text .. string.format(" · %d ชิ้น (%.0f×%.0f)", #picked, raftW, raftL)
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

        if kind == "dkirin" and #picked > 0 then
            prepareKirinFrame(picked, now)
        end

        local order = {}
        for j, p in ipairs(picked) do order[p] = j end

        local meteorSpd = (mPhase == "fall") and 840
            or ((mPhase == "burst") and 760
            or ((mPhase == "compress") and 220
            or ((mPhase == "orb") and 145
            or ((mPhase == "pull") and 165 or 110))))
        local kirinSpd = (kPhase == "strike") and 880
            or ((kPhase == "shockwave") and 620
            or ((kPhase == "aim") and 210
            or ((kPhase == "morph" or kPhase == "soar") and 165
            or ((kPhase == "clouds") and 85 or 110))))
        local fwSpd = (fwPhase == "burst") and 420 or ((fwPhase == "gather") and 110 or 85)
        local tornadoSpd = math.clamp(150 + #picked * 1.8, 160, 420)
        local volcanoSpd = 460
        local volcanoConeN = (kind == "dvolcano") and math.max(math.floor(#picked * 0.42), 1) or 0
        local modeSpeed = (kind == "dmeteor") and meteorSpd
            or ((kind == "dkirin") and kirinSpd
            or ((kind == "dfirework") and fwSpd
            or ((kind == "dtornado") and tornadoSpd
            or ((kind == "dvolcano") and volcanoSpd
            or ((kind == "skyraft") and 130
            or (isDis and DSPEED or ((kind == "phoenix") and PSPEED or ((kind == "cage") and CSPEED or SPEED))))))))
        local stagger = (kind == "dmeteor") and ((mPhase == "orb" or mPhase == "pull") and 0.012 or 0)
            or ((kind == "dkirin") and ((kPhase == "clouds") and 0.02 or 0.001)
            or ((kind == "dfirework") and ((fwPhase == "gather") and 0.01 or 0)
            or ((kind == "dtornado" or kind == "dvolcano") and 0.004
            or ((kind == "skyraft") and 0.01
            or (isDis and 0.025 or ((kind == "phoenix") and 0.025 or ((kind == "cage") and 0.04 or 0.1)))))))
        local rotResp = ((kind == "dkirin" and (kPhase == "strike" or kPhase == "shockwave")) or (kind == "dmeteor" and (mPhase == "fall" or mPhase == "burst"))) and 110
            or ((kind == "dvolcano") and 75
            or ((kind == "dmeteor" or kind == "dkirin" or kind == "dfirework") and 58
            or ((kind == "dtornado") and 45
            or ((kind == "skyraft") and 28 or (isDis and 22 or ((kind == "phoenix" or kind == "cage") and 18 or 8))))))
        local cageWallN = (kind == "cage") and cageSplit(#picked) or 0
        local trailCol = TRAIL_COLORS[kind] or DEFAULT_TRAIL
        local free = 1
        for _, p in ipairs(list) do
            local s = slots[p]
            local j = order[p]
            local goal, rot, speed = nil, nil, modeSpeed
            local closeVictim, hazardHit = nil, false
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
                        local chibakuPull = (mPhase == "pull" and p.Position.Y <= (pos.Y + 42.0))
                        local meteorSolid = (mPhase == "burst" or mPhase == "rest" or chibakuPull or (mPhase == "fall" and (now - mStart) >= 0.40))
                        local kirinSolid = (kPhase == "shockwave" or (kPhase == "strike" and p.Position.Y <= (pos.Y + kGroundOffY + 42.0)))
                        local allowSolid = (kind ~= "dmeteor" or meteorSolid) and (kind ~= "dkirin" or kirinSolid) and (kind ~= "dfirework" or (fwPhase == "burst" and (now - fwStart) >= 0.35))
                        local safeMe = (not myPos) or ((p.Position - myPos).Magnitude > 9 and (goal - myPos).Magnitude > 9)
                        p.CanCollide = allowSolid and safeMe
                        if allowSolid and safeMe and now >= s.t0 then
                            local tv, nearD = findCloseHazardVictim(kind, p.Position, victims)
                            local hitR = (kind == "dmeteor" and (mPhase == "fall" or mPhase == "burst")) and 44.0
                                or ((kind == "dmeteor" and chibakuPull) and 18.0
                                or ((kind == "dvolcano") and ((j > volcanoConeN) and 24.0 or 15.0)
                                or ((kind == "dkirin" and (kPhase == "strike" or kPhase == "shockwave")) and 24.0
                                or ((kind == "dtornado") and math.clamp(14.0 + #picked * 0.08, 15.0, 24.0) or 11.5))))
                            if tv and nearD <= hitR then
                                closeVictim, hazardHit = tv, true
                            end
                        end
                    else
                        p.CanCollide = false
                    end
                end
                if now < s.t0 then goal = s.cmd end
            end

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

            local kirinSurge = (kind == "dkirin") and (kPhase == "strike" or kPhase == "shockwave")
            local chibakuPull = (kind == "dmeteor") and (mPhase == "pull")
            local meteorApoc = (kind == "dmeteor") and (mPhase == "burst" or (mPhase == "fall" and (now - mStart) >= 0.40))
            local volcanoSurge = (kind == "dvolcano") and (j ~= nil and j > volcanoConeN)
            local tornadoFury = (kind == "dtornado")
            local fwBurst = (kind == "dfirework") and (fwPhase == "burst")
            s.data.align.MaxForce = math.huge
            s.data.align.MaxVelocity = hazardHit
                and math.max(modeSpeed, meteorApoc and 980 or (volcanoSurge and 780 or (kirinSurge and 740 or (tornadoFury and 360 or (chibakuPull and 260 or 120)))))
                or modeSpeed
            if not s.origResp then s.origResp = s.data.align.Responsiveness end
            local wantResp = (kirinSurge or meteorApoc) and 200
                or (volcanoSurge and 190
                or (fwBurst and 160
                or (tornadoFury and 135 or s.origResp)))
            if s.data.align.Responsiveness ~= wantResp then
                s.data.align.Responsiveness = wantResp
            end
            local wakeY = 0
            if (kind == "cage" and cageLocked)
                or kind == "skyraft"
                or (kind == "dmeteor" and (mPhase == "rest" or mPhase == "compress"))
                or (kind == "dkirin" and kPhase == "rest") then
                wakeY = (((math.floor(now * 8) + (j or 0)) % 2 == 0) and 0.004 or -0.004)
            end
            s.data.align.Position = s.cmd + Vector3.new(0, wakeY, 0)
            if hazardHit and closeVictim then
                if s.rot then s.rot.MaxTorque = 0 end
                local diff = (closeVictim.pos + closeVictim.vel * 0.06) - p.Position
                local skyBias = (kind == "dufo" or kind == "dtornado" or kind == "dearthquake" or kind == "dhalo")
                local fDir = (diff.Magnitude > 0.05 and diff.Unit or Y)
                if chibakuPull then
                    -- แรงดึงดูดจิบาคุเท็นเซ ดูดร่างเป้าหมายลอยขึ้นสู่แกนหลุมดำบนฟ้า!
                    local toSkyCore = safeUnit((pos + Vector3.new(0, 152.0, 0)) - p.Position, Y)
                    fDir = safeUnit(fDir * 0.55 + toSkyCore * 1.65, Y)
                elseif meteorApoc then
                    fDir = (fDir + Vector3.new(0, 0.78, 0)).Unit
                elseif volcanoSurge or kind == "dvolcano" then
                    fDir = (fDir + Vector3.new(0, 0.65, 0)).Unit
                elseif kirinSurge then
                    fDir = (fDir + Vector3.new(0, 0.60, 0)).Unit
                elseif tornadoFury then
                    fDir = (fDir + Vector3.new(0, 1.45, 0)).Unit
                elseif skyBias then
                    fDir = (fDir + Vector3.new(0, 1.35, 0)).Unit
                end
                local hitSpd = meteorApoc and 920
                    or (chibakuPull and 215
                    or ((volcanoSurge or kind == "dvolcano") and 620
                    or (kirinSurge and 620
                    or (tornadoFury and 260
                    or ((kind == "dmeteor" or kind == "dkirin") and math.max(modeSpeed, 130) or (skyBias and 105 or 115))))))
                p.AssemblyLinearVelocity = fDir * hitSpd
                p.AssemblyAngularVelocity = meteorApoc and Vector3.new(650, 650, 650)
                    or ((volcanoSurge or kind == "dvolcano") and Vector3.new(520, 520, 520)
                    or ((kirinSurge or tornadoFury) and Vector3.new(420, 420, 420)
                    or Vector3.new(260, 260, 260)))
            else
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
            if s.trail then
                if s.trailColor ~= trailCol then
                    s.trail.Color = trailCol
                    s.trailColor = trailCol
                end
                local wantLife = meteorApoc and 0.75
                    or ((volcanoSurge or fwBurst) and 0.65
                    or (kirinSurge and 0.55
                    or (tornadoFury and 0.50 or 0.35)))
                if s.trailLife ~= wantLife then
                    s.trail.Lifetime = wantLife
                    s.trail.Transparency = (meteorApoc or kirinSurge or fwBurst or volcanoSurge) and NumberSequence.new(0.02, 1)
                        or (tornadoFury and NumberSequence.new(0.18, 1) or NumberSequence.new(0.45, 1))
                    s.trailLife = wantLife
                end
            end
            for _, o in ipairs(s.off) do o.Enabled = false end
        end
        drawCircle((huntMode and huntVictim and huntVictim.root) or (kind == "dkirin" and (kPhase == "aim" or kPhase == "strike") and kTargetVictim and kTargetVictim.root) or (useMap and nil or root), now)
    end))

    addSwitch(PageRemote, "📏 ฟิคจำนวน/ขนาดเศษ", "ใช้เฉพาะโหมดช่วยคน",
        fixOn, C.Green, false, function(on)
            fixOn = on
            CFG.set("fix", on)
        end)
    addSwitch(PageRemote, "🔥 ภัยพิบัติอันตราย (ชน/ซัดปลิวท้าทาย)", "เปิดให้โหมดภัยพิบัติชน/ปัดปลิวท้าทายเอาตัวรอดได้จริง (ไม่ดีดวาร์ป)",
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
    local dualAnchor = CFG.get("dualAnchor", true)
    local real, copy, deadConn, realDeadConn = nil, nil, nil, nil
    local realName, saved, realParts = nil, nil, {}
    local godConn, godChar, godOrig = nil, nil, {}
    local holdPos, pinPos, safeCF = nil, nil, nil
    local underY, underAt, underXZ = nil, 0, nil
    local dualPos, dualAt, wasDual = nil, 0, false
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
        elseif pos.Y > 125 then
            onTowerArea = true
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
        local cloakDriven = (CloakActive or ClaimingGhost) and (ActiveHidePos ~= nil)
        local autoDual = (not cloakDriven) and dualAnchor and State and (State.Mode ~= "NONE")
        local isDual = cloakDriven or autoDual
        if wasDual and not isDual then
            pinPos = nil
            underY = nil
        end
        wasDual = isDual
        if not afterPhysics and (not isDual) and pinPos and cr and (rr.Position - pinPos).Magnitude > TP_JUMP then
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
        if cloakDriven then
            pinPos = ActiveHidePos
        elseif autoDual then
            local now = os.clock()
            if (not dualPos) or (now - dualAt >= 0.45) then
                dualAt = now
                local pt = (Fx.campPoint and Fx.campPoint()) or getFocusPos() or (cr and cr.Position) or holdPos
                if pt then
                    dualPos = makeUnderDebrisPoint and makeUnderDebrisPoint(pt) or Vector3.new(pt.X, math.min(pt.Y, underFor(pt)), pt.Z)
                end
            end
            if dualPos then
                pinPos = dualPos
            else
                local base = cr and cr.Position or holdPos
                if not base then return end
                pinPos = Vector3.new(base.X, math.min(base.Y, underFor(base)), base.Z)
            end
        else
            local base = cr and cr.Position or holdPos
            if not base then return end
            pinPos = Vector3.new(base.X, math.min(base.Y, underFor(base)), base.Z)
        end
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
        task.wait(0.08)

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

    Fx.isVanished = function()
        return copy ~= nil and real ~= nil and real.Parent ~= nil
    end
    Fx.isDualAnchored = function()
        return wasDual
    end

    addSwitch(PageRemote, "👻 หายตัว (คนอื่นมองไม่เห็น)",
        "เราเดินปกติ เห็นตัวเองโปร่ง ๆ · ตัวจริงซ่อนใต้ดินตามเรา",
        enabled, C.Violet, true, function(on)
            enabled = on
            CFG.set("vanish", on)
        end)
    addSwitch(PageRemote, "🔗 Dual-Anchor (ตัวจริงเกาะเศษ ตัวปลอมเดินอิสระ)",
        "ตอนหายตัว + เปิดโหมด: ตัวจริงจะคุมตำแหน่งใต้กลุ่มเศษอัตโนมัติ เราเดินดูรอบแมพ/หอได้อิสระ",
        dualAnchor, C.Cyan, false, function(on)
            dualAnchor = on
            CFG.set("dualAnchor", on)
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

    -- ===== ✈️ ตรวจคนบิน / ลอยกลางอากาศ / ออกไปข้างแมพ (ไม่มีพื้นใต้เท้า) =====
    -- หลักการ: ต้อง "ลอยต่อเนื่อง" + "สูงจากพื้นจริงใต้เท้า" + "ไม่ได้กำลังตกแบบแรงโน้มถ่วง"
    local AIR_MIN_TIME   = 1.6   -- ลอยต่อเนื่องอย่างน้อย (วินาที) กันกระโดด/โดนเด้ง
    local AIR_MIN_HEIGHT = 18    -- สูงจากพื้นใต้เท้าอย่างน้อย (studs)
    local FALL_SPEED     = -55   -- ตกเร็วกว่านี้ = ตกจริง ไม่ใช่บิน
    local GROUND_RAY     = 250   -- ยิงเรย์ลงหาพื้นไกลสุด (ไม่เจอ = ไม่มีพื้นเลย)
    local AIR_SKIP = {
        [Enum.HumanoidStateType.Swimming] = true,
        [Enum.HumanoidStateType.Climbing] = true,
        [Enum.HumanoidStateType.Seated]   = true,
        [Enum.HumanoidStateType.Dead]     = true,
        [Enum.HumanoidStateType.Ragdoll]  = true,
    }
    local airState = {}
    local exCache, exAt = {}, 0
    local flyParams = RaycastParams.new()
    flyParams.FilterType = Enum.RaycastFilterType.Exclude
    flyParams.IgnoreWater = true

    local function heightAbove(pos)
        local now = os.clock()
        if now - exAt > 0.5 then
            exAt = now
            exCache = {}
            for _, p in ipairs(Players:GetPlayers()) do
                if p.Character then exCache[#exCache + 1] = p.Character end
            end
            if _G.__NDSRealChar and _G.__NDSRealChar.Parent then
                exCache[#exCache + 1] = _G.__NDSRealChar
            end
        end
        local ex = {}
        for i = 1, #exCache do ex[i] = exCache[i] end
        for _ = 1, 8 do
            flyParams.FilterDescendantsInstances = ex
            local res = workspace:Raycast(pos, Vector3.new(0, -GROUND_RAY, 0), flyParams)
            if not res then return math.huge end   -- ไม่มีพื้นใต้เท้าเลย
            local hit = res.Instance
            if hit == workspace.Terrain or (hit:IsA("BasePart") and hit.Anchored and hit.CanCollide) then
                return pos.Y - res.Position.Y
            end
            ex[#ex + 1] = hit                      -- ข้ามชิ้นที่ไม่ใช่พื้นจริง (ของตกค้าง/โปร่ง)
        end
        return math.huge
    end

    local function checkFlying(plr, root, hum)
        local now = os.clock()
        local st = airState[plr]
        if not st then
            st = { since = nil, last = 0, at = 0, val = false, h = 0 }
            airState[plr] = st
        end
        if now - st.at < 0.12 then return st.val, st.h end
        local okS, state = pcall(function() return hum:GetState() end)
        local airborne = hum.FloorMaterial == Enum.Material.Air and not (okS and AIR_SKIP[state])
        if now - st.last > 1.2 then st.since = nil end   -- ไม่ได้เช็คนาน = เริ่มนับใหม่
        st.last = now
        if airborne then st.since = st.since or now else st.since = nil end
        local val, h = false, 0
        if st.since then
            h = heightAbove(root.Position)
            local airTime = now - st.since
            local vy = root.AssemblyLinearVelocity.Y
            local falling = vy < FALL_SPEED
            -- เคยโดนตัดสินว่าบินแล้ว ให้ค้างไว้จนกว่าจะลงใกล้พื้น (กันกระพริบตอนพุ่งลง)
            val = airTime >= AIR_MIN_TIME and ((h >= AIR_MIN_HEIGHT and not falling) or (st.val and h >= 6))
        end
        st.at, st.val, st.h = now, val, h
        return val, h
    end
    trackConn(Players.PlayerRemoving:Connect(function(p) airState[p] = nil end))

    -- เรียกใช้จากที่อื่นได้: Fx.isFlying(plr) -> (บินอยู่ไหม, สูงจากพื้นกี่ studs)
    Fx.isFlying = function(plr)
        local ok, root, hum = isAlive(plr)
        if not ok then return false, 0 end
        return checkFlying(plr, root, hum)
    end

    local function inMap(plr)
        local ok, root, hum = isAlive(plr)
        if not ok then return false end
        if State.HasMap and State.HasTower then
            local p = root.Position
            if not (p.Y > groundY() - 8 and flat(p, vecOf("Map")) < flat(p, vecOf("Tower"))) then
                return false
            end
            -- บินลอย/ไม่มีพื้นใต้เท้า (บินไปข้างแมพ) = ไม่นับว่าอยู่ในแมพ
            return not checkFlying(plr, root, hum)
        end
        -- Fallback ก่อนมาร์คหอ/แมพ: ใน NDS คนที่อยู่ในรอบบนเกาะจะมี SurvivalTag
        return plr.Character:FindFirstChild("SurvivalTag") ~= nil and not checkFlying(plr, root, hum)
    end
    Fx.isInMap = inMap

    Fx.where = function(plr)
        local ok, root, hum = isAlive(plr)
        if not ok then return "[💀] " end
        if State.HasMap and State.HasTower then
            local p = root.Position
            if flat(p, vecOf("Map")) >= flat(p, vecOf("Tower")) then return "[🗼หอ] " end
            if p.Y <= groundY() - 8 then return "[⬇️ใต้ดิน] " end
            if checkFlying(plr, root, hum) then return "[✈️บิน] " end
            return "[🏝️แมพ] "
        end
        return plr.Character:FindFirstChild("SurvivalTag") and "[🏝️แมพ] " or ""
    end

    local function whereRank(plr)
        local ok, root, hum = isAlive(plr)
        if not ok then return 4 end
        if State.HasMap and State.HasTower then
            local p = root.Position
            if flat(p, vecOf("Map")) >= flat(p, vecOf("Tower")) then return 3 end
            if p.Y <= groundY() - 8 or checkFlying(plr, root, hum) then return 2 end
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
                local physC = (Fx.getPhysChar and Fx.getPhysChar()) or LocalPlayer.Character
                local myHRP = getCharRootPart(physC)
                if myHRP and flat(myHRP.Position, vecOf("Map")) >= flat(myHRP.Position, vecOf("Tower")) then
                    myHRP.AssemblyLinearVelocity = Vector3.zero
                    myHRP.CFrame = CFrame.new(surface())
                end
                setPermanentVoidCloak(true)
            end
            -- v15: ไม่เปิดโหมด/ภัยพิบัติของรอบที่แล้วให้เอง (ปิดไว้ รอผู้ใช้กดเปิดเอง)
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
            local isDualView = (_G.__NDSRealChar and _G.__NDSRealChar.Parent) ~= nil
            if CloakActive and not isDualView then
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

-- ===== 🌐 Hop เซิฟเวอร์คนเยอะๆ =====
_G.__NDSHop = [==[
;(function()
    local CFG = _G.__NDSModCfg or { get = function(_, d) return d end, set = function() end }
    local HttpService = game:GetService("HttpService")
    local TeleportService = game:GetService("TeleportService")

    local hopping = false
    local hopToken = 0
    local queue, qIdx, tries = {}, 0, 0
    local currentId = nil
    local failedIds = {}
    local hopBtns = {}

    local function setHopUI(txt, col)
        for _, b in ipairs(hopBtns) do
            if b and b.Parent then
                b.Text = txt
                if col then b.TextColor3 = col end
            end
        end
    end

    local function defaultLabel()
        return string.format("🌐 Hop เซิฟคนเยอะๆ (ตอนนี้ %d คน)", #Players:GetPlayers())
    end

    local function resetHop(msg)
        hopping = false
        currentId = nil
        setHopUI(defaultLabel(), C.Green)
        if msg then refreshStatus(msg) end
    end

    local function getVisited()
        local raw = CFG.get("hopVisited", {})
        local out, nowT = {}, os.time()
        if type(raw) == "table" then
            for id, ts in pairs(raw) do
                if type(id) == "string" and type(ts) == "number" and (nowT - ts) < 600 then
                    out[id] = ts
                end
            end
        end
        return out
    end

    local function markVisited(id)
        if type(id) ~= "string" or id == "" then return end
        local v = getVisited()
        v[id] = os.time()
        CFG.set("hopVisited", v)
    end

    local function fetchJson(url)
        local ok, body = pcall(function() return game:HttpGet(url) end)
        if not ok or type(body) ~= "string" or #body < 2 then
            local req = request or http_request or (syn and syn.request) or (http and http.request)
            if req then
                local ok2, res = pcall(req, { Url = url, Method = "GET" })
                if ok2 and type(res) == "table" and type(res.Body) == "string" then
                    body = res.Body
                    ok = true
                end
            end
        end
        if not ok or type(body) ~= "string" or #body < 2 then return nil end
        local ok3, decoded = pcall(function() return HttpService:JSONDecode(body) end)
        if not ok3 or type(decoded) ~= "table" then return nil end
        return decoded
    end

    local function collectServers(excludeFull)
        local placeId = game.PlaceId
        local curJob = game.JobId
        local visited = getVisited()
        local fresh, stale = {}, {}
        local seen = {}
        local cursor = ""

        for page = 1, 3 do
            local url = string.format(
                "https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Desc&limit=100%s%s",
                placeId,
                excludeFull and "&excludeFullGames=true" or "",
                cursor ~= "" and ("&cursor=" .. HttpService:UrlEncode(cursor)) or ""
            )
            local data = fetchJson(url)
            if not data or type(data.data) ~= "table" then break end

            for _, s in ipairs(data.data) do
                local id = s.id
                local playing = tonumber(s.playing) or 0
                local maxP = tonumber(s.maxPlayers) or 0
                local ping = tonumber(s.ping) or 999
                if type(id) == "string" and id ~= "" and id ~= curJob and not seen[id] and not failedIds[id] then
                    if maxP > 0 and playing > 0 and playing < maxP then
                        seen[id] = true
                        -- ให้คะแนนเซิฟคนเยอะสุด (ถ้าเหลือแค่ 1 ที่ว่าง หักนิดนึงให้ลองเซิฟที่เหลือ 2 ที่ก่อนจะได้ไม่ชนเต็ม)
                        local openSlots = maxP - playing
                        local score = (maxP >= 12 and openSlots == 1) and (playing - 1.5) or playing
                        local item = { id = id, playing = playing, maxPlayers = maxP, ping = ping, score = score }
                        if visited[id] then
                            stale[#stale + 1] = item
                        else
                            fresh[#fresh + 1] = item
                        end
                    end
                end
            end

            if #fresh >= 12 then break end
            local nxt = data.nextPageCursor
            if type(nxt) ~= "string" or nxt == "" then break end
            cursor = nxt
            task.wait(0.2)
        end

        local function sortDesc(a, b)
            if a.score ~= b.score then return a.score > b.score end
            if a.playing ~= b.playing then return a.playing > b.playing end
            return a.ping < b.ping
        end
        table.sort(fresh, sortDesc)
        table.sort(stale, sortDesc)

        local list = {}
        for _, it in ipairs(fresh) do list[#list + 1] = it end
        for _, it in ipairs(stale) do list[#list + 1] = it end
        return list
    end

    local tryNext
    tryNext = function(tok)
        if not hopping or tok ~= hopToken then return end
        tries = tries + 1
        qIdx = qIdx + 1
        local srv = queue[qIdx]
        if not srv or tries > 6 then
            resetHop("หาเซิฟว่างที่คนเยอะไม่ได้ (อาจเต็มหมด) ลองกดใหม่")
            return
        end

        currentId = srv.id
        local label = string.format("🚀 กำลังย้าย (%d/%d คน)...", srv.playing, srv.maxPlayers)
        setHopUI(label, C.Amber)
        refreshStatus(string.format("🌐 ย้ายไปเซิฟคนเยอะ (%d/%d คน | ping %dms)", srv.playing, srv.maxPlayers, math.floor(srv.ping)))

        markVisited(game.JobId)
        markVisited(srv.id)

        local ok, err = pcall(function()
            TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, LocalPlayer)
        end)
        if not ok then
            failedIds[srv.id] = true
            refreshStatus("⚠️ ย้ายไม่สำเร็จ ลองเซิฟถัดไป...")
            task.delay(0.45, function() tryNext(tok) end)
            return
        end

        -- กันค้างถ้า Roblox เงียบไม่แจ้ง TeleportInitFailed
        task.delay(10, function()
            if hopping and tok == hopToken and currentId == srv.id then
                failedIds[srv.id] = true
                refreshStatus("⏳ ย้ายช้าเกินไป ลองเซิฟถัดไป...")
                tryNext(tok)
            end
        end)
    end

    trackConn(TeleportService.TeleportInitFailed:Connect(function(player, result, errMsg)
        if not hopping or player ~= LocalPlayer then return end
        if currentId then failedIds[currentId] = true end
        local tok = hopToken
        refreshStatus("⚠️ เซิฟเต็ม/เข้าไม่ได้ กำลังลองเซิฟถัดไป...")
        setHopUI("⏳ เซิฟเต็ม · ลองเซิฟถัดไป...", C.Amber)
        task.delay(0.5, function() tryNext(tok) end)
    end))

    local function updateCountLabel()
        if not hopping then setHopUI(defaultLabel(), C.Green) end
    end
    trackConn(Players.PlayerAdded:Connect(updateCountLabel))
    trackConn(Players.PlayerRemoving:Connect(function() task.defer(updateCountLabel) end))

    Fx.registerHopBtn = function(btn)
        hopBtns[#hopBtns + 1] = btn
        btn.Text = hopping and "⏳ กำลังหาเซิฟคนเยอะๆ..." or defaultLabel()
        btn.TextColor3 = hopping and C.Amber or C.Green
    end

    Fx.serverHopHighPop = function()
        if hopping then
            hopToken = hopToken + 1
            resetHop("ยกเลิกการ Hop เซิฟ")
            return
        end
        hopping = true
        hopToken = hopToken + 1
        local tok = hopToken
        tries, qIdx, currentId, queue = 0, 0, nil, {}
        setHopUI("⏳ กำลังหาเซิฟคนเยอะๆ...", C.Amber)
        refreshStatus("🌐 กำลังค้นหาเซิฟเวอร์คนเยอะๆ...")

        task.spawn(function()
            local list = collectServers(true)
            if #list == 0 then
                list = collectServers(false)
            end
            if not hopping or tok ~= hopToken then return end
            if #list == 0 then
                failedIds = {}
                resetHop("⚠️ ไม่พบเซิฟอื่น (หรือติดลิมิต API) ลองใหม่อีกครั้ง")
                return
            end
            queue = list
            tryNext(tok)
        end)
    end
end)()
]==]

-- ===== ✨ หน้า Dashboard UI ใหม่ (v19 · Compact Dark Slate · Bottom Nav · Zero Polling) =====
_G.__NDSCleanUI = [==[
;(function()
    local CFG = _G.__NDSModCfg or { get = function(_, d) return d end, set = function() end }

    -- 1) โครงสร้างหน้าต่างหลัก (กะทัดรัด รองรับทั้งมือถือและคอม)
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
    local W = math.clamp(vp.X - 24, 336, 404)
    local H = math.clamp(vp.Y - 24, 390, 512)
    Main.Size = UDim2.new(0, W, 0, H)
    Main.Position = UDim2.new(0.5, -math.floor(W / 2), 0.5, -math.floor(H / 2))
    Main.BackgroundColor3 = C.Bg

    -- สไตล์ปุ่มโหมดตอนไม่ได้เปิดให้เป็น Dark Slate สะอาดตา (สีเน้นเฉพาะอันที่เปิด)
    local function styleModeBtnCalm(btn, act, col, actTxt)
        if not btn then return end
        btn.BackgroundColor3 = act and col or C.Surface
        btn.TextColor3 = act and actTxt or C.Text
        local st = btn:FindFirstChildOfClass("UIStroke")
        if st then
            st.Color = act and col or C.Stroke
            st.Transparency = act and 0.1 or 0.55
        end
    end

    local function stopEverything()
        if State.Mode ~= "NONE" then setMode("NONE") end
        if State.BodyTroll ~= "NONE" then stopBodyTroll(true) end
        refreshStatus("หยุดทั้งหมดแล้ว")
    end

    -- 2) Header กะทัดรัด + Badge เวอร์ชัน + Live Debris Pill + ปุ่มหยุดด่วน (⏹) + ปุ่มย่อ (–)
    Header.Size = UDim2.new(1, 0, 0, 42)
    Header.BackgroundColor3 = C.Header
    TitleLbl.Text = "NDS Hub"
    TitleLbl.Font = Enum.Font.GothamBlack
    TitleLbl.TextSize = 14
    TitleLbl.Position = UDim2.new(0, 12, 0, 5)
    TitleLbl.Size = UDim2.new(0, 74, 0, 18)

    local verBadge = Instance.new("TextLabel")
    verBadge.Size = UDim2.new(0, 32, 0, 16)
    verBadge.Position = UDim2.new(0, 84, 0, 6)
    verBadge.BackgroundColor3 = C.SurfaceAlt
    verBadge.Text = "v20"
    verBadge.TextColor3 = C.Cyan
    verBadge.Font = Enum.Font.GothamBold
    verBadge.TextSize = 10
    verBadge.Parent = Header
    addCorner(verBadge, 5)
    addStroke(verBadge, C.Cyan, 1, 0.55)

    SubLbl.Text = "Dual-Anchor · พร้อมใช้งาน"
    SubLbl.Position = UDim2.new(0, 12, 0, 23)
    SubLbl.Size = UDim2.new(1, -154, 0, 14)
    SubLbl.TextSize = 10
    SubLbl.TextTruncate = Enum.TextTruncate.AtEnd

    local DebrisPill = Instance.new("TextLabel")
    DebrisPill.Size = UDim2.new(0, 68, 0, 24)
    DebrisPill.Position = UDim2.new(1, -138, 0.5, -12)
    DebrisPill.BackgroundColor3 = C.Surface
    DebrisPill.Text = "🟢 0/0"
    DebrisPill.TextColor3 = C.SubText
    DebrisPill.Font = Enum.Font.GothamBold
    DebrisPill.TextSize = 10
    DebrisPill.Parent = Header
    addCorner(DebrisPill, 8)
    local DebrisStroke = addStroke(DebrisPill, C.Stroke, 1, 0.45)

    MinBtn.Size = UDim2.new(0, 26, 0, 26)
    MinBtn.Position = UDim2.new(1, -35, 0.5, -13)
    MinBtn.BackgroundColor3 = C.SurfaceAlt

    local StopAllBtn = Instance.new("TextButton")
    StopAllBtn.Size = UDim2.new(0, 26, 0, 26)
    StopAllBtn.Position = UDim2.new(1, -65, 0.5, -13)
    StopAllBtn.BackgroundColor3 = C.SurfaceAlt
    StopAllBtn.Text = "⏹"
    StopAllBtn.TextColor3 = C.Red
    StopAllBtn.Font = Enum.Font.GothamBold
    StopAllBtn.TextSize = 12
    StopAllBtn.AutoButtonColor = false
    StopAllBtn.Parent = Header
    addCorner(StopAllBtn, 7)
    addStroke(StopAllBtn, C.Red, 1, 0.5)
    StopAllBtn.MouseButton1Click:Connect(stopEverything)

    -- 3) Floating Pill ตอนย่อเมนู (โชว์โหมด + จำนวนเศษ + ปุ่ม ⏹ หยุดด่วนบนเม็ดยาเลย)
    FloatBtn.Size = UDim2.new(0, 138, 0, 34)
    FloatBtn.BackgroundColor3 = C.Header
    FloatDot.Position = UDim2.new(0, 10, 0.5, -4)
    FloatTxt.Position = UDim2.new(0, 23, 0, 0)
    FloatTxt.Size = UDim2.new(1, -54, 1, 0)
    FloatTxt.Text = "NDS · 0"
    FloatTxt.TextSize = 11
    FloatTxt.TextTruncate = Enum.TextTruncate.AtEnd

    local FloatStop = Instance.new("TextButton")
    FloatStop.Size = UDim2.new(0, 24, 0, 24)
    FloatStop.Position = UDim2.new(1, -29, 0.5, -12)
    FloatStop.BackgroundColor3 = C.SurfaceAlt
    FloatStop.Text = "⏹"
    FloatStop.TextColor3 = C.Red
    FloatStop.Font = Enum.Font.GothamBold
    FloatStop.TextSize = 11
    FloatStop.AutoButtonColor = false
    FloatStop.Active = true
    FloatStop.ZIndex = 4
    FloatStop.Parent = FloatBtn
    addCorner(FloatStop, 12)
    addStroke(FloatStop, C.Red, 1, 0.5)
    FloatStop.MouseButton1Click:Connect(stopEverything)

    -- 4) Status Strip กะทัดรัด + Body + Bottom Navigation Bar (4 แท็บอยู่ล่างนิ้วโป้ง)
    StatusCard.Size = UDim2.new(1, -20, 0, 38)
    StatusCard.Position = UDim2.new(0, 10, 0, 48)
    StatusCard.BackgroundColor3 = C.Surface
    StatusLbl.TextSize = 10
    StatusLbl.Position = UDim2.new(0, 10, 0, 0)
    StatusLbl.Size = UDim2.new(1, -18, 1, 0)

    Body.Size = UDim2.new(1, -20, 1, -142)
    Body.Position = UDim2.new(0, 10, 0, 91)

    TabBar.Size = UDim2.new(1, -20, 0, 40)
    TabBar.Position = UDim2.new(0, 10, 1, -46)
    TabBar.BackgroundColor3 = C.Header
    addPad(TabBar, 4, 4, 4, 4)

    TabBtns.Remote.Text  = "⚡ หลัก"
    TabBtns.Troll.Text   = "🌋 ภัยพิบัติ"
    TabBtns.Players.Text = "🎨 รูปทรง"
    TabBtns.Tune.Text    = "👥 ระบบ"
    for _, tb in pairs(TabBtns) do
        tb.Size = UDim2.new(0.25, -3, 1, 0)
        tb.TextSize = 11
        tb.Font = Enum.Font.GothamBold
        tb.TextTruncate = Enum.TextTruncate.AtEnd
    end

    -- 5) Helpers กลาง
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
        local xPad = parent:IsA("ScrollingFrame") and -2 or 0
        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(1, xPad, 0, 30)
        bar.BackgroundColor3 = C.Surface
        bar.LayoutOrder = order
        bar.Parent = parent
        addCorner(bar, 9)
        addStroke(bar, C.Stroke, 1, 0.5)
        addPad(bar, 3, 3, 3, 3)

        local lay = Instance.new("UIListLayout", bar)
        lay.FillDirection = Enum.FillDirection.Horizontal
        lay.Padding = UDim.new(0, 3)
        lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
        lay.VerticalAlignment = Enum.VerticalAlignment.Center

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
            b.TextSize = (#defs >= 5) and 10 or 11
            b.TextTruncate = Enum.TextTruncate.AtEnd
            b.AutoButtonColor = false
            b.Parent = bar
            addCorner(b, 7)
            btns[d.id] = { btn = b, col = d.col or C.Cyan, txt = d.txt or C.Bg }

            local pnl = Instance.new("Frame")
            pnl.Size = UDim2.new(1, xPad, 0, 0)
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

    local function placeModeButtons(parent, ids, btnMap, order)
        local g = makeGridContainer(parent, order or 10)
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
        local st = addStroke(b, C.Stroke, 1, 0.5)

        local dot = Instance.new("Frame")
        dot.Size = UDim2.new(0, 8, 0, 8)
        dot.Position = UDim2.new(1, -15, 0.5, -4)
        dot.BorderSizePixel = 0
        dot.Parent = b
        addCorner(dot, 4)

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -25, 1, 0)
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
            st.Transparency = on and 0.15 or 0.55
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

    local function makeIntStepper(parent, order, title, col, stepVal, getFn, setFn, unit)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 34)
        row.BackgroundColor3 = C.Surface
        row.LayoutOrder = order
        row.Parent = parent
        addCorner(row, 8)
        addStroke(row, C.Stroke, 1, 0.55)

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -138, 1, 0)
        lbl.Position = UDim2.new(0, 10, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.TextColor3 = C.Text
        lbl.Font = Enum.Font.GothamMedium
        lbl.TextSize = 11
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextTruncate = Enum.TextTruncate.AtEnd
        lbl.Text = title
        lbl.Parent = row

        local badge = Instance.new("TextLabel")
        badge.Size = UDim2.new(0, 54, 0, 22)
        badge.Position = UDim2.new(1, -124, 0.5, -11)
        badge.BackgroundColor3 = C.Bg
        badge.TextColor3 = col
        badge.Font = Enum.Font.GothamBold
        badge.TextSize = 11
        badge.Parent = row
        addCorner(badge, 6)

        local function syncMin(v)
            if setFn then setFn(v) end
            local cur = getFn and getFn() or v
            badge.Text = (cur == 0 and unit == " ม.") and "ชิดแน่น" or (tostring(cur) .. (unit or " ชิ้น"))
        end
        syncMin(getFn and getFn() or 25)

        local function stepBtn(txt, xOff, delta)
            local b = Instance.new("TextButton")
            b.Size = UDim2.new(0, 26, 0, 22)
            b.Position = UDim2.new(1, xOff, 0.5, -11)
            b.BackgroundColor3 = C.SurfaceAlt
            b.Text = txt
            b.TextColor3 = C.Text
            b.Font = Enum.Font.GothamBold
            b.TextSize = 14
            b.AutoButtonColor = false
            b.Parent = row
            addCorner(b, 6)
            b.MouseButton1Click:Connect(function()
                syncMin((getFn and getFn() or 25) + delta)
            end)
        end
        stepBtn("-", -64, -stepVal)
        stepBtn("+", -34, stepVal)
    end

    -- เพิ่มสวิตช์ Smart ESP Auto-Throttle บน PageTune ก่อนเก็บของ
    local smartEspVal = CFG.get("smartEsp", true)
    State.SmartESP = smartEspVal
    addSwitch(PageTune, "⚡ ปิดกรอบ ESP อัตโนมัติเมื่อเศษเยอะ (>55)",
        "ช่วยเพิ่ม FPS มือถือตอนคุมเศษจำนวนมาก (ยังคงกรอบเหลืองไว้)",
        smartEspVal, C.Green, false, function(on)
            State.SmartESP = on
            CFG.set("smartEsp", on)
            pcall(refreshAllESP)
        end)

    -- 6) เก็บวิดเจ็ตเดิมจากทั้ง 4 แท็บก่อนจัดวางใหม่ (รักษาฟีเจอร์ครบ 100%)
    local H = {}
    do
        fixSteppersIn(PageRemote)
        fixSteppersIn(PageTroll)
        fixSteppersIn(PageTune)

        H.swInvis   = findSwitch("หายตัว", PageRemote)
        H.swDual    = findSwitch("Dual-Anchor", PageRemote)
        H.swGod     = findSwitch("อมตะตัวจริง", PageRemote)
        H.swCam     = findSwitch("กล้องมองชัด", PageRemote)
        H.swSafe    = findSwitch("ห้ามชนคนตก", PageRemote)
        H.swCloak   = findSwitch("ผีมุดใต้ดิน", PageRemote)
        H.swFix     = findSwitch("ฟิคจำนวน", PageRemote)
        H.swLethal  = findSwitch("ภัยพิบัติอันตราย", PageRemote)
        H.swClaim   = findSwitch("โหมดแย่งสิทธิ์", PageRemote)
        H.swCarry   = findSwitch("หิ้วเศษ", PageRemote)
        H.swAutoF   = findSwitch("เก็บครบแล้ว", PageRemote)
        H.swSpec    = findSwitch("ส่องกล้อง", PageRemote)
        H.swGhost   = findSwitch("เมื่อมีชิ้นเหลือง", PageRemote)
        H.swSteal   = findSwitch("Anti-Steal", PageRemote)
        H.swCol     = findSwitch("เศษตึกชนได้", PageRemote)
        H.swAutoMap = findSwitch("สุ่มคนใหม่ในแมพ", PageTune)

        for _, ch in ipairs(PageRemote:GetChildren()) do
            if ch:IsA("TextButton") and ch.AutoButtonColor then
                if string.find(ch.Text, "กวาดชิงสิทธิ์", 1, true) then H.ghostBtn = ch
                elseif string.find(ch.Text, "กวาดสิทธิ์ทั้งแมพ", 1, true) then H.wideBtn = ch
                elseif string.find(ch.Text, "ปล่อยเศษตึก", 1, true) then H.stopBtn = ch end
            elseif ch:IsA("Frame") then
                for _, d in ipairs(ch:GetChildren()) do
                    if d:IsA("TextLabel") and string.find(d.Text, "ขึ้นรูปเมื่อได้", 1, true) then
                        H.formStepper = ch; break
                    end
                end
            end
        end

        for _, ch in ipairs(PageTroll:GetChildren()) do
            if ch:IsA("TextButton") then
                if string.find(ch.Text, "Hit & Run", 1, true) then H.hitRunBtn = ch
                elseif string.find(ch.Text, "หยุดแกล้ง", 1, true) then H.stopBodyBtn = ch end
            elseif ch:IsA("Frame") then
                for _, d in ipairs(ch:GetChildren()) do
                    if d:IsA("TextLabel") and string.find(d.Text, "ความแรงชนปลิว", 1, true) then
                        H.powerStepper = ch; break
                    end
                end
            end
        end

        for _, ch in ipairs(PagePlayers:GetChildren()) do
            if ch:IsA("TextBox") then H.searchBox = ch
            elseif ch:IsA("Frame") then
                if ch:FindFirstChildOfClass("UIListLayout") then H.plist = ch else H.pActRow = ch end
            end
        end

        local function isClaimLabel(txt)
            for _, k in ipairs({ "ความลึกมุดใต้ดิน", "เวลาพัลส์", "จำนวนกองเศษ", "จำนวนเศษตึกสูงสุด", "รัศมีสแกน", "ขนาดชิ้นใหญ่สุด", "Auto-Prune", "Smart Swap", "เชื่อมติดแมพ" }) do
                if string.find(txt, k, 1, true) then return true end
            end
            return false
        end
        H.roundSwitches, H.claimItems, H.fxItems, H.markButtons = {}, {}, {}, {}
        for _, ch in ipairs(PageTune:GetChildren()) do
            if ch.Name == "__NDSRoundInfo" then H.roundInfo = ch
            elseif ch.Name == "__NDSMarkRow" then H.markRow = ch
            elseif ch.Name == "__NDSTpWrap" then H.tpWrap = ch
            elseif ch:IsA("TextButton") then
                local lbl = ch:FindFirstChildOfClass("TextLabel")
                local txt = lbl and lbl.Text or ""
                if string.find(txt, "จบรอบ", 1, true) or string.find(txt, "สุ่มคนใหม่ในแมพ", 1, true) then
                    H.roundSwitches[#H.roundSwitches + 1] = ch
                elseif isClaimLabel(txt) then
                    H.claimItems[#H.claimItems + 1] = ch
                else
                    H.fxItems[#H.fxItems + 1] = ch
                end
            elseif ch:IsA("Frame") then
                local lbl = ch:FindFirstChildOfClass("TextLabel")
                local txt = lbl and lbl.Text or ""
                if isClaimLabel(txt) then
                    H.claimItems[#H.claimItems + 1] = ch
                else
                    H.fxItems[#H.fxItems + 1] = ch
                end
            end
        end
        local function grabBtns(container)
            if not container then return end
            for _, d in ipairs(container:GetDescendants()) do
                if d:IsA("TextButton") then
                    H.markButtons[#H.markButtons + 1] = d
                    d.Parent = nil
                end
            end
        end
        grabBtns(H.markRow); grabBtns(H.tpWrap)

        -- ถอดของที่จะเก็บไว้ทั้งหมดออกก่อน แล้วล้างโครงเก่าทั้ง 4 หน้า
        local detachList = {
            H.ghostBtn, H.wideBtn, H.stopBtn, H.formStepper,
            H.hitRunBtn, H.stopBodyBtn, H.powerStepper,
            H.searchBox, H.pActRow, H.plist, H.roundInfo,
        }
        for _, sw in ipairs({ H.swInvis, H.swDual, H.swGod, H.swCam, H.swSafe, H.swCloak, H.swFix, H.swLethal, H.swClaim, H.swCarry, H.swAutoF, H.swSpec, H.swGhost, H.swSteal, H.swCol }) do
            if sw then detachList[#detachList + 1] = sw.card end
        end
        for _, c in ipairs(H.roundSwitches) do detachList[#detachList + 1] = c end
        for _, c in ipairs(H.claimItems)    do detachList[#detachList + 1] = c end
        for _, c in ipairs(H.fxItems)       do detachList[#detachList + 1] = c end
        for _, obj in ipairs(detachList) do if obj then obj.Parent = nil end end

        H.rawTrollBtns = {}
        for id, info in pairs(BodyTrollBtns) do
            H.rawTrollBtns[id] = info.btn
            info.btn.Parent = nil
            styleModeBtnCalm(info.btn, State.BodyTroll == id, info.col, info.actTxt)
        end
        for _, def in ipairs(ALL_MODE_DEFS) do
            local b = ModeBtns[def[1]]
            if b then
                b.Parent = nil
                styleModeBtnCalm(b, State.Mode == def[1], def[5], def[6])
            end
        end

        for _, pg in ipairs({ PageRemote, PageTroll, PagePlayers, PageTune }) do
            for _, ch in ipairs(pg:GetChildren()) do
                if not ch:IsA("UIListLayout") and not ch:IsA("UIPadding") then ch:Destroy() end
            end
        end
    end

    -- =========================================================================
    -- TAB 1: ⚡ หลัก (Dashboard · 1-Tap เนียนคุมเศษ · โหมดฆ่า · ปุ่มด่วน · สวิตช์หลัก)
    -- =========================================================================
    local syncKillUI
    do
        -- 1) Hero Preset: 👻 เนียนคุมเศษ (1-Tap Dual-Anchor)
        local hero = Instance.new("TextButton")
        hero.Size = UDim2.new(1, -2, 0, 48)
        hero.LayoutOrder = 1
        hero.BackgroundColor3 = C.Surface
        hero.Text = ""
        hero.AutoButtonColor = false
        hero.Parent = PageRemote
        addCorner(hero, 11)
        local hStroke = addStroke(hero, C.Violet, 1.3, 0.45)

        local hTitle = Instance.new("TextLabel")
        hTitle.Size = UDim2.new(1, -76, 0, 18)
        hTitle.Position = UDim2.new(0, 12, 0, 7)
        hTitle.BackgroundTransparency = 1
        hTitle.Text = "👻 โหมดเนียนคุมเศษ (1-Tap)"
        hTitle.TextColor3 = C.Text
        hTitle.Font = Enum.Font.GothamBold
        hTitle.TextSize = 12
        hTitle.TextXAlignment = Enum.TextXAlignment.Left
        hTitle.TextTruncate = Enum.TextTruncate.AtEnd
        hTitle.Parent = hero

        local hSub = Instance.new("TextLabel")
        hSub.Size = UDim2.new(1, -76, 0, 14)
        hSub.Position = UDim2.new(0, 12, 0, 26)
        hSub.BackgroundTransparency = 1
        hSub.Text = "หายตัว + อมตะ + Dual-Anchor (เดินอิสระ/ตัวจริงคุมเศษ)"
        hSub.TextColor3 = C.SubText
        hSub.Font = Enum.Font.GothamMedium
        hSub.TextSize = 10
        hSub.TextXAlignment = Enum.TextXAlignment.Left
        hSub.TextTruncate = Enum.TextTruncate.AtEnd
        hSub.Parent = hero

        local hBadge = Instance.new("TextLabel")
        hBadge.Size = UDim2.new(0, 52, 0, 24)
        hBadge.Position = UDim2.new(1, -62, 0.5, -12)
        hBadge.BackgroundColor3 = C.SurfaceAlt
        hBadge.Text = "OFF"
        hBadge.TextColor3 = C.SubText
        hBadge.Font = Enum.Font.GothamBlack
        hBadge.TextSize = 11
        hBadge.Parent = hero
        addCorner(hBadge, 8)

        local function isPresetOn()
            return (H.swInvis and H.swInvis.get()) and (H.swCloak and H.swCloak.get())
        end
        local function syncHero()
            local on = isPresetOn()
            hero.BackgroundColor3 = on and Color3.fromRGB(32, 24, 52) or C.Surface
            hStroke.Color = on and C.Violet or C.Stroke
            hStroke.Transparency = on and 0.1 or 0.5
            hBadge.BackgroundColor3 = on and C.Violet or C.SurfaceAlt
            hBadge.TextColor3 = on and WHITE or C.SubText
            hBadge.Text = on and "ON" or "OFF"
            hSub.Text = on and "กำลังทำงาน · ตัวปลอมเดินอิสระ ตัวจริงเกาะเศษ" or "หายตัว + อมตะ + Dual-Anchor (แตะเปิดทีเดียว)"
        end
        if H.swInvis then H.swInvis.onChange[#H.swInvis.onChange + 1] = syncHero end
        if H.swCloak then H.swCloak.onChange[#H.swCloak.onChange + 1] = syncHero end
        syncHero()

        hero.MouseButton1Click:Connect(function()
            local turnOn = not isPresetOn()
            if turnOn then
                if H.swGod   and not H.swGod.get()   then H.swGod.setState(true, false) end
                if H.swDual  and not H.swDual.get()  then H.swDual.setState(true, false) end
                if H.swInvis and not H.swInvis.get() then H.swInvis.setState(true, false) end
                if H.swClaim and not H.swClaim.get() then H.swClaim.setState(true, false) end
                if H.swCloak and not H.swCloak.get() then H.swCloak.setState(true, false) end
                refreshStatus("👻 เปิดโหมดเนียนคุมเศษ (Dual-Anchor) แล้ว")
            else
                if H.swCloak and H.swCloak.get() then H.swCloak.setState(false, false) end
                if H.swClaim and H.swClaim.get() then H.swClaim.setState(false, false) end
                if H.swInvis and H.swInvis.get() then H.swInvis.setState(false, false) end
                refreshStatus("ปิดโหมดเนียนคุมเศษแล้ว")
            end
            syncHero()
        end)

        -- 2) ปุ่ม ☠️ โหมดฆ่า (KILL) เด่นๆ พร้อมชื่อเป้า (Event-driven ไม่มี Heartbeat 60Hz)
        local killBtn = ModeBtns.KILL
        if killBtn then
            local wrap = Instance.new("Frame")
            wrap.Size = UDim2.new(1, -2, 0, 44)
            wrap.LayoutOrder = 2
            wrap.BackgroundColor3 = Color3.fromRGB(54, 18, 26)
            wrap.Parent = PageRemote
            addCorner(wrap, 11)
            local kStroke = addStroke(wrap, C.Red, 1.4, 0.3)

            local klbl = Instance.new("TextLabel")
            klbl.Size = UDim2.new(1, -20, 0, 18)
            klbl.Position = UDim2.new(0, 12, 0, 5)
            klbl.BackgroundTransparency = 1
            klbl.Font = Enum.Font.GothamBlack
            klbl.TextSize = 13
            klbl.TextColor3 = WHITE
            klbl.TextXAlignment = Enum.TextXAlignment.Left
            klbl.TextTruncate = Enum.TextTruncate.AtEnd
            klbl.Parent = wrap

            local ksub = Instance.new("TextLabel")
            ksub.Size = UDim2.new(1, -20, 0, 14)
            ksub.Position = UDim2.new(0, 12, 0, 24)
            ksub.BackgroundTransparency = 1
            ksub.Font = Enum.Font.GothamMedium
            ksub.TextSize = 10
            ksub.TextColor3 = Color3.fromRGB(255, 185, 195)
            ksub.TextXAlignment = Enum.TextXAlignment.Left
            ksub.TextTruncate = Enum.TextTruncate.AtEnd
            ksub.Parent = wrap

            for _, ch in ipairs(killBtn:GetChildren()) do
                if ch:IsA("UIStroke") then ch.Enabled = false end
            end
            killBtn.Parent = wrap
            killBtn.Position = UDim2.new(0, 0, 0, 0)
            killBtn.Size = UDim2.new(1, 0, 1, 0)
            killBtn.BackgroundTransparency = 1
            killBtn.Text = ""
            killBtn.ZIndex = 5

            syncKillUI = function()
                local on = (State.Mode == "KILL")
                wrap.BackgroundColor3 = on and C.Red or Color3.fromRGB(54, 18, 26)
                kStroke.Transparency = on and 0.05 or 0.4
                klbl.Text = on and "☠️ โหมดฆ่า · เปิดทำงานอยู่ (แตะเพื่อปิด)" or "☠️ โหมดฆ่า (KILL) · แตะเพื่อเปิด"
                local tgt = State.SelectedPlayer
                ksub.Text = tgt and ("🎯 เป้าปัจจุบัน: " .. tgt) or "⚠️ ยังไม่ล็อคเป้า (เลือกคนในแท็บ 👥 ระบบ)"
            end
            syncKillUI()
        end

        -- 3) แถบปุ่มด่วน 3 ช่อง (กวาดสิทธิ์ / ทั้งแมพ / หยุด)
        local actRow = Instance.new("Frame")
        actRow.Size = UDim2.new(1, -2, 0, 32)
        actRow.BackgroundTransparency = 1
        actRow.LayoutOrder = 3
        actRow.Parent = PageRemote
        local aLay = Instance.new("UIGridLayout", actRow)
        aLay.CellSize = UDim2.new(0.333, -4, 0, 32)
        aLay.CellPadding = UDim2.new(0, 6, 0, 0)
        aLay.SortOrder = Enum.SortOrder.LayoutOrder
        if H.ghostBtn then H.ghostBtn.Text = "⚡ กวาด 3 จุด"; H.ghostBtn.TextSize = 10; H.ghostBtn.LayoutOrder = 1; H.ghostBtn.Parent = actRow end
        if H.wideBtn  then H.wideBtn.Text = "🌐 ทั้งแมพ";     H.wideBtn.TextSize = 10;  H.wideBtn.LayoutOrder = 2;  H.wideBtn.Parent = actRow end
        if H.stopBtn  then H.stopBtn.Text = "⏹ หยุดทรง";    H.stopBtn.TextSize = 10;  H.stopBtn.LayoutOrder = 3;  H.stopBtn.Parent = actRow end

        -- 4) สวิตช์ควบคุมหลัก 2x3 แบบสะอาดตา
        local secLbl = Instance.new("TextLabel")
        secLbl.Size = UDim2.new(1, -4, 0, 14)
        secLbl.BackgroundTransparency = 1
        secLbl.Text = "ควบคุมหลัก"
        secLbl.TextColor3 = C.SubText
        secLbl.Font = Enum.Font.GothamBold
        secLbl.TextSize = 10
        secLbl.TextXAlignment = Enum.TextXAlignment.Left
        secLbl.LayoutOrder = 4
        secLbl.Parent = PageRemote

        local quickGrid = Instance.new("Frame")
        quickGrid.Size = UDim2.new(1, -2, 0, 108)
        quickGrid.BackgroundTransparency = 1
        quickGrid.LayoutOrder = 5
        quickGrid.Parent = PageRemote
        local qLay = Instance.new("UIGridLayout", quickGrid)
        qLay.CellSize = UDim2.new(0.5, -3, 0, 32)
        qLay.CellPadding = UDim2.new(0, 6, 0, 6)
        qLay.SortOrder = Enum.SortOrder.LayoutOrder

        makeQuickPill(quickGrid, "👻 หายตัว",       C.Violet, H.swInvis, 1)
        makeQuickPill(quickGrid, "🛡️ อมตะตัวจริง",  C.Amber,  H.swGod,   2)
        makeQuickPill(quickGrid, "📷 กล้องออโต้",   C.Cyan,   H.swCam,   3)
        makeQuickPill(quickGrid, "🛡️ กันชนคน",      C.Green,  H.swSafe,  4)
        makeQuickPill(quickGrid, "🫥 มุดใต้ดิน",    C.Violet, H.swCloak, 5)
        makeQuickPill(quickGrid, "⚔️ แย่งสิทธิ์",    C.Red,    H.swClaim, 6)
    end

    -- =========================================================================
    -- TAB 2: 🌋 ภัยพิบัติ (แท็บแยกโดยตรง · สุ่ม + ลิ้นชักพับเก็บ + 15 ปุ่มภัยพิบัติทันที!)
    -- =========================================================================
    do
        -- แถวบน: 🎲 สุ่มภัยพิบัติ + 🔄 สุ่มใหม่
        local rndRow = Instance.new("Frame")
        rndRow.Size = UDim2.new(1, -2, 0, 34)
        rndRow.BackgroundTransparency = 1
        rndRow.LayoutOrder = 1
        rndRow.Parent = PageTroll

        local rndModeBtn = ModeBtns.DRANDOM
        if rndModeBtn then
            rndModeBtn.Size = UDim2.new(0.66, -3, 1, 0)
            rndModeBtn.Position = UDim2.new(0, 0, 0, 0)
            rndModeBtn.Text = "🎲 สุ่มภัยพิบัติ (ทุกอย่าง)"
            rndModeBtn.TextSize = 11
            rndModeBtn.TextTruncate = Enum.TextTruncate.AtEnd
            rndModeBtn.Parent = rndRow
        end

        local rerollBtn = Instance.new("TextButton")
        rerollBtn.Size = UDim2.new(0.34, -3, 1, 0)
        rerollBtn.Position = UDim2.new(0.66, 3, 0, 0)
        rerollBtn.BackgroundColor3 = C.SurfaceAlt
        rerollBtn.Text = "🔄 สุ่มใหม่"
        rerollBtn.TextColor3 = C.Violet
        rerollBtn.Font = Enum.Font.GothamBold
        rerollBtn.TextSize = 11
        rerollBtn.AutoButtonColor = false
        rerollBtn.Parent = rndRow
        addCorner(rerollBtn, 8)
        addStroke(rerollBtn, C.Violet, 1, 0.45)
        rerollBtn.MouseButton1Click:Connect(function()
            local R = Fx.rnd
            if R and R.on then
                local k = R.reroll()
                refreshStatus("สุ่มใหม่ → " .. R.nameOf(k))
            else
                setMode("DRANDOM")
            end
        end)

        -- ลิ้นชักพับเก็บได้: ⚙️ ตั้งค่าจำนวนเศษ & ความแรง (พับไว้เป็นค่าเริ่มต้น ไม่รกจอ!)
        local drawerOpen = CFG.get("uiDisDrawer", false)
        local drawerBtn = Instance.new("TextButton")
        drawerBtn.Size = UDim2.new(1, -2, 0, 30)
        drawerBtn.LayoutOrder = 2
        drawerBtn.BackgroundColor3 = C.Surface
        drawerBtn.TextColor3 = C.SubText
        drawerBtn.Font = Enum.Font.GothamBold
        drawerBtn.TextSize = 11
        drawerBtn.AutoButtonColor = false
        drawerBtn.Parent = PageTroll
        addCorner(drawerBtn, 8)
        addStroke(drawerBtn, C.Stroke, 1, 0.5)

        local drawerBox = Instance.new("Frame")
        drawerBox.Size = UDim2.new(1, -2, 0, 0)
        drawerBox.AutomaticSize = Enum.AutomaticSize.Y
        drawerBox.BackgroundColor3 = C.Header
        drawerBox.LayoutOrder = 3
        drawerBox.Visible = drawerOpen
        drawerBox.Parent = PageTroll
        addCorner(drawerBox, 9)
        addStroke(drawerBox, C.Stroke, 1, 0.5)
        addPad(drawerBox, 6, 6, 6, 6)
        local dList = Instance.new("UIListLayout", drawerBox)
        dList.Padding = UDim.new(0, 5)
        dList.HorizontalAlignment = Enum.HorizontalAlignment.Center

        local function syncDrawer()
            drawerBox.Visible = drawerOpen
            drawerBtn.Text = drawerOpen and "⚙️ ซ่อนตั้งค่าจำนวนเศษ & ความแรง  ▴" or "⚙️ ตั้งค่าจำนวนเศษ & ความแรง  ▾"
            drawerBtn.TextColor3 = drawerOpen and C.Cyan or C.SubText
        end
        syncDrawer()
        drawerBtn.MouseButton1Click:Connect(function()
            drawerOpen = not drawerOpen
            CFG.set("uiDisDrawer", drawerOpen)
            syncDrawer()
        end)

        if H.swLethal or H.swFix then
            local rows = (H.swLethal and 1 or 0) + (H.swFix and 1 or 0)
            local dBar = Instance.new("Frame")
            dBar.Size = UDim2.new(1, 0, 0, rows * 34 - 4)
            dBar.BackgroundTransparency = 1
            dBar.LayoutOrder = 1
            dBar.Parent = drawerBox
            local dLay = Instance.new("UIGridLayout", dBar)
            dLay.CellSize = UDim2.new(1, 0, 0, 30)
            dLay.CellPadding = UDim2.new(0, 0, 0, 4)
            dLay.SortOrder = Enum.SortOrder.LayoutOrder
            if H.swLethal then makeQuickPill(dBar, "🔥 ภัยพิบัติอันตราย (ชน/ซัดปลิวท้าทาย)", C.Red, H.swLethal, 1) end
            if H.swFix    then makeQuickPill(dBar, "📏 ฟิคจำนวน/ขนาดเศษ (เนียนพอดี)",      C.Green, H.swFix, 2) end
        end
        makeIntStepper(drawerBox, 2, "🌑 เศษก่อนจิบาคุเท็นเซ/คิริน", C.Violet, 5, Fx.getMeteorMin, Fx.setMeteorMin)
        makeIntStepper(drawerBox, 3, "🎆 เศษก่อนพลุยักษ์ระเบิด",  C.Pink,  5,  Fx.getFwMin,     Fx.setFwMin)
        makeIntStepper(drawerBox, 4, "🌪️ เศษก่อน UFO/พายุไล่",   C.Cyan,  5,  Fx.getHuntMin,   Fx.setHuntMin)
        makeIntStepper(drawerBox, 5, "🟦 ความกว้างแพบนฟ้า",       C.Cyan,  20, Fx.getRaftSpan,  Fx.setRaftSpan, " ม.")

        -- กริดภัยพิบัติ 15 โหมด เห็นครบตรงหน้าทันที!
        placeModeButtons(PageTroll, {
            "DAUTO", "DTORNADO", "DMETEOR", "DVOLCANO",
            "DLIGHTNING", "DTSUNAMI", "DBLIZZARD", "DEQUAKE",
            "DUFO", "DBLACKHOLE", "DTENTACLE", "DNUKE",
            "DKIRIN", "DFIREWORK", "SKYRAFT",
        }, ModeBtns, 4)
    end

    -- =========================================================================
    -- TAB 3: 🎨 รูปทรง (แถบเดียว 5 หมวด: ช่วย | อาร์ต | แฟนซี | เดิม | แกล้งตัว)
    -- =========================================================================
    do
        local savedShape = CFG.get("uiCatShape", "help")
        local sPanels = makePillTabs(PagePlayers, {
            { id = "help",    label = "🛟 ช่วย",   col = C.Green },
            { id = "art",     label = "🎨 อาร์ต",  col = C.Pink, txt = WHITE },
            { id = "fancy",   label = "✨ แฟนซี",  col = C.Amber },
            { id = "classic", label = "🌪 เดิม",   col = C.Cyan },
            { id = "troll",   label = "😈 ตัว",    col = C.Red, txt = WHITE },
        }, savedShape, 1, function(id) CFG.set("uiCatShape", id) end)

        if H.swFix then
            local fBar = Instance.new("Frame")
            fBar.Size = UDim2.new(1, 0, 0, 30)
            fBar.BackgroundTransparency = 1
            fBar.LayoutOrder = 1
            fBar.Parent = sPanels.help
            local fl = Instance.new("UIGridLayout", fBar)
            fl.CellSize = UDim2.new(1, 0, 0, 30)
            makeQuickPill(fBar, "📏 ฟิคจำนวน/ขนาดเศษ (เปิด=เนียนพอดี · ปิด=ใช้ทั้งหมด)", C.Green, H.swFix, 1)
        end
        placeModeButtons(sPanels.help, { "HAUTO", "HDOME", "HRING", "HCAGE", "HLIFT", "HHEART", "GUARD" }, ModeBtns, 2)

        if ModeBtns.PHOENIX then ModeBtns.PHOENIX.Text = "🔥 ฟีนิกซ์บินรอบเกาะ" end
        placeModeButtons(sPanels.art, {
            "ROSEBOUQUET", "SUNBOUQUET", "MANTA",
            "AEGIS_HEX", "CYCLONE_VORTX", "METEOR_STRIKE", "ENERGY_GATE",
            "MOBIUS", "LOTUS", "KOI", "WHALE", "TESSERACT", "KNOT",
            "HOURGLASS", "PENDULUM", "PHOENIX", "SHIP", "SAKURA",
            "NAGA", "FOX", "KRAKEN",
        }, ModeBtns, 1)

        placeModeButtons(sPanels.fancy, {
            "JELLYFISH", "MORPH", "EQUALIZER", "DOCOCK",
            "SOLAR", "PORTAL", "CROWN", "BUTTERFLY", "ATOM", "LANTERN",
            "UFO", "WINGS", "DRAGON", "OPHANIM", "GALAXY",
            "DNA", "PYRAMID", "FIREWORK", "WAVE", "SWARM",
        }, ModeBtns, 1)

        placeModeButtons(sPanels.classic, {
            "TORNADO", "BLACKHOLE", "METEOR", "SNIPE", "CAGE",
            "LIFT", "RAIN", "SPIN", "SANDWICH", "HEART",
        }, ModeBtns, 1)

        -- หมวดย่อย 😈 แกล้งตัว (รวมฟีเจอร์ PageTroll เดิมทั้งหมด)
        local tAct = Instance.new("Frame")
        tAct.Size = UDim2.new(1, 0, 0, 32)
        tAct.BackgroundTransparency = 1
        tAct.LayoutOrder = 1
        tAct.Parent = sPanels.troll
        local tLay = Instance.new("UIGridLayout", tAct)
        tLay.CellSize = UDim2.new(0.5, -3, 0, 32)
        tLay.CellPadding = UDim2.new(0, 6, 0, 0)
        if H.hitRunBtn   then H.hitRunBtn.Text = "⚡ Hit & Run"; H.hitRunBtn.TextSize = 11; H.hitRunBtn.LayoutOrder = 1; H.hitRunBtn.Parent = tAct end
        if H.stopBodyBtn then H.stopBodyBtn.Text = "⏹ หยุด & กลับจุดเดิม"; H.stopBodyBtn.TextSize = 10; H.stopBodyBtn.LayoutOrder = 2; H.stopBodyBtn.Parent = tAct end
        if H.powerStepper then
            H.powerStepper.Size = UDim2.new(1, 0, 0, 36)
            H.powerStepper.LayoutOrder = 2
            H.powerStepper.Parent = sPanels.troll
        end
        local savedTroll = CFG.get("uiCatTroll", "stealth")
        local tPanels = makePillTabs(sPanels.troll, {
            { id = "stealth", label = "🥷 เนียน/ชน",    col = C.Red, txt = WHITE },
            { id = "mind",    label = "🧠 ปั่นหัว",     col = C.Pink, txt = WHITE },
            { id = "visual",  label = "🎭 ท่า/เกาะติด", col = C.Cyan },
        }, savedTroll, 3, function(id) CFG.set("uiCatTroll", id) end)
        placeModeButtons(tPanels.stealth, { "TOUCH_FLING", "STEALTH_TRIP", "FAKE_LAG", "BALLOON_HUNTER" }, H.rawTrollBtns, 1)
        placeModeButtons(tPanels.mind,    { "BODY_MERGE", "DISASTER_HERDER", "HUMAN_MISSILE", "MARIO_STOMP" }, H.rawTrollBtns, 1)
        placeModeButtons(tPanels.visual,  { "UPSIDE_DOWN", "AIR_SWIM", "RAGDOLL_SNAKE", "CEILING_STALKER", "MIMIC", "FACE_BLOCK", "HEAD_SIT", "BACKPACK" }, H.rawTrollBtns, 1)
    end

    -- =========================================================================
    -- TAB 4: 👥 ระบบ (สลับ 2 หมวดบน: 👥 เป้าหมาย | ⚙️ ตั้งค่าระบบ)
    -- =========================================================================
    do
        local savedSys = CFG.get("uiCatSys", "targets")
        local rootPanels = makePillTabs(PageTune, {
            { id = "targets", label = "👥 เป้าหมาย",    col = C.Cyan },
            { id = "system",  label = "⚙️ ตั้งค่าระบบ", col = C.Violet, txt = WHITE },
        }, savedSys, 1, function(id) CFG.set("uiCatSys", id) end)

        -- หมวด 👥 เป้าหมาย
        local ord = 1
        if H.searchBox then
            H.searchBox.Size = UDim2.new(1, 0, 0, 30)
            H.searchBox.PlaceholderText = "🔍 พิมพ์ชื่อผู้เล่นเพื่อกรอง..."
            H.searchBox.TextXAlignment = Enum.TextXAlignment.Left
            addPad(H.searchBox, 0, 0, 10, 10)
            H.searchBox.LayoutOrder = ord
            H.searchBox.Parent = rootPanels.targets
            ord = ord + 1
        end
        if H.pActRow then
            local refBtn, unlBtn
            for _, b in ipairs(H.pActRow:GetChildren()) do
                if b:IsA("TextButton") then
                    if string.find(b.Text, "รีเฟรช", 1, true) then refBtn = b
                    elseif string.find(b.Text, "ปลดล็อค", 1, true) then unlBtn = b end
                    b.Parent = nil
                elseif b:IsA("UIGridLayout") or b:IsA("UIListLayout") then
                    b:Destroy()
                end
            end
            H.pActRow.Size = UDim2.new(1, 0, 0, 30)
            H.pActRow.LayoutOrder = ord
            H.pActRow.Parent = rootPanels.targets
            local pGrid = Instance.new("UIGridLayout", H.pActRow)
            pGrid.CellSize = UDim2.new(0.333, -4, 1, 0)
            pGrid.CellPadding = UDim2.new(0, 6, 0, 0)
            pGrid.SortOrder = Enum.SortOrder.LayoutOrder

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

            if refBtn then refBtn.Text = "🔄 รีเฟรช"; refBtn.TextSize = 10; refBtn.LayoutOrder = 1; refBtn.Parent = H.pActRow end
            rndBtn.LayoutOrder = 2; rndBtn.Parent = H.pActRow
            if unlBtn then unlBtn.Text = "✖ ปลดล็อค"; unlBtn.TextSize = 10; unlBtn.LayoutOrder = 3; unlBtn.Parent = H.pActRow end
            ord = ord + 1
        end
        if H.swAutoMap then
            local bar = Instance.new("Frame")
            bar.Size = UDim2.new(1, 0, 0, 30)
            bar.BackgroundTransparency = 1
            bar.LayoutOrder = ord
            bar.Parent = rootPanels.targets
            local bl = Instance.new("UIGridLayout", bar)
            bl.CellSize = UDim2.new(1, 0, 0, 30)
            makeQuickPill(bar, "🎯 เป้าตาย/กลับหอ → สุ่มเป้าในแมพอัตโนมัติ", C.Cyan, H.swAutoMap, 1)
            ord = ord + 1
        end
        local hopBtnP = Instance.new("TextButton")
        hopBtnP.Size = UDim2.new(1, 0, 0, 32)
        hopBtnP.BackgroundColor3 = C.SurfaceAlt
        hopBtnP.TextColor3 = C.Green
        hopBtnP.Font = Enum.Font.GothamBold
        hopBtnP.TextSize = 11
        hopBtnP.Text = "🌐 Hop เซิฟคนเยอะๆ"
        hopBtnP.TextTruncate = Enum.TextTruncate.AtEnd
        hopBtnP.AutoButtonColor = false
        hopBtnP.LayoutOrder = ord
        hopBtnP.Parent = rootPanels.targets
        addCorner(hopBtnP, 8)
        addStroke(hopBtnP, C.Green, 1, 0.35)
        if Fx.registerHopBtn then Fx.registerHopBtn(hopBtnP) end
        hopBtnP.MouseButton1Click:Connect(function()
            if Fx.serverHopHighPop then Fx.serverHopHighPop() end
        end)
        ord = ord + 1
        if H.plist then
            H.plist.Size = UDim2.new(1, 0, 0, 0)
            H.plist.LayoutOrder = ord
            H.plist.Parent = rootPanels.targets
        end

        -- หมวด ⚙️ ตั้งค่าระบบ (3 หมวดย่อย: วาป & รอบ | ดูดสิทธิ์ | เอฟเฟกต์)
        local savedTune = CFG.get("uiCatTune", "round")
        local pTune = makePillTabs(rootPanels.system, {
            { id = "round", label = "🚀 วาป & รอบ", col = C.Amber },
            { id = "claim", label = "🧲 ดูดสิทธิ์",  col = C.Violet, txt = WHITE },
            { id = "fx",    label = "🎨 เอฟเฟกต์",  col = C.Cyan },
        }, savedTune, 1, function(id) CFG.set("uiCatTune", id) end)

        if H.roundInfo then
            H.roundInfo.Size = UDim2.new(1, 0, 0, 28)
            H.roundInfo.LayoutOrder = 1
            H.roundInfo.Parent = pTune.round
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

        local hopBtnT = Instance.new("TextButton")
        hopBtnT.Size = UDim2.new(1, 0, 0, 32)
        hopBtnT.BackgroundColor3 = C.SurfaceAlt
        hopBtnT.TextColor3 = C.Green
        hopBtnT.Font = Enum.Font.GothamBold
        hopBtnT.TextSize = 11
        hopBtnT.Text = "🌐 Hop เซิฟคนเยอะๆ"
        hopBtnT.TextTruncate = Enum.TextTruncate.AtEnd
        hopBtnT.AutoButtonColor = false
        hopBtnT.LayoutOrder = 3
        hopBtnT.Parent = pTune.round
        addCorner(hopBtnT, 8)
        addStroke(hopBtnT, C.Green, 1, 0.35)
        if Fx.registerHopBtn then Fx.registerHopBtn(hopBtnT) end
        hopBtnT.MouseButton1Click:Connect(function()
            if Fx.serverHopHighPop then Fx.serverHopHighPop() end
        end)

        local mwGrid = makeGridContainer(pTune.round, 4)
        local desiredOrder = { "มาร์คหอ", "วาปไปหอ", "มาร์คแมพ", "วาปไปแมพ", "มาร์คจุด A", "วาปจุด A", "มาร์คจุด B", "วาปจุด B" }
        for i, key in ipairs(desiredOrder) do
            for _, b in ipairs(H.markButtons) do
                if string.find(b.Text, key, 1, true) then
                    b.TextTruncate = Enum.TextTruncate.AtEnd
                    b.LayoutOrder = i
                    b.Parent = mwGrid
                    break
                end
            end
        end
        for i, swCard in ipairs(H.roundSwitches) do
            swCard.Size = UDim2.new(1, 0, 0, 42)
            swCard.LayoutOrder = 4 + i
            swCard.Parent = pTune.round
        end

        -- 🧲 ดูดสิทธิ์ (รวม Dual-Anchor + สวิตช์ดูด/ส่อง + สเต็ปเปอร์ทั้งหมด)
        local co = 1
        for _, sw in ipairs({ H.swDual, H.swCarry, H.swAutoF, H.swSpec, H.swGhost, H.swSteal, H.swCol }) do
            if sw then
                sw.card.Size = UDim2.new(1, 0, 0, 42)
                sw.card.LayoutOrder = co
                sw.card.Parent = pTune.claim
                co = co + 1
                if sw == H.swAutoF and H.formStepper then
                    H.formStepper.Size = UDim2.new(1, 0, 0, 36)
                    H.formStepper.LayoutOrder = co
                    H.formStepper.Parent = pTune.claim
                    co = co + 1
                end
            end
        end
        for _, item in ipairs(H.claimItems) do
            item.Size = UDim2.new(1, 0, 0, item:IsA("TextButton") and 42 or 36)
            item.LayoutOrder = co
            item.Parent = pTune.claim
            co = co + 1
        end

        -- 🎨 เอฟเฟกต์ & ESP
        for i, item in ipairs(H.fxItems) do
            item.Size = UDim2.new(1, 0, 0, item:IsA("TextButton") and 42 or 36)
            item.LayoutOrder = i
            item.Parent = pTune.fx
        end
    end

    -- 7) Event-driven Live Header Pill & Floating Pill & KILL sync (ZERO 60Hz Polling!)
    local function syncLiveHud()
        local active = (State.Mode ~= "NONE")
        local c = countParts()
        local mv = Diag.moving or 0
        if active then
            DebrisPill.Text = string.format("🟢 %d/%d", mv, c)
            DebrisPill.TextColor3 = (mv > 0) and C.Green or C.Amber
            DebrisStroke.Color = (mv > 0) and C.Green or C.Amber
            FloatTxt.Text = string.format("%s · %d", State.Mode, mv)
        else
            local mine = Fx.count and Fx.count.mine or 0
            local tot = Fx.count and Fx.count.total or 0
            DebrisPill.Text = string.format("🟢 %d/%d", mine, tot)
            DebrisPill.TextColor3 = (mine > 0) and C.Cyan or C.SubText
            DebrisStroke.Color = (mine > 0) and C.Cyan or C.Stroke
            FloatTxt.Text = (State.BodyTroll ~= "NONE") and ("😈 " .. State.BodyTroll) or string.format("NDS · %d", mine)
        end
        local vanished = Fx.isVanished and Fx.isVanished()
        local dualOn = Fx.isDualAnchored and Fx.isDualAnchored()
        if vanished and dualOn then
            SubLbl.Text = "🔗 Dual-Anchor · ตัวปลอมเดินอิสระ"
            SubLbl.TextColor3 = C.Violet
        elseif vanished then
            SubLbl.Text = "👻 หายตัว ON · พร้อมคุมเศษ"
            SubLbl.TextColor3 = C.Violet
        elseif CloakActive then
            SubLbl.Text = "🫥 มุดใต้ดิน ON · คุมเศษ"
            SubLbl.TextColor3 = C.Cyan
        else
            SubLbl.Text = "Dual-Anchor · พร้อมใช้งาน"
            SubLbl.TextColor3 = C.Green
        end
        if syncKillUI then syncKillUI() end
    end

    Fx.onModeChange = Fx.onModeChange or {}
    Fx.onModeChange[#Fx.onModeChange + 1] = syncLiveHud
    Fx.onBodyTrollChange = Fx.onBodyTrollChange or {}
    Fx.onBodyTrollChange[#Fx.onBodyTrollChange + 1] = syncLiveHud
    Fx.onStatusRefresh = Fx.onStatusRefresh or {}
    Fx.onStatusRefresh[#Fx.onStatusRefresh + 1] = syncLiveHud

    pcall(rebuildPlayerList)
    pcall(refreshStatus)
    pcall(syncLiveHud)
end)()
]==]

local patch = game:HttpGet("https://raw.githubusercontent.com/aonzee1233-cloud/Script-Hub/refs/heads/main/NDS_v45_patch.lua")
local at = patch:find("if writefile then pcall(writefile, OUT, src) end", 1, true)
assert(at, "สคิปหลักถูกแก้ไปแล้ว หาจุดต่อไม่เจอ")
local add = [==[
local wAt = src:find("-- ===== 🔁 จบรอบ", 1, true)
if wAt then src = src:sub(1, wAt - 1) end

swap("WaitEnd = true, AutoMapTarget = false,", "WaitEnd = true, AutoMapTarget = true, SmartESP = true,")
swap("grid.Size = UDim2.new(1, -2, 0, 380)", "grid.Size = UDim2.new(1, -2, 0, 800)")
swap('local function doScan()', [[do
    local looseSet, looseCache, looseDirty = {}, {}, true
    local function addCand(obj)
        if obj and obj:IsA("BasePart") and not obj:IsA("Terrain") and not obj.Anchored then
            if not looseSet[obj] then
                looseSet[obj] = true
                looseDirty = true
            end
        end
    end
    for _, obj in ipairs(workspace:GetDescendants()) do
        addCand(obj)
    end
    trackConn(workspace.DescendantAdded:Connect(function(obj)
        addCand(obj)
    end))
    trackConn(workspace.DescendantRemoving:Connect(function(obj)
        if looseSet[obj] then
            looseSet[obj] = nil
            looseDirty = true
        elseif obj:IsA("JointInstance") then
            addCand(obj.Part0)
            addCand(obj.Part1)
        end
    end))
    task.spawn(function()
        while _G.__NDSRemoteTroll_RunId == MY_RUN_ID do
            task.wait(3.5)
            local all = workspace:GetDescendants()
            for i = 1, #all do
                local obj = all[i]
                if obj:IsA("BasePart") and not obj:IsA("Terrain") then
                    if not obj.Anchored then
                        if not looseSet[obj] then
                            looseSet[obj] = true
                            looseDirty = true
                        end
                    elseif looseSet[obj] then
                        looseSet[obj] = nil
                        looseDirty = true
                    end
                end
                if i % 1500 == 0 then task.wait() end
            end
        end
    end)
    Fx.getLoosePool = function()
        if looseDirty then
            local out = {}
            for p in pairs(looseSet) do
                if p.Parent and not p.Anchored then
                    out[#out + 1] = p
                else
                    looseSet[p] = nil
                end
            end
            looseCache = out
            looseDirty = false
        end
        return looseCache
    end
    Fx.getPhysChar = function()
        if _G.__NDSRealChar and _G.__NDSRealChar.Parent then
            return _G.__NDSRealChar
        end
        return LocalPlayer.Character
    end
end
local function doScan()]])
swap('    local found = {}\n    local all = workspace:GetDescendants()',
    '    local found = {}\n    local all = (Fx.getLoosePool and Fx.getLoosePool()) or workspace:GetDescendants()')
swap('    if unownedCount < 8 then\n        local all = workspace:GetDescendants()',
    '    if unownedCount < 8 then\n        local all = (Fx.getLoosePool and Fx.getLoosePool()) or workspace:GetDescendants()')
swap('                for _, obj in ipairs(workspace:GetDescendants()) do\n                    if obj:IsA("BasePart") and isLooseDebris(obj) then',
    '                for _, obj in ipairs((Fx.getLoosePool and Fx.getLoosePool()) or workspace:GetDescendants()) do\n                    if obj:IsA("BasePart") and isLooseDebris(obj) then')
swap('    if owned then\n        box.Visible = true\n        box.Color3 = Color3.fromRGB(52, 211, 153)',
    [[    if owned then
        if State.SmartESP ~= false and Diag.moving > 55 then
            box.Visible = false
            return
        end
        box.Visible = true
        box.Color3 = Color3.fromRGB(52, 211, 153)]])
swap('local function enforceUndergroundLock(hidePt)\n    if not hidePt then return end\n    local myChar = LocalPlayer.Character',
    'local function enforceUndergroundLock(hidePt)\n    if not hidePt then return end\n    local myChar = (Fx.getPhysChar and Fx.getPhysChar()) or LocalPlayer.Character')
swap('local function setPermanentVoidCloak(enable)\n    local myChar = LocalPlayer.Character',
    'local function setPermanentVoidCloak(enable)\n    local myChar = (Fx.getPhysChar and Fx.getPhysChar()) or LocalPlayer.Character')
swap([[        CloakActive = false
        CloakRoamPos = nil
        ActiveHidePos = nil
        setHumanoidUndergroundStates(myHum, false)
        if myHRP and myHRP.Parent and CloakSavedCF then
            myHRP.AssemblyLinearVelocity = Vector3.zero
            myHRP.AssemblyAngularVelocity = Vector3.zero
            myHRP.CFrame = CloakSavedCF
        end
        if myChar then
            for _, part in ipairs(myChar:GetDescendants()) do
                if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                    pcall(function() part.CanCollide = true end)
                end
            end
        end]], [[        CloakActive = false
        CloakRoamPos = nil
        ActiveHidePos = nil
        local isDualReal = (_G.__NDSRealChar and myChar == _G.__NDSRealChar)
        if not isDualReal then
            setHumanoidUndergroundStates(myHum, false)
            if myHRP and myHRP.Parent and CloakSavedCF then
                myHRP.AssemblyLinearVelocity = Vector3.zero
                myHRP.AssemblyAngularVelocity = Vector3.zero
                myHRP.CFrame = CloakSavedCF
            end
            if myChar then
                for _, part in ipairs(myChar:GetDescendants()) do
                    if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                        pcall(function() part.CanCollide = true end)
                    end
                end
            end
        end]])
swap('    local tPos = getFocusPos()\n    local myChar = LocalPlayer.Character',
    '    local tPos = getFocusPos()\n    local myChar = (Fx.getPhysChar and Fx.getPhysChar()) or LocalPlayer.Character')
swap('        local lockCam = State.StealthWarp and (not State.SpectateTarget) and cam',
    '        local lockCam = State.StealthWarp and (not State.SpectateTarget) and (myChar ~= _G.__NDSRealChar) and cam')
swap([[        ActiveHidePos = nil
        setHumanoidUndergroundStates(myHum, false)
        if myHRP and myHRP.Parent then
            myHRP.AssemblyLinearVelocity = Vector3.zero
            myHRP.AssemblyAngularVelocity = Vector3.zero
            myHRP.CFrame = savedCF
        end
        if lockCam then
            syncCameraSubject()
        end

        for part, col in pairs(savedCols) do
            if part and part.Parent then
                pcall(function() part.CanCollide = col end)
            end
        end]], [[        ActiveHidePos = nil
        if myChar ~= _G.__NDSRealChar then
            setHumanoidUndergroundStates(myHum, false)
            if myHRP and myHRP.Parent then
                myHRP.AssemblyLinearVelocity = Vector3.zero
                myHRP.AssemblyAngularVelocity = Vector3.zero
                myHRP.CFrame = savedCF
            end
            for part, col in pairs(savedCols) do
                if part and part.Parent then
                    pcall(function() part.CanCollide = col end)
                end
            end
        end
        if lockCam then
            syncCameraSubject()
        end]])
swap('    if State.Carry and CloakActive then\n        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")',
    '    if State.Carry and CloakActive then\n        local phyC = (Fx.getPhysChar and Fx.getPhysChar()) or LocalPlayer.Character\n        local hrp = phyC and phyC:FindFirstChild("HumanoidRootPart")')
swap('    local myHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")\n    if State.HardClaim and myHRP then',
    '    local phyC = (Fx.getPhysChar and Fx.getPhysChar()) or LocalPlayer.Character\n    local myHRP = phyC and phyC:FindFirstChild("HumanoidRootPart")\n    if State.HardClaim and myHRP then')
swap([=[    for _, def in ipairs(ALL_MODE_DEFS) do
        local btn = ModeBtns[def[1]]
        local act = (State.Mode == def[1])
        btn.BackgroundColor3 = act and def[5] or C.SurfaceAlt
        btn.TextColor3 = act and def[6] or def[5]
    end]=], [=[    for _, def in ipairs(ALL_MODE_DEFS) do
        local btn = ModeBtns[def[1]]
        local act = (State.Mode == def[1])
        btn.BackgroundColor3 = act and def[5] or C.Surface
        btn.TextColor3 = act and def[6] or C.Text
        local st = btn:FindFirstChildOfClass("UIStroke")
        if st then
            st.Color = act and def[5] or C.Stroke
            st.Transparency = act and 0.1 or 0.55
        end
    end
    if Fx.onModeChange then
        for _, fn in ipairs(Fx.onModeChange) do pcall(fn, State.Mode) end
    end]=])
swap([[    for id, info in pairs(BodyTrollBtns) do
        local act = (State.BodyTroll == id)
        info.btn.BackgroundColor3 = act and info.col or C.SurfaceAlt
        info.btn.TextColor3 = act and info.actTxt or info.col
    end]], [[    for id, info in pairs(BodyTrollBtns) do
        local act = (State.BodyTroll == id)
        info.btn.BackgroundColor3 = act and info.col or C.Surface
        info.btn.TextColor3 = act and info.actTxt or C.Text
        local st = info.btn:FindFirstChildOfClass("UIStroke")
        if st then
            st.Color = act and info.col or C.Stroke
            st.Transparency = act and 0.1 or 0.55
        end
    end
    if Fx.onBodyTrollChange then
        for _, fn in ipairs(Fx.onBodyTrollChange) do pcall(fn, State.BodyTroll) end
    end]])
swap('    FloatStroke.Color = (State.BodyTroll ~= "NONE") and C.Red or (CloakActive and C.Violet or (State.SafeNoFling and C.Green or C.Red))',
    [[    FloatStroke.Color = (State.BodyTroll ~= "NONE") and C.Red or (CloakActive and C.Violet or (State.SafeNoFling and C.Green or C.Red))
    if Fx.onStatusRefresh then
        for _, fn in ipairs(Fx.onStatusRefresh) do pcall(fn) end
    end]])
swap('{ "GUARD",', [[{ "HAUTO",      "✨ ช่วยคนออโต้",    0.5, 342, C.Green,  C.Bg },
    { "HDOME",      "☂️ ร่มกันของตก",    0,   380, C.Cyan,   C.Bg },
    { "HRING",      "🧱 กำแพง",         0.5, 380, C.Violet, WHITE },
    { "HCAGE",      "🔒 กรงขังล็อคจุด",  0,   684, C.Amber,  C.Bg },
    { "HLIFT",      "⬆️ แท่นยกหนีน้ำ",   0,   418, C.Amber,  C.Bg },
    { "HHEART",     "💖 หัวใจฉลอง",      0.5, 418, C.Pink,   WHITE },
    { "DAUTO",      "🌋 ตามภัยพิบัติแมพ",  0,   456, C.Red,    WHITE },
    { "DTORNADO",   "🌪️ ทอร์นาโดเดินแมพ", 0.5, 456, C.Cyan,   C.Bg },
    { "DMETEOR",    "🌑 คาถาจิบาคุเท็นเซ", 0,   494, C.Violet, WHITE },
    { "DVOLCANO",   "🌋 ภูเขาไฟกระจาย",  0.5, 494, C.Red,    WHITE },
    { "DLIGHTNING", "⚡ สายฟ้าสุ่มผ่า",    0,   532, C.Amber,  C.Bg },
    { "DTSUNAMI",   "🌊 สึนามิกวาดตรง",   0.5, 532, C.Blue,   C.Bg },
    { "DBLIZZARD",  "❄️ พายุหิมะทั้งแมพ", 0,   570, C.Cyan,   C.Bg },
    { "DEQUAKE",    "🌍 แผ่นดินไหวทั้งแมพ", 0.5, 570, C.Green,  C.Bg },
    { "DUFO",       "🛸 เอเลี่ยนบุกแมพ",  0,   608, C.Green,  C.Bg },
    { "DBLACKHOLE", "🕳️ หลุมดำกลืนแมพ",   0.5, 608, C.Violet, WHITE },
    { "DTENTACLE",  "🐙 หนวดยักษ์บุกเกาะ", 0,   646, C.Pink,   WHITE },
    { "DNUKE",      "☢️ นิวเคลียร์เห็ดยักษ์", 0.5, 646, C.Amber,  C.Bg },
    { "SKYRAFT",    "🟦 แพแผ่นยักษ์บนฟ้า",  0.5, 684, C.Cyan,   C.Bg },
    { "DKIRIN",     "⚡ มังกรสายฟ้าคิริน",  0,   722, C.Cyan,   C.Bg },
    { "DFIREWORK",  "🎆 พลุยักษ์ทั้งแมพ",   0.5, 722, C.Pink,   WHITE },
    { "DRANDOM",    "🎲 สุ่มภัยพิบัติ (ทุกอย่าง)", 0, 760, C.Violet, WHITE },
    { "GUARD",]])
swap('    if State.PermanentVoidCloak or State.HardClaim then',
    '    if (State.PermanentVoidCloak or State.HardClaim) and not (_G.__NDSBlockAutoCloak and _G.__NDSBlockAutoCloak()) then')
swap('if Players:GetPlayerFromCharacter(m) then return true end',
    'if Players:GetPlayerFromCharacter(m) or m == _G.__NDSRealChar or m.Name == "__NDS_real" then return true end')
swap('if cam and (not State.SpectateTarget) and CloakSavedCamCF then',
    'if cam and (not State.SpectateTarget) and (not _G.__NDSCamActive) and (not (_G.__NDSRealChar and _G.__NDSRealChar.Parent)) and CloakSavedCamCF then')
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
src = src .. "\n" .. _G.__NDSCam .. "\n" .. _G.__NDSHelp .. "\n" .. _G.__NDSInvis .. "\n" .. _G.__NDSRound .. "\n" .. _G.__NDSTp .. "\n" .. _G.__NDSHop .. "\n" .. _G.__NDSCleanUI
]==]
patch = patch:sub(1, at - 1) .. add .. patch:sub(at)
assert(loadstring(patch))()
