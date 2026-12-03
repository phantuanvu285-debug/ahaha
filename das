--========================================================
-- BRUSH AND STEAL AN EGG - AUTO BREAK FIX 11
-- REAL AUTO BRUSH CALLBACK
-- BIOME / BRUSHSPOT STRUCTURE
-- HIGHEST HP > NEAREST
-- AUTO BRUSH WATCHER
-- MOBILE GUI
--========================================================

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

local Running = true
local AutoBreak = false
local BreakBusy = false
local BrushBusy = false

local CurrentZoneIndex = 1
local SelectedZones = {}

local RecoveryGeneration = 0
local MainHeartbeat = os.clock()

local ZoneOptions = {
    "Forest",
    "Farm",
    "Beach",
    "Jungle",
    "Snowy Peaks",
    "Haunted Swamp",
    "Magma Rift",
    "Sky Islands",
    "Neon City",
    "Cosmos",
    "Dog Park",
    "Bug Garden",
    "Misty Woods",
    "Lagoon",
    "Coral Reef",
    "Limited"
}

for _,zone in ipairs(ZoneOptions) do
    SelectedZones[zone] = true
end

--========================================================
-- GUI
--========================================================

local old = PlayerGui:FindFirstChild("BrushFarm")
if old then old:Destroy() end

local Gui = Instance.new("ScreenGui")
Gui.Name = "BrushFarm"
Gui.ResetOnSpawn = false
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.Parent = PlayerGui

local Main = Instance.new("Frame")
Main.Size = UDim2.fromOffset(340,390)
Main.Position = UDim2.new(0.5,-170,0.5,-195)
Main.BackgroundColor3 = Color3.fromRGB(17,17,20)
Main.BorderSizePixel = 0
Main.Parent = Gui

local function corner(obj,r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0,r or 6)
    c.Parent = obj
end

local function label(parent,txt,size,pos,textSize)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Text = txt
    l.Size = size
    l.Position = pos
    l.Font = Enum.Font.GothamBold
    l.TextSize = textSize or 12
    l.TextColor3 = Color3.fromRGB(230,230,235)
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = parent
    return l
end

local function button(parent,txt,size,pos)
    local b = Instance.new("TextButton")
    b.Size = size
    b.Position = pos
    b.BackgroundColor3 = Color3.fromRGB(32,32,37)
    b.BorderSizePixel = 0
    b.Text = txt
    b.TextColor3 = Color3.fromRGB(240,240,245)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 12
    b.Parent = parent
    corner(b,5)
    return b
end

label(Main,"BRUSH AND STEAL AN EGG",
    UDim2.new(1,-70,0,35),UDim2.fromOffset(12,8),14)

local Minimize = button(Main,"—",
    UDim2.fromOffset(25,25),UDim2.new(1,-60,0,8))

local Close = button(Main,"×",
    UDim2.fromOffset(25,25),UDim2.new(1,-30,0,8))

local Status = label(Main,"Status: Stopped",
    UDim2.new(1,-24,0,24),UDim2.fromOffset(12,48),11)

local TargetInfo = label(Main,"Target: None",
    UDim2.new(1,-24,0,22),UDim2.fromOffset(12,75),10)

local HPInfo = label(Main,"Health: --",
    UDim2.new(1,-24,0,22),UDim2.fromOffset(12,98),10)

local BreakButton = button(Main,"AUTO BREAK: OFF",
    UDim2.new(1,-24,0,36),UDim2.fromOffset(12,128))

BreakButton.BackgroundColor3 = Color3.fromRGB(90,35,35)

label(Main,"SELECT BIOMES",
    UDim2.new(1,-24,0,20),UDim2.fromOffset(12,175),11)

local ZoneDisplay = button(Main,"All Zones Selected  ▼",
    UDim2.new(1,-24,0,30),UDim2.fromOffset(12,198))
ZoneDisplay.TextXAlignment = Enum.TextXAlignment.Left

local ZoneList = Instance.new("ScrollingFrame")
ZoneList.Size = UDim2.fromOffset(310,150)
ZoneList.Position = UDim2.fromOffset(12,232)
ZoneList.BackgroundColor3 = Color3.fromRGB(24,24,28)
ZoneList.BorderSizePixel = 0
ZoneList.ScrollBarThickness = 5
ZoneList.Visible = false
ZoneList.ZIndex = 20
ZoneList.Parent = Main
corner(ZoneList,5)

local ZoneLayout = Instance.new("UIListLayout")
ZoneLayout.Padding = UDim.new(0,2)
ZoneLayout.Parent = ZoneList

