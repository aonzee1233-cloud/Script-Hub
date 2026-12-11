-- APD (Pixel Tower Defense) Remote Logger v1
-- วิธีใช้: รันสคริปต์ -> เล่นปกติ 1 ด่าน (วางยูนิต / อัพเกรด / ขาย / Retry / Next)
-- แล้วกด COPY (หรือแคปหน้าจอ) ส่งมาให้ทำสคริปต์ออโต้

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer

if getgenv then
    if getgenv().APD_LOGGER then
        pcall(function() getgenv().APD_LOGGER:Destroy() end)
    end
end

local all = {}
local fireCount = {}
local T0 = os.clock()
local SPAM_PER_SEC = 6
local SHOW_LINES = 40

-- ---------- serializer ----------
local function ser(v, depth)
    depth = depth or 0
    local t = typeof(v)
    if t == "string" then
        return string.format("%q", v)
    elseif t == "number" or t == "boolean" or t == "nil" then
        return tostring(v)
    elseif t == "Vector3" then
        return string.format("Vector3.new(%.2f, %.2f, %.2f)", v.X, v.Y, v.Z)
    elseif t == "Vector2" then
        return string.format("Vector2.new(%.2f, %.2f)", v.X, v.Y)
    elseif t == "CFrame" then
        local p = v.Position
        return string.format("CFrame.new(%.2f, %.2f, %.2f)", p.X, p.Y, p.Z)
    elseif t == "Instance" then
        return "<" .. v.ClassName .. " " .. v:GetFullName() .. ">"
    elseif t == "table" then
        if depth >= 3 then return "{...}" end
        local parts, n = {}, 0
        for k, val in pairs(v) do
            n += 1
            if n > 12 then parts[#parts + 1] = "..." break end
            parts[#parts + 1] = "[" .. ser(k, depth + 1) .. "]=" .. ser(val, depth + 1)
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    end
    return t .. ":" .. tostring(v)
end

-- ---------- UI ----------
local PURPLE = Color3.fromRGB(120, 80, 200)
local DARK = Color3.fromRGB(14, 12, 28)
local GOLD = Color3.fromRGB(255, 200, 60)

local gui = Instance.new("ScreenGui")
gui.Name = "APD_Logger"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
local okParent = pcall(function()
    gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
end)
if not okParent or not gui.Parent then
    gui.Parent = LP:WaitForChild("PlayerGui")
end
if getgenv then getgenv().APD_LOGGER = gui end

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(380, 270)
main.Position = UDim2.fromOffset(20, 70)
main.BackgroundColor3 = DARK
main.BorderSizePixel = 0
main.Parent = gui
local stroke = Instance.new("UIStroke")
stroke.Color = PURPLE
stroke.Thickness = 2
stroke.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -30, 0, 28)
title.BackgroundColor3 = Color3.fromRGB(40, 28, 80)
title.BorderSizePixel = 0
title.Font = Enum.Font.Code
title.TextSize = 14
title.TextColor3 = GOLD
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "  APD LOGGER - play, then COPY"
title.Parent = main

local function mkBtn(text, x, w, color, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(w, 26)
    b.Position = UDim2.fromOffset(x, 32)
    b.BackgroundColor3 = color
    b.BorderSizePixel = 0
    b.Font = Enum.Font.Code
    b.TextSize = 13
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Text = text
    b.Parent = main
    b.MouseButton1Click:Connect(cb)
    return b
end

local scroll = Instance.new("ScrollingFrame")
scroll.Position = UDim2.fromOffset(6, 64)
scroll.Size = UDim2.new(1, -12, 1, -70)
scroll.BackgroundColor3 = Color3.fromRGB(8, 7, 18)
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 5
scroll.CanvasSize = UDim2.new()
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.Parent = main

local out = Instance.new("TextLabel")
out.Size = UDim2.new(1, -8, 0, 0)
out.AutomaticSize = Enum.AutomaticSize.Y
out.BackgroundTransparency = 1
out.Font = Enum.Font.Code
out.TextSize = 12
out.TextColor3 = Color3.fromRGB(200, 230, 255)
out.TextXAlignment = Enum.TextXAlignment.Left
out.TextYAlignment = Enum.TextYAlignment.Top
out.TextWrapped = true
out.Text = ""
out.Parent = scroll

local function refresh()
    local from = math.max(1, #all - SHOW_LINES + 1)
    out.Text = table.concat(all, "\n", from, #all)
    task.defer(function() scroll.CanvasPosition = Vector2.new(0, 1e6) end)
end

local function addLog(line)
    all[#all + 1] = line
    if #all > 3000 then table.remove(all, 1) end
    refresh()
end

local function setStatus(s)
    title.Text = "  " .. s
end

-- drag (works with touch)
local dragging, dragStart, startPos
title.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragging, dragStart, startPos = true, i.Position, main.Position
        i.Changed:Connect(function()
            if i.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
UIS.InputChanged:Connect(function(i)
    if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(28, 28)
close.Position = UDim2.new(1, -28, 0, 0)
close.BackgroundColor3 = Color3.fromRGB(200, 40, 60)
close.BorderSizePixel = 0
close.Font = Enum.Font.Code
close.TextSize = 14
close.TextColor3 = Color3.new(1, 1, 1)
close.Text = "X"
close.Parent = main
close.MouseButton1Click:Connect(function() gui:Destroy() end)

mkBtn("CLEAR", 6, 80, Color3.fromRGB(70, 80, 160), function()
    all = {}
    refresh()
    setStatus("APD LOGGER - cleared")
end)

mkBtn("COPY", 92, 80, Color3.fromRGB(50, 150, 80), function()
    local txt = table.concat(all, "\n")
    local did = {}
    if setclipboard then
        pcall(setclipboard, txt)
        did[#did + 1] = "clipboard"
    end
    if writefile then
        pcall(writefile, "APD_log.txt", txt)
        did[#did + 1] = "APD_log.txt"
    end
    setStatus(#did > 0 and ("saved " .. #all .. " lines -> " .. table.concat(did, " + "))
        or "copy not supported - screenshot instead")
end)

mkBtn("REMOTES", 178, 90, Color3.fromRGB(150, 100, 30), function()
    local n = 0
    for _, d in ipairs(RS:GetDescendants()) do
        if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent") then
            n += 1
            addLog("[remote] " .. d.ClassName .. "  " .. d:GetFullName())
        end
    end
    setStatus("listed " .. n .. " remotes")
end)

-- ---------- hook ----------
local function onRemote(remote, method, args)
    local now = os.clock()
    local rec = fireCount[remote]
    if not rec or now - rec.t > 1 then
        rec = { t = now, n = 0 }
        fireCount[remote] = rec
    end
    rec.n += 1
    if rec.n > SPAM_PER_SEC then return end -- ข้ามรีโมตที่ยิงรัวๆ (เช่น ส่งตำแหน่งเมาส์)

    local parts = {}
    for i = 1, args.n do parts[i] = ser(args[i]) end
    addLog(string.format("[%.1fs] %s:%s(%s)", now - T0, remote:GetFullName(), method, table.concat(parts, ", ")))
end

if hookmetamethod and newcclosure and getnamecallmethod then
    local old
    old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        local method = getnamecallmethod()
        if (method == "FireServer" or method == "InvokeServer")
            and typeof(self) == "Instance"
            and not (checkcaller and checkcaller()) then
            local args = table.pack(...)
            local s, m = self, method
            task.defer(function() pcall(onRemote, s, m, args) end)
        end
        if setnamecallmethod then pcall(setnamecallmethod, method) end
        return old(self, ...)
    end))
    addLog("ready - now place / upgrade / sell a unit, press Retry or Next")
else
    addLog("!! this executor has no hookmetamethod - press REMOTES and send a screenshot instead")
end
