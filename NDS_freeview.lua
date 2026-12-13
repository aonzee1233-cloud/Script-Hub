-- NDS Free View  (Roblox Luau · Delta มือถือ)
-- รันหลังสคิปหลัก | รันซ้ำได้ ของเก่าจะถูกลบเอง

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer

if _G.__NDSFreeView then pcall(_G.__NDSFreeView) end

local BIND = "NDSFreeView"
local camOn, xray = false, true
local yaw, pitch, dist = 0, math.rad(30), 50
local viewPlr = LP
local focusPos, groundPos = nil, nil
local faded, loose, conns = {}, {}, {}
local lastScan, lastFade = 0, 0
local dragInput, lastDrag = nil, nil

-- ================= มองทะลุ =================
local function isCharPart(p)
    local m = p:FindFirstAncestorOfClass("Model")
    return m ~= nil and m:FindFirstChildOfClass("Humanoid") ~= nil
end

local function scanLoose()
    local list = {}
    for _, p in ipairs(workspace:GetDescendants()) do
        if p:IsA("BasePart") and not p.Anchored and not isCharPart(p) then
            -- ตึกที่ยังยึดกับพื้นอยู่ไม่ต้องจาง เอาเฉพาะเศษที่หลุด/ที่สคิปคุมอยู่
            local ok, grounded = pcall(function() return p:IsGrounded() end)
            if p:FindFirstChild("__NDS_Align") or not (ok and grounded) then
                list[#list + 1] = p
            end
        end
    end
    loose = list
end

local function updateFade(cam, look)
    local want = {}
    if xray then
        if os.clock() - lastScan > 1 then
            lastScan = os.clock()
            scanLoose()
        end
        for _, p in ipairs(loose) do
            if p.Parent then want[p] = 0.8 end
        end
        local chars = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Character then chars[#chars + 1] = plr.Character end
        end
        -- กำแพง/พื้นตึกที่บังระหว่างกล้องกับคนที่ดู
        for _, p in ipairs(cam:GetPartsObscuringTarget({ look }, chars)) do
            if p:IsA("BasePart") and not p:IsA("Terrain") then want[p] = 0.8 end
        end
    end
    for p in pairs(faded) do
        if not want[p] then p.LocalTransparencyModifier = 0 end
    end
    for p, v in pairs(want) do
        p.LocalTransparencyModifier = v
    end
    faded = want
end

-- ================= กล้อง =================
local function getFocus()
    if viewPlr ~= LP and viewPlr.Parent == nil then viewPlr = LP end
    local char = viewPlr.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if viewPlr == LP then
        -- ตัวเรามุดดินอยู่ ให้มองจุดบนพื้นล่าสุดแทน
        if groundPos then return groundPos end
        -- เพิ่งรันตอนอยู่ใต้ดิน ยังไม่รู้จุดบนพื้น เลยยกจุดมองขึ้น
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local lift = (hum and hum.PlatformStand) and 15 or 0
        return root and root.Position + Vector3.new(0, lift, 0)
    end
    return root and root.Position
end

-- ทำงานหลังสุดของเฟรม จึงทับค่ากล้องที่สคิปหลักตั้งไว้ได้
local function render(dt)
    local cam = workspace.CurrentCamera
    local target = getFocus()
    if target then
        focusPos = focusPos and focusPos:Lerp(target, math.min(dt * 12, 1)) or target
    end
    if not focusPos then return end

    local look = focusPos + Vector3.new(0, 3, 0)
    cam.CameraType = Enum.CameraType.Scriptable
    cam.CFrame = CFrame.new(look) * CFrame.fromEulerAnglesYXZ(-pitch, yaw, 0) * CFrame.new(0, 0, dist)
    cam.Focus = CFrame.new(look)

    if os.clock() - lastFade > 0.15 then
        lastFade = os.clock()
        updateFade(cam, look)
    end
end

-- ================= UI =================
local gui = Instance.new("ScreenGui")
gui.Name = "NDSFreeView"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10000
local parented = pcall(function()
    gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
end)
if not parented then gui.Parent = LP:WaitForChild("PlayerGui") end

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(200, 134)
panel.Position = UDim2.new(1, -212, 0, 60)
panel.BackgroundColor3 = Color3.fromRGB(16, 18, 28)
panel.Active = true
panel.Draggable = true
panel.Parent = gui
Instance.new("UICorner", panel)

local function style(obj, x, y, w, h, text)
    obj.Size = UDim2.fromOffset(w, h)
    obj.Position = UDim2.fromOffset(x, y)
    obj.Text = text
    obj.TextColor3 = Color3.new(1, 1, 1)
    obj.Font = Enum.Font.GothamBold
    obj.TextSize = 12
    obj.BackgroundColor3 = Color3.fromRGB(34, 38, 56)
    obj.Parent = panel
    Instance.new("UICorner", obj)
    return obj
end

local function button(text, x, y, w, onClick)
    local b = style(Instance.new("TextButton"), x, y, w, 32, text)
    b.Activated:Connect(onClick)
    return b
end

local title = style(Instance.new("TextLabel"), 4, 2, 192, 20, "⠿ มุมกล้อง (ลากตรงนี้)")
title.BackgroundTransparency = 1

local camBtn, xrayBtn, nameLbl

local function showName()
    nameLbl.Text = (viewPlr == LP) and "ตัวเรา" or viewPlr.DisplayName
end

local function setCam(on)
    camOn = on
    camBtn.Text = on and "📷 กล้อง: เปิด" or "📷 กล้อง: ปิด"
    local cam = workspace.CurrentCamera
    if on then
        -- ถ้าเปิด Spectate ของสคิปหลักอยู่ ให้ดูคนเดียวกันเลย
        local sub = cam.CameraSubject
        if viewPlr == LP and sub and sub:IsA("Humanoid") then
            viewPlr = Players:GetPlayerFromCharacter(sub.Parent) or LP
            showName()
        end
        local lv = cam.CFrame.LookVector
        yaw = math.atan2(-lv.X, -lv.Z)
        focusPos = nil
        RunService:BindToRenderStep(BIND, Enum.RenderPriority.Last.Value, render)
    else
        RunService:UnbindFromRenderStep(BIND)
        for p in pairs(faded) do p.LocalTransparencyModifier = 0 end
        faded, dragInput = {}, nil
        local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
        cam.CameraType = Enum.CameraType.Custom
        if hum then cam.CameraSubject = hum end
    end
end

local function cycle(step)
    local list = Players:GetPlayers()
    local idx = table.find(list, viewPlr) or 1
    viewPlr = list[(idx - 1 + step) % #list + 1]
    showName()
end

camBtn = button("📷 กล้อง: ปิด", 4, 24, 94, function() setCam(not camOn) end)
xrayBtn = button("👻 ทะลุ: เปิด", 102, 24, 94, function()
    xray = not xray
    xrayBtn.Text = xray and "👻 ทะลุ: เปิด" or "👻 ทะลุ: ปิด"
end)
button("➖ ซูมออก", 4, 60, 94, function() dist = math.min(dist * 1.3, 300) end)
button("➕ ซูมเข้า", 102, 60, 94, function() dist = math.max(dist / 1.3, 8) end)
button("◀", 4, 96, 30, function() cycle(-1) end)
nameLbl = style(Instance.new("TextLabel"), 38, 96, 124, 32, "ตัวเรา")
nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
button("▶", 166, 96, 30, function() cycle(1) end)

-- ================= ลากหมุนกล้อง (ครึ่งขวาของจอ) =================
conns[#conns + 1] = UIS.InputBegan:Connect(function(input, processed)
    if processed or not camOn then return end
    local t = input.UserInputType
    local rightSide = input.Position.X > workspace.CurrentCamera.ViewportSize.X * 0.4
    if (t == Enum.UserInputType.Touch and rightSide) or t == Enum.UserInputType.MouseButton2 then
        dragInput, lastDrag = input, input.Position
    end
end)

conns[#conns + 1] = UIS.InputChanged:Connect(function(input)
    if not dragInput then return end
    local mouse = dragInput.UserInputType == Enum.UserInputType.MouseButton2
        and input.UserInputType == Enum.UserInputType.MouseMovement
    if input ~= dragInput and not mouse then return end
    local d = input.Position - lastDrag
    lastDrag = input.Position
    yaw = yaw - d.X * 0.006
    pitch = math.clamp(pitch + d.Y * 0.006, math.rad(-10), math.rad(85))
end)

conns[#conns + 1] = UIS.InputEnded:Connect(function(input)
    if input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton2 then
        dragInput = nil
    end
end)

-- จำตำแหน่งบนพื้นของเราไว้ (ตอนมุดดิน PlatformStand จะเป็น true)
conns[#conns + 1] = RunService.Heartbeat:Connect(function()
    local char = LP.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if root and hum and not hum.PlatformStand then groundPos = root.Position end
end)

_G.__NDSFreeView = function()
    if camOn then setCam(false) end
    for _, c in ipairs(conns) do c:Disconnect() end
    gui:Destroy()
end
