-- Natural Disaster Survival — Tower Remote Debris Troll Hub v13 (สั่งจากบนหอคอยได้เลย ไม่ต้องวาร์ปลงเกาะ)
-- v13 แก้ "ไม่ล็อคเป้าหมาย":
--   * เดิมถ้าหา HumanoidRootPart ของเป้าไม่เจอ (เป้าตาย/เกิดใหม่/หลุดสตรีม) โค้ดจะแอบหันไปล็อค "ตัวเรา" แทน
--     เศษตึกเลยพุ่งกลับมาที่หอคอย -> ตอนนี้ถ้าเลือกเป้าไว้แล้วจะไม่หันมาหาตัวเองอีก ค้างเศษไว้รอเป้ากลับมา
--   * ขอให้เกมสตรีมพื้นที่รอบเป้ากลับมา (RequestStreamAroundAsync) ตอนเป้าหลุดสตรีม
--   * รายชื่อผู้เล่นขยายสูงตามจำนวนคน (เดิมสูงตายตัว 175px เห็นแค่ ~5 คนแรก เลือกคนอื่นไม่ได้เลยต้องพิมพ์ค้นหา)
--   * กดท่าตอนยังไม่ได้เลือกเป้า -> เด้งไปแท็บรายชื่อคนให้เลือกก่อน (เดิมมันไปแกล้งตัวเองเงียบๆ)
--   * เป้าออกเกมระหว่างรัน -> หยุดท่าอัตโนมัติ (เดิมกลับไปล็อคตัวเอง)
--   * เล็งนำหน้าเป้าที่กำลังวิ่ง/ตกตามความเร็ว (เศษตึกไม่ลากตามหลังเป้า)
-- v12 ขยายการสแกนรอบเป้า:
--   * ตั้งรัศมีสแกนรอบเป้าได้ (แท็บตั้งค่า, สุดสเกล 3000 = ไม่จำกัด) เลือกชิ้นที่ใกล้เป้าก่อนเสมอ
--   * ชิ้นที่คุมไม่ได้ (ค้างไม่ขยับ) จะถูกตัดทิ้งแล้ว "พัก" 25 วิ แล้วสแกนขยายออกไปหาชิ้นอื่นมาแทน
--     (v11 ชิ้นค้างจองช่องจนเต็มเพดานแล้วเลิกสแกน เลยเหลือขยับจริงแค่ไม่กี่ชิ้น)
--   * เพดานจำนวนเศษเพิ่มเป็น 400 (ค่าเริ่มต้น 100) และสถานะบอก ไกล/พัก/ตัดทิ้ง ให้เห็นชัด
-- v11 เพิ่มท่าแกล้งใหม่ 6 ท่า: CAGE กรงขัง / LIFT ลิฟต์ดีดฟ้า / RAIN ฝนเศษตึก / SPIN วงแหวนปั่นกระเด็น /
--      SANDWICH แซนด์วิชบดอัด / HEART หัวใจลอยเหนือหัว (ท่า CAGE LIFT SPIN SANDWICH เปิดชนให้เองอัตโนมัติ)
-- (ส่วนล่างคือโน้ตของ v10)
-- v10 แก้เรื่องสแกนได้น้อย/ช้า:
--   * สแกนแบบแบ่งเฟรม (yield ทุก 3000 ชิ้น) ไม่ค้างเกม + เลิกวนสแกน workspace ซ้ำสองรอบ
--   * เช็คเจ้าของตัวละครแบบเร็ว (ไม่วนผู้เล่นทุกชิ้นอีกแล้ว) + Heartbeat ไม่เรียก IsGrounded ทุกเฟรม
--   * แก้ชื่อ property ผิด (MaxSimulationRadius -> MaximumSimulationRadius) และ throttle การแย่ง network
--   * เรียงชิ้นที่ดึงตามระยะใกล้เป้าก่อน, เพดานจำนวนสูงสุด 300
--   * แถบสถานะบรรทัดที่ 2 บอกว่าสแกนเจอกี่ชิ้น โดนกรองเพราะอะไร และชิ้นไหน "ขยับจริง" / "ค้าง (ไม่ได้ owner)"
-- แก้ไขสำหรับสั่งการจากบนหอคอย Lobby โดยตรง:
--   1. ปลดล็อกระยะสแกน (เอาข้อจำกัด 140 studs ออก) เพื่อให้ดึงเศษตึกบนเกาะจากบนหอคอยได้
--   2. อัด SimulationRadius = math.huge + ปิด AllowSleep ทุกเฟรม เพื่อแย่งสิทธิ์ฟิสิกส์ (Network Ownership) จากระยะไกล
--   3. ไม่วาร์ปตัวละครลงไปด้านล่าง ยืนเนียนบนหอคอย + เปิด Spectate ส่องดูเป้าหมายได้เลย
--   4. กรองชิ้นที่ยังติดพื้น (IsGrounded) ออก และใช้ AlignPosition แรงสูงดึงเศษตึกที่หลุดแล้วทันที

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser      = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer

-- ================= CLEANUP OLD INSTANCE =================
_G.__NDSRemoteTroll_RunId = (_G.__NDSRemoteTroll_RunId or 0) + 1
local MY_RUN_ID = _G.__NDSRemoteTroll_RunId

if _G.__NDSRemoteTroll_Conns then
    for _, c in ipairs(_G.__NDSRemoteTroll_Conns) do
        pcall(function() c:Disconnect() end)
    end
end
_G.__NDSRemoteTroll_Conns = {}

local function trackConn(conn)
    if conn then table.insert(_G.__NDSRemoteTroll_Conns, conn) end
    return conn
end

-- ================= STATE =================
local State = {
    SelectedPlayer  = nil,
    PlayerFilter    = "",
    SpectateTarget  = false,
    Mode            = "NONE", -- "NONE" | "TORNADO" | "BLACKHOLE" | "METEOR" | "SNIPE"
    CanCollideParts = false,
    ShowESP         = true,
    NoFallDamage    = true,
    AntiAFK         = true,
    Radius          = 8.0,
    Speed           = 6.0,
    MaxParts        = 100,
    ScanRadius      = 1500,  -- รัศมีสแกนรอบเป้า (>= 3000 = ไม่จำกัด)
    AutoReplace     = true,  -- ตัดชิ้นที่ค้างทิ้งแล้วหาชิ้นใหม่แทน
    StuckAfter      = 3.0,   -- ชิ้นที่ไม่ขยับเกินกี่วินาทีถึงนับว่าค้าง
    MaxSize         = 120,   -- ขนาด (Magnitude) ใหญ่สุดที่ยอมดึง (v9 ตายตัว 55)
    IgnoreGrounded  = false, -- โหมดดีบัก: ข้ามตัวกรอง IsGrounded
}

