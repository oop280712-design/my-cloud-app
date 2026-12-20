-- ================================================================= --
-- [[ BUILD AN AI: FULL AUTO, TEMP CONTROL & INFINITE POWER HUB ]] --
-- ================================================================= --

pcall(function()
    if not game:IsLoaded() then
        game.Loaded:Wait()
    end
end)

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer or Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui", 15)

if not PlayerGui then return end

-- ลบ UI เก่าป้องกันการรันซ้ำซ้อน
if PlayerGui:FindFirstChild("BuildAIProHub") then
    PlayerGui:FindFirstChild("BuildAIProHub"):Destroy()
end

pcall(function()
    StarterGui:SetCore("SendNotification", {
        Title = "🤖 AI Pro Hub",
        Text = "โหลดระบบติดตั้ง AI, อุณหภูมิ และไฟฟ้าพร้อมใช้!",
        Duration = 3
    })
end)

-- [[ สถานะการทำงานของระบบ ]] --
local State = {
    AutoInstall = false,
    InstallType = "Server", -- เลือกได้ระหว่าง "Server" หรือ "PC"
    InfinitePower = false,
    TargetTemp = 18, -- ค่าองศาเริ่มต้น (ปรับเย็น/ร้อนได้)
    TempControlActive = false
}

-- ฟังก์ชันย้ายไปเซิร์ฟเวอร์ใหม่ (สำหรับหาห้องฟาร์มเงินรัวๆ)
local function hopToNewServer()
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "🌐 Server Hop",
            Text = "กำลังค้นหาและย้ายไปเซิร์ฟเวอร์ใหม่...",
            Duration = 3
        })
        local placeId = game.PlaceId
        local jobId = game.JobId
        local url = "https://games.roblox.com/v1/games/" .. placeId .. "/servers/Public?sortOrder=Asc&limit=100"
        local response = game:HttpGet(url)
        local data = HttpService:JSONDecode(response)

        if data and data.data then
            for _, server in ipairs(data.data) do
                if server.playing < server.maxPlayers and server.id ~= jobId then
                    TeleportService:TeleportToPlaceInstance(placeId, server.id, LocalPlayer)
                    return
                end
            end
        end
        TeleportService:Teleport(placeId, LocalPlayer)
    end)
end

-- ฟังก์ชันปรับอุณหภูมิห้อง (จำลองบรรยากาศเย็น/ร้อนตามองศาที่เลือก)
local function applyRoomTemperature(tempValue)
    pcall(function()
        -- ปรับโทนแสงและบรรยากาศให้สอดคล้องกับองศา (เย็น = โทนฟ้าใส/เย็น, ร้อน = โทนส้ม/อุ่น)
        if tempValue <= 20 then
            Lighting.ColorShift_Top = Color3.fromRGB(160, 215, 255)
            Lighting.Ambient = Color3.fromRGB(130, 170, 210)
        elseif tempValue >= 30 then
            Lighting.ColorShift_Top = Color3.fromRGB(255, 175, 120)
            Lighting.Ambient = Color3.fromRGB(210, 140, 110)
        else
            Lighting.ColorShift_Top = Color3.fromRGB(255, 255, 255)
            Lighting.Ambient = Color3.fromRGB(170, 170, 170)
        end

        -- พยายามปรับค่า Attribute หรือ NumberValue ที่เกี่ยวกับ Temp / Heat / Cool ใน Workspace ถ้ามี
        for _, obj in pairs(workspace:GetDescendants()) do
            local n = obj.Name:lower()
            if (n:find("temp") or n:find("heat") or n:find("cool") or n:find("climate")) then
                if obj:IsA("NumberValue") or obj:IsA("IntValue") then
                    obj.Value = tempValue
                elseif obj:IsA("BasePart") then
                    obj:SetAttribute("Temperature", tempValue)
                end
            end
        end
    end)
end

-- ================================================================= --
-- [[ สร้าง UI เมนูหลัก (รองรับ Delta ลื่นไหล) ]] --
-- ================================================================= --

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "BuildAIProHub"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = PlayerGui

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 265, 0, 355)
MainFrame.Position = UDim2.new(0.05, 0, 0.2, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(16, 20, 28)
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 34)
Title.Text = "🤖 AI BUILDER & CLIMATE HUB"
Title.TextColor3 = Color3.fromRGB(0, 255, 200)
Title.TextSize = 13
Title.Font = Enum.Font.SourceSansBold
Title.BackgroundTransparency = 1
Title.Parent = MainFrame

