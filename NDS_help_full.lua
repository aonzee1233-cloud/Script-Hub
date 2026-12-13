-- NDS + กล้องออโต้ + โหมดช่วยคน (ไฟล์เดียว · Roblox Luau · Delta)
-- รันอันนี้ "แทน" บรรทัด loadstring เดิม

_G.__NDSCam = [==[
;(function()
    if _G.__NDSFreeView then pcall(_G.__NDSFreeView) end
    if _G.__NDSCamStop then pcall(_G.__NDSCamStop) end

    local BIND = "NDSCam"
    local enabled, active = true, false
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
        true, C.Cyan, true, function(on) enabled = on end)
    card.LayoutOrder = -1
end)()
]==]

-- ===== 🛟 โหมดช่วยคน (ต่อแบบเดียวกับองครักษ์) =====
_G.__NDSHelp = [==[
;(function()
    local FLY, SPEED, TAU = 1.2, 40, math.pi * 2
    local RISE, DOWN, HIGH = 3, 4, 45 -- ยกเร็ว / หย่อนเร็ว (stud ต่อวิ) / สูงสุด
    local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
    local MODES = { HAUTO = "auto", HDOME = "dome", HRING = "ring", HLIFT = "lift", HHEART = "heart" }
    local NAMES = { dome = "ร่ม", ring = "กำแพงหมุน", lift = "แท่นยก", heart = "หัวใจ", halo = "วงรอภัย" }
    local slots, circle = {}, {}
    local seq, partyUntil, lastDisaster, shown, anchorFor = 0, 0, nil, nil, nil
    local spot, gatherAt, riseAt, height, lastStep = nil, 0, nil, 0, os.clock()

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
        if kind == "dome" then -- ร่มเกลียว มีคลื่นไล่จากกลางออกขอบ
            local R = math.clamp(3 + n * 0.25, 4, 11)
            local f = math.sqrt((i - 0.5) / n)
            local a = i * 2.39996 + t * 0.5
            local y = 10 - f * f * 3 + math.sin(t * 2 - f * 5) * 0.5
            return Vector3.new(math.cos(a) * R * f, y, math.sin(a) * R * f),
                CFrame.Angles(0, -a, 0) * orient(size, X, Z, Y)
        elseif kind == "ring" then -- กำแพงเป็นชั้น หมุนสวนกัน
            local layer = math.floor((i - 1) / 12)
            local inLayer = math.min(12, n - layer * 12)
            local a = ((i - 1) % 12) / inLayer * TAU + t * (layer % 2 == 0 and 0.8 or -0.8)
            local r = 8 + math.sin(t * 1.5 + layer) * 0.6
            local y = layer * 3.5 + math.sin(t * 3 + a * 2) * 0.3
            return Vector3.new(math.cos(a) * r, y, math.sin(a) * r),
                CFrame.Angles(0, math.pi / 2 - a, 0) * orient(size, X, Y, Z)
        elseif kind == "halo" then -- ยังไม่มีภัย: วงลอยรออยู่บนหัว
            local a = i / n * TAU + t * 0.4
            return Vector3.new(math.cos(a) * 9, 12 + math.sin(t * 2 + a * 3) * 0.6, math.sin(a) * 9),
                CFrame.Angles(0, math.pi / 2 - a, 0) * orient(size, X, Y, Z)
        end
        local u = (i - 1) / n * TAU + t * 0.25 -- หัวใจเต้น
        local s = 0.4 * (1 + 0.06 * math.sin(t * 4))
        local hx = 16 * math.sin(u) ^ 3
        local hy = 13 * math.cos(u) - 5 * math.cos(2 * u) - 2 * math.cos(3 * u) - math.cos(4 * u)
        local turn = CFrame.Angles(0, t * 0.4, 0)
        return turn:VectorToWorldSpace(Vector3.new(hx * s, 14 + hy * s, 0)), turn * orient(size, X, Y, Z)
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
                MaxTorque = 1e9, Responsiveness = 20,
            })
            s.made = { s.rot, trail, a0, a1 }
        end
        slots[p] = s
    end

    local function area(size)
        return size.X * size.Y * size.Z / math.min(size.X, size.Y, size.Z)
    end

    local function drawCircle(root, now)
        for k = 1, 3 do
            circle[k] = circle[k] or make("CylinderHandleAdornment", workspace.CurrentCamera, {
                Radius = 4.2, InnerRadius = 3.7, Height = 0.1, Angle = 80, Transparency = 0.2,
                Color3 = Color3.fromHSV(0.48 + k * 0.08, 0.55, 1),
            })
            circle[k].Adornee = root or nil
            circle[k].CFrame = CFrame.new(0, -2.8, 0)
                * CFrame.Angles(0, now * 2 + k * TAU / 3, 0)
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
            for _, s in pairs(slots) do s.t0, s.pad = nil, nil end
            refreshStatus("ช่วยคน: " .. NAMES[kind] .. (name and (" · " .. name) or ""))
        end

        local used, step = {}, nil
        if kind == "lift" then
            if not riseAt then -- ตามเท้าเขาไปจนกว่าจะเริ่มยก
                local hum = target.Character:FindFirstChildOfClass("Humanoid")
                local legs = (hum and hum.RigType == Enum.HumanoidRigType.R15) and hum.HipHeight or 2
                spot = root.Position - Y * (root.Size.Y / 2 + legs + 0.2)
                if #list >= 5 and now - gatherAt > #list * 0.06 + FLY + 0.8 then riseAt = now end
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
                if s.pad then used[s.pad] = true end
            end
            -- เราขึ้นไปด้วย: เปิดชนเฉพาะแผ่นใต้เท้าเรา (เปิดหมดแผ่นจะดันกันจนสั่น)
            local mine = getCharRootPart(LocalPlayer.Character)
            if mine and height > 2 and mine.Position.Y > spot.Y + height then
                local best = 5
                for _, p in ipairs(list) do
                    local pad = slots[p].pad
                    local d = ((p.Position - mine.Position) * Vector3.new(1, 0, 1)).Magnitude
                    if pad and pad <= #CELLS and d < best then best, step = d, p end
                end
            end
        end

        local free = 1
        for j, p in ipairs(list) do
            local s = slots[p]
            if not s.t0 then s.t0, s.from = now + (j - 1) * 0.06, p.Position end
            local k = math.clamp((now - s.t0) / FLY, 0, 1)
            local goal, rot, want
            if kind == "lift" then
                if not s.pad then -- ชิ้นใหญ่ได้ช่องกลางก่อน
                    while used[free] do free = free + 1 end
                    s.pad, used[free] = free, true
                end
                local cell = CELLS[(s.pad - 1) % #CELLS + 1]
                local layer = math.floor((s.pad - 1) / #CELLS)
                local thick = math.min(p.Size.X, p.Size.Y, p.Size.Z)
                goal = spot + Vector3.new(cell[1] * 3, height - thick / 2 - layer, cell[2] * 3)
                rot = orient(p.Size, X, Z, Y)
                local under = goal - Y * 6 -- มุดดินไปก่อน แล้วค่อยโผล่ใต้เท้า
                want = s.from:Lerp(under, 1 - (1 - math.min(k / 0.65, 1)) ^ 3)
                if k > 0.65 then want = under:Lerp(goal, (k - 0.65) / 0.35) end
                s.touched = true
                p.CanCollide = p == step
            else
                goal, rot = slot(kind, j, #list, now, p.Size)
                goal = pos + goal
                want = s.from:Lerp(goal, 1 - (1 - k) ^ 3) + Y * (math.sin(k * math.pi) * 6)
                if s.touched then p.CanCollide, s.touched = s.collide, nil end
            end
            if k <= 0 then want = s.from end

            s.data.align.MaxVelocity = SPEED
            s.data.align.Position = want
            if s.rot then s.rot.CFrame = rot end
            for _, o in ipairs(s.off) do o.Enabled = false end
            local v = p.AssemblyLinearVelocity
            if v.Magnitude > SPEED then p.AssemblyLinearVelocity = v.Unit * SPEED end
            if p.AssemblyAngularVelocity.Magnitude > 8 then p.AssemblyAngularVelocity = Vector3.zero end
        end
        drawCircle(root, now)
    end))
end)()
]==]

