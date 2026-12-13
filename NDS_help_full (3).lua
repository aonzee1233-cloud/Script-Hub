-- NDS + กล้องออโต้ + โหมดช่วยคน (ไฟล์เดียว · Roblox Luau · Delta)
-- รันอันนี้ "แทน" บรรทัด loadstring เดิม
-- v2: กำแพงปรับสูง/รัศมีได้ + โหมดกรง (กำแพง+ฝา) · แผงปรับค่าลอยโผล่เองตอนเปิดโหมดกำแพง/กรง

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
    -- ===== ตั้งค่าตรงนี้ (ใช้ตอนเปิดปุ่มฟิค) =====
    -- count = ใช้กี่ชิ้น · min/max = ด้านที่ยาวที่สุดของเศษ (stud)
    local FIX = {
        dome  = { count = 8,  min = 3, max = 8 },  -- ร่ม
        ring  = { count = 60, min = 1, max = 10 },  -- กำแพง (count = เพดาน ใช้จริงเท่าที่กำแพงต้องการ ที่เหลือค้างนิ่ง)
        cage  = { count = 90, min = 1, max = 12 },  -- กรง = กำแพง + ฝาปิดข้างบน
        lift  = { count = 9,  min = 4, max = 10 }, -- แท่นยก (ต่ำกว่า 5 ชิ้นก็ยกได้ แต่แท่นจะเล็ก)
        heart = { count = 14, min = 1, max = 4 },  -- หัวใจ
        halo  = { count = 6,  min = 1, max = 5 },  -- วงรอภัย
    }
    local fixOn = true

    -- ===== ตั้งค่ากำแพง/กรง (ปรับสดได้จากแผงลอยตอนเปิดโหมดกำแพง/กรง) =====
    -- height = ความสูง (stud) · radius = รัศมีวง (น้อย = แคบ) · กรงสูงขั้นต่ำ 6.5 ไม่งั้นฝาทับหัว
    local WALL = { height = 8, radius = 6 }
    local WALL_LIMIT = { height = { 2, 40 }, radius = { 3, 25 } }
    _G.__NDSWall = WALL -- แก้จาก console ได้ เช่น _G.__NDSWall.height = 20

    -- ===== ความนุ่มนวล =====
    local SPEED, SOFT, TAU = 14, 5, math.pi * 2 -- ความเร็วบิน / ความเร็วตอนเข้าใต้เท้า
    local FOLLOW = 22 -- กำแพง/กรงที่เข้าที่แล้ว ตามตัวคนที่วิ่งได้ทัน
    local RISE, DOWN, HIGH = 2, 2, 25 -- ยกเร็ว / หย่อนเร็ว (stud ต่อวิ) / สูงสุด
    local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
    local MODES = { HAUTO = "auto", HDOME = "dome", HRING = "ring", HLIFT = "lift", HHEART = "heart", HCAGE = "cage" }
    local NAMES = { dome = "ร่ม", ring = "กำแพง", cage = "กรง", lift = "แท่นยก", heart = "หัวใจ", halo = "วงรอภัย" }
    local slots, circle = {}, {}
    local seq, partyUntil, lastDisaster, shown, anchorFor = 0, 0, nil, nil, nil
    local spot, gatherAt, riseAt, height, lastStep = nil, 0, nil, 0, os.clock()
    local lastText = nil
    local wallGui = nil -- แผงปรับกำแพง/กรง (สร้างท้ายไฟล์)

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
        elseif kind == "halo" then -- ยังไม่มีภัย: วงลอยรออยู่บนหัว (กำแพง/กรงใช้ planWall ด้านล่าง)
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
        if wallGui then wallGui:Destroy() end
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
    local function avoid(pos, size, people, inner)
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
        if inner then -- คนที่ถูกล้อม: กันแค่ตัวจริง ๆ ไม่งั้นวงแคบจะถูกดันออกไปกว้างกว่าที่ตั้ง
            local d = pos - inner
            local flat = Vector3.new(d.X, 0, d.Z)
            if math.abs(d.Y) < 3.5 + mid / 2 and flat.Magnitude < 2.4 then
                local dir = flat.Magnitude > 0.05 and flat.Unit or X
                pos = Vector3.new(inner.X, pos.Y, inner.Z) + dir * 2.4
            end
        end
        return pos
    end

    -- ===== ผังกำแพง/กรง =====
    -- กำแพง = เรียงเศษเป็นชั้น ๆ จากพื้นขึ้นไปจนสูงตาม WALL.height (ชั้นสลับเหลื่อมครึ่งชิ้นเหมือนก่ออิฐ)
    -- กรง   = กำแพง + ฝาปิดข้างบน แบ่งเศษให้สองฝั่งตามพื้นที่ที่ต้องปิด
    -- รัศมี = ขอบ "ด้านใน" ของกำแพง ชิ้นหนาจะงอกออกนอกวง ไม่กินที่ในวง (เลยใช้ชิ้นหนาได้ทุกขนาด)
    -- คืน plan[ชิ้น] = { pos = ตำแหน่งสัมพัทธ์จากกลางวง, rot }, สัดส่วนที่ปิดได้ 0-1,
    --     ความสูง/รัศมีที่ใช้จริง, จำนวนชิ้นที่ใช้
    local function planWall(picked, cage, feet)
        local items = {}
        local H = math.max(WALL.height, cage and 6.5 or 2)
        local r = math.max(WALL.radius, 3) -- ขอบในแคบสุด 3 ให้ตัวคนยืนได้
        for _, p in ipairs(picked) do
            local long, mid, thin = sides(p.Size)
            if mid >= 1 then -- ชิ้นแบนบางเป็นเส้นปิดช่องไม่ได้ ข้ามไป
                local rc = r + thin / 2 -- รัศมีที่กลางชิ้น
                items[#items + 1] = { p = p, i = #items + 1, long = long, mid = mid, thin = thin,
                    rc = rc, ang = long / rc } -- ang = มุมที่ชิ้นนี้กินบนวง
            end
        end
        local C = TAU * r
        local lidR = r + 0.5
        local needWall = C * H
        local needLid = math.pi * lidR * lidR

        -- แบ่งเศษ: ฝั่งไหนปิดได้น้อยกว่า (เทียบกับที่ต้องปิด) ได้ก่อน
        -- เผื่อไว้ 1.6 เท่า เพราะเรียงจริงจะเสียพื้นที่ซ้อนกัน ส่วนที่เกินชั้น/แถวสุดท้ายจะถูกตัดทิ้งเอง
        local wall, lid, accW, accL = {}, {}, 0, 0
        for _, it in ipairs(items) do
            local fw = accW / needWall
            local fl = cage and accL / needLid or math.huge
            if fw < 1.6 and fw <= fl then
                wall[#wall + 1] = it
                accW = accW + it.long * it.mid
            elseif fl < 1.6 then
                lid[#lid + 1] = it
                accL = accL + it.long * it.mid
            end
        end
        -- จัดชิ้นที่สูงเท่า ๆ กันไว้ชั้น/แถวเดียวกัน (ชั้นสูงเท่ากับชิ้นที่เตี้ยสุดในชั้น จะได้ไม่เปลืองความสูง)
        local function byMid(a, b)
            if a.mid ~= b.mid then return a.mid > b.mid end
            return a.i < b.i
        end
        table.sort(wall, byMid)
        table.sort(lid, byMid)

        local plan, used = {}, 0

        -- ชั้นกำแพง: เรียงเศษต่อกันจนมุมรวมครบรอบวงแล้วขึ้นชั้นใหม่
        local layers, cur, acc = {}, {}, 0
        for _, it in ipairs(wall) do
            cur[#cur + 1] = it
            acc = acc + it.ang
            if acc >= TAU then
                layers[#layers + 1] = { items = cur, sum = acc }
                cur, acc = {}, 0
            end
        end
        if #cur > 0 then layers[#layers + 1] = { items = cur, sum = acc, partial = true } end

        local built, filled = 0, 0
        for k, layer in ipairs(layers) do
            local pitch = math.huge
            for _, it in ipairs(layer.items) do pitch = math.min(pitch, it.mid) end
            if built > 0 and built + pitch / 2 > H then break end -- สูงพอแล้ว
            local n = #layer.items
            local y = -feet + built + pitch / 2
            local shift = (k % 2 == 0) and (layer.items[1].ang / 2) or 0
            local cum = 0
            for i, it in ipairs(layer.items) do
                local a
                if layer.partial then -- ชั้นสุดท้ายเศษไม่พอ: กระจายรอบวงเท่า ๆ กัน
                    a = (i - 0.5) / n * TAU
                else -- ชั้นเต็ม: บีบให้ซ้อนกันนิดหน่อย ไม่เหลือช่อง
                    a = (cum + it.ang / 2) * (TAU / layer.sum)
                end
                cum = cum + it.ang
                a = a + shift
                plan[it.p] = {
                    pos = Vector3.new(math.cos(a) * it.rc, y, math.sin(a) * it.rc),
                    rot = CFrame.Angles(0, math.pi / 2 - a, 0) * orient(it.p.Size, X, Y, Z),
                }
                used = used + 1
            end
            built = built + pitch
            filled = filled + pitch * (layer.partial and math.min(1, layer.sum / TAU) or 1)
        end
        local wallFill = math.min(1, filled / H)

        -- ฝากรง: วางแผ่นเป็นแถวขวางวง เริ่มจากแถวกลางแล้วสลับออกไปทางซ้ายขวา
        local lidFill = 1
        if cage then
            lidFill = 0
            local top = built > 0 and built or H
            local up, down, idx, i, covered = 0, 0, 0, 1, 0
            while i <= #lid do
                local side = (idx == 0) and 0 or ((idx % 2 == 1) and 1 or -1)
                local edge = (side == 0) and 0 or ((side > 0) and up or down)
                if edge >= lidR then break end
                local chord = 2 * math.sqrt(lidR * lidR - edge * edge)
                local row, rowLen, pitch = {}, 0, math.huge
                while i <= #lid and rowLen < chord do
                    row[#row + 1] = lid[i]
                    rowLen = rowLen + lid[i].long
                    pitch = math.min(pitch, lid[i].mid)
                    i = i + 1
                end
                local z
                if side == 0 then
                    z, up, down = 0, pitch / 2, pitch / 2
                elseif side > 0 then
                    z, up = up + pitch / 2, up + pitch
                else
                    z, down = -(down + pitch / 2), down + pitch
                end
                local m, cum = #row, 0
                for j, it in ipairs(row) do
                    local x
                    if rowLen >= chord then
                        x = -chord / 2 + (cum + it.long / 2) * (chord / rowLen)
                    else
                        x = -chord / 2 + (j - 0.5) / m * chord
                    end
                    cum = cum + it.long
                    plan[it.p] = {
                        pos = Vector3.new(x, -feet + top + it.thin / 2, z),
                        rot = orient(it.p.Size, X, Z, Y),
                    }
                    used = used + 1
                end
                covered = covered + pitch * math.min(rowLen, chord)
                idx = idx + 1
            end
            lidFill = math.min(1, covered / needLid)
        end

        return plan, math.min(wallFill, lidFill), H, r, used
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
        local wallish = kind == "ring" or kind == "cage"
        local plan, cover, wallH, wallR, wallN
        if wallish then
            local feet = 3 -- ระยะจากกลางตัวถึงพื้น
            if root then
                local hum = target.Character:FindFirstChildOfClass("Humanoid")
                local legs = (hum and hum.RigType == Enum.HumanoidRigType.R15) and hum.HipHeight or 2
                feet = root.Size.Y / 2 + legs
            end
            plan, cover, wallH, wallR, wallN = planWall(picked, kind == "cage", feet)
        end
        local text = "ช่วยคน: " .. NAMES[kind] .. (name and (" · " .. name) or "")
        if wallish then
            text = text .. string.format(" · มี %d ผ่านขนาด %d ใช้ %d · สูง %g รัศมี %g · ปิด %d%%",
                #list, #picked, wallN, wallH, wallR, math.floor(cover * 100))
        elseif fixOn then
            text = text .. " · " .. #picked .. "/" .. FIX[kind].count .. " ชิ้น"
        end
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
            if r and not (kind == "lift" and (plr == target or r == mine))
                and not (wallish and plr == target) then
                people[#people + 1] = r.Position
            end
        end
        local inner = wallish and root and root.Position or nil -- คนที่อยู่ในกำแพง/กรง

        local order = {}
        for j, p in ipairs(picked) do order[p] = j end

        local free = 1
        for _, p in ipairs(list) do
            local s = slots[p]
            local j = order[p]
            local goal, rot, speed = nil, nil, SPEED
            s.cmd = s.cmd or p.Position
            s.touched = true

            if not j or (wallish and not plan[p]) then -- เศษที่ไม่ได้ใช้ (หรือเกินที่กำแพงต้องการ): ค้างไว้นิ่ง ๆ
                s.hold = s.hold or p.Position
                s.pad, s.up, s.t0 = nil, nil, nil
                goal = s.hold
                p.CanCollide = false
            else
                s.hold = nil
                s.t0 = s.t0 or now + (j - 1) * (wallish and 0.04 or 0.1)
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
                elseif wallish then
                    local pl = plan[p]
                    goal, rot = pos + pl.pos, pl.rot
                    if (s.cmd - goal).Magnitude < 8 then speed = FOLLOW end -- เข้าที่แล้วตามคนวิ่งทัน
                    p.CanCollide = false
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
            s.cmd = avoid(s.cmd, p.Size, people, inner)

            local cap = wallish and FOLLOW or SPEED
            s.data.align.MaxVelocity = cap
            s.data.align.Position = s.cmd
            if s.rot and rot then s.rot.CFrame = rot end
            for _, o in ipairs(s.off) do o.Enabled = false end
            local v = p.AssemblyLinearVelocity
            if v.Magnitude > cap then p.AssemblyLinearVelocity = v.Unit * cap end
            if p.AssemblyAngularVelocity.Magnitude > 2 then p.AssemblyAngularVelocity = Vector3.zero end
        end
        drawCircle(root, now)
    end))

    -- ===== แผงปรับกำแพง/กรง (ลอยบนจอ โผล่เฉพาะตอนเปิดโหมดกำแพง/กรง · ลากหัวแผงเพื่อย้าย) =====
    do
        wallGui = Instance.new("ScreenGui")
        wallGui.Name = "__NDSWall"
        wallGui.ResetOnSpawn = false
        wallGui.DisplayOrder = 50
        wallGui.Enabled = false
        local placed = pcall(function() wallGui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
        if not placed or not wallGui.Parent then
            wallGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
        end

        local BG, ACC, TXT = Color3.fromRGB(22, 24, 36), Color3.fromRGB(120, 230, 255), Color3.fromRGB(255, 255, 255)
        local panel = make("Frame", wallGui, {
            Size = UDim2.new(0, 190, 0, 122), AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -12, 0.3, 0), BackgroundColor3 = BG, BackgroundTransparency = 0.1,
            BorderSizePixel = 0,
        })
        make("UICorner", panel, { CornerRadius = UDim.new(0, 10) })
        make("UIStroke", panel, { Color = ACC, Transparency = 0.5, Thickness = 1 })

        local title = make("TextLabel", panel, {
            Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Text = "🧱 ปรับกำแพง / กรง  ⠿",
            Font = Enum.Font.SourceSansBold, TextSize = 16, TextColor3 = ACC,
        })

        local function label(text, x, y, w, size)
            return make("TextLabel", panel, {
                Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, w, 0, 30), BackgroundTransparency = 1,
                Text = text, Font = Enum.Font.SourceSansBold, TextSize = size or 16, TextColor3 = TXT,
            })
        end

        -- ปุ่ม − / + กดค้างเพื่อเลื่อนเร็ว
        local function stepBtn(text, x, y, key, dir, step)
            local btn = make("TextButton", panel, {
                Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, 34, 0, 30), Text = text,
                Font = Enum.Font.SourceSansBold, TextSize = 22, TextColor3 = BG,
                BackgroundColor3 = ACC, BorderSizePixel = 0, AutoButtonColor = true,
            })
            make("UICorner", btn, { CornerRadius = UDim.new(0, 8) })
            local token = 0
            local function change()
                local lim = WALL_LIMIT[key]
                local v = math.floor((WALL[key] + dir * step) / step + 0.5) * step
                WALL[key] = math.clamp(v, lim[1], lim[2])
            end
            local function stop() token = token + 1 end
            btn.MouseButton1Down:Connect(function()
                token = token + 1
                local mine = token
                change()
                task.spawn(function()
                    task.wait(0.4)
                    while token == mine and btn.Parent do
                        change()
                        task.wait(0.06)
                    end
                end)
            end)
            btn.MouseButton1Up:Connect(stop)
            btn.MouseLeave:Connect(stop)
        end

        label("สูง", 8, 30, 52)
        stepBtn("-", 62, 30, "height", -1, 1)
        local hVal = label("", 98, 30, 50, 18)
        stepBtn("+", 148, 30, "height", 1, 1)

        label("รัศมี", 8, 64, 52)
        stepBtn("-", 62, 64, "radius", -1, 0.5)
        local rVal = label("", 98, 64, 50, 18)
        stepBtn("+", 148, 64, "radius", 1, 0.5)

        local hint = label("รัศมีน้อย = แคบ · กรงสูงขั้นต่ำ 6.5", 6, 96, 178, 13)
        hint.TextColor3 = Color3.fromRGB(170, 175, 195)
        hint.Size = UDim2.new(0, 178, 0, 20)

        -- ลากหัวแผงเพื่อย้าย
        local dragging, dragFrom, panelFrom = nil, nil, nil
        trackConn(title.InputBegan:Connect(function(input)
            local t = input.UserInputType
            if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
                dragging, dragFrom, panelFrom = input, input.Position, panel.Position
            end
        end))
        trackConn(UserInputService.InputChanged:Connect(function(input)
            if not dragging then return end
            local same = input == dragging
                or (dragging.UserInputType == Enum.UserInputType.MouseButton1
                    and input.UserInputType == Enum.UserInputType.MouseMovement)
            if not same then return end
            local d = input.Position - dragFrom
            panel.Position = UDim2.new(panelFrom.X.Scale, panelFrom.X.Offset + d.X,
                panelFrom.Y.Scale, panelFrom.Y.Offset + d.Y)
        end))
        trackConn(UserInputService.InputEnded:Connect(function(input)
            if not dragging then return end
            if input == dragging or (dragging.UserInputType == Enum.UserInputType.MouseButton1
                and input.UserInputType == Enum.UserInputType.MouseButton1) then
                dragging = nil
            end
        end))

        -- โชว์เฉพาะตอนอยู่โหมดกำแพง/กรง (รวมออโต้ที่ได้ทรงกำแพง) + อัปเดตตัวเลข
        trackConn(RunService.Heartbeat:Connect(function()
            local on = MY_RUN_ID == _G.__NDSRemoteTroll_RunId and (shown == "ring" or shown == "cage")
            if wallGui.Enabled ~= on then wallGui.Enabled = on end
            if on then
                hVal.Text = string.format("%g", WALL.height)
                rVal.Text = string.format("%g", WALL.radius)
            end
        end))
    end

    local card = addSwitch(PageRemote, "📏 ฟิคจำนวน/ขนาดเศษ", "ใช้เฉพาะโหมดช่วยคน",
        true, C.Green, true, function(on) fixOn = on end)
    card.LayoutOrder = -1
end)()
]==]