-- 1. ปุ่มเลือกประเภทที่จะติดตั้ง: Server หรือ PC
local TypeBtn = Instance.new("TextButton")
TypeBtn.Size = UDim2.new(0.9, 0, 0, 32)
TypeBtn.Position = UDim2.new(0.05, 0, 0, 38)
TypeBtn.BackgroundColor3 = Color3.fromRGB(52, 73, 94)
TypeBtn.Text = "โหมดติดตั้ง: [SERVER]"
TypeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
TypeBtn.Font = Enum.Font.SourceSansBold
TypeBtn.TextSize = 12
TypeBtn.Parent = MainFrame
Instance.new("UICorner", TypeBtn).CornerRadius = UDim.new(0, 6)

TypeBtn.MouseButton1Click:Connect(function()
    if State.InstallType == "Server" then
        State.InstallType = "PC"
        TypeBtn.Text = "โหมดติดตั้ง: [PC]"
        TypeBtn.BackgroundColor3 = Color3.fromRGB(41, 128, 185)
    else
        State.InstallType = "Server"
        TypeBtn.Text = "โหมดติดตั้ง: [SERVER]"
        TypeBtn.BackgroundColor3 = Color3.fromRGB(52, 73, 94)
    end
end)

-- 2. สวิตช์เปิด/ปิด ออโต้ติดตั้ง (Auto Install Server / PC)
local AutoInstallBtn = Instance.new("TextButton")
AutoInstallBtn.Size = UDim2.new(0.9, 0, 0, 34)
AutoInstallBtn.Position = UDim2.new(0.05, 0, 0, 76)
AutoInstallBtn.BackgroundColor3 = Color3.fromRGB(192, 57, 43)
AutoInstallBtn.Text = "⚙️ ออโต้ติดตั้ง: OFF ❌"
AutoInstallBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
AutoInstallBtn.Font = Enum.Font.SourceSansBold
AutoInstallBtn.TextSize = 12
AutoInstallBtn.Parent = MainFrame
Instance.new("UICorner", AutoInstallBtn).CornerRadius = UDim.new(0, 6)

AutoInstallBtn.MouseButton1Click:Connect(function()
    State.AutoInstall = not State.AutoInstall
    AutoInstallBtn.BackgroundColor3 = State.AutoInstall and Color3.fromRGB(39, 174, 96) or Color3.fromRGB(192, 57, 43)
    AutoInstallBtn.Text = "⚙️ ออโต้ติดตั้ง (" .. State.InstallType .. "): " .. (State.AutoInstall and "ON ✅" or "OFF ❌")
end)

-- 3. ปุ่มเงิน Infinity / ย้ายเซิร์ฟใหม่หาห้องฟาร์มเงิน
local MoneyHopBtn = Instance.new("TextButton")
MoneyHopBtn.Size = UDim2.new(0.9, 0, 0, 36)
MoneyHopBtn.Position = UDim2.new(0.05, 0, 0, 118)
MoneyHopBtn.BackgroundColor3 = Color3.fromRGB(241, 196, 15)
MoneyHopBtn.Text = "💎 INFINITY MONEY / ย้ายเซิร์ฟใหม่"
MoneyHopBtn.TextColor3 = Color3.fromRGB(15, 15, 15)
MoneyHopBtn.Font = Enum.Font.SourceSansBold
MoneyHopBtn.TextSize = 12
MoneyHopBtn.Parent = MainFrame
Instance.new("UICorner", MoneyHopBtn).CornerRadius = UDim.new(0, 6)

MoneyHopBtn.MouseButton1Click:Connect(function()
    MoneyHopBtn.Text = "⏳ กำลังย้ายเซิร์ฟ..."
    hopToNewServer()
end)