local function refreshZoneText()
    local count = 0

    for _,zone in ipairs(ZoneOptions) do
        if SelectedZones[zone] then
            count += 1
        end
    end

    if count == #ZoneOptions then
        ZoneDisplay.Text = "All Zones Selected  ▼"
    elseif count == 0 then
        ZoneDisplay.Text = "No Zone Selected  ▼"
    else
        ZoneDisplay.Text = count.." Zones Selected  ▼"
    end
end

for i,zone in ipairs(ZoneOptions) do
    local b = button(ZoneList,
        (SelectedZones[zone] and "■  " or "□  ")..zone,
        UDim2.new(1,-8,0,25),
        UDim2.fromOffset(4,0))

    b.LayoutOrder = i
    b.ZIndex = 21
    b.TextXAlignment = Enum.TextXAlignment.Left

    b.MouseButton1Click:Connect(function()
        SelectedZones[zone] = not SelectedZones[zone]
        b.Text = (SelectedZones[zone] and "■  " or "□  ")..zone
        CurrentZoneIndex = 1
        refreshZoneText()
    end)
end

ZoneList.CanvasSize = UDim2.fromOffset(0,#ZoneOptions*27)

ZoneDisplay.MouseButton1Click:Connect(function()
    ZoneList.Visible = not ZoneList.Visible
end)

refreshZoneText()

--========================================================
-- DRAG WINDOW
--========================================================

local dragging = false
local dragStart
local startPos

Main.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        if input.Position.Y <= Main.AbsolutePosition.Y+42 then
            dragging = true
            dragStart = input.Position
            startPos = Main.Position
        end
    end
end)