local Controlled = {} -- [BasePart] = { att, align, box, origCollide }
local OrbitAngle = 0
local MeteorTick = 0
local LastClaim = 0
local Scanning = false
local LastTargetPos = nil   -- ตำแหน่งเป้าล่าสุดที่เห็น (ไว้ขอสตรีมกลับตอนเป้าหลุด)
local LastStreamReq = 0
local Diag = { scan = nil, moving = 0, stuck = 0, dropped = 0, lastTime = 0.8, capped = false }

-- state ของท่าแกล้งใหม่ (v11)
local Fx = {
    collideModes = { CAGE = true, LIFT = true, SPIN = true, SANDWICH = true },
    cageCenter = nil, cageFor = nil,
    liftBase = nil, liftFor = nil, liftLastRise = nil, liftRise = 0,
    blacklist = {}, -- [BasePart] = เวลาที่หมดการพัก
}
Fx.hash01 = function(a)
    local s = math.sin(a * 12.9898) * 43758.5453
    return s - math.floor(s)
end
local function wantCollide()
    return State.CanCollideParts or Fx.collideModes[State.Mode] == true
end

-- ================= HELPERS =================
local function tweenObj(obj, props, dur)
    pcall(function()
        TweenService:Create(obj, TweenInfo.new(dur or 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
    end)
end

local function claimNetworkFar(force)
    local now = os.clock()
    if not force and now - LastClaim < 0.5 then return end
    LastClaim = now
    pcall(function()
        settings().Physics.AllowSleep = false
    end)
    if sethiddenproperty then
        pcall(sethiddenproperty, LocalPlayer, "SimulationRadius", math.huge)
        pcall(sethiddenproperty, LocalPlayer, "MaximumSimulationRadius", math.huge)
    end
    pcall(function() LocalPlayer.MaximumSimulationRadius = math.huge end)
    pcall(function() LocalPlayer.SimulationRadius = 1e9 end)
end

local function findTargetPlayer()
    if not State.SelectedPlayer then return nil end
    local p = Players:FindFirstChild(State.SelectedPlayer)
    if p and p ~= LocalPlayer and p.Character then
        return p
    end
    return nil
end

local function getFocusHRP()
    if State.SelectedPlayer then
        -- เลือกเป้าไว้แล้ว = ห้ามหันไปล็อคตัวเองเด็ดขาด (หาไม่เจอก็คืน nil ให้ผู้เรียกรอเฉยๆ)
        local p = Players:FindFirstChild(State.SelectedPlayer)
        local ch = p and p ~= LocalPlayer and p.Character
        local hrp = ch and (ch:FindFirstChild("HumanoidRootPart") or ch.PrimaryPart)
        if hrp then return hrp, p.Name end
        return nil, State.SelectedPlayer .. " (หาตัวไม่เจอ/หลุดสตรีม)"
    end
    local myChar = LocalPlayer.Character
    local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
    return myHRP, "ตัวเรา (ยังไม่เลือกเป้า)"
end

local function syncCameraSubject()
    local cam = workspace.CurrentCamera
    if not cam then return end
    if State.SpectateTarget then
        local target = findTargetPlayer()
        local tHum = target and target.Character and target.Character:FindFirstChildOfClass("Humanoid")
        if tHum then
            cam.CameraType = Enum.CameraType.Custom
            cam.CameraSubject = tHum
            return
        end
    end
    local myHum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if myHum then
        cam.CameraType = Enum.CameraType.Custom
        cam.CameraSubject = myHum
    end
end

local function isPlayerPart(part)
    local m = part:FindFirstAncestorOfClass("Model")
    while m do
        if Players:GetPlayerFromCharacter(m) then return true end
        local up = m.Parent
        m = up and up:FindFirstAncestorOfClass("Model") or nil
    end
    return false
end

-- คืนเหตุผลที่ชิ้นนี้โดนกรองทิ้ง (nil = ผ่าน ดึงได้)
local function rejectReason(part)
    if not part.Parent then return "gone" end
    if part.Anchored then return "anchored" end
    if part.Name == "Baseplate" or part.Name == "Island" then return "anchored" end
    if part.Size.Magnitude > State.MaxSize then return "big" end
    if isPlayerPart(part) then return "player" end
    if not State.IgnoreGrounded then
        local grounded = false
        pcall(function() grounded = part:IsGrounded() end)
        if grounded then return "grounded" end
    end
    return nil
end

local function isLooseDebris(part)
    if not part or not part:IsA("BasePart") then return false end
    return rejectReason(part) == nil
end

-- ================= DEBRIS ENGINE (TOWER REMOTE) =================
local function detachPart(part)
    local data = Controlled[part]
    if not data then return end
    pcall(function()
        if data.align and data.align.Parent then data.align:Destroy() end
        if data.att and data.att.Parent then data.att:Destroy() end
        if data.box and data.box.Parent then data.box:Destroy() end
        if part and part.Parent then
            part.CanCollide = data.origCollide
        end
    end)
    Controlled[part] = nil
end

local function releaseAllParts()
    for part, _ in pairs(Controlled) do
        detachPart(part)
    end
    Controlled = {}
end

local function attachPart(part)
    if Controlled[part] then return end
    local ok = pcall(function()
        local origCol = part.CanCollide
        part.CanCollide = wantCollide()

        for _, ch in ipairs(part:GetChildren()) do
            if ch.Name == "__NDS_Att" or ch.Name == "__NDS_Align" or ch.Name == "__NDS_Box" then
                ch:Destroy()
            end
        end

        local att = Instance.new("Attachment")
        att.Name = "__NDS_Att"
        att.Parent = part

        local align = Instance.new("AlignPosition")
        align.Name = "__NDS_Align"
        align.Mode = Enum.PositionAlignmentMode.OneAttachment
        align.Attachment0 = att
        align.MaxForce = math.huge
        align.MaxVelocity = math.huge
        align.Responsiveness = 200
        align.Position = part.Position
        align.Parent = part

        local box = nil
        if State.ShowESP then
            box = Instance.new("SelectionBox")
            box.Name = "__NDS_Box"
            box.Adornee = part
            box.Color3 = Color3.fromRGB(34, 211, 238)
            box.LineThickness = 0.05
            box.SurfaceTransparency = 0.85
            box.Parent = part
        end

        Controlled[part] = {
            att = att,
            align = align,
            box = box,
            origCollide = origCol,
            born = os.clock(),
            startPos = part.Position,
        }
    end)
    if not ok then
        Controlled[part] = nil
    end
end

local function doScan()
    local t0 = os.clock()

    -- เคลียร์รายการพักที่หมดเวลา/ชิ้นที่หายไปแล้ว
    for p, expire in pairs(Fx.blacklist) do
        if t0 >= expire or not p.Parent then Fx.blacklist[p] = nil end
    end

    local count = 0
    for p, _ in pairs(Controlled) do
        if isLooseDebris(p) then
            count = count + 1
        else
            detachPart(p)
        end
    end

    Diag.capped = (count >= State.MaxParts)
    if Diag.capped then
        Diag.lastTime = 0.4
        return
    end

    local focus = getFocusHRP()
    if not focus then
        -- เป้าหาไม่เจอ: ไม่สแกนดึงชิ้นรอบจุด (0,0,0) มั่วๆ รอเป้ากลับมาก่อน
        Diag.lastTime = 0.4
        return
    end
    local fpos = focus.Position
    local radius = State.ScanRadius
    local limitRadius = radius < 3000

    local diag = { total = 0, anchored = 0, big = 0, player = 0, grounded = 0, gone = 0, far = 0, rest = 0, ok = 0 }
    local found = {}
    local all = workspace:GetDescendants() -- รอบเดียวพอ (workspace ครอบ Structure อยู่แล้ว)
    local seen = 0
    for i = 1, #all do
        local obj = all[i]
        if obj:IsA("BasePart") then
            diag.total = diag.total + 1
            local why = rejectReason(obj)
            if not why then
                local rest = Fx.blacklist[obj]
                if rest and t0 < rest then
                    why = "rest"
                elseif limitRadius and (obj.Position - fpos).Magnitude > radius then
                    why = "far"
                end
            end
            if why then
                diag[why] = diag[why] + 1
            else
                diag.ok = diag.ok + 1
                if not Controlled[obj] then
                    found[#found + 1] = obj
                end
            end
            seen = seen + 1
            if seen % 3000 == 0 then task.wait() end
        end
    end

    -- เรียงเอาชิ้นที่ใกล้เป้าก่อน (บินน้อยสุด) แล้วค่อยขยายออกไปไกลขึ้นเรื่อยๆ
    local ranked = {}
    for i, p in ipairs(found) do
        ranked[i] = { p = p, d = (p.Position - fpos).Magnitude }
    end
    table.sort(ranked, function(a, b) return a.d < b.d end)

    local attached = 0
    for _, item in ipairs(ranked) do
        if count >= State.MaxParts then break end
        local p = item.p
        if not Controlled[p] and p.Parent and not p.Anchored then
            attachPart(p)
            if Controlled[p] then
                count = count + 1
                attached = attached + 1
                if attached % 25 == 0 then task.wait() end
            end
        end
    end

    Diag.scan = diag
    Diag.lastTime = os.clock() - t0
end

local function scanNDSDebrisFar()
    if Scanning then return end
    Scanning = true
    local ok, err = pcall(doScan)
    Scanning = false
    if not ok then warn("[NDS v10] scan error: " .. tostring(err)) end
end

-- ชิ้นที่เรา "คุมจริง" = ขยับตามคำสั่งได้ (เป็น network owner) / ชิ้นที่ค้างอยู่กับที่
local function updateOwnStats()
    local moving, stuck = 0, 0
    local now = os.clock()
    for p, data in pairs(Controlled) do
        if p.Parent then
            local age = now - (data.born or now)
            if (p.Position - data.startPos).Magnitude > 1.5 then data.moved = true end

            local owned = nil
            if isnetworkowner then
                local ok, res = pcall(isnetworkowner, p)
                if ok then owned = res end
            end
            if owned == nil then owned = (data.moved == true) end
            if age < 1.2 then owned = true end -- เพิ่งดึง ยังตัดสินไม่ได้

            if owned then
                moving = moving + 1
            else
                stuck = stuck + 1
                if State.AutoReplace and age >= State.StuckAfter then
                    -- ชิ้นนี้คุมไม่ได้ ปล่อยทิ้งแล้วพัก 25 วิ ให้สแกนหาชิ้นอื่นแทน
                    Fx.blacklist[p] = now + 25
                    detachPart(p)
                    Diag.dropped = Diag.dropped + 1
                end
            end
        end
    end
    Diag.moving, Diag.stuck = moving, stuck
end

local function applyNoFallDamage()
    if not State.NoFallDamage then return end
    local char = LocalPlayer.Character
    if not char then return end
    local fds = char:FindFirstChild("FallDamageScript")
    if fds then
        pcall(function() fds.Disabled = true end)
    end
end

trackConn(LocalPlayer.Idled:Connect(function()
    if State.AntiAFK then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end))

-- ================= UI (NDS TOWER REMOTE HUB v12) =================
local function safeParentGui(gui)
    local targets = {}
    pcall(function() if gethui then local h = gethui(); if h then table.insert(targets, h) end end end)
    pcall(function() local cg = game:GetService("CoreGui"); if cg then table.insert(targets, cg) end end)
    pcall(function() local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5); if pg then table.insert(targets, pg) end end)
    for _, parent in ipairs(targets) do
        pcall(function()
            for _, oldName in ipairs({"NDS_RemoteTroll_v7", "NDS_RemoteTroll_v8", "NDS_RemoteTroll_v9", "NDS_RemoteTroll_v10", "NDS_RemoteTroll_v11", "NDS_RemoteTroll_v12", "NDS_RemoteTroll_v13"}) do
                local old = parent:FindFirstChild(oldName)
                if old then old:Destroy() end
            end
        end)
    end
    for _, parent in ipairs(targets) do
        local ok = pcall(function() gui.Parent = parent end)
        if ok and gui.Parent == parent then return true end
    end
    return false
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "NDS_RemoteTroll_v13"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 9999
ScreenGui.IgnoreGuiInset = false
safeParentGui(ScreenGui)

local C = {
    Bg         = Color3.fromRGB(13, 15, 23),
    Surface    = Color3.fromRGB(21, 24, 36),
    SurfaceAlt = Color3.fromRGB(30, 34, 50),
    Header     = Color3.fromRGB(17, 20, 31),
    Stroke     = Color3.fromRGB(54, 61, 88),
    Text       = Color3.fromRGB(244, 246, 255),
    SubText    = Color3.fromRGB(148, 156, 184),
    Cyan       = Color3.fromRGB(34, 211, 238),
    Violet     = Color3.fromRGB(168, 85, 247),
    Pink       = Color3.fromRGB(236, 72, 153),
    Amber      = Color3.fromRGB(251, 191, 36),
    Green      = Color3.fromRGB(52, 211, 153),
    Red        = Color3.fromRGB(244, 63, 94),
    SwitchOff  = Color3.fromRGB(55, 60, 82),
}

local function addCorner(p, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = p; return c end
local function addStroke(p, col, th, trans) local s = Instance.new("UIStroke"); s.Color = col or C.Stroke; s.Thickness = th or 1; s.Transparency = trans or 0; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = p; return s end
local function addPad(p, t, b, l, r) local pad = Instance.new("UIPadding"); pad.PaddingTop = UDim.new(0, t or 0); pad.PaddingBottom = UDim.new(0, b or 0); pad.PaddingLeft = UDim.new(0, l or 0); pad.PaddingRight = UDim.new(0, r or 0); pad.Parent = p; return pad end

local function makeDraggable(handle, target)
    local dragging, dragInput, dragStart, startPos
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = input.Position; startPos = target.Position
            input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false end end)
        end
    end)
    handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
    end)
    trackConn(UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local d = input.Position - dragStart
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end))
end

