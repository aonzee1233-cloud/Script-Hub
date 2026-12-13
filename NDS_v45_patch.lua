-- NDS v39 + ทรงใหม่: กุหลาบ / ทานตะวัน / กระเบนราหู  (Luau · Delta)
-- โหลดไฟล์เดิมจาก GitHub -> แทรกทรงใหม่ -> เซฟเป็นไฟล์เต็ม -> รัน

local URL = "https://raw.githubusercontent.com/azee1159-byte/Anime/refs/heads/main/NDS_Remote_Debris_Troll_v39.lua%20(1).txt"
local OUT = "NDS_v45_full.lua"

local SHAPES = [==[
    -- ===== 🌹 ช่อกุหลาบ =====
    do
        local layout = makeLayout("FFWFPFFBFSFPWFFBFPFS")
        local function head(j, R)
            if j == 0 then return Vector3.new(0, R * 1.05, 0), 0, 0 end
            local a = (j - 1) / 6 * TAU
            local cx, cz = math.cos(a), math.sin(a)
            return Vector3.new(cx * R * 0.85, R * 0.65, cz * R * 0.85), cx, cz
        end

        ART.ROSEBOUQUET = { h = 1.0, fn = function(i, n, t, R)
            local cat, r, tot = layout(i, n)
            local tie = Vector3.new(0, -R * 0.35, 0)
            local p
            if cat == "F" then
                local j, k = r % 7, math.floor(r / 7)
                local u = (k + 0.5) / math.max(math.ceil(tot / 7), 1)
                local b = 0.5 - 0.5 * math.cos(t * 1.1 - j * 0.9) -- 0 ตูม, 1 บาน
                local a = k * 2.39996 + t * 0.35 + b * 1.8
                local rad = R * (0.12 + 0.34 * b) * math.sqrt(u)
                local lx, lz = math.cos(a) * rad, math.sin(a) * rad
                local ly = R * (0.42 - 0.2 * b) * (1 - u) + R * 0.12 * b
                local c, ox, oz = head(j, R)
                p = c + Vector3.new(lx, ly - (lx * ox + lz * oz) * 0.35, lz)
            elseif cat == "P" then
                local d = (t * 0.28 + r * 0.618) % 1
                local a = r * 2.39996 + d * 4
                local rad = R * (0.5 + d * 1.1) + math.sin(t * 3 + r) * R * 0.12
                p = Vector3.new(math.cos(a) * rad, R * 1.35 - d * R * 2.3 + math.sin(t * 5 + r) * R * 0.08, math.sin(a) * rad)
            elseif cat == "S" then
                local u = -0.3 + 1.15 * (math.floor(r / 7) + 0.5) / math.max(math.ceil(tot / 7), 1)
                p = tie:Lerp(head(r % 7, R), u)
            elseif cat == "W" then
                local q = math.floor(r / 2)
                local half = math.max(math.ceil(tot / 2), 1)
                if r % 2 == 0 then
                    local a = q / half * TAU
                    p = Vector3.new(math.cos(a) * R * 1.25, R * (0.25 + 0.18 * math.abs(math.sin(a * 4))), math.sin(a) * R * 1.25)
                else
                    local a = (q % 6) / 6 * TAU + TAU / 12
                    local u = (math.floor(q / 6) + 0.5) / math.max(math.ceil(half / 6), 1)
                    p = tie:Lerp(Vector3.new(math.cos(a) * R * 1.2, R * 0.3, math.sin(a) * R * 1.2), u)
                end
            else
                local side = (r % 2 == 0) and 1 or -1
                local u = (math.floor(r / 2) + 0.5) / math.max(math.ceil(tot / 2), 1)
                local x, y
                if u < 0.65 then
                    local a = u / 0.65 * TAU
                    x = side * R * 0.55 * math.sin(a / 2)
                    y = R * (0.2 * math.sin(a) + 0.08 * math.sin(t * 4) * math.sin(a / 2))
                else
                    local v = (u - 0.65) / 0.35
                    x = side * R * (0.1 + v * 0.35)
                    y = -v * R * 0.6 + math.sin(t * 4 - v * 4 + side) * v * R * 0.14
                end
                p = tie + Vector3.new(x, y, R * 0.4)
            end
            local sway = math.sin(t * 1.3) * 0.1
            return yaw(p.X + sway * (p.Y + R * 0.35), p.Y + math.sin(t * 1.1) * R * 0.06, p.Z, t * 0.25)
        end }
    end

    -- ===== 🌻 ช่อทานตะวัน + ผีเสื้อ =====
    do
        local layout = makeLayout("PUPCPSPULPCPUPSPCULP")
        local function head(j, R)
            if j == 0 then return Vector3.new(0, R * 0.95, 0) end
            return Vector3.new(0, R * 0.3, (j == 1 and -1 or 1) * R * 1.05)
        end

        ART.SUNBOUQUET = { h = 1.0, fn = function(i, n, t, R)
            local cat, r, tot = layout(i, n)
            local tie = Vector3.new(0, -R * 0.7, 0)
            if cat == "U" then
                local id, q = r % 2, math.floor(r / 2)
                local side = (q % 2 == 0) and 1 or -1
                local th = (math.floor(q / 2) + 0.5) / math.max(math.ceil(tot / 4), 1) * TAU
                local a = t * 0.9 + id * math.pi
                local ca, sa = math.cos(a), math.sin(a)
                local d = R * 0.55 * math.sin(th / 2)
                local along = R * 0.28 * math.sin(th)
                local flap = math.sin(t * 8 + id * 2) * 0.9
                local out = R * 1.8 + side * d * math.cos(flap)
                local y = R * (0.5 + 0.55 * math.sin(t * 1.4 + id * 3)) + d * math.sin(flap)
                return Vector3.new(ca * out - sa * along, y, sa * out + ca * along)
            end
            local p
            if cat == "P" or cat == "C" then
                local j, k = r % 3, math.floor(r / 3)
                local per = math.max(math.ceil(tot / 3), 1)
                local b = math.min((0.5 - 0.5 * math.cos(t * 0.7 - j * 1.4)) * 1.6, 1)
                local a, rad, depth
                if cat == "P" then
                    a = k / per * TAU + t * 0.3
                    local long = (k % 2 == 0) and 0.6 or 0.43
                    rad = R * long * (0.45 + 0.55 * b) * (1 + 0.12 * math.sin(a * 3 - t * 4))
                    depth = R * 0.4 * (1 - b)
                else
                    local u = ((k + 0.5) / per + t * 0.12) % 1
                    a = k * 2.39996 - t * 0.5
                    rad = R * 0.28 * math.sqrt(u)
                    depth = R * (0.08 + 0.1 * (1 - u))
                end
                local up, across = math.sin(a) * rad, math.cos(a) * rad
                p = head(j, R) + Vector3.new(depth - up * 0.25, up, across)
            elseif cat == "S" then
                local u = -0.15 + 0.95 * (math.floor(r / 3) + 0.5) / math.max(math.ceil(tot / 3), 1)
                p = tie:Lerp(head(r % 3, R), u) - Vector3.new(R * 0.1, 0, 0)
            else
                local side = (r % 2 == 0) and 1 or -1
                local q = math.floor(r / 2)
                local u = (q + 0.5) / math.max(math.ceil(tot / 2), 1)
                local w = math.sin(math.pi * u) * R * 0.22 * ((q % 2 == 0) and 1 or -1)
                p = Vector3.new(0, -R * 0.5 + u * R * 0.2 + w * 0.94, side * (u * R * 1.1 - w * 0.35))
            end
            local sway = math.sin(t * 1.2) * 0.09
            return yaw(p.X, p.Y, p.Z + sway * (p.Y + R * 0.7), t * 0.25)
        end }
    end

    -- ===== 🌊 กระเบนราหู =====
    do
        local layout = makeLayout("LTLFQLTLHFLTQLFTULHQ")
        ART.MANTA = { h = 1.45, fn = function(i, n, t, R)
            local cat, r, tot = layout(i, n)
            local function lead(s) return R * (0.75 - 1.1 * s ^ 1.4) end
            local function trail(s) return R * (-0.7 + 0.35 * s ^ 2.2) end
            local function wave(s, c)
                return math.sin(t * 2.2 - s * 1.6 - c * 0.9) * s ^ 1.5 * R * 0.75
            end
            local side = (r % 2 == 0) and 1 or -1
            local x, y, z = 0, 0, 0
            if cat == "L" or cat == "T" then
                local s = (math.floor(r / 2) + 0.5) / math.max(math.ceil(tot / 2), 1)
                x = (cat == "L") and lead(s) or trail(s)
                y = wave(s, (cat == "L") and 0 or 1)
                z = side * s * R * 1.8
            elseif cat == "F" then
                local k = math.floor(r / 2)
                local s = (((k + 0.5) / math.max(math.ceil(tot / 2), 1)) ^ 1.3) * 0.7
                local c = 0.15 + ((k * 0.618 + 0.2) % 1) * 0.7
                x = lead(s) + (trail(s) - lead(s)) * c
                y = wave(s, c) + R * 0.28 * (1 - s) ^ 3 * math.sin(math.pi * c)
                z = side * (s * R * 1.8 + R * 0.08)
            elseif cat == "H" then
                if r < 2 then
                    x, y, z = R * 0.66, R * 0.12, side * R * 0.3
                else
                    local u = (math.floor((r - 2) / 2) + 1) / math.max(math.ceil((tot - 2) / 2), 1)
                    x = R * 0.75 + u * R * 0.5
                    y = math.sin(t * 2.2 + side) * u * R * 0.08
                    z = side * R * (0.24 + 0.12 * math.sin(math.pi * u) - 0.1 * u)
                end
            elseif cat == "Q" then
                local u = (r + 1) / tot
                x = -R * 0.7 - u * R * 2.2
                y = math.sin(t * 1.7 - u * 4) * u * R * 0.25
                z = math.sin(t * 2 - u * 5) * u * R * 0.35
            else
                local d = (t * 0.4 + r * 0.618) % 1
                x = -R * 0.8 - d * R * 2.6
                y = d * R * 0.9 - R * 0.2
                z = math.sin(r * 3.1) * R * (0.5 + d * 0.6)
            end
            local pitch = 0.1 * math.cos(t * 2.2)
            local cp, sp = math.cos(pitch), math.sin(pitch)
            local x1, y1 = x * cp - y * sp, x * sp + y * cp
            local cb, sb = math.cos(0.22), math.sin(0.22)
            local y2, z2 = y1 * cb + z * sb, z * cb - y1 * sb
            local heave = math.sin(t * 0.6) * R * 0.2 - math.sin(t * 2.2 - 1.2) * R * 0.1
            local a, rho = t * 0.28, R * 1.9
            local ca, sa = math.cos(a), math.sin(a)
            return Vector3.new(ca * rho - sa * x1 + ca * z2, y2 + heave, sa * rho + ca * x1 + sa * z2)
        end }
    end

]==]