UIS.InputChanged:Connect(function(input)
    if dragging and (
        input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch
    ) then
        local d = input.Position-dragStart

        Main.Position = UDim2.new(
            startPos.X.Scale,startPos.X.Offset+d.X,
            startPos.Y.Scale,startPos.Y.Offset+d.Y)
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

local Restore = button(Gui,"Λ",
    UDim2.fromOffset(45,45),UDim2.new(1,-55,0,20))

Restore.Visible = false
Restore.ZIndex = 100

Minimize.MouseButton1Click:Connect(function()
    Main.Visible = false
    Restore.Visible = true
end)

Restore.MouseButton1Click:Connect(function()
    Main.Visible = true
    Restore.Visible = false
end)

--========================================================
-- CHARACTER
--========================================================

local function getCharacter()
    return Player.Character
end

local function getRoot()
    local c = getCharacter()
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function safeTeleport(cf)
    local c = getCharacter()
    local root = getRoot()

    if not c or not root or not cf then
        return false
    end

    return pcall(function()
        c:PivotTo(cf)
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end)
end

--========================================================
-- BIOME / BRUSHSPOT
--========================================================

local function getBiomes()
    return workspace:FindFirstChild("Biomes")
end

local function getBrushSpot(zoneName)
    local biomes = getBiomes()
    if not biomes then return nil end

    local biome = biomes:FindFirstChild(zoneName)
    if not biome then return nil end

    local spots = biome:FindFirstChild("Spots")
    if not spots then return nil end

    return spots:FindFirstChild("BrushSpot")
end

local function getSpotPosition(spot)
    if not spot then return nil end

    local ok,pivot = pcall(function()
        return spot:GetPivot()
    end)

    if ok and pivot then
        return pivot.Position
    end

    local part = spot:IsA("BasePart")
        and spot
        or spot:FindFirstChildWhichIsA("BasePart",true)

    return part and part.Position
end

local function getSpotHP(spot)
    if not spot then return 0,0 end

    local hp = tonumber(spot:GetAttribute("Health")) or 0
    local maxHP = tonumber(spot:GetAttribute("MaxHealth")) or 0

    return hp,maxHP
end

local function getSelectedZones()
    local result = {}

    for _,zone in ipairs(ZoneOptions) do
        if SelectedZones[zone] then
            table.insert(result,zone)
        end
    end

    return result
end

local function getCurrentZone()
    local zones = getSelectedZones()

    if #zones == 0 then return nil end

    if CurrentZoneIndex > #zones then
        CurrentZoneIndex = 1
    end

    return zones[CurrentZoneIndex]
end

local function advanceZone()
    local zones = getSelectedZones()

    if #zones == 0 then
        CurrentZoneIndex = 1
        return
    end

    CurrentZoneIndex += 1

    if CurrentZoneIndex > #zones then
        CurrentZoneIndex = 1
    end
end

local function findBrushSpot(zoneName)
    local spot = getBrushSpot(zoneName)

    if not spot then
        return nil
    end

    local hp,maxHP = getSpotHP(spot)

    if hp <= 0 or maxHP <= 0 then
        return nil
    end

    return spot
end

--========================================================
-- AUTO BRUSH CALLBACK
--========================================================

local AutoBrushBusy = false
local LastBrushAttempt = 0

local function getAutoBrushButton()
    local gui = PlayerGui:FindFirstChild("AutoBrush")
    local btn = gui and gui:FindFirstChild("AutoBrushButton")

    if btn and btn:IsA("GuiButton") then
        return btn
    end

    return nil
end

local function getAutoBrushCallback()
    if type(getconnections) ~= "function" then
        return nil
    end

    local btn = getAutoBrushButton()
    if not btn then return nil end

    local ok,connections = pcall(function()
        return getconnections(btn.Activated)
    end)

    if not ok or not connections then
        return nil
    end

    for _,connection in ipairs(connections) do
        local fn = connection.Function

        if connection.Enabled and type(fn) == "function" then
            local source = ""

            pcall(function()
                local info = debug.getinfo(fn)
                source = info and tostring(info.source) or ""
            end)

            if source:find("AutoBrushController",1,true) then
                return fn
            end
        end
    end

    return nil
end

local function readBrushState(callback)
    if not callback then return nil end

    local values

    if type(getupvalues) == "function" then
        local ok,result = pcall(getupvalues,callback)
        if ok and type(result) == "table" then
            values = result
        end
    end

    if not values and debug
        and type(debug.getupvalues) == "function" then
        local ok,result = pcall(debug.getupvalues,callback)
        if ok and type(result) == "table" then
            values = result
        end
    end

    if not values then return nil end

    if type(values[1]) == "boolean" then
        return values[1]
    end

    return nil
end

local function getAutoBrushState()
    local callback = getAutoBrushCallback()
    if not callback then return nil end

    return readBrushState(callback)
end

local function enableAutoBrush()
    if AutoBrushBusy then return false end

    local callback = getAutoBrushCallback()

    if not callback then
        Status.Text = "Status: Waiting for AutoBrush callback"
        return false
    end

    local state = readBrushState(callback)

    if state == true then
        return true
    end

    if state ~= false then
        Status.Text = "Status: Cannot read AutoBrush state"
        return false
    end

    if os.clock()-LastBrushAttempt < 0.4 then
        return false
    end

    AutoBrushBusy = true
    LastBrushAttempt = os.clock()

    local ok,err = pcall(callback)

    if not ok then
        warn("[AUTO BRUSH] Callback error:",err)
        AutoBrushBusy = false
        return false
    end

    local start = os.clock()

    repeat
        task.wait(0.1)

        if readBrushState(callback) == true then
            AutoBrushBusy = false
            print("[AUTO BRUSH] ON")
            return true
        end
    until os.clock()-start >= 2

    AutoBrushBusy = false
    return readBrushState(callback) == true
end

--========================================================
-- SAFE SPOT POSITION
--========================================================

local function getSpotCFrame(spot)
    local pos = getSpotPosition(spot)
    if not pos then return nil end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude

    local exclude = {spot}
    local character = getCharacter()

    if character then
        table.insert(exclude,character)
    end

    params.FilterDescendantsInstances = exclude

    local result = workspace:Raycast(
        pos+Vector3.new(0,35,0),
        Vector3.new(0,-120,0),
        params
    )

    local y = result and result.Position.Y+4.5 or pos.Y+7
    local root = getRoot()
    local rotation = root and root.CFrame.Rotation or CFrame.identity

    return CFrame.new(pos.X,y,pos.Z)*rotation
end

--========================================================
-- BREAK BRUSHSPOT
--========================================================

local function breakSpot(spot,zoneName)
    if BreakBusy or not AutoBreak or not spot then
        return
    end

    BreakBusy = true

    local generation = RecoveryGeneration

    local ok,err = pcall(function()
        local targetCF = getSpotCFrame(spot)

        if not targetCF then
            error("Cannot get BrushSpot position")
        end

        Status.Text = "Status: Teleporting to "..zoneName

        if not safeTeleport(targetCF) then
            error("Teleport failed")
        end

        task.wait(0.4)
        enableAutoBrush()

        local lastTeleport = 0
        local lastUpdate = 0

        while Running and AutoBreak
            and generation == RecoveryGeneration
            and spot.Parent
            and not Collecting do

            local hp,maxHP = getSpotHP(spot)

            if hp <= 0 then
                break
            end

            if os.clock()-lastUpdate >= 0.25 then
                lastUpdate = os.clock()

                TargetInfo.Text = "Target: "..zoneName.." / "..spot.Name
                HPInfo.Text = "Health: "..hp.." / "..maxHP
                Status.Text = "Status: Brushing "..zoneName.." | "..hp.." HP"
            end

            if os.clock()-lastTeleport >= 1 then
                lastTeleport = os.clock()

                local root = getRoot()
                local pos = getSpotPosition(spot)

                if root and pos and (root.Position-pos).Magnitude > 25 then
                    local cf = getSpotCFrame(spot)
                    if cf then
                        safeTeleport(cf)
                    end
                end
            end

            MainHeartbeat = os.clock()
            task.wait(0.15)
        end

        if not AutoBreak then
            Status.Text = "Status: Stopped"
        else
            Status.Text = "Status: BrushSpot finished - Next Zone"
        end
    end)

    BreakBusy = false

    if not ok then
        Status.Text = "Status: Error - "..tostring(err)
        warn("[AUTO BREAK]",err)
    end
end

--========================================================
-- AUTO BREAK LOOP
--========================================================

local function mainLoop(generation)
    while Running and Gui.Parent
        and generation == RecoveryGeneration do

        MainHeartbeat = os.clock()

        if not AutoBreak then
            task.wait(0.2)
            continue
        end

        local ok,err = pcall(function()
            local biomes = getBiomes()

            if not biomes then
                Status.Text = "Status: Waiting for Workspace.Biomes"
                task.wait(1)
                return
            end

            local zone = getCurrentZone()

            if not zone then
                Status.Text = "Status: No Zone Selected"
                task.wait(0.5)
                return
            end

            local biome = biomes:FindFirstChild(zone)

            if not biome then
                Status.Text = "Status: Zone not found - "..zone
                advanceZone()
                task.wait(0.3)
                return
            end

            local spot = findBrushSpot(zone)

            if spot then
                local hp = getSpotHP(spot)

                Status.Text = "Status: Found "..zone.." | "..hp.." HP"
                breakSpot(spot,zone)
            else
                Status.Text = "Status: No active BrushSpot in "..zone
                advanceZone()
                task.wait(0.35)
            end
        end)

        if not ok then
            Status.Text = "Status: Main Error - "..tostring(err)
            warn("[MAIN LOOP]",err)
            task.wait(0.5)
        end

        task.wait(0.15)
    end
end

--========================================================
-- AUTO BRUSH WATCHER
-- ONLY WHILE AUTO BREAK IS ON
--========================================================

task.spawn(function()
    while Running and Gui.Parent do
        task.wait(0.5)

        if not AutoBreak then
            continue
        end

        local state = getAutoBrushState()

        if state == false then
            enableAutoBrush()
        elseif state == nil then
            local callback = getAutoBrushCallback()

            if callback and readBrushState(callback) == false then
                enableAutoBrush()
            end
        end
    end
end)

--========================================================
-- BUTTON EVENTS
--========================================================

BreakButton.MouseButton1Click:Connect(function()
    AutoBreak = not AutoBreak
    CurrentZoneIndex = 1

    if AutoBreak then
        BreakButton.Text = "AUTO BREAK: ON"
        BreakButton.BackgroundColor3 = Color3.fromRGB(35,90,48)
        Status.Text = "Status: Starting Auto Brush"

        task.spawn(function()
            task.wait(0.1)

            if Running and AutoBreak then
                enableAutoBrush()
            end
        end)

        RecoveryGeneration += 1
        task.spawn(mainLoop,RecoveryGeneration)
    else
        BreakButton.Text = "AUTO BREAK: OFF"
        BreakButton.BackgroundColor3 = Color3.fromRGB(90,35,35)
        Status.Text = "Status: Stopped"
        TargetInfo.Text = "Target: None"
        HPInfo.Text = "Health: --"
    end
end)

Close.MouseButton1Click:Connect(function()
    Running = false
    AutoBreak = false
    RecoveryGeneration += 1
    Gui:Destroy()
end)

--========================================================
-- WATCHDOG
--========================================================

task.spawn(function()
    while Running and Gui.Parent do
        task.wait(3)

        if AutoBreak and os.clock()-MainHeartbeat > 20 then
            RecoveryGeneration += 1
            BreakBusy = false
            MainHeartbeat = os.clock()

            Status.Text = "Status: Recovery - Restarting"
            task.spawn(mainLoop,RecoveryGeneration)
        end
    end
end)

--========================================================
-- START
--========================================================

print("========================================")
print("BRUSH AND STEAL AN EGG - AUTO BREAK FIX 11")
print("Biomes:",workspace:FindFirstChild("Biomes"))
print("AutoBrush Button:",getAutoBrushButton())
print("AutoBrush Callback:",getAutoBrushCallback())
print("Zones:",#ZoneOptions)
print("Auto Collect: DISABLED FOR NOW")
print("========================================")