local FloatBtn = Instance.new("TextButton")
FloatBtn.Size = UDim2.new(0, 86, 0, 36)
FloatBtn.Position = UDim2.new(0, 14, 0.22, 0)
FloatBtn.BackgroundColor3 = C.Surface
FloatBtn.Text = ""
FloatBtn.AutoButtonColor = false
FloatBtn.Parent = ScreenGui
addCorner(FloatBtn, 18)
local FloatStroke = addStroke(FloatBtn, C.Cyan, 1.5, 0.15)
makeDraggable(FloatBtn, FloatBtn)

local FloatDot = Instance.new("Frame")
FloatDot.Size = UDim2.new(0, 9, 0, 9)
FloatDot.Position = UDim2.new(0, 12, 0.5, -4)
FloatDot.BackgroundColor3 = C.SubText
FloatDot.BorderSizePixel = 0
FloatDot.Parent = FloatBtn
addCorner(FloatDot, 5)

local FloatTxt = Instance.new("TextLabel")
FloatTxt.Size = UDim2.new(1, -26, 1, 0)
FloatTxt.Position = UDim2.new(0, 24, 0, 0)
FloatTxt.BackgroundTransparency = 1
FloatTxt.Text = "NDS v13"
FloatTxt.TextColor3 = C.Text
FloatTxt.Font = Enum.Font.GothamBold
FloatTxt.TextSize = 11
FloatTxt.TextXAlignment = Enum.TextXAlignment.Left
FloatTxt.Parent = FloatBtn

