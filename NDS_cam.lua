-- NDS + กล้องออโต้ (ไฟล์เดียว · Roblox Luau · Delta)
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

local patch = game:HttpGet("https://raw.githubusercontent.com/aonzee1233-cloud/Script-Hub/refs/heads/main/NDS_v45_patch.lua")
local at = patch:find("if writefile then pcall(writefile, OUT, src) end", 1, true)
assert(at, "สคิปหลักถูกแก้ไปแล้ว หาจุดต่อกล้องไม่เจอ")
patch = patch:sub(1, at - 1) .. 'src = src .. "\\n" .. _G.__NDSCam\n' .. patch:sub(at)
assert(loadstring(patch))()