-- 4. ระบบปรับอุณหภูมิห้อง (องศา °C) + ปุ่มทำให้เย็นขึ้น / ร้อนขึ้น
local TempLabel = Instance.new("TextLabel")
TempLabel.Size = UDim2.new(0.9, 0, 0, 26)
TempLabel.Position = UDim2.new(0.05, 0, 0, 162)
TempLabel.BackgroundColor3 = Color3.fromRGB(28, 35, 48)
TempLabel.Text = "🌡️ อุณหภูมิห้อง: " .. tostring(State.TargetTemp) .. "°C (เย็น)"
TempLabel.TextColor3 = Color3.fromRGB(120, 220, 255)
TempLabel.Font = Enum.Font.SourceSansBold
TempLabel.TextSize = 12
TempLabel.Parent = MainFrame
Instance.new("UICorner", TempLabel).CornerRadius = UDim.new(0, 6)

local function updateTempUI()
    local statusText = State.TargetTemp <= 20 and "เย็นขึ้น" or (State.TargetTemp >= 30 and "ร้อนขึ้น" or "ปกติ")
    TempLabel.Text = "🌡️ อุณหภูมิห้อง: " .. tostring(State.TargetTemp) .. "°C (" .. statusText .. ")"
    if State.TempControlActive then
        applyRoomTemperature(State.TargetTemp)
    end
end

-- ปุ่มลดองศา (ทำให้ห้องเย็นขึ้น)
local CoolBtn = Instance.new("TextButton")
CoolBtn.Size = UDim2.new(0.43, 0, 0, 34)
CoolBtn.Position = UDim2.new(0.05, 0, 0, 194)
CoolBtn.BackgroundColor3 = Color3.fromRGB(41, 128, 185)
CoolBtn.Text = "❄️ ลดองศา (-2°C)"
CoolBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CoolBtn.Font = Enum.Font.SourceSansBold
CoolBtn.TextSize = 11
CoolBtn.Parent = MainFrame
Instance.new("UICorner", CoolBtn).CornerRadius = UDim.new(0, 6)

CoolBtn.MouseButton1Click:Connect(function()
    State.TempControlActive = true
    State.TargetTemp = math.max(-10, State.TargetTemp - 2)
    updateTempUI()
end)

-- ปุ่มเพิ่มองศา (ทำให้ห้องร้อนขึ้น)
local HeatBtn = Instance.new("TextButton")
HeatBtn.Size = UDim2.new(0.43, 0, 0, 34)
HeatBtn.Position = UDim2.new(0.52, 0, 0, 194)
HeatBtn.BackgroundColor3 = Color3.fromRGB(230, 126, 34)
HeatBtn.Text = "🔥 เพิ่มองศา (+2°C)"
HeatBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
HeatBtn.Font = Enum.Font.SourceSansBold
HeatBtn.TextSize = 11
HeatBtn.Parent = MainFrame
Instance.new("UICorner", HeatBtn).CornerRadius = UDim.new(0, 6)

HeatBtn.MouseButton1Click:Connect(function()
    State.TempControlActive = true
    State.TargetTemp = math.min(60, State.TargetTemp + 2)
    updateTempUI()
end)

-- ปุ่มล็อก/เปิดใช้งานระบบคุมอุณหภูมิห้องอัตโนมัติ
local RoomCoolToggle = Instance.new("TextButton")
RoomCoolToggle.Size = UDim2.new(0.9, 0, 0, 34)
RoomCoolToggle.Position = UDim2.new(0.05, 0, 0, 234)
RoomCoolToggle.BackgroundColor3 = Color3.fromRGB(52, 73, 94)
RoomCoolToggle.Text = "🌬️ ระบบคุมอุณหภูมิห้อง: OFF ❌"
RoomCoolToggle.TextColor3 = Color3.fromRGB(255, 255, 255)
RoomCoolToggle.Font = Enum.Font.SourceSansBold
RoomCoolToggle.TextSize = 12
RoomCoolToggle.Parent = MainFrame
Instance.new("UICorner", RoomCoolToggle).CornerRadius = UDim.new(0, 6)

RoomCoolToggle.MouseButton1Click:Connect(function()
    State.TempControlActive = not State.TempControlActive
    RoomCoolToggle.BackgroundColor3 = State.TempControlActive and Color3.fromRGB(22, 160, 133) or Color3.fromRGB(52, 73, 94)
    RoomCoolToggle.Text = "🌬️ ระบบคุมอุณหภูมิห้อง: " .. (State.TempControlActive and "ON ✅" or "OFF ❌")
    if State.TempControlActive then
        applyRoomTemperature(State.TargetTemp)
    end
end)