local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 366, 0, 424)
Main.Position = UDim2.new(0.5, -183, 0.5, -212)
Main.BackgroundColor3 = C.Bg
Main.BorderSizePixel = 0
Main.ClipsDescendants = true
Main.Visible = true
Main.Parent = ScreenGui
addCorner(Main, 14)
addStroke(Main, C.Stroke, 1.2, 0.2)

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 2)
TopBar.BackgroundColor3 = C.Cyan
TopBar.BorderSizePixel = 0
TopBar.Parent = Main

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 40)
Header.Position = UDim2.new(0, 0, 0, 2)
Header.BackgroundColor3 = C.Header
Header.BorderSizePixel = 0
Header.Parent = Main
makeDraggable(Header, Main)

local TitleLbl = Instance.new("TextLabel")
TitleLbl.Size = UDim2.new(1, -90, 0, 18)
TitleLbl.Position = UDim2.new(0, 14, 0, 5)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Text = "NDS Tower Remote v13"
TitleLbl.TextColor3 = C.Text
TitleLbl.Font = Enum.Font.GothamBold
TitleLbl.TextSize = 13
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.Parent = Header

local SubLbl = Instance.new("TextLabel")
SubLbl.Size = UDim2.new(1, -90, 0, 14)
SubLbl.Position = UDim2.new(0, 14, 0, 22)
SubLbl.BackgroundTransparency = 1
SubLbl.Text = "สั่งจากบนหอคอยได้เลย • ไม่วาร์ปตัวลงเกาะ"
SubLbl.TextColor3 = C.Green
SubLbl.Font = Enum.Font.GothamMedium
SubLbl.TextSize = 10
SubLbl.TextXAlignment = Enum.TextXAlignment.Left
SubLbl.Parent = Header

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 28, 0, 28)
MinBtn.Position = UDim2.new(1, -38, 0.5, -14)
MinBtn.BackgroundColor3 = C.SurfaceAlt
MinBtn.Text = "–"
MinBtn.TextColor3 = C.SubText
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 16
MinBtn.Parent = Header
addCorner(MinBtn, 8)

FloatBtn.MouseButton1Click:Connect(function() Main.Visible = not Main.Visible end)
MinBtn.MouseButton1Click:Connect(function() Main.Visible = false end)

local StatusCard = Instance.new("Frame")
StatusCard.Size = UDim2.new(1, -20, 0, 52)
StatusCard.Position = UDim2.new(0, 10, 0, 48)
StatusCard.BackgroundColor3 = C.Surface
StatusCard.Parent = Main
addCorner(StatusCard, 9)
addStroke(StatusCard, C.Stroke, 1, 0.45)

local StatusLbl = Instance.new("TextLabel")
StatusLbl.Size = UDim2.new(1, -16, 1, 0)
StatusLbl.Position = UDim2.new(0, 8, 0, 0)
StatusLbl.BackgroundTransparency = 1
StatusLbl.Text = "สแตนด์บาย | เป้า: ตัวเรา"
StatusLbl.TextColor3 = C.Cyan
StatusLbl.Font = Enum.Font.GothamBold
StatusLbl.TextSize = 9
StatusLbl.TextWrapped = true
StatusLbl.TextXAlignment = Enum.TextXAlignment.Left
StatusLbl.TextTruncate = Enum.TextTruncate.AtEnd
StatusLbl.Parent = StatusCard

local function countParts()
    local n = 0
    for _ in pairs(Controlled) do n = n + 1 end
    return n
end

local function refreshStatus(extra)
    local _, focusName = getFocusHRP()
    local c = countParts()
    local active = (State.Mode ~= "NONE")
    local modeTxt = active
        and string.format("%s | คุม %d/%d | ขยับ %d ค้าง %d (ตัด %d)", State.Mode, c, State.MaxParts, Diag.moving, Diag.stuck, Diag.dropped)
        or "สแตนด์บาย"
    local text = string.format(" %s | เป้า: %s%s", modeTxt, focusName, extra and (" (" .. extra .. ")") or "")
    local s = Diag.scan
    if active and s then
        text = text .. string.format("\n สแกน %d | ฝัง %d เชื่อม %d ใหญ่ %d ไกล %d พัก %d | ผ่าน %d | %.2fs | stream:%s",
            s.total, s.anchored, s.grounded, s.big, s.far, s.rest, s.ok, Diag.lastTime, workspace.StreamingEnabled and "ON" or "off")
    end
    StatusLbl.Text = text
    FloatDot.BackgroundColor3 = (c > 0) and C.Green or (active and C.Amber or C.SubText)
    FloatStroke.Color = (c > 0) and C.Green or C.Cyan
end