local BUTTONS = [==[
    { "ROSEBOUQUET", "🌹 ช่อกุหลาบ",   0.5, 266, C.Pink,  WHITE },
    { "SUNBOUQUET",  "🌻 ช่อทานตะวัน", 0,   304, C.Amber, C.Bg },
    { "MANTA",       "🌊 กระเบนราหู",  0.5, 304, C.Cyan,  C.Bg },
    { "GUARD",       "🛡️ องครักษ์กันชน",  0,   342, C.Green, C.Bg },]==]

local GUARD = [==[

-- ===== 🛡️ องครักษ์ (รุ่นนุ่มนวล): ช้า ไม่หมุน เว้นระยะจากทุกคน =====
;(function()
    local RADIUS, GAP, SPEED, TURN = 14, 8, 30, 2.0
    local overlap = OverlapParams.new()
    overlap.FilterType = Enum.RaycastFilterType.Exclude
    local threats, people, lastScan, lastStep = {}, {}, 0, os.clock()

    Fx.art.GUARD = { h = 0, fn = function(i, n)
        local a = i / n * math.pi * 2
        return Vector3.new(math.cos(a) * RADIUS, 0, math.sin(a) * RADIUS)
    end }

    local function scan(tPos, tVel)
        threats, people = {}, {}
        local chars = {}
        local target = findTargetPlayer()
        for _, plr in ipairs(Players:GetPlayers()) do
            local char = plr.Character
            if char then chars[#chars + 1] = char end
            local root = getCharRootPart(char)
            if root then
                people[#people + 1] = root
                local d = (root.Position - tPos).Magnitude
                if plr ~= LocalPlayer and plr ~= target and d < 25 then
                    threats[#threats + 1] = { pos = root.Position, eta = d / 16 }
                end
            end
        end
        overlap.FilterDescendantsInstances = chars
        for _, p in ipairs(workspace:GetPartBoundsInRadius(tPos, 70, overlap)) do
            if not p.Anchored and not Controlled[p] then
                local vel = p.AssemblyLinearVelocity - tVel
                local speed2 = vel:Dot(vel)
                if speed2 > 400 then
                    local rel = p.Position - tPos
                    local eta = -rel:Dot(vel) / speed2
                    if eta > 0 and eta < 2.5 and (rel + vel * eta).Magnitude < 8 then
                        threats[#threats + 1] = { pos = p.Position, eta = eta }
                    end
                end
            end
        end
        table.sort(threats, function(a, b) return a.eta < b.eta end)
    end

    -- ทิศจากเป้าไปหาชิ้นนั้น (ใช้เลื่อนอ้อมรอบตัว ไม่ตัดผ่าน)
    local function dirOf(item, tPos, now)
        local data = item.data
        if not data.guardDir or now - (data.guardSeen or 0) > 0.5 then
            local rel = item.p.Position - tPos
            data.guardDir = rel.Magnitude > 0.1 and rel.Unit or Vector3.yAxis
        end
        data.guardSeen = now
        return data.guardDir
    end

    local function move(item, desired, tPos, dt, now)
        local p, data = item.p, item.data
        local cur = dirOf(item, tPos, now)
        local step = TURN * dt
        local dot = math.clamp(cur:Dot(desired), -1, 1)
        if math.acos(dot) > step then
            local side = desired - cur * dot
            if side.Magnitude < 0.01 then side = cur:Cross(Vector3.yAxis) end
            if side.Magnitude < 0.01 then side = cur:Cross(Vector3.xAxis) end
            cur = cur * math.cos(step) + side.Unit * math.sin(step)
        else
            cur = desired
        end
        data.guardDir = cur

        local goal = tPos + cur * RADIUS
        local size = p.Size.Magnitude
        if size > 10 then -- ชิ้นใหญ่ไปจอดบนสูง
            goal = tPos + Vector3.new(cur.X * RADIUS, 35, cur.Z * RADIUS)
        end
        local gap = GAP + size / 2
        for _, root in ipairs(people) do
            local away = goal - root.Position
            if away.Magnitude < gap then
                goal = root.Position + (away.Magnitude > 0.1 and away.Unit or Vector3.yAxis) * gap
            end
        end
        for _, root in ipairs(people) do
            if (goal - root.Position).Magnitude < gap - 0.1 then -- ยังชิดคนอยู่ ยกขึ้นสูง
                goal = tPos + Vector3.new(cur.X * RADIUS, 35, cur.Z * RADIUS)
                break
            end
        end

        data.align.MaxVelocity = SPEED
        data.align.Position = goal
        local v = p.AssemblyLinearVelocity
        if v.Magnitude > SPEED then p.AssemblyLinearVelocity = v.Unit * SPEED end
        p.AssemblyAngularVelocity = Vector3.zero
        for _, obj in pairs(data) do
            if typeof(obj) == "Instance" and obj:IsA("AngularVelocity") then
                obj.AngularVelocity = Vector3.zero
            end
        end
    end

    trackConn(RunService.Stepped:Connect(function()
        local now = os.clock()
        local dt = math.min(now - lastStep, 0.1)
        lastStep = now
        if MY_RUN_ID ~= _G.__NDSRemoteTroll_RunId or State.Mode ~= "GUARD" then return end
        local tPos, _, _, tVel = getFocusPos()
        if not tPos then return end
        if now - lastScan > 0.06 then
            lastScan = now
            scan(tPos, tVel or Vector3.zero)
        end

        local free = {}
        for p, data in pairs(Controlled) do
            if p.Parent and data.align and data.owned then
                local item = { p = p, data = data }
                dirOf(item, tPos, now)
                free[#free + 1] = item
            end
        end

        local count = math.min(#threats, 4)
        local per = count > 0 and math.min(30, math.ceil(#free * 0.8 / count)) or 0
        for n = 1, count do
            local dir = threats[n].pos - tPos
            if dir.Magnitude > 0.1 then
                dir = dir.Unit
                local right = dir:Cross(Vector3.yAxis)
                right = right.Magnitude > 0.1 and right.Unit or Vector3.xAxis
                local up = right:Cross(dir)
                table.sort(free, function(a, b) return a.data.guardDir:Dot(dir) > b.data.guardDir:Dot(dir) end)
                for k = 1, math.min(per, #free) do
                    local rad, ang = 1.5 * math.sqrt(k - 1) / RADIUS, k * 2.39996
                    local want = dir + right * (math.cos(ang) * rad) + up * (math.sin(ang) * rad)
                    move(table.remove(free, 1), want.Unit, tPos, dt, now)
                end
            end
        end

        for _, item in ipairs(free) do
            item.data.guardA = item.data.guardA or math.random() * math.pi * 2
            local a = item.data.guardA + now * 0.6
            move(item, Vector3.new(math.cos(a), 0.15, math.sin(a)).Unit, tPos, dt, now)
        end
    end))
end)()
]==]

local WAIT = [==[

-- ===== 🔁 จบรอบ (ทุกคนกลับหอ) -> รอใต้จุดมาร์ค (ไม่ยุ่งกับโหมดฆ่า) =====
;(function()
    local waiting, held, badSince, lastTick, inCount = false, nil, nil, 0, 0
    local tagAt, tagSig = 0, ""
    UiReady = true

    local function vecOf(k) return Vector3.new(State[k .. "X"], State[k .. "Y"], State[k .. "Z"]) end
    local function flat(a, b) return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end

    local inMap

    -- หาความสูงพื้นเกาะจริงใต้จุดมาร์ค (ทะลุหลังคา/ชิ้นหลวมลงไป)
    local groundCache, groundAt = nil, 0
    local function groundY()
        if groundCache and os.clock() - groundAt < 3 then return groundCache end
        local m = vecOf("Map")
        local exclude = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Character then exclude[#exclude + 1] = plr.Character end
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
            if hit.Anchored then
                y = math.min(y, res.Position.Y)
                if hit.Size.Y >= 8 then break end
            end
        end
        groundCache, groundAt = y, os.clock()
        return y
    end

    inMap = function(plr)
        local char = plr and plr.Character
        local root = getCharRootPart(char)
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not root or not hum or hum.Health <= 0 then return false end
        local p = root.Position
        return p.Y > groundY() - 8 and flat(p, vecOf("Map")) < flat(p, vecOf("Tower"))
    end

    -- ป้ายในหน้าเลือกเป้า
    Fx.where = function(plr)
        if not (State.HasMap and State.HasTower) then return "" end
        local char = plr.Character
        local root = getCharRootPart(char)
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not root or not hum or hum.Health <= 0 then return "[💀] " end
        local p = root.Position
        if flat(p, vecOf("Map")) >= flat(p, vecOf("Tower")) then return "[🗼หอ] " end
        if p.Y <= groundY() - 8 then return "[⬇️ใต้ดิน] " end
        return "[🏝️แมพ] "
    end

    local function waitPoint()
        local m, void = vecOf("Map"), -500
        pcall(function() void = workspace.FallenPartsDestroyHeight end)
        return Vector3.new(m.X, math.max(groundY() - math.max(State.UnderOffset, 12), void + 14), m.Z)
    end

    local function surface() return vecOf("Map") + Vector3.new(0, 4, 0) end

    -- ตรึงตัวไว้ใต้ดิน
    local function pin()
        if not waiting or not State.WaitEnd then return end
        CloakRoamPos, CloakLastPick, ActiveHidePos = vecOf("Map"), os.clock(), held.point
        enforceUndergroundLock(held.point)
    end

    local function enterWait()
        if waiting then return end
        held = { target = State.SelectedPlayer, mode = State.Mode,
            hard = State.HardClaim, cloak = State.PermanentVoidCloak, cloaked = CloakActive,
            point = waitPoint() }
        waiting = true
        _G.__NDSWaitHold = { HardClaim = held.hard, PermanentVoidCloak = held.cloak }
        State.SelectedPlayer = nil
        State.HardClaim, State.PermanentVoidCloak = false, false
        LastTargetPos, LastTargetVel = nil, Vector3.zero
        if State.Mode ~= "NONE" then setMode("NONE") end
        -- ใช้สถานะผีมุดดินของสคริปต์เดิม ตัวกันตกเหวจะได้ไม่ดึงกลับขึ้นมา
        CloakSavedCF = CFrame.new(surface())
        CloakSavedCamCF = nil
        CloakActive = true
        local char = LocalPlayer.Character
        setHumanoidUndergroundStates(char and char:FindFirstChildOfClass("Humanoid"), true)
        syncCameraSubject()
        pin()
        refreshStatus("จบรอบ รอใต้ดิน")
    end

    local function restoreSettings()
        _G.__NDSWaitHold = nil
        State.HardClaim, State.PermanentVoidCloak = held.hard, held.cloak
        CloakRoamPos = nil
        local had = held.target
        if had and Players:FindFirstChild(had) then State.SelectedPlayer = had end
        return had == nil or State.SelectedPlayer ~= nil
    end

    local function exitWait(toTower)
        if not waiting then return end
        waiting = false
        CloakSavedCF = CFrame.new(vecOf(toTower and "Tower" or "Map") + Vector3.new(0, 4, 0))
        setPermanentVoidCloak(false) -- คืนการชน แล้วย้ายขึ้นมาที่ CloakSavedCF
        local targetOk = restoreSettings()
        if not toTower and (held.cloaked or held.cloak or held.hard) then setPermanentVoidCloak(true) end
        if targetOk and held.mode ~= "NONE" and State.Mode == "NONE" then setMode(held.mode) end
        rebuildPlayerList()
        syncCameraSubject()
    end

    -- ผู้ใช้กดโหมดเองระหว่างรอ / เปิดโหมดฆ่า -> เลิกคุม ปล่อยให้สคริปต์เดิมทำงาน
    local function handOver()
        if not waiting then return end
        waiting = false
        restoreSettings()
        if not (State.Mode == "KILL" or held.cloaked or held.cloak or held.hard) then
            setPermanentVoidCloak(false)
        end
    end

    local function pickInMap(skip)
        local list = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Name ~= skip and inMap(plr) then list[#list + 1] = plr end
        end
        if #list > 0 then return list[math.random(1, #list)] end
    end

    addSection(PageTune, "🔁 จบรอบแล้วรอใต้ดิน (ไม่ทำงานในโหมดฆ่า)", C.Cyan)
    local info = Instance.new("TextLabel")
    info.Size = UDim2.new(1, -2, 0, 30)
    info.BackgroundColor3 = C.Surface
    info.TextColor3 = C.Cyan
    info.Font = Enum.Font.GothamBold
    info.TextSize = 10
    info.TextWrapped = true
    info.Parent = PageTune

    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -2, 0, 34)
    row.BackgroundTransparency = 1
    row.Parent = PageTune

    local function markButton(k, label, x, col)
        local b = makeGridBtn(row, "📍 มาร์ค" .. label .. (State["Has" .. k] and " ✅" or ""), x, 0, 0.5, col)
        b.MouseButton1Click:Connect(function()
            local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not hrp or waiting or CloakActive then refreshStatus("ปิดมุดดินก่อนมาร์ค") return end
            local p = hrp.Position
            State[k .. "X"], State[k .. "Y"], State[k .. "Z"] = p.X, p.Y, p.Z
            State["Has" .. k] = true
            b.Text = "📍 มาร์ค" .. label .. " ✅"
            saveConfig()
        end)
    end
    markButton("Tower", "หอ", 0, C.Amber)
    markButton("Map", "แมพ", 0.5, C.Green)

    addSwitch(PageTune, "จบรอบ: มุดรอที่จุดมาร์ค", "ทุกคนกลับหอ = รอใต้ดิน ไม่ตามไป", State.WaitEnd, C.Violet, false, function(on)
        State.WaitEnd = on
    end)
    addSwitch(PageTune, "เป้าตาย สุ่มคนใหม่ในแมพ", "ต้องเปิด 'ห้ามชนคนตก' และไม่ใช่โหมดฆ่า", State.AutoMapTarget, C.Cyan, false, function(on)
        State.AutoMapTarget = on
    end)

    trackConn(RunService.Stepped:Connect(function()
        if MY_RUN_ID ~= _G.__NDSRemoteTroll_RunId then return end
        if os.clock() - tagAt > 1 then -- อัปเดตป้าย หอ/แมพ เมื่อมีคนย้าย
            tagAt = os.clock()
            local sig = {}
            for _, plr in ipairs(Players:GetPlayers()) do sig[#sig + 1] = plr.Name .. Fx.where(plr) end
            sig = table.concat(sig, ",")
            if sig ~= tagSig then tagSig = sig; rebuildPlayerList() end
        end
        local why = nil
        if not (State.HasMap and State.HasTower) then why = "ยังไม่ได้มาร์คหอกับแมพ"
        elseif State.Mode == "KILL" or State.BodyTroll ~= "NONE" then why = "พัก: โหมดฆ่า/แกล้งคนเปิดอยู่" end
        if why then
            handOver()
            badSince = nil
            info.Text = why
            return
        end
        if waiting and State.Mode ~= "NONE" then handOver() end

        local now = os.clock()
        if now - lastTick > 0.25 then
            lastTick = now
            inCount = 0
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and inMap(plr) then inCount = inCount + 1 end
            end
            if waiting and State.SelectedPlayer then -- เลือกเป้าใหม่เองระหว่างรอ
                held.target, State.SelectedPlayer = State.SelectedPlayer, nil
            end
            local name = State.SelectedPlayer
            if waiting then name = held.target end
            local away = name ~= nil and not inMap(Players:FindFirstChild(name))

            if inCount == 0 or away then
                badSince = badSince or now
                if now - badSince > 1.5 then
                    local nxt = nil
                    if away and inCount > 0 and State.AutoMapTarget and State.SafeNoFling then
                        nxt = pickInMap(name)
                    end
                    if nxt then
                        if waiting then held.target = nxt.Name; exitWait(false)
                        else State.SelectedPlayer = nxt.Name; rebuildPlayerList(); syncCameraSubject() end
                        bindTargetRespawn(nxt)
                        LastTargetPos, LastTargetVel = nil, Vector3.zero
                        Fx.blacklist = {}
                        badSince = nil
                        refreshStatus("สุ่มเป้าในแมพ: " .. nxt.Name)
                    elseif State.WaitEnd then
                        enterWait()
                    end
                end
            else
                badSince = nil
                exitWait(false)
            end
            info.Text = string.format("คนในแมพ %d | %s | พื้นY %d", inCount,
                waiting and "รอใต้ดิน" or (State.WaitEnd and "กำลังเล่น" or "ปิดอยู่"), math.floor(groundY()))
        end

        if waiting then
            if State.WaitEnd then
                PeakMoving = 0
                pin()
            else
                exitWait(true)
            end
        end
    end))

    -- ตรึงซ้ำหลังฟิสิกส์และก่อนวาดภาพ กันระบบอื่นดึงขึ้น
    trackConn(RunService.Heartbeat:Connect(function()
        if MY_RUN_ID == _G.__NDSRemoteTroll_RunId then pin() end
    end))
    trackConn(RunService.RenderStepped:Connect(function()
        if MY_RUN_ID == _G.__NDSRemoteTroll_RunId then pin() end
    end))

    task.delay(2, function()
        if MY_RUN_ID ~= _G.__NDSRemoteTroll_RunId or waiting then return end
        if State.PermanentVoidCloak or State.HardClaim then setPermanentVoidCloak(true) end
    end)
end)()
]==]

local src = game:HttpGet(URL)
_G.__NDSWaitHold = nil
assert(not src:find("ART.ROSEBOUQUET", 1, true), "ไฟล์บน GitHub มีทรงใหม่อยู่แล้ว ใช้ไฟล์นั้นรันตรงๆ ได้เลย")

local function find(text)
    local a, b = src:find(text, 1, true)
    assert(a, "หาจุดแทรกไม่เจอ: " .. text)
    return a, b
end

-- 1) ทรงใหม่
local a = find("local edges = {}")
src = src:sub(1, a - 1) .. SHAPES .. "    " .. src:sub(a)

-- 2) ปุ่ม: ต่อท้ายบรรทัดปุ่ม KRAKEN
local _, k = find('{ "KRAKEN",')
local eol = src:find("\n", k, true)
src = src:sub(1, eol - 1) .. "\n" .. BUTTONS .. src:sub(eol)

-- 3) ขยายกรอบปุ่ม
local g1, g2 = find("grid.Size = UDim2.new(1, -2, 0, 304)")
src = src:sub(1, g1 - 1) .. "grid.Size = UDim2.new(1, -2, 0, 380)" .. src:sub(g2 + 1)

-- 4) จำสวิตช์ + ค่าพิกัด
local function swap(old, new)
    local i, j = find(old)
    src = src:sub(1, i - 1) .. new .. src:sub(j + 1)
end
swap("local State = {", [[local State = {
    WaitEnd = true, AutoMapTarget = false, HasTower = false, HasMap = false,
    TowerX = 0, TowerY = 0, TowerZ = 0, MapX = 0, MapY = 0, MapZ = 0,]])
swap('"IgnoreGrounded", "FormAt", "FlingPower",', [["IgnoreGrounded", "FormAt", "FlingPower",
    "PermanentVoidCloak", "HardClaim", "AutoForm", "WaitEnd", "AutoMapTarget",
    "HasTower", "HasMap", "TowerX", "TowerY", "TowerZ", "MapX", "MapY", "MapZ",]])
swap("_G.__NDSRemoteTroll_SavedConfig = data", [[if State.Mode == "KILL" then data.HardClaim = nil end
    if _G.__NDSWaitHold then for k, v in pairs(_G.__NDSWaitHold) do data[k] = v end end
    _G.__NDSRemoteTroll_SavedConfig = data]])

swap('row.Text = (isSel and "★ " or "") .. disp', 'row.Text = (isSel and "★ " or "") .. (Fx.where and Fx.where(plr) or "") .. disp')

-- 5) โหมดองครักษ์ + ระบบระหว่างรอบ ต่อท้ายไฟล์
src = src .. "\n" .. GUARD .. "\n" .. WAIT

if writefile then pcall(writefile, OUT, src) end
local fn, err = loadstring(src)
assert(fn, err)
fn()