local patch = game:HttpGet("https://raw.githubusercontent.com/aonzee1233-cloud/Script-Hub/refs/heads/main/NDS_v45_patch.lua")
local at = patch:find("if writefile then pcall(writefile, OUT, src) end", 1, true)
assert(at, "สคิปหลักถูกแก้ไปแล้ว หาจุดต่อไม่เจอ")
local add = [==[
swap("grid.Size = UDim2.new(1, -2, 0, 380)", "grid.Size = UDim2.new(1, -2, 0, 456)")
swap('{ "GUARD",', [[{ "HAUTO",  "✨ ช่วยคนออโต้", 0.5, 342, C.Green,  C.Bg },
    { "HDOME",  "☂️ ร่มกันของตก", 0,   380, C.Cyan,   C.Bg },
    { "HRING",  "🌀 กำแพงหมุน",   0.5, 380, C.Violet, WHITE },
    { "HLIFT",  "⬆️ แท่นยกหนีน้ำ", 0,   418, C.Amber,  C.Bg },
    { "HHEART", "💖 หัวใจฉลอง",   0.5, 418, C.Pink,   WHITE },
    { "GUARD",]])
src = src .. "\n" .. _G.__NDSCam .. "\n" .. _G.__NDSHelp
]==]
patch = patch:sub(1, at - 1) .. add .. patch:sub(at)
assert(loadstring(patch))()
