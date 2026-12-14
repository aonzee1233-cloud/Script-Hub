-- NDS + กล้องออโต้ + โหมดช่วยคน (ไฟล์เดียว · Roblox Luau · Delta)
-- รันอันนี้ "แทน" บรรทัด loadstring เดิม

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
        if data[key] == value then return end
        data[key] = value
        if writefile then pcall(function() writefile(FILE, Http:JSONEncode(data)) end) end
    end
    return cfg
end)()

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
    local drag, last, pinchFrom = nil, nil, nil

    local function restoreFade()
        for p in pairs(faded) do p.LocalTransparencyModifier = 0 end
        faded = {}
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
        for _, p in ipairs(loose) do
            if p.Parent then want[p] = true end
        end
        for _, p in ipairs(cam:GetPartsObscuringTarget({ look }, chars)) do
            if p:IsA("BasePart") and not p:IsA("Terrain") then want[p] = true end
        end
        for p in pairs(faded) do
            if not want[p] then p.LocalTransparencyModifier = 0 end
        end
        for p in pairs(want) do p.LocalTransparencyModifier = 0.8 end
        faded = want
    end

    -- มองเป้าที่ล็อคอยู่ ถ้าไม่มีเป้าก็มองจุดบนพื้นล่าสุดของเรา
    local function getFocus()
        local target = findTargetPlayer()
        if target then
            local r = getCharRootPart(target.Character)
            if r then return r.Position end
            if focus then return focus end
        end
        if ground then return ground end
        local r = getCharRootPart(LocalPlayer.Character)
        return r and r.Position + Vector3.new(0, 15, 0)
    end

    local function render(dt)
        local goal = getFocus()
        if goal then
            focus = focus and focus:Lerp(goal, math.min(dt * 12, 1)) or goal
        end
        if not focus then return end
        local cam = workspace.CurrentCamera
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
        local lv = workspace.CurrentCamera.CFrame.LookVector
        yaw = math.atan2(-lv.X, -lv.Z)
        focus = nil
        RunService:BindToRenderStep(BIND, Enum.RenderPriority.Last.Value, render)
    end

    local function stop()
        if not active then return end
        active = false
        RunService:UnbindFromRenderStep(BIND)
        restoreFade()
        drag, pinchFrom = nil, nil
        syncCameraSubject()
    end
    _G.__NDSCamStop = stop

    -- เปิด/ปิดเอง: ทำงานเฉพาะตอนตัวเรามุดดิน (โหมดฆ่า, ผีใต้ดิน, รอจบรอบ)
    trackConn(RunService.Heartbeat:Connect(function()
        if _G.__NDSRemoteTroll_RunId ~= MY_RUN_ID then stop() return end
        if not CloakActive then
            local char = LocalPlayer.Character
            local r = getCharRootPart(char)
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if r and hum and not hum.PlatformStand then ground = r.Position end
        end
        local want = enabled and CloakActive
        if want and not active then start()
        elseif active and not want then stop() end
    end))

    -- ลาก = หมุน, สองนิ้ว = ซูม (คอม: คลิกขวาลาก + ลูกกลิ้ง)
    trackConn(UserInputService.InputBegan:Connect(function(input, processed)
        if processed or not active then return end
        local t = input.UserInputType
        if t == Enum.UserInputType.MouseButton2 or (t == Enum.UserInputType.Touch
            and input.Position.X > workspace.CurrentCamera.ViewportSize.X * 0.4) then
            drag, last = input, input.Position
        end
    end))
    trackConn(UserInputService.InputChanged:Connect(function(input, processed)
        if not active then return end
        if input.UserInputType == Enum.UserInputType.MouseWheel then
            if not processed then dist = math.clamp(dist - input.Position.Z * 8, 8, 300) end
            return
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
        if input == drag or input.UserInputType == Enum.UserInputType.MouseButton2 then drag = nil end
    end))
    trackConn(UserInputService.TouchPinch:Connect(function(_, scale, _, state)
        if not active then return end
        if state == Enum.UserInputState.Begin then pinchFrom = dist end
        drag = nil
        if pinchFrom then dist = math.clamp(pinchFrom / scale, 8, 300) end
        if state == Enum.UserInputState.End then pinchFrom = nil end
    end))

    local card = addSwitch(PageRemote, "📷 กล้องมองชัด (ออโต้)", "เปิดเองตอนมุดดิน · ลาก=หมุน · สองนิ้ว=ซูม",
        enabled, C.Cyan, true, function(on)
            enabled = on
            CFG.set("cam", on)
        end)
    card.LayoutOrder = -1