local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, -20, 0, 32)
TabBar.Position = UDim2.new(0, 10, 0, 106)
TabBar.BackgroundColor3 = C.Surface
TabBar.Parent = Main
addCorner(TabBar, 9)
addStroke(TabBar, C.Stroke, 1, 0.5)

local TabLayout = Instance.new("UIListLayout", TabBar)
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.Padding = UDim.new(0, 4)
TabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
TabLayout.VerticalAlignment = Enum.VerticalAlignment.Center

local Body = Instance.new("Frame")
Body.Size = UDim2.new(1, -20, 1, -150)
Body.Position = UDim2.new(0, 10, 0, 144)
Body.BackgroundTransparency = 1
Body.Parent = Main

local Pages, TabBtns = {}, {}
local function createTab(id, title)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.32, 0, 0, 24)
    btn.BackgroundColor3 = C.Surface
    btn.TextColor3 = C.SubText
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.Text = title
    btn.AutoButtonColor = false
    btn.Parent = TabBar
    addCorner(btn, 7)

    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 3
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.Visible = false
    page.Parent = Body
    addPad(page, 2, 10, 1, 4)

    local layout = Instance.new("UIListLayout", page)
    layout.Padding = UDim.new(0, 7)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center

    Pages[id] = page
    TabBtns[id] = btn
    return page, btn
end

local function switchTab(id)
    for k, p in pairs(Pages) do
        local act = (k == id)
        p.Visible = act
        tweenObj(TabBtns[k], {
            BackgroundColor3 = act and C.Cyan or C.Surface,
            TextColor3 = act and C.Bg or C.SubText,
        }, 0.14)
    end
end

local PageRemote  = createTab("Remote",  "สั่งจากหอ")
local PagePlayers = createTab("Players", "รายชื่อคน")
local PageTune    = createTab("Tune",    "ตั้งค่า")

TabBtns.Remote.MouseButton1Click:Connect(function() switchTab("Remote") end)
TabBtns.Players.MouseButton1Click:Connect(function() switchTab("Players") end)
TabBtns.Tune.MouseButton1Click:Connect(function() switchTab("Tune") end)

local function addSection(parent, txt)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -2, 0, 16)
    l.BackgroundTransparency = 1
    l.Text = txt
    l.TextColor3 = C.SubText
    l.Font = Enum.Font.GothamBold
    l.TextSize = 10
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = parent
    return l
end

local function addSwitch(parent, title, sub, initVal, col, isHero, cb)
    local card = Instance.new("TextButton")
    card.Size = UDim2.new(1, -2, 0, isHero and 50 or 44)
    card.BackgroundColor3 = isHero and C.SurfaceAlt or C.Surface
    card.Text = ""
    card.AutoButtonColor = false
    card.Parent = parent
    addCorner(card, 10)
    local stStroke = addStroke(card, initVal and (col or C.Green) or C.Stroke, isHero and 1.2 or 1, initVal and 0.25 or 0.5)

    local t1 = Instance.new("TextLabel")
    t1.Size = UDim2.new(1, -72, 0, 18)
    t1.Position = UDim2.new(0, 12, 0, isHero and 7 or 5)
    t1.BackgroundTransparency = 1
    t1.Text = title
    t1.TextColor3 = C.Text
    t1.Font = Enum.Font.GothamBold
    t1.TextSize = 11
    t1.TextXAlignment = Enum.TextXAlignment.Left
    t1.TextTruncate = Enum.TextTruncate.AtEnd
    t1.Parent = card

    local t2 = Instance.new("TextLabel")
    t2.Size = UDim2.new(1, -72, 0, 14)
    t2.Position = UDim2.new(0, 12, 0, isHero and 26 or 23)
    t2.BackgroundTransparency = 1
    t2.Text = sub
    t2.TextColor3 = C.SubText
    t2.Font = Enum.Font.GothamMedium
    t2.TextSize = 10
    t2.TextXAlignment = Enum.TextXAlignment.Left
    t2.TextTruncate = Enum.TextTruncate.AtEnd
    t2.Parent = card

    local pill = Instance.new("Frame")
    pill.Size = UDim2.new(0, 44, 0, 24)
    pill.Position = UDim2.new(1, -56, 0.5, -12)
    pill.BackgroundColor3 = initVal and (col or C.Green) or C.SwitchOff
    pill.BorderSizePixel = 0
    pill.Parent = card
    addCorner(pill, 12)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 18, 0, 18)
    knob.Position = initVal and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
    knob.BackgroundColor3 = Color3.new(1, 1, 1)
    knob.BorderSizePixel = 0
    knob.Parent = pill
    addCorner(knob, 9)

    local st = initVal
    local function setState(nv, silent)
        st = nv
        local cAct = col or C.Green
        tweenObj(pill, { BackgroundColor3 = st and cAct or C.SwitchOff }, 0.15)
        tweenObj(knob, { Position = st and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9) }, 0.15)
        tweenObj(stStroke, { Color = st and cAct or C.Stroke, Transparency = st and 0.2 or 0.5 }, 0.15)
        if not silent and cb then cb(st) end
    end

    card.MouseButton1Click:Connect(function() setState(not st, false) end)
    return card, setState
end