-- 5. สวิตช์ไฟฟ้าไม่จำกัด (Infinite Power Switch)
local PowerSwitchBtn = Instance.new("TextButton")
PowerSwitchBtn.Size = UDim2.new(0.9, 0, 0, 42)
PowerSwitchBtn.Position = UDim2.new(0.05, 0, 0, 280)
PowerSwitchBtn.BackgroundColor3 = Color3.fromRGB(192, 57, 43)
PowerSwitchBtn.Text = "⚡ สวิตช์ไฟฟ้าไม่จำกัด: OFF ❌"
PowerSwitchBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
PowerSwitchBtn.Font = Enum.Font.SourceSansBold
PowerSwitchBtn.TextSize = 13
PowerSwitchBtn.Parent = MainFrame
Instance.new("UICorner", PowerSwitchBtn).CornerRadius = UDim.new(0, 8)

PowerSwitchBtn.MouseButton1Click:Connect(function()
    State.InfinitePower = not State.InfinitePower
    PowerSwitchBtn.BackgroundColor3 = State.InfinitePower and Color3.fromRGB(46, 204, 113) or Color3.fromRGB(192, 57, 43)
    PowerSwitchBtn.Text = "⚡ สวิตช์ไฟฟ้าไม่จำกัด: " .. (State.InfinitePower and "ON ✅" or "OFF ❌")
end)

-- ================================================================= --
-- [[ ลูปการทำงานเบื้องหลัง ]] --
-- ================================================================= --

task.spawn(function()
    while true do
        task.wait(0.35)
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

        -- 1. ออโต้ติดตั้ง Server หรือ PC ตามที่เลือก
        if State.AutoInstall and hrp then
            pcall(function()
                local targetKeyword = State.InstallType:lower() -- "server" หรือ "pc"
                for _, obj in pairs(workspace:GetDescendants()) do
                    if obj:IsA("TouchTransmitter") and obj.Parent then
                        local pName = obj.Parent.Name:lower()
                        local parentName = obj.Parent.Parent and obj.Parent.Parent.Name:lower() or ""
                        if pName:find(targetKeyword) or parentName:find(targetKeyword) or pName:find("install") or pName:find("build") or pName:find("buy") then
                            firetouchinterest(hrp, obj.Parent, 0)
                            task.wait(0.02)
                            firetouchinterest(hrp, obj.Parent, 1)
                        end
                    end
                    if obj:IsA("ClickDetector") and obj.Parent then
                        local pName = obj.Parent.Name:lower()
                        if pName:find(targetKeyword) or pName:find("install") or pName:find("build") then
                            fireclickdetector(obj)
                        end
                    end
                end
            end)
        end

        -- 2. คุมอุณหภูมิห้องต่อเนื่องเมื่อเปิดใช้งาน
        if State.TempControlActive then
            applyRoomTemperature(State.TargetTemp)
        end

        -- 3. สวิตช์ไฟฟ้าไม่จำกัด (กระตุ้นปุ่ม/สวิตช์/แหล่งจ่ายไฟและเก็บเงิน/พลังงานอัตโนมัติ)
        if State.InfinitePower then
            pcall(function()
                if hrp then
                    for _, obj in pairs(workspace:GetDescendants()) do
                        if obj:IsA("TouchTransmitter") and obj.Parent then
                            local pName = obj.Parent.Name:lower()
                            if pName:find("power") or pName:find("electric") or pName:find("energy") or pName:find("generator") or pName:find("collect") or pName:find("cash") then
                                firetouchinterest(hrp, obj.Parent, 0)
                                task.wait(0.02)
                                firetouchinterest(hrp, obj.Parent, 1)
                            end
                        end
                        if obj:IsA("ClickDetector") and obj.Parent then
                            local pName = obj.Parent.Name:lower()
                            if pName:find("power") or pName:find("electric") or pName:find("switch") or pName:find("generator") then
                                fireclickdetector(obj)
                            end
                        end
                    end
                end
            end)
        end
    end
end)

print("Build AI Pro Hub Loaded Successfully!")
