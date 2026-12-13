-- NDS v39 + ทรงใหม่: กุหลาบ / ทานตะวัน / กระเบนราหู  (Luau · Delta)
-- โหลดไฟล์เดิมจาก GitHub -> แทรกทรงใหม่ -> เซฟเป็นไฟล์เต็ม -> รัน

local URL = "https://raw.githubusercontent.com/azee1159-byte/Anime/refs/heads/main/NDS_Remote_Debris_Troll_v39.lua%20(1).txt"
local OUT = "NDS_v41_full.lua"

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

-- ===== 🛡️ องครักษ์: เศษวิ่งไปบังทิศที่มีของ/คนพุ่งเข้าหาเป้า =====
;(function()
    local RING_R, SHIELD_DIST, SAFE_R = 10, 7, 6
    local HEAVY = PhysicalProperties.new(20, 0.3, 0)
    local LIGHT = PhysicalProperties.new(0.01, 0, 0, 0, 0)
    local overlap = OverlapParams.new()
    overlap.FilterType = Enum.RaycastFilterType.Exclude
    local threats, roots, lastScan = {}, {}, 0

    Fx.art.GUARD = { h = 0, fn = function() return Vector3.zero end }

    local function scan(tPos, tVel)
        threats, roots = {}, {}
        local chars = {}
        local target = findTargetPlayer()
        for _, plr in ipairs(Players:GetPlayers()) do
            local char = plr.Character
            if char then chars[#chars + 1] = char end
            local root = getCharRootPart(char)
            if root then
                roots[#roots + 1] = root.Position
                local d = (root.Position - tPos).Magnitude
                if plr ~= LocalPlayer and plr ~= target and d < 18 then
                    threats[#threats + 1] = { pos = root.Position, eta = d / 16 }
                end
            end
        end
        overlap.FilterDescendantsInstances = chars
        for _, p in ipairs(workspace:GetPartBoundsInRadius(tPos, 60, overlap)) do
            if not p.Anchored and not Controlled[p] then
                local vel = p.AssemblyLinearVelocity - tVel
                local speed2 = vel:Dot(vel)
                if speed2 > 400 then -- เร็วกว่า 20 studs/s
                    local rel = p.Position - tPos
                    local eta = -rel:Dot(vel) / speed2
                    if eta > 0 and eta < 1.5 and (rel + vel * eta).Magnitude < 7 then
                        threats[#threats + 1] = { pos = p.Position, eta = eta }
                    end
                end
            end
        end
        table.sort(threats, function(a, b) return a.eta < b.eta end)
    end

    local function move(item, goal, block)
        local p, data = item.p, item.data
        local collide = block
        if collide then
            for _, pos in ipairs(roots) do
                if (p.Position - pos).Magnitude < SAFE_R then collide = false break end
            end
        end
        p.CanCollide = collide
        if data.guardC ~= collide then
            data.guardC = collide
            p.CustomPhysicalProperties = collide and HEAVY or LIGHT
        end
        data.align.Position = goal
    end

    trackConn(RunService.Stepped:Connect(function()
        if MY_RUN_ID ~= _G.__NDSRemoteTroll_RunId or State.Mode ~= "GUARD" then return end
        local tPos, _, _, tVel = getFocusPos()
        if not tPos then return end
        tVel = tVel or Vector3.zero
        local now = os.clock()
        if now - lastScan > 0.06 then
            lastScan = now
            scan(tPos, tVel)
        end

        local free = {}
        for p, data in pairs(Controlled) do
            if p.Parent and data.align and data.owned then
                free[#free + 1] = { p = p, data = data }
            end
        end

        local count = math.min(#threats, 4)
        local per = count > 0 and math.min(30, math.ceil(#free * 0.8 / count)) or 0
        for n = 1, count do
            local dir = threats[n].pos - tPos
            if dir.Magnitude > 0.1 then
                dir = dir.Unit
                local center = tPos + tVel * 0.1 + dir * SHIELD_DIST
                local right = dir:Cross(Vector3.yAxis)
                right = right.Magnitude > 0.1 and right.Unit or Vector3.xAxis
                local up = right:Cross(dir)
                table.sort(free, function(a, b)
                    return (a.p.Position - center).Magnitude < (b.p.Position - center).Magnitude
                end)
                for k = 1, math.min(per, #free) do
                    local rad, ang = 1.5 * math.sqrt(k - 1), k * 2.39996
                    move(table.remove(free, 1), center + right * (math.cos(ang) * rad) + up * (math.sin(ang) * rad), true)
                end
            end
        end

        -- ชิ้นที่เหลือลอยวนเป็นวงรอบเป้า
        for _, item in ipairs(free) do
            item.data.guardA = item.data.guardA or math.random() * math.pi * 2
            local a = item.data.guardA + now * 1.2
            move(item, tPos + Vector3.new(math.cos(a) * RING_R, 2 + math.sin(now * 2 + a * 3), math.sin(a) * RING_R), false)
        end
    end))
end)()
]==]

local src = game:HttpGet(URL)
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

-- 4) โหมดองครักษ์ ต่อท้ายไฟล์
src = src .. "\n" .. GUARD

if writefile then pcall(writefile, OUT, src) end
local fn, err = loadstring(src)
assert(fn, err)
fn()