local patch = game:HttpGet("https://raw.githubusercontent.com/aonzee1233-cloud/Script-Hub/refs/heads/main/NDS_v45_patch.lua")
local at = patch:find("if writefile then pcall(writefile, OUT, src) end", 1, true)
assert(at, "สคิปหลักถูกแก้ไปแล้ว หาจุดต่อไม่เจอ")
local add = [==[
swap("grid.Size = UDim2.new(1, -2, 0, 380)", "grid.Size = UDim2.new(1, -2, 0, 494)")
swap('{ "GUARD",', [[{ "HAUTO",  "✨ ช่วยคนออโต้", 0.5, 342, C.Green,  C.Bg },
    { "HDOME",  "☂️ ร่มกันของตก", 0,   380, C.Cyan,   C.Bg },
    { "HRING",  "🧱 กำแพง",      0.5, 380, C.Violet, WHITE },
    { "HLIFT",  "⬆️ แท่นยกหนีน้ำ", 0,   418, C.Amber,  C.Bg },
    { "HHEART", "💖 หัวใจฉลอง",   0.5, 418, C.Pink,   WHITE },
    { "HCAGE",  "🔒 กรง",         0,   456, C.Amber,  C.Bg },
    { "GUARD",]])
src = src .. "\n" .. _G.__NDSCam .. "\n" .. _G.__NDSHelp
]==]
patch = patch:sub(1, at - 1) .. add .. patch:sub(at)
assert(loadstring(patch))()