end)()
]==]

-- ===== 🛟 โหมดช่วยคน (ต่อแบบเดียวกับองครักษ์) =====
_G.__NDSHelp = [==[
;(function()
    local CFG = _G.__NDSModCfg or { get = function(_, d) return d end, set = function() end }
    -- ===== ตั้งค่าตรงนี้ (ใช้ตอนเปิดปุ่มฟิค) =====
    -- count = ใช้กี่ชิ้น · min/max = ด้านที่ยาวที่สุดของเศษ (stud)
    local FIX = {
        dome  = { count = 8,  min = 3, max = 8 },  -- ร่ม
        ring  = { count = 8,  min = 2, max = 6 },  -- กำแพง
        lift  = { count = 9,  min = 4, max = 10 }, -- แท่นยก (ต่ำกว่า 5 ชิ้นก็ยกได้ แต่แท่นจะเล็ก)
        heart = { count = 14, min = 1, max = 4 },  -- หัวใจ
        halo  = { count = 6,  min = 1, max = 5 },  -- วงรอภัย
    }
    local fixOn = CFG.get("fix", true)

    -- ===== ความนุ่มนวล =====
    local SPEED, SOFT, TAU = 14, 5, math.pi * 2 -- ความเร็วบิน / ความเร็วตอนเข้าใต้เท้า
    local RISE, DOWN, HIGH = 2, 2, 25 -- ยกเร็ว / หย่อนเร็ว (stud ต่อวิ) / สูงสุด
    local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
    local MODES = { HAUTO = "auto", HDOME = "dome", HRING = "ring", HLIFT = "lift", HHEART = "heart" }
    local NAMES = { dome = "ร่ม", ring = "กำแพง", lift = "แท่นยก", heart = "หัวใจ", halo = "วงรอภัย" }
    local slots, circle = {}, {}
    local seq, partyUntil, lastDisaster, shown, anchorFor = 0, 0, nil, nil, nil
    local spot, gatherAt, riseAt, height, lastStep = nil, 0, nil, 0, os.clock()
    local lastText = nil

    local CELLS = {} -- ช่องวางแผ่นใต้เท้า เรียงจากกลางออกนอก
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

    for name in pairs(MODES) do
        Fx.art[name] = { h = 0, fn = function(i, n)
            local a = i / n * TAU
            return Vector3.new(math.cos(a) * 9, 10, math.sin(a) * 9)
        end }
    end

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
        -- ไฟไหม้ไม่เรียงให้ เพราะเศษติดไฟแล้วลามใส่คนได้
        if has("tornado", "sand", "blizzard", "virus") then return "ring" end
        return nil
    end

    -- หมุนชิ้นให้ด้าน ยาว / กลาง / บาง ชี้ตามทิศที่ต้องการ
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

    local function slot(kind, i, n, t, size)
        if kind == "dome" then -- ร่ม มีคลื่นขยับเบา ๆ
            local R = math.clamp(3 + n * 0.25, 4, 11)
            local f = math.sqrt((i - 0.5) / n)
            local a = i * 2.39996
            local y = 10 - f * f * 3 + math.sin(t * 2 - f * 5) * 0.5
            return Vector3.new(math.cos(a) * R * f, y, math.sin(a) * R * f),
                CFrame.Angles(0, -a, 0) * orient(size, X, Z, Y)
        elseif kind == "ring" then -- กำแพงเป็นชั้น อยู่นิ่ง
            local layer = math.floor((i - 1) / 12)
            local inLayer = math.min(12, n - layer * 12)
            local a = ((i - 1) % 12) / inLayer * TAU
            local r = 10 + math.sin(t * 0.8 + layer) * 0.3
            local y = layer * 3.5 + math.sin(t * 3 + a * 2) * 0.3
            return Vector3.new(math.cos(a) * r, y, math.sin(a) * r),
                CFrame.Angles(0, math.pi / 2 - a, 0) * orient(size, X, Y, Z)
        elseif kind == "halo" then -- ยังไม่มีภัย: วงลอยรออยู่บนหัว
            local a = i / n * TAU
            return Vector3.new(math.cos(a) * 9, 12 + math.sin(t * 2 + a * 3) * 0.6, math.sin(a) * 9),
                CFrame.Angles(0, math.pi / 2 - a, 0) * orient(size, X, Y, Z)
        end
        local u = (i - 1) / n * TAU -- หัวใจเต้น
        local s = 0.4 * (1 + 0.06 * math.sin(t * 4))
        local hx = 16 * math.sin(u) ^ 3
        local hy = 13 * math.cos(u) - 5 * math.cos(2 * u) - 2 * math.cos(3 * u) - math.cos(4 * u)
        return Vector3.new(hx * s, 14 + hy * s, 0), orient(size, X, Y, Z) * CFrame.identity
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
        if s.touched and p.Parent then p.CanCollide = s.collide end
        for _, o in ipairs(s.off) do
            if o.Parent then o.Enabled = true end
        end
        local align = s.data.align
        if align and align.Parent then align.MaxVelocity = s.oldMax end
    end

    local function clear()
        for p in pairs(slots) do forget(p) end
        shown, anchorFor, riseAt, height = nil, nil, nil, 0
        for _, a in ipairs(circle) do a.Adornee = nil end
    end

    _G.__NDSHelpClean = function()
        clear()
        for _, a in ipairs(circle) do a:Destroy() end
    end

    local function adopt(p, data)
        seq = seq + 1
        local s = { data = data, seq = seq, off = {}, made = {}, oldMax = data.align.MaxVelocity, collide = p.CanCollide }
        for _, o in pairs(data) do -- พักตัวหมุนของสคริปต์หลักไว้ จะได้ไม่ปัดคนกระเด็น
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
        return d[3], d[2], d[1] -- ยาว, กลาง, บาง
    end

    -- ดันจุดหมายออกจากตัวคน ไม่ให้เศษบินทะลุตัว
    local function avoid(pos, size, people)
        local long, mid = sides(size)
        for _, r in ipairs(people) do
            local d = pos - r
            local flat = Vector3.new(d.X, 0, d.Z)
            local gap = 2.5 + long / 2
            if math.abs(d.Y) < 3.5 + mid / 2 and flat.Magnitude < gap then
                local dir = flat.Magnitude > 0.05 and flat.Unit or X
                pos = Vector3.new(r.X, pos.Y, r.Z) + dir * gap
            end
        end
        return pos
    end

    -- เลือกเศษตามที่ฟิคไว้ (ชิ้นที่ใช้อยู่แล้วได้สิทธิ์ก่อน จะได้ไม่สลับไปมา)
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
        for k = 1, 3 do
            circle[k] = circle[k] or make("CylinderHandleAdornment", workspace.CurrentCamera, {
                Radius = 4.2, InnerRadius = 3.7, Height = 0.1, Angle = 80, Transparency = 0.2,
                Color3 = Color3.fromHSV(0.48 + k * 0.08, 0.55, 1),
            })
            circle[k].Adornee = root or nil
            circle[k].CFrame = CFrame.new(0, -2.8, 0)
                * CFrame.Angles(0, k * TAU / 3, 0)
                * CFrame.Angles(math.pi / 2, 0, 0)
        end
    end

    trackConn(RunService.Stepped:Connect(function()
        local kind = MY_RUN_ID == _G.__NDSRemoteTroll_RunId and MODES[State.Mode]
        if not kind then
            if shown then clear() end
            return
        end
        local now = os.clock()
        local name = disaster()
        if kind == "auto" then
            kind = shapeFor(name)
            if kind then
                lastDisaster = name
            elseif lastDisaster and not name then
                lastDisaster, partyUntil = nil, now + 8 -- ภัยจบ ฉลอง 8 วิ
            end
            kind = kind or (now < partyUntil and "heart") or "halo"
        end

        local dt = math.min(now - lastStep, 0.1)
        lastStep = now
        local target = findTargetPlayer()
        -- ยังอยู่บนแท่นสูง ห้ามเปลี่ยนทรง/เปลี่ยนคนทันที ค่อยหย่อนลงก่อน
        local down = shown == "lift" and height > 0 and (kind ~= "lift" or target ~= anchorFor)
        if down then kind, target = "lift", anchorFor end
        local root = target and getCharRootPart(target.Character)
        if kind == "lift" and not root then kind = "halo" end
        local pos = root and root.Position or getFocusPos()
        if not pos then return end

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

        if kind ~= shown or target ~= anchorFor then
            shown, anchorFor = kind, target
            gatherAt, riseAt, height = now, nil, 0
            for _, s in pairs(slots) do s.t0, s.pad, s.use, s.up, s.cmd, s.hold = nil, nil, nil, nil, nil, nil end
            lastText = nil
        end

        local picked = pick(list, FIX[kind])
        local text = "ช่วยคน: " .. NAMES[kind] .. (name and (" · " .. name) or "")
        if fixOn then text = text .. " · " .. #picked .. "/" .. FIX[kind].count .. " ชิ้น" end
        if text ~= lastText then
            lastText = text
            refreshStatus(text)
        end

        local used, step = {}, nil
        if kind == "lift" then
            if not riseAt then -- ตามเท้าเขาไปจนกว่าจะเริ่มยก
                local hum = target.Character:FindFirstChildOfClass("Humanoid")
                local legs = (hum and hum.RigType == Enum.HumanoidRigType.R15) and hum.HipHeight or 2
                spot = root.Position - Y * (root.Size.Y / 2 + legs + 0.2)
                local ready, waited = 0, now - gatherAt
                for _, p in ipairs(picked) do
                    local s = slots[p]
                    if s.up and s.goal and (p.Position - s.goal).Magnitude < 2.5 then ready = ready + 1 end
                end
                local need = fixOn and math.min(5, FIX.lift.count) or 5
                if ready >= need and (ready == #picked or waited > 12) then riseAt = now end
            elseif down then
                height = math.max(height - DOWN * dt, 0)
            else
                height = math.min(height + RISE * math.min((now - riseAt) / 1.5, 1) * dt, HIGH)
                local off = (root.Position - spot) * Vector3.new(1, 0, 1)
                if off.Magnitude > 10 or root.Position.Y < spot.Y + height - 8 then
                    shown = nil -- เขาหลุดจากแท่น กลับไปช้อนใหม่
                end
            end
            for _, s in pairs(slots) do
                if s.use and s.pad then used[s.pad] = true end
            end
            -- เราขึ้นไปด้วย: เปิดชนเฉพาะแผ่นใต้เท้าเรา (เปิดหมดแผ่นจะดันกันจนสั่น)
            local mine = getCharRootPart(LocalPlayer.Character)
            if mine and height > 2 and mine.Position.Y > spot.Y + height then
                local best = 5
                for _, p in ipairs(picked) do
                    local pad = slots[p].pad
                    local d = ((p.Position - mine.Position) * Vector3.new(1, 0, 1)).Magnitude
                    if pad and pad <= #CELLS and d < best then best, step = d, p end
                end
            end
        end

        local mine = getCharRootPart(LocalPlayer.Character)
        local people = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            local r = getCharRootPart(plr.Character)
            -- ตอนยกต้องให้เศษอยู่ใต้เท้าคนที่ช่วยและตัวเราได้
            if r and not (kind == "lift" and (plr == target or r == mine)) then
                people[#people + 1] = r.Position
            end
        end

        local order = {}
        for j, p in ipairs(picked) do order[p] = j end

        local free = 1
        for _, p in ipairs(list) do
            local s = slots[p]
            local j = order[p]
            local goal, rot, speed = nil, nil, SPEED
            s.cmd = s.cmd or p.Position
            s.touched = true

            if not j then -- เศษที่ไม่ได้ใช้: ค้างไว้นิ่ง ๆ
                s.hold = s.hold or p.Position
                s.pad, s.up, s.t0 = nil, nil, nil
                goal = s.hold
                p.CanCollide = false
            else
                s.hold = nil
                s.t0 = s.t0 or now + (j - 1) * 0.1
                if kind == "lift" then
                    if not s.pad then -- ชิ้นใหญ่ได้ช่องกลางก่อน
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
                    else -- มุดดินไปก่อน แล้วค่อยโผล่ใต้เท้าช้า ๆ
                        goal = s.goal - Y * 6
                        if (s.cmd - goal).Magnitude < 1.5 then s.up = true end
                    end
                    p.CanCollide = p == step
                else
                    goal, rot = slot(kind, j, #picked, now, p.Size)
                    goal = pos + goal
                    p.CanCollide = false
                end
                if now < s.t0 then goal = s.cmd end
            end

            -- เลื่อนจุดหมายทีละนิด เศษจะได้ไม่พุ่ง
            local move = goal - s.cmd
            if move.Magnitude > speed * dt then
                s.cmd = s.cmd + move.Unit * (speed * dt)
            else
                s.cmd = goal
            end
            s.cmd = avoid(s.cmd, p.Size, people)

            s.data.align.MaxVelocity = SPEED
            s.data.align.Position = s.cmd
            if s.rot and rot then s.rot.CFrame = rot end
            for _, o in ipairs(s.off) do o.Enabled = false end
            local v = p.AssemblyLinearVelocity
            if v.Magnitude > SPEED then p.AssemblyLinearVelocity = v.Unit * SPEED end
            if p.AssemblyAngularVelocity.Magnitude > 2 then p.AssemblyAngularVelocity = Vector3.zero end
        end
        drawCircle(root, now)
    end))

    local card = addSwitch(PageRemote, "📏 ฟิคจำนวน/ขนาดเศษ", "ใช้เฉพาะโหมดช่วยคน",
        fixOn, C.Green, true, function(on)
            fixOn = on
            CFG.set("fix", on)
        end)
    card.LayoutOrder = -1
end)()
]==]

-- ===== 👻 โหมดหายตัว =====
_G.__NDSInvis = [==[
;(function()
    -- ===== 👻 หายตัว: คนอื่นในแมพมองไม่เห็นเรา (v2) =====
    -- เราเดินอยู่กับร่างโคลนที่มีแค่ฝั่งเรา ส่วนตัวจริงที่เซิร์ฟเวอร์เห็นจะถูกตรึงไว้ใต้ดิน
    -- ตรงใต้ร่างโคลนตลอด (เหมือนผีมุดดินของสคริปต์หลัก) คนอื่นเลยมองไม่เห็น
    -- แต่ตัวจริงยังอยู่ใกล้เศษ เซิร์ฟเวอร์เลยยังให้สิทธิ์คุมเศษ (v1 เก็บไว้บนฟ้า เลยคุมเศษไม่ได้)
    if _G.__NDSInvisClean then pcall(_G.__NDSInvisClean) end

    -- ===== ตั้งค่าตรงนี้ =====
    local GHOST = 0.55 -- ร่างที่เราเห็นเองโปร่งแค่ไหน (0 = ทึบปกติ)
    local DEPTH = 12 -- ตัวจริงอยู่ใต้พื้นกี่ stud (ถ้าค่ามุดดินของสคริปต์หลักมากกว่า จะใช้ค่านั้น)
    local TP_JUMP = 30 -- ตัวจริงถูกเซิร์ฟเวอร์วาร์ปไกลกว่านี้ = ลากร่างโคลนตามไปด้วย

    local CFG = _G.__NDSModCfg or { get = function(_, d) return d end, set = function() end }
    local enabled, busy = CFG.get("vanish", false), false -- จำสถานะข้ามการรัน
    local real, copy, deadConn = nil, nil, nil -- ตัวจริงที่ซ่อนไว้ / ร่างโคลนที่เราคุมอยู่
    local realName, saved = nil, nil
    local holdPos, pinPos, safeCF = nil, nil, nil
    local underY, underAt, underXZ = nil, 0, nil
    local retryAt = 0
    local onDied

    local function flat(v) return Vector3.new(v.X, 0, v.Z) end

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

    -- โหมดช่วยคนอ่านภัยจาก SurvivalTag ของตัวเรา ร่างโคลนไม่ได้รับอัปเดต เลยต้องก๊อปค่าจากตัวจริงมาให้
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

    -- ความลึกที่จะซ่อนตัวจริง = พื้นเกาะจริงใต้จุดนั้น ลงไปอีก DEPTH (หาแบบเดียวกับโหมดรอใต้ดิน)
    local function underFor(pos)
        local now = os.clock()
        if underY and now - underAt < 0.5 and (flat(pos) - underXZ).Magnitude < 15 then return underY end
        local exclude = {}
        if real then exclude[#exclude + 1] = real end
        if copy then exclude[#exclude + 1] = copy end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Character then exclude[#exclude + 1] = plr.Character end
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
                ground = ground and math.min(ground, res.Position.Y) or res.Position.Y
                break
            end
            if hit.Anchored then
                ground = ground and math.min(ground, res.Position.Y) or res.Position.Y
                if hit.Size.Y >= 8 then break end
            end
        end
        local depth = math.max(DEPTH, tonumber(State and State.UnderOffset) or 0)
        local y = (ground or pos.Y) - depth
        y = math.max(y, workspace.FallenPartsDestroyHeight + 14)
        underY, underAt, underXZ = y, now, flat(pos)
        return y
    end

    -- ตัวจริงอยู่ใต้ดินตรงใต้ร่างโคลนตลอด (ถ้าร่างโคลนมุดลึกกว่า เช่นโหมดมุดดิน ก็ลงตามนั้น)
    local function pinReal(afterPhysics)
        local rr = real and real.Parent and getCharRootPart(real)
        if not rr then return end
        local cr = copy and getCharRootPart(copy)
        if not afterPhysics and pinPos and cr and (rr.Position - pinPos).Magnitude > TP_JUMP then
            -- เซิร์ฟเวอร์วาร์ปตัวจริง (เช่นเริ่มรอบ/จบรอบ) → ลากร่างโคลนไปที่นั่นด้วย
            cr.AssemblyLinearVelocity = Vector3.zero
            cr.CFrame = rr.CFrame
            safeCF = rr.CFrame
            underY = nil
        end
        local base = cr and cr.Position or holdPos
        if not base then return end
        pinPos = Vector3.new(base.X, math.min(base.Y, underFor(base)), base.Z)
        rr.AssemblyLinearVelocity = Vector3.zero
        rr.AssemblyAngularVelocity = Vector3.zero
        rr.CFrame = CFrame.new(pinPos)
    end

    -- ปิดการชน/ยืน ของตัวจริงที่ซ่อนอยู่ (ฝั่งเราเท่านั้น) จะได้ไม่ดิ้นหรือโดนพื้นดันออกมา
    local function prep(char)
        saved = { parts = {}, plat = nil }
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("BasePart") then
                saved.parts[d] = d.CanCollide
                d.CanCollide = false
            end
        end
        local h = char:FindFirstChildOfClass("Humanoid")
        if h then
            saved.plat = h.PlatformStand
            h.PlatformStand = true
        end
    end

    local function unprep(char)
        if not saved then return end
        for part, v in pairs(saved.parts) do
            if part.Parent then part.CanCollide = v end
        end
        local h = char:FindFirstChildOfClass("Humanoid")
        if h and saved.plat ~= nil then h.PlatformStand = saved.plat end
        saved = nil
    end

    -- คืนตัวจริงขึ้นมาที่ where แล้วทิ้งร่างโคลน (kill = สั่งตัวจริงตายทั้งที่ยังอยู่ใต้ดิน)
    local function putBack(where, kill)
        local rl, cp = real, copy
        real, copy, pinPos = nil, nil, nil
        if deadConn then
            deadConn:Disconnect()
            deadConn = nil
        end
        local cur = LocalPlayer.Character
        if rl and rl.Parent then
            if not kill then unprep(rl) end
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
            if kill and h then h.Health = 0 end
        end
        if cp then cp:Destroy() end
        pcall(syncCameraSubject)
    end

    local function show()
        if not copy then return end
        local cr = getCharRootPart(copy)
        putBack(cr and cr.CFrame or safeCF or CFrame.new(0, 60, 0))
    end

    -- กดรีเซ็ตตอนหายตัว: ร่างโคลนตาย → ให้ตัวจริงตายตรงที่ซ่อนอยู่ (ไม่โผล่ให้ใครเห็น) แล้วรอเกิดใหม่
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
        char.Archivable = true
        local clone = char:Clone()
        if not clone then
            retryAt = os.clock() + 3
            return
        end

        local cf = root.CFrame
        local cam = workspace.CurrentCamera
        local camType = cam.CameraType
        cam.CameraType = Enum.CameraType.Scriptable -- ค้างกล้องไว้ ไม่ให้วิ่งตามตัวจริงลงดิน

        -- ตัวจริงลงไปซ่อนใต้ดินก่อน แล้วรอให้เซิร์ฟเวอร์รับตำแหน่งใหม่ค่อยสลับ
        realName = char.Name
        real, holdPos, pinPos, underY = char, cf.Position, nil, nil
        local ready, why = pcall(function()
            prep(char)
            char.Name = "__NDS_real" -- กันสคริปต์ที่หาตัวเราจากชื่อไปเจอตัวที่ซ่อนอยู่
            pinReal(true)
        end)
        if not ready then -- เตรียมไม่สำเร็จ: คืนทุกอย่างแล้วลองใหม่ทีหลัง
            pcall(function()
                unprep(char)
                char.Name = realName
                local r = getCharRootPart(char)
                if r then r.CFrame = cf end
            end)
            real, pinPos = nil, nil
            cam.CameraType = camType
            clone:Destroy()
            retryAt = os.clock() + 3
            warn("[NDS หายตัว] " .. tostring(why))
            return
        end
        task.wait(0.3)

        local ok, err = pcall(function()
            if not (enabled and LocalPlayer.Character == char and char.Parent == workspace) then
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
                cam.CameraSubject = ch
                deadConn = ch.Died:Connect(onDied)
            end
        end)
        cam.CameraType = camType

        if not ok then -- พลาด/ถูกยกเลิก: ถอยกลับ ตัวจริงกลับที่เดิม
            pcall(function()
                if deadConn then
                    deadConn:Disconnect()
                    deadConn = nil
                end
                copy, real, pinPos = nil, nil, nil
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
            clone:Destroy()
            retryAt = os.clock() + (err == "cancel" and 0.5 or 3)
            if err ~= "cancel" then warn("[NDS หายตัว] " .. tostring(err)) end
        end
    end

    _G.__NDSInvisClean = function()
        enabled = false
        if copy and not busy then
            busy = true
            pcall(show)
            busy = false
        end
    end

    -- ตรึงตัวจริงทั้งก่อนและหลังฟิสิกส์ กันพื้นดันขึ้นมา
    trackConn(RunService.Stepped:Connect(function() pcall(pinReal, false) end))
    trackConn(RunService.Heartbeat:Connect(function()
        pcall(pinReal, true)
        local want = enabled and _G.__NDSRemoteTroll_RunId == MY_RUN_ID
        if copy then
            if busy then return end
            if LocalPlayer.Character ~= copy or not (real and real.Parent) then
                -- เซิร์ฟเวอร์เปลี่ยนตัวให้ใหม่ (เกิดใหม่/รอบใหม่): ทิ้งโคลนเก่า แล้วหายตัวใหม่กับตัวใหม่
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
            if r then
                if r.Position.Y > workspace.FallenPartsDestroyHeight + 80 then
                    safeCF = r.CFrame
                elseif safeCF then -- ตกใต้แมพ ดึงกลับจุดปลอดภัยล่าสุด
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

    local card = addSwitch(PageRemote, "👻 หายตัว (คนอื่นมองไม่เห็น)",
        "เราเดินปกติ เห็นตัวเองโปร่ง ๆ · ตัวจริงซ่อนใต้ดินตามเรา",
        enabled, C.Violet, true, function(on)
            enabled = on
            CFG.set("vanish", on)
        end)
    card.LayoutOrder = -1
end)()
]==]

-- ===== 🚀 วาปไปจุดที่มาร์ค =====
_G.__NDSTp = [==[
;(function()
    -- ===== 🚀 วาปไปจุดที่มาร์ค =====
    -- หอ/แมพ ใช้จุดที่มาร์คไว้แล้วในหน้านี้ · จุด A/B มาร์คตรงที่เรายืนอยู่ตอนนี้ (จำข้ามการรัน)
    -- ตอนหายตัวจะวาปร่างที่เราคุมอยู่ ตัวจริงที่ซ่อนอยู่ใต้ดินจะตามไปเอง
    local CFG = _G.__NDSModCfg or { get = function(_, d) return d end, set = function() end }

    local function tpTo(pos, label)
        if CloakActive then
            refreshStatus("ปิดมุดดินก่อนวาป")
            return
        end
        local root = getCharRootPart(LocalPlayer.Character)
        if not root then return end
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
        if CloakActive then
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

    addSection(PageTune, "🚀 วาปไปจุดที่มาร์ค (ตอนหายตัวก็ใช้ได้)", C.Amber)

    local function newRow()
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -2, 0, 34)
        row.BackgroundTransparency = 1
        row.Parent = PageTune
        return row
    end
    local function button(row, text, x, col, fn)
        local b = makeGridBtn(row, text, x, 0, 0.5, col)
        b.MouseButton1Click:Connect(fn)
    end

    local r1 = newRow()
    button(r1, "🗼 วาปไปหอ", 0, C.Amber, function() goPreset("Tower", "หอ") end)
    button(r1, "🏝️ วาปไปแมพ", 0.5, C.Green, function() goPreset("Map", "แมพ") end)
    local r2 = newRow()
    button(r2, "📍 มาร์คจุด A", 0, C.Cyan, function() markSlot("mkA", "จุด A") end)
    button(r2, "🚀 วาปจุด A", 0.5, C.Violet, function() goSlot("mkA", "จุด A") end)
    local r3 = newRow()
    button(r3, "📍 มาร์คจุด B", 0, C.Pink, function() markSlot("mkB", "จุด B") end)
    button(r3, "🚀 วาปจุด B", 0.5, C.Violet, function() goSlot("mkB", "จุด B") end)
end)()
]==]

local patch = game:HttpGet("https://raw.githubusercontent.com/aonzee1233-cloud/Script-Hub/refs/heads/main/NDS_v45_patch.lua")
local at = patch:find("if writefile then pcall(writefile, OUT, src) end", 1, true)
assert(at, "สคิปหลักถูกแก้ไปแล้ว หาจุดต่อไม่เจอ")
local add = [==[
swap("grid.Size = UDim2.new(1, -2, 0, 380)", "grid.Size = UDim2.new(1, -2, 0, 456)")
swap('{ "GUARD",', [[{ "HAUTO",  "✨ ช่วยคนออโต้", 0.5, 342, C.Green,  C.Bg },
    { "HDOME",  "☂️ ร่มกันของตก", 0,   380, C.Cyan,   C.Bg },
    { "HRING",  "🧱 กำแพง",      0.5, 380, C.Violet, WHITE },
    { "HLIFT",  "⬆️ แท่นยกหนีน้ำ", 0,   418, C.Amber,  C.Bg },
    { "HHEART", "💖 หัวใจฉลอง",   0.5, 418, C.Pink,   WHITE },
    { "GUARD",]])
src = src .. "\n" .. _G.__NDSCam .. "\n" .. _G.__NDSHelp .. "\n" .. _G.__NDSInvis .. "\n" .. _G.__NDSTp
]==]
patch = patch:sub(1, at - 1) .. add .. patch:sub(at)
assert(loadstring(patch))()