local function addStepper(parent, title, initVal, step, minV, maxV, suffix, cb)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -2, 0, 36)
    row.BackgroundColor3 = C.Surface
    row.Parent = parent
    addCorner(row, 9)
    addStroke(row, C.Stroke, 1, 0.5)

    local val = initVal
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.56, 0, 1, 0)
    lbl.Position = UDim2.new(0, 12, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.TextColor3 = C.Text
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Text = title
    lbl.Parent = row

    local badge = Instance.new("TextLabel")
    badge.Size = UDim2.new(0, 52, 0, 22)
    badge.Position = UDim2.new(1, -124, 0.5, -11)
    badge.BackgroundColor3 = C.Bg
    badge.TextColor3 = C.Cyan
    badge.Font = Enum.Font.GothamBold
    badge.TextSize = 11
    badge.Parent = row
    addCorner(badge, 6)

    local function setV(nv)
        val = math.clamp(math.floor(nv * 100 + 0.5) / 100, minV, maxV)
        badge.Text = string.format("%.1f", val) .. (suffix or "")
        if cb then cb(val) end
    end

    local m = Instance.new("TextButton")
    m.Size = UDim2.new(0, 28, 0, 24)
    m.Position = UDim2.new(1, -66, 0.5, -12)
    m.BackgroundColor3 = C.SurfaceAlt
    m.Text = "-"
    m.TextColor3 = C.Text
    m.Font = Enum.Font.GothamBold
    m.TextSize = 14
    m.Parent = row
    addCorner(m, 6)

    local p = Instance.new("TextButton")
    p.Size = UDim2.new(0, 28, 0, 24)
    p.Position = UDim2.new(1, -34, 0.5, -12)
    p.BackgroundColor3 = C.SurfaceAlt
    p.Text = "+"
    p.TextColor3 = C.Text
    p.Font = Enum.Font.GothamBold
    p.TextSize = 14
    p.Parent = row
    addCorner(p, 6)

    m.MouseButton1Click:Connect(function() setV(val - step) end)
    p.MouseButton1Click:Connect(function() setV(val + step) end)
    setV(initVal)
    return setV
end

local function makeGridBtn(parent, txt, xScale, yPos, wScale, col)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(wScale, -3, 0, 34)
    b.Position = UDim2.new(xScale, 0, 0, yPos)
    b.BackgroundColor3 = C.SurfaceAlt
    b.TextColor3 = col or C.Text
    b.Font = Enum.Font.GothamBold
    b.TextSize = 10
    b.Text = txt
    b.AutoButtonColor = false
    b.Parent = parent
    addCorner(b, 8)
    addStroke(b, C.Stroke, 1, 0.45)
    return b
end

-- ================= TAB 1: สั่งจากหอ =================
addSection(PageRemote, "เลือกท่าคุมเศษตึกจากบนหอคอย (ไม่จำกัดระยะ)")
local ModeGrid = Instance.new("Frame")
ModeGrid.Size = UDim2.new(1, -2, 0, 228)
ModeGrid.BackgroundTransparency = 1
ModeGrid.Parent = PageRemote

local WHITE = Color3.new(1, 1, 1)
-- { id, ข้อความปุ่ม, คอลัมน์, แถว(px), สีหลัก, สีตัวอักษรตอนเลือก }
local MODE_DEFS = {
    { "TORNADO",   "พายุเศษตึกล้อมเป้า",  0,   0,   C.Cyan,   C.Bg },
    { "BLACKHOLE", "หลุมดำรวมเศษตึก",     0.5, 0,   C.Violet, WHITE },
    { "METEOR",    "อุกกาบาตถล่มหัว",      0,   38,  C.Amber,  C.Bg },
    { "SNIPE",     "สไนเปอร์ยิงเศษตึก",    0.5, 38,  C.Pink,   WHITE },
    { "CAGE",      "กรงเศษตึกขังเป้า",     0,   76,  C.Red,    WHITE },
    { "LIFT",      "ลิฟต์ดีดขึ้นฟ้า",      0.5, 76,  C.Green,  C.Bg },
    { "RAIN",      "ฝนเศษตึกตกใส่",        0,   114, C.Cyan,   C.Bg },
    { "SPIN",      "วงแหวนปั่นกระเด็น",    0.5, 114, C.Amber,  C.Bg },
    { "SANDWICH",  "แซนด์วิชบดอัด",        0,   152, C.Pink,   WHITE },
    { "HEART",     "หัวใจลอยเหนือหัว",     0.5, 152, C.Violet, WHITE },
}
local ModeBtns = {}

local function setMode(m)
    if m ~= "NONE" and State.Mode ~= m and not State.SelectedPlayer then
        -- ยังไม่ได้เลือกเป้า: พาไปเลือกก่อน ไม่งั้นเศษตึกจะไปวนรอบตัวเราเอง
        switchTab("Players")
        refreshStatus("! ยังไม่ได้เลือกเป้า กดชื่อคนในแท็บนี้ก่อน")
        return
    end
    State.Mode = (m == "NONE" or State.Mode == m) and "NONE" or m
    Fx.cageCenter, Fx.liftBase, Fx.liftLastRise = nil, nil, nil
    if State.Mode == "NONE" then
        releaseAllParts()
    else
        claimNetworkFar(true)
        local col = wantCollide()
        for p, _ in pairs(Controlled) do
            if p.Parent then pcall(function() p.CanCollide = col end) end
        end
        task.spawn(scanNDSDebrisFar)
    end
    for _, def in ipairs(MODE_DEFS) do
        local btn = ModeBtns[def[1]]
        local act = (State.Mode == def[1])
        btn.BackgroundColor3 = act and def[5] or C.SurfaceAlt
        btn.TextColor3 = act and def[6] or def[5]
    end
    refreshStatus()
end

for _, def in ipairs(MODE_DEFS) do
    local btn = makeGridBtn(ModeGrid, def[2], def[3], def[4], 0.5, def[5])
    ModeBtns[def[1]] = btn
    btn.MouseButton1Click:Connect(function() setMode(def[1]) end)
end

local BtnStop = makeGridBtn(ModeGrid, "ปล่อยเศษตึกทั้งหมด", 0, 190, 1.0, C.SubText)
BtnStop.MouseButton1Click:Connect(function() setMode("NONE") end)

addSection(PageRemote, "ตัวช่วยส่องจากบนหอ")
addSwitch(PageRemote, "แอบส่องกล้องตามเป้าหมาย (Spectate)", "ยืนบนหอคอยแล้วส่องกล้องดูเป้าโดนเศษตึกรุม", false, C.Violet, true, function(on)
    State.SpectateTarget = on; syncCameraSubject(); refreshStatus()
end)

addSwitch(PageRemote, "ให้เศษตึกชนเป้าหมายได้ (CanCollide)", "เปิด = ชนกระเด็น/ดันตกเกาะ | ปิด = ลอยทะลุ", false, C.Red, false, function(on)
    State.CanCollideParts = on
    local col = wantCollide()
    for p, _ in pairs(Controlled) do
        if p and p.Parent then pcall(function() p.CanCollide = col end) end
    end
    refreshStatus(on and "โหมดชนได้" or "โหมดทะลุ")
end)

-- ================= TAB 2: รายชื่อคน =================
addSection(PagePlayers, "เลือกผู้เล่นเป้าหมายที่จะส่งเศษตึกไปหา")

local SearchBox = Instance.new("TextBox")
SearchBox.Size = UDim2.new(1, -2, 0, 28)
SearchBox.BackgroundColor3 = C.Surface
SearchBox.TextColor3 = C.Text
SearchBox.PlaceholderText = "พิมพ์ชื่อเพื่อกรองรายชื่อ..."
SearchBox.PlaceholderColor3 = C.SubText
SearchBox.Text = ""
SearchBox.Font = Enum.Font.GothamMedium
SearchBox.TextSize = 11
SearchBox.ClearTextOnFocus = false
SearchBox.Parent = PagePlayers
addCorner(SearchBox, 8)
addStroke(SearchBox, C.Stroke, 1, 0.45)

local RefreshBtn = Instance.new("TextButton")
RefreshBtn.Size = UDim2.new(1, -2, 0, 28)
RefreshBtn.BackgroundColor3 = C.SurfaceAlt
RefreshBtn.TextColor3 = C.Cyan
RefreshBtn.Font = Enum.Font.GothamBold
RefreshBtn.TextSize = 11
RefreshBtn.Text = "รีเฟรชรายชื่อผู้เล่น"
RefreshBtn.Parent = PagePlayers
addCorner(RefreshBtn, 8)
addStroke(RefreshBtn, C.Cyan, 1, 0.4)

local PlayerListFrame = Instance.new("Frame")
PlayerListFrame.Size = UDim2.new(1, -2, 0, 0)
PlayerListFrame.AutomaticSize = Enum.AutomaticSize.Y  -- สูงตามจำนวนคน เลื่อนดูได้ครบทุกคน
PlayerListFrame.BackgroundTransparency = 1
PlayerListFrame.Parent = PagePlayers

local PListLayout = Instance.new("UIListLayout", PlayerListFrame)
PListLayout.Padding = UDim.new(0, 5)
PListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center

local function rebuildPlayerList()
    for _, ch in ipairs(PlayerListFrame:GetChildren()) do
        if ch:IsA("TextButton") then ch:Destroy() end
    end
    local q = string.lower(State.PlayerFilter or "")
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local disp = plr.DisplayName .. " (@" .. plr.Name .. ")"
            if q == "" or string.find(string.lower(disp), q, 1, true) then
                local isSel = (State.SelectedPlayer == plr.Name)
                local row = Instance.new("TextButton")
                row.Size = UDim2.new(1, 0, 0, 30)
                row.BackgroundColor3 = isSel and C.Cyan or C.Surface
                row.TextColor3 = isSel and C.Bg or C.Text
                row.Font = Enum.Font.GothamBold
                row.TextSize = 11
                row.Text = (isSel and "★ " or "") .. disp
                row.TextTruncate = Enum.TextTruncate.AtEnd
                row.Parent = PlayerListFrame
                addCorner(row, 8)
                addStroke(row, isSel and C.Cyan or C.Stroke, 1, 0.45)

                row.MouseButton1Click:Connect(function()
                    State.SelectedPlayer = plr.Name
                    LastTargetPos = nil
                    Fx.cageCenter, Fx.liftBase, Fx.liftLastRise = nil, nil, nil
                    rebuildPlayerList()
                    syncCameraSubject()
                    refreshStatus("เลือก " .. plr.Name)
                end)
            end
        end
    end
end

SearchBox:GetPropertyChangedSignal("Text"):Connect(function() State.PlayerFilter = SearchBox.Text; rebuildPlayerList() end)
RefreshBtn.MouseButton1Click:Connect(rebuildPlayerList)
trackConn(Players.PlayerAdded:Connect(rebuildPlayerList))
trackConn(Players.PlayerRemoving:Connect(function(plr)
    if State.SelectedPlayer == plr.Name then
        State.SelectedPlayer = nil; State.SpectateTarget = false; LastTargetPos = nil
        if State.Mode ~= "NONE" then setMode("NONE") end -- เป้าออกเกม หยุดท่า ไม่ให้วนกลับมาล็อคตัวเอง
        syncCameraSubject()
    end
    rebuildPlayerList(); refreshStatus()
end))

-- ================= TAB 3: ตั้งค่า =================
addSection(PageTune, "ปรับความแรง & จำนวนเศษตึก")
addStepper(PageTune, "รัศมีพายุเศษตึก", State.Radius, 1.0, 2.0, 25.0, "m", function(v) State.Radius = v end)
addStepper(PageTune, "ความเร็วหมุนพายุ", State.Speed, 0.5, 1.0, 20.0, "", function(v) State.Speed = v end)
addStepper(PageTune, "จำนวนเศษตึกสูงสุด", State.MaxParts, 10, 10, 400, "", function(v) State.MaxParts = math.floor(v) end)
addStepper(PageTune, "รัศมีสแกน (สุด = ไม่จำกัด)", State.ScanRadius, 50, 50, 3000, "", function(v) State.ScanRadius = v end)
addSwitch(PageTune, "ตัดชิ้นที่ค้างแล้วหาชิ้นใหม่แทน", "ไม่ขยับเกิน 3 วิ = ข้าม แล้วสแกนขยายออกไปหาชิ้นอื่น", State.AutoReplace, C.Green, false, function(on) State.AutoReplace = on end)
addStepper(PageTune, "ขนาดชิ้นใหญ่สุดที่ดึง", State.MaxSize, 10, 20, 400, "", function(v) State.MaxSize = v end)
addSwitch(PageTune, "ข้ามตัวกรอง 'เชื่อมติดแมพ' (ดีบัก)", "เปิดถ้ากองบนพื้นโดนกรองเป็น 'เชื่อม' เกือบหมด", false, C.Amber, false, function(on) State.IgnoreGrounded = on end)
addSwitch(PageTune, "แสดงกรอบสีฟ้าบนเศษตึกที่คุมอยู่", "ช่วยให้เห็นชัดว่าดูดชิ้นไหนได้บ้าง", State.ShowESP, C.Cyan, false, function(on) State.ShowESP = on end)
addSwitch(PageTune, "กันตกที่สูงตาย (No Fall Damage)", "ปิดดาเมจตกที่สูงของ NDS", State.NoFallDamage, C.Green, false, function(on) State.NoFallDamage = on; if on then applyNoFallDamage() end end)

-- ================= MAIN LOOPS =================
trackConn(RunService.Heartbeat:Connect(function(dt)
    if _G.__NDSRemoteTroll_RunId ~= MY_RUN_ID then return end
    if State.Mode == "NONE" then return end

    claimNetworkFar()
    OrbitAngle = OrbitAngle + dt * State.Speed
    MeteorTick = MeteorTick + dt

    local focusHRP = getFocusHRP()
    if not focusHRP then
        -- เป้าหลุดสตรีม/กำลังเกิดใหม่: ค้างเศษไว้ที่เดิม แล้วขอให้เกมสตรีมพื้นที่รอบเป้ากลับมา
        if State.SelectedPlayer and LastTargetPos and workspace.StreamingEnabled and os.clock() - LastStreamReq > 1 then
            LastStreamReq = os.clock()
            local at = LastTargetPos
            task.spawn(function()
                pcall(function() LocalPlayer:RequestStreamAroundAsync(at) end)
            end)
        end
        return
    end

    local list = {}
    for p, data in pairs(Controlled) do
        if p.Parent and not p.Anchored and data.align and data.align.Parent then
            table.insert(list, { part = p, align = data.align })
        else
            detachPart(p)
        end
    end

    local n = #list
    local tPos = focusHRP.Position
    if State.SelectedPlayer then
        LastTargetPos = tPos
        -- เล็งนำหน้าเป้าที่กำลังวิ่ง/ตก ตามความเร็ว (เศษตึกจะได้ไม่ลากตามหลัง)
        local okv, vel = pcall(function() return focusHRP.AssemblyLinearVelocity end)
        if okv and vel then
            local lead = vel * 0.15
            if lead.Magnitude > 14 then lead = lead.Unit * 14 end
            tPos = tPos + lead
        end
    end

    -- เตรียมจุดอ้างอิงของท่าที่ต้องจำตำแหน่ง (v11)
    if State.Mode == "CAGE" then
        if (not Fx.cageCenter) or Fx.cageFor ~= State.SelectedPlayer or (tPos - Fx.cageCenter).Magnitude > 30 then
            Fx.cageCenter = tPos
            Fx.cageFor = State.SelectedPlayer
        end
    elseif State.Mode == "LIFT" then
        local rise = (MeteorTick * 22) % 160
        if (not Fx.liftBase) or Fx.liftFor ~= State.SelectedPlayer or (Fx.liftLastRise and rise < Fx.liftLastRise) then
            Fx.liftBase = tPos
            Fx.liftFor = State.SelectedPlayer
        end
        Fx.liftLastRise = rise
        Fx.liftRise = rise
    end

    for i, item in ipairs(list) do
        local goal
        if State.Mode == "TORNADO" then
            local ang = OrbitAngle + (i / math.max(n, 1)) * math.pi * 2
            local height = ((i % 7) * 1.4) + math.sin(OrbitAngle * 1.4 + i) * 1.0
            local rad = State.Radius * (0.65 + (i % 4) * 0.2)
            goal = tPos + Vector3.new(math.cos(ang) * rad, height, math.sin(ang) * rad)
        elseif State.Mode == "BLACKHOLE" then
            local jitter = Vector3.new(math.sin(OrbitAngle * 2 + i) * 1.5, 2.0 + math.cos(OrbitAngle * 2 + i) * 1.5, math.cos(OrbitAngle * 2 - i) * 1.5)
            goal = tPos + jitter
        elseif State.Mode == "METEOR" then
            local cycle = (MeteorTick * 1.6 + i * 0.25) % 2.4
            if cycle < 1.3 then
                goal = tPos + Vector3.new(math.sin(i) * 3.5, 22 + (i % 5) * 3, math.cos(i) * 3.5)
            else
                goal = tPos + Vector3.new(0, -1, 0)
            end
        elseif State.Mode == "SNIPE" then
            local phase = (MeteorTick * 2.5 + i * 0.4) % 2.0
            if phase < 1.0 then
                local ang = i * 1.7
                goal = tPos + Vector3.new(math.cos(ang) * 26, 5 + (i % 4) * 2, math.sin(ang) * 26)
            else
                goal = tPos
            end
        elseif State.Mode == "CAGE" then
            -- กล่อง 6 ด้าน รอบจุดที่เป้ายืนตอนเริ่ม (ต้อง ~54 ชิ้นขึ้นไปถึงจะปิดมิด)
            local H = 4.5
            local face = (i - 1) % 6
            local k = math.floor((i - 1) / 6)
            local g1 = ((k % 3) - 1) * 3
            local g2 = ((math.floor(k / 3) % 3) - 1) * 3
            local c = Fx.cageCenter or tPos
            if face == 0 then goal = c + Vector3.new(H, 1.5 + g2, g1)
            elseif face == 1 then goal = c + Vector3.new(-H, 1.5 + g2, g1)
            elseif face == 2 then goal = c + Vector3.new(g1, 1.5 + g2, H)
            elseif face == 3 then goal = c + Vector3.new(g1, 1.5 + g2, -H)
            elseif face == 4 then goal = c + Vector3.new(g1, -2.6, g2)
            else goal = c + Vector3.new(g1, 6.5, g2) end
        elseif State.Mode == "LIFT" then
            -- แท่นเศษตึกใต้เท้า ไต่ขึ้นเรื่อยๆ แล้วหล่นกลับ
            local base = Fx.liftBase or tPos
            local gx = ((i % 3) - 1) * 2.5
            local gz = ((math.floor(i / 3) % 3) - 1) * 2.5
            goal = Vector3.new(tPos.X + gx, base.Y - 3.4 + Fx.liftRise, tPos.Z + gz)
        elseif State.Mode == "RAIN" then
            local t = MeteorTick * 0.9 + i * 0.37
            local idx = math.floor(t)
            local phase = t - idx
            local spread = State.Radius * 1.6
            local rx = (Fx.hash01(idx * 7 + i) - 0.5) * 2 * spread
            local rz = (Fx.hash01(idx * 13 + i * 3) - 0.5) * 2 * spread
            goal = tPos + Vector3.new(rx, 48 * (1 - phase) - 1, rz)
        elseif State.Mode == "SPIN" then
            -- วงแหวนแคบหมุนเร็วที่เอวเป้า ชนแล้วกระเด็น
            local ang = OrbitAngle * 7 + (i / math.max(n, 1)) * math.pi * 2
            goal = tPos + Vector3.new(math.cos(ang) * 3.2, (i % 3) * 0.9, math.sin(ang) * 3.2)
        elseif State.Mode == "SANDWICH" then
            -- แผ่นบน-ล่างหนีบเข้าหากันเป็นจังหวะ
            local squash = 0.5 + 0.5 * math.sin(OrbitAngle * 0.8)
            local gap = 1.2 + squash * 7
            local j = math.floor((i - 1) / 2)
            local gx = ((j % 4) - 1.5) * 2.6
            local gz = ((math.floor(j / 4) % 4) - 1.5) * 2.6
            if i % 2 == 0 then
                goal = tPos + Vector3.new(gx, gap + 1.5, gz)
            else
                goal = tPos + Vector3.new(gx, 0.5 - gap, gz)
            end
        elseif State.Mode == "HEART" then
            local t = (i / math.max(n, 1)) * math.pi * 2
            local hx = 16 * math.sin(t) ^ 3
            local hy = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
            local s = State.Radius * 0.28
            local rot = OrbitAngle * 0.35
            local x = hx * s
            goal = tPos + Vector3.new(x * math.cos(rot), hy * s + 16, x * math.sin(rot))
        end

        if goal then
            item.align.Position = goal
            pcall(function()
                local diff = goal - item.part.Position
                item.part.AssemblyLinearVelocity = diff * 10
            end)
        end
    end
end))

task.spawn(function()
    while _G.__NDSRemoteTroll_RunId == MY_RUN_ID do
        if State.Mode ~= "NONE" then
            pcall(updateOwnStats)
            scanNDSDebrisFar()
            refreshStatus()
            task.wait(math.clamp(Diag.lastTime * 2, 0.8, 4))
        else
            task.wait(0.4)
        end
    end
end)

trackConn(LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.6)
    applyNoFallDamage()
    syncCameraSubject()
end))

applyNoFallDamage()
switchTab("Remote")
rebuildPlayerList()
refreshStatus()
