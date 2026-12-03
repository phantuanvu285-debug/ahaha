--========================================================
-- BRUSH AND STEAL AN EGG - FIX 12.1 FULL
-- BASE: FIX 12
-- AUTO COLLECT: WORKSPACE.GROUNDANIMALS
-- PICKUP: PICKUPPROMPT
-- FILTER: RARITY + MINIMUM INCOME
-- PRIORITY: HIGHEST INCOME FIRST
-- AUTO BREAK PAUSES DURING COLLECTION
-- AUTO EQUIP TOOTHBRUSH ONLY
-- AUTO BREAK: HP 0 -> NEXT ZONE IMMEDIATELY
-- AUTO BRUSH: REAL GAME CALLBACK + AUTO RE-ENABLE
-- AUTO EQUIP BEST / CONFIG PRESERVED
--========================================================

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

local Running = true
local AutoBreak = false
local AutoCollect = false
local AutoEquipBest = false

local BreakBusy = false
local Collecting = false
local CollectRequest = nil
local AutoEquipBusy = false
local LastAutoEquip = 0

local AutoBrushBusy = false
local LastAutoBrushAttempt = 0
local BrushEquipBusy = false

local RecoveryGeneration = 0
local MainHeartbeat = os.clock()
local CurrentZoneIndex = 1

local SelectedZones = {}
local SelectedBreakZones = {}
local SelectedRarities = {}

local ConfigFile = "AlexandriaGeode_Config.json"
local BrushToolName = "Toothbrush"

local HOME_CFRAME =
    CFrame.new(2.518435, 2.998025, 24.735899)
    * CFrame.Angles(0, 1.867625, 0)

local ZoneOptions = {
    "GreenFields", "WetLands", "WildWoods", "SandLands",
    "FrozenLands", "LavaLands", "OceanDepths", "AncientLands",
    "CosmicLands", "CherryBlossom", "Enchanted Mushroom Forest",
    "Stormpeak Highlands", "Lost Jungle Temple",
    "Celestial Sky Citadel"
}

local BreakZoneOptions = {
    "Forest", "Farm", "Beach", "Jungle", "Snowy Peaks",
    "Haunted Swamp", "Magma Rift", "Sky Islands", "Neon City",
    "Cosmos", "Dog Park", "Bug Garden", "Misty Woods",
    "Lagoon", "Coral Reef", "Limited"
}

local RarityOptions = {
    "Common", "UnCommon", "Rare", "Epic", "Legendary",
    "Mythic", "Cosmic", "Secret", "Eternal"
}

for _,v in ipairs(ZoneOptions) do
    SelectedZones[v] = true
end

for _,v in ipairs(BreakZoneOptions) do
    SelectedBreakZones[v] = true
end

for _,v in ipairs(RarityOptions) do
    SelectedRarities[v] = true
end

local MinimumRate = 0

--========================================================
-- CONFIG
--========================================================

local function saveConfig()
    if type(writefile) ~= "function" then return end

    pcall(function()
        writefile(ConfigFile,HttpService:JSONEncode({
            AutoBreak = AutoBreak,
            AutoCollect = AutoCollect,
            AutoEquipBest = AutoEquipBest,
            SelectedZones = SelectedZones,
            SelectedBreakZones = SelectedBreakZones,
            SelectedRarities = SelectedRarities,
            MinimumRate = MinimumRate
        }))
    end)
end

local function loadConfig()
    if type(isfile) ~= "function"
        or type(readfile) ~= "function"
        or not isfile(ConfigFile) then
        return
    end

    local ok,data = pcall(function()
        return HttpService:JSONDecode(readfile(ConfigFile))
    end)

    if not ok or type(data) ~= "table" then return end

    for _,v in ipairs(ZoneOptions) do
        if type(data.SelectedZones) == "table"
            and data.SelectedZones[v] ~= nil then
            SelectedZones[v] = data.SelectedZones[v] == true
        end
    end

    for _,v in ipairs(BreakZoneOptions) do
        if type(data.SelectedBreakZones) == "table"
            and data.SelectedBreakZones[v] ~= nil then
            SelectedBreakZones[v] =
                data.SelectedBreakZones[v] == true
        end
    end

    for _,v in ipairs(RarityOptions) do
        if type(data.SelectedRarities) == "table"
            and data.SelectedRarities[v] ~= nil then
            SelectedRarities[v] =
                data.SelectedRarities[v] == true
        end
    end

    AutoBreak = data.AutoBreak == true
    AutoCollect = data.AutoCollect == true
    AutoEquipBest = data.AutoEquipBest == true
    MinimumRate = tonumber(data.MinimumRate) or 0
end

loadConfig()

--========================================================
-- GUI
--========================================================

local old = PlayerGui:FindFirstChild("AlexandriaFarm")
if old then old:Destroy() end

local Gui = Instance.new("ScreenGui")
Gui.Name = "AlexandriaFarm"
Gui.ResetOnSpawn = false
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.Parent = PlayerGui

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.fromOffset(810,525)
Main.Position = UDim2.new(0.5,-405,0.5,-262)
Main.BackgroundColor3 = Color3.fromRGB(15,15,17)
Main.BorderSizePixel = 0
Main.Parent = Gui

local function corner(obj,r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0,r or 6)
    c.Parent = obj
end

local function outline(obj)
    local s = Instance.new("UIStroke")
    s.Color = Color3.fromRGB(45,45,50)
    s.Thickness = 1
    s.Parent = obj
end

local function label(parent,txt,size,pos,textSize,color)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Text = txt
    l.Size = size
    l.Position = pos
    l.Font = Enum.Font.GothamBold
    l.TextSize = textSize or 12
    l.TextColor3 = color or Color3.fromRGB(225,225,230)
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = parent
    return l
end

local function button(parent,txt,size,pos)
    local b = Instance.new("TextButton")
    b.Size = size
    b.Position = pos
    b.BackgroundColor3 = Color3.fromRGB(27,27,30)
    b.BorderSizePixel = 0
    b.Text = txt
    b.TextColor3 = Color3.fromRGB(225,225,230)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 12
    b.Parent = parent
    corner(b,5)
    return b
end

local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0,200,1,0)
Sidebar.BackgroundColor3 = Color3.fromRGB(17,17,19)
Sidebar.BorderSizePixel = 0
Sidebar.Parent = Main
corner(Sidebar,8)

label(Sidebar,"Λ  Alexandria",
    UDim2.new(1,-20,0,35),UDim2.fromOffset(18,8),14)

local Search = Instance.new("TextBox")
Search.Size = UDim2.new(1,-25,0,32)
Search.Position = UDim2.fromOffset(12,58)
Search.BackgroundColor3 = Color3.fromRGB(24,24,27)
Search.BorderSizePixel = 0
Search.PlaceholderText = "⌕  Search"
Search.Text = ""
Search.TextColor3 = Color3.new(1,1,1)
Search.PlaceholderColor3 = Color3.fromRGB(125,125,130)
Search.Font = Enum.Font.GothamBold
Search.TextSize = 12
Search.Parent = Sidebar
corner(Search,6)

local Content = Instance.new("Frame")
Content.Position = UDim2.fromOffset(201,0)
Content.Size = UDim2.new(1,-201,1,0)
Content.BackgroundTransparency = 1
Content.Parent = Main

local FarmPage = Instance.new("Frame")
FarmPage.Size = UDim2.new(1,0,1,0)
FarmPage.BackgroundTransparency = 1
FarmPage.Parent = Content

local SettingsPage = Instance.new("Frame")
SettingsPage.Size = UDim2.new(1,0,1,0)
SettingsPage.BackgroundTransparency = 1
SettingsPage.Visible = false
SettingsPage.Parent = Content

local function panel(parent,title,pos,size)
    local p = Instance.new("Frame")
    p.Position = pos
    p.Size = size
    p.BackgroundColor3 = Color3.fromRGB(17,17,19)
    p.BorderSizePixel = 0
    p.Parent = parent
    corner(p,8)
    outline(p)

    local h = button(p,title.."                         ⌃",
        UDim2.new(1,0,0,31),UDim2.fromOffset(0,0))
    h.TextXAlignment = Enum.TextXAlignment.Left

    return p,h
end

local function makeToggle(parent,txt,y)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1,-20,0,25)
    b.Position = UDim2.fromOffset(10,y)
    b.BackgroundTransparency = 1
    b.Text = ""
    b.Parent = parent

    local box = Instance.new("Frame")
    box.Size = UDim2.fromOffset(15,15)
    box.Position = UDim2.fromOffset(0,5)
    box.BackgroundColor3 = Color3.fromRGB(17,17,19)
    box.Parent = b
    corner(box,3)

    local edge = Instance.new("UIStroke")
    edge.Color = Color3.fromRGB(150,150,155)
    edge.Parent = box

    label(b,txt,UDim2.new(1,-24,1,0),
        UDim2.fromOffset(24,0),12)

    local function set(value)
        box.BackgroundColor3 = value
            and Color3.fromRGB(245,245,245)
            or Color3.fromRGB(17,17,19)
    end

    return b,set
end

local MenuFarm = button(Sidebar,"⚒   Farm",
    UDim2.new(1,-22,0,30),UDim2.fromOffset(11,105))
MenuFarm.BackgroundColor3 = Color3.fromRGB(29,29,33)
MenuFarm.TextXAlignment = Enum.TextXAlignment.Left

local MenuSettings = button(Sidebar,"⚙   Settings",
    UDim2.new(1,-22,0,30),UDim2.fromOffset(11,139))
MenuSettings.BackgroundTransparency = 1
MenuSettings.TextXAlignment = Enum.TextXAlignment.Left

label(Sidebar,"◯  Discord",
    UDim2.new(1,-20,0,25),UDim2.fromOffset(24,425),12)

label(Sidebar,"👤   noend285",
    UDim2.new(1,-20,0,22),UDim2.fromOffset(22,475),12)

local Top = button(Content,"▢     Farm                         ﹀",
    UDim2.fromOffset(210,36),UDim2.fromOffset(13,15))
Top.TextXAlignment = Enum.TextXAlignment.Left

label(Content,"Farm",
    UDim2.fromOffset(200,22),UDim2.fromOffset(14,57),12)

MenuFarm.MouseButton1Click:Connect(function()
    FarmPage.Visible = true
    SettingsPage.Visible = false
    Top.Text = "▢     Farm                         ﹀"
end)

MenuSettings.MouseButton1Click:Connect(function()
    FarmPage.Visible = false
    SettingsPage.Visible = true
    Top.Text = "⚙     Settings                    ﹀"
end)

--========================================================
-- STATUS
--========================================================

local StatusPanel,StatusHeader = panel(FarmPage,"⌁  Status",
    UDim2.fromOffset(13,88),UDim2.fromOffset(283,32))

local StatusText = label(StatusPanel,"Status: Stopped",
    UDim2.new(1,-20,0,25),UDim2.fromOffset(12,36),11,
    Color3.fromRGB(170,170,175))

StatusText.Visible = false
local StatusOpen = false

StatusHeader.MouseButton1Click:Connect(function()
    StatusOpen = not StatusOpen
    StatusPanel.Size = UDim2.fromOffset(283,StatusOpen and 68 or 32)
    StatusText.Visible = StatusOpen
end)

local function setStatus(txt)
    if StatusText and StatusText.Parent then
        StatusText.Text = "Status: "..tostring(txt)
    end
end

--========================================================
-- AUTO BREAK PANEL
--========================================================

local BreakPanel = panel(FarmPage,"⚒  Auto Break",
    UDim2.fromOffset(13,128),UDim2.fromOffset(283,190))

local BreakButton,SetBreakVisual =
    makeToggle(BreakPanel,"Auto Break",39)

label(BreakPanel,"Zones",UDim2.new(1,-20,0,18),
    UDim2.fromOffset(12,70),11)

local ZoneDisplay = button(BreakPanel,"All Zones Selected     ﹀",
    UDim2.new(1,-20,0,25),UDim2.fromOffset(10,90))
ZoneDisplay.TextXAlignment = Enum.TextXAlignment.Left

local ZoneList = Instance.new("ScrollingFrame")
ZoneList.Size = UDim2.fromOffset(263,180)
ZoneList.BackgroundColor3 = Color3.fromRGB(23,23,26)
ZoneList.BorderSizePixel = 0
ZoneList.ScrollBarThickness = 5
ZoneList.Visible = false
ZoneList.ZIndex = 50
ZoneList.Parent = Main
corner(ZoneList,5)
outline(ZoneList)

local ZoneLayout = Instance.new("UIListLayout")
ZoneLayout.Padding = UDim.new(0,2)
ZoneLayout.Parent = ZoneList

local function refreshZoneText()
    local selected = {}

    for _,z in ipairs(BreakZoneOptions) do
        if SelectedBreakZones[z] then
            table.insert(selected,z)
        end
    end

    ZoneDisplay.Text = #selected == #BreakZoneOptions
        and "All Zones Selected     ﹀"
        or (#selected == 0 and "No Zone Selected     ﹀"
        or tostring(#selected).." Zones Selected     ﹀")
end

for i,zone in ipairs(BreakZoneOptions) do
    local zbtn = button(ZoneList,
        (SelectedBreakZones[zone] and "■  " or "□  ")..zone,
        UDim2.new(1,-8,0,26),UDim2.fromOffset(4,0))

    zbtn.LayoutOrder = i
    zbtn.ZIndex = 51
    zbtn.TextXAlignment = Enum.TextXAlignment.Left

    zbtn.MouseButton1Click:Connect(function()
        SelectedBreakZones[zone] = not SelectedBreakZones[zone]
        zbtn.Text = (SelectedBreakZones[zone] and "■  " or "□  ")..zone
        CurrentZoneIndex = 1
        refreshZoneText()
        saveConfig()
    end)
end

ZoneList.CanvasSize = UDim2.fromOffset(0,#BreakZoneOptions*28)

ZoneDisplay.MouseButton1Click:Connect(function()
    local open = not ZoneList.Visible
    ZoneList.Visible = open

    if open then
        local a = ZoneDisplay.AbsolutePosition
        local m = Main.AbsolutePosition
        ZoneList.Position = UDim2.fromOffset(
            a.X-m.X,a.Y-m.Y+ZoneDisplay.AbsoluteSize.Y+3)
    end
end)

refreshZoneText()

label(BreakPanel,"Priority: Highest HP  >  Nearest",
    UDim2.new(1,-20,0,17),UDim2.fromOffset(12,151),9,
    Color3.fromRGB(145,145,150))

--========================================================
-- AUTO EQUIP BEST PANEL
--========================================================

local AutoEquipPanel = panel(FarmPage,"✦  Auto Equip Best",
    UDim2.fromOffset(13,330),UDim2.fromOffset(283,70))

local AutoEquipButton,SetAutoEquipVisual =
    makeToggle(AutoEquipPanel,"Automatically equip best pets",37)

--========================================================
-- AUTO COLLECT PANEL
--========================================================

local CollectPanel = panel(FarmPage,"✦  Auto Collect",
    UDim2.fromOffset(307,88),UDim2.fromOffset(283,270))

local CollectButton,SetCollectVisual =
    makeToggle(CollectPanel,"Auto Collect",37)

label(CollectPanel,"Minimum Income ($/s)",
    UDim2.new(1,-20,0,18),UDim2.fromOffset(12,65),10)

local RateBox = Instance.new("TextBox")
RateBox.Size = UDim2.fromOffset(255,27)
RateBox.Position = UDim2.fromOffset(12,85)
RateBox.BackgroundColor3 = Color3.fromRGB(26,26,30)
RateBox.BorderSizePixel = 0
RateBox.TextColor3 = Color3.new(1,1,1)
RateBox.PlaceholderText = "Example: 100K / 1M / 1T"
RateBox.PlaceholderColor3 = Color3.fromRGB(130,130,135)
RateBox.Text = tostring(MinimumRate)
RateBox.Font = Enum.Font.Gotham
RateBox.TextSize = 11
RateBox.ClearTextOnFocus = false
RateBox.Parent = CollectPanel
corner(RateBox,5)

label(CollectPanel,"Select Rarity",
    UDim2.new(1,-20,0,18),UDim2.fromOffset(12,119),10)

local RarityButtons = {}

local function refreshRarityButtons()
    for rarity,b in pairs(RarityButtons) do
        b.Text = (SelectedRarities[rarity] and "■ " or "□ ")..rarity
        b.BackgroundColor3 = SelectedRarities[rarity]
            and Color3.fromRGB(48,65,53)
            or Color3.fromRGB(27,27,30)
    end
end

for i,rarity in ipairs(RarityOptions) do
    local col = (i-1)%3
    local row = math.floor((i-1)/3)

    local b = button(CollectPanel,"",
        UDim2.fromOffset(82,25),
        UDim2.fromOffset(10+col*87,141+row*29))

    b.TextSize = 9
    RarityButtons[rarity] = b

    b.MouseButton1Click:Connect(function()
        SelectedRarities[rarity] = not SelectedRarities[rarity]
        refreshRarityButtons()
        saveConfig()
    end)
end

refreshRarityButtons()

local CollectInfo = label(CollectPanel,"Waiting for Pet...",
    UDim2.new(1,-20,0,20),UDim2.fromOffset(12,235),9,
    Color3.fromRGB(155,190,160))

--========================================================
-- CONFIG PANEL
--========================================================

local ConfigPanel = panel(SettingsPage,"⚙  Config",
    UDim2.fromOffset(13,88),UDim2.fromOffset(283,175))

local SaveButton = button(ConfigPanel,"Save Config",
    UDim2.fromOffset(120,30),UDim2.fromOffset(12,42))

local LoadButton = button(ConfigPanel,"Load Config",
    UDim2.fromOffset(120,30),UDim2.fromOffset(148,42))

local ConfigInfo = label(ConfigPanel,
    "File: AlexandriaGeode_Config.json",
    UDim2.new(1,-24,0,18),UDim2.fromOffset(12,90),9)

--========================================================
-- DRAG WINDOW
--========================================================

local dragging = false
local dragStart
local startPos

Top.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = Main.Position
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

--========================================================
-- CHARACTER
--========================================================

local function getCharacter()
    return Player.Character
end

local function getHRP()
    local c = getCharacter()
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function clearVelocity(root)
    if not root then return end

    pcall(function()
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end)
end

local function safeTeleport(cf)
    local c = getCharacter()
    local root = getHRP()

    if not c or not root or not cf then
        return false
    end

    local ok = pcall(function()
        c:PivotTo(cf)
        clearVelocity(root)
    end)

    return ok
end

--========================================================
-- AUTO EQUIP TOOTHBRUSH ONLY
--========================================================

local function isBrushEquipped()
    local character = getCharacter()
    local tool = character and character:FindFirstChild(BrushToolName)

    return tool ~= nil and tool:IsA("Tool")
end

local function equipBrush()
    if isBrushEquipped() then
        return true
    end

    if BrushEquipBusy then
        return false
    end

    BrushEquipBusy = true

    local ok,result = pcall(function()
        local character = getCharacter()
        local backpack = Player:FindFirstChildOfClass("Backpack")
        local humanoid = character
            and character:FindFirstChildOfClass("Humanoid")

        if not humanoid then
            return false
        end

        local tool = backpack and backpack:FindFirstChild(BrushToolName)

        if not tool or not tool:IsA("Tool") then
            warn("[AUTO BRUSH] Không tìm thấy Toothbrush")
            return false
        end

        humanoid:EquipTool(tool)

        local start = os.clock()

        repeat
            task.wait(0.05)

            if isBrushEquipped() then
                return true
            end
        until os.clock()-start >= 2

        return isBrushEquipped()
    end)

    BrushEquipBusy = false

    if not ok then
        warn("[AUTO BRUSH] Equip error:",result)
        return false
    end

    return result == true
end

--========================================================
-- BIOMES / BRUSHSPOT
--========================================================

local function getBiomesFolder()
    return workspace:FindFirstChild("Biomes")
end

local function getBiome(zoneName)
    local biomes = getBiomesFolder()
    return biomes and biomes:FindFirstChild(zoneName)
end

local function getBrushSpot(zoneName)
    local biome = getBiome(zoneName)
    if not biome then return nil end

    local spots = biome:FindFirstChild("Spots")
    if not spots then return nil end

    return spots:FindFirstChild("BrushSpot")
end

local function getBrushSpotPosition(spot)
    if not spot then return nil end

    local ok,cf = pcall(function()
        return spot:GetPivot()
    end)

    if ok and cf then
        return cf.Position
    end

    local part = spot:IsA("BasePart")
        and spot
        or spot:FindFirstChildWhichIsA("BasePart",true)

    return part and part.Position
end

local function getBrushSpotHealth(spot)
    if not spot then return 0,0 end

    local hp = tonumber(spot:GetAttribute("Health")) or 0
    local maxHP = tonumber(spot:GetAttribute("MaxHealth")) or 0

    return hp,maxHP
end

local function getSelectedBreakZoneList()
    local list = {}

    for _,zone in ipairs(BreakZoneOptions) do
        if SelectedBreakZones[zone] then
            table.insert(list,zone)
        end
    end

    return list
end

local function getCurrentBreakZone()
    local list = getSelectedBreakZoneList()

    if #list == 0 then return nil end

    if CurrentZoneIndex > #list then
        CurrentZoneIndex = 1
    end

    return list[CurrentZoneIndex]
end

local function advanceBreakZone()
    local list = getSelectedBreakZoneList()

    if #list == 0 then
        CurrentZoneIndex = 1
        return
    end

    CurrentZoneIndex += 1

    if CurrentZoneIndex > #list then
        CurrentZoneIndex = 1
    end
end

local function findBrushSpot(zoneName)
    local spot = getBrushSpot(zoneName)
    if not spot then return nil end

    local hp,maxHP = getBrushSpotHealth(spot)

    if hp <= 0 or maxHP <= 0 then
        return nil
    end

    return spot
end

local function getSafeBrushSpotCFrame(spot)
    if not spot or not spot.Parent then
        return nil
    end

    local pos = getBrushSpotPosition(spot)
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
    local root = getHRP()
    local rotation = root and root.CFrame.Rotation or CFrame.identity

    return CFrame.new(pos.X,y,pos.Z)*rotation
end

--========================================================
-- AUTO BRUSH - REAL GAME CALLBACK
--========================================================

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

local function readAutoBrushState(callback)
    if not callback then return nil end

    local upvalues = nil

    if type(getupvalues) == "function" then
        local ok,result = pcall(getupvalues,callback)

        if ok and type(result) == "table" then
            upvalues = result
        end
    end

    if not upvalues and debug
        and type(debug.getupvalues) == "function" then
        local ok,result = pcall(debug.getupvalues,callback)

        if ok and type(result) == "table" then
            upvalues = result
        end
    end

    if not upvalues then return nil end

    if type(upvalues[1]) == "boolean" then
        return upvalues[1]
    end

    return nil
end

local function getAutoBrushState()
    local callback = getAutoBrushCallback()
    if not callback then return nil end

    return readAutoBrushState(callback)
end

local function enableAutoBrush()
    if AutoBrushBusy then return false end

    local callback = getAutoBrushCallback()

    if not callback then
        warn("[AUTO BRUSH] Original callback not found")
        return false
    end

    local state = readAutoBrushState(callback)

    if state == true then
        return true
    end

    if state ~= false then
        return false
    end

    if os.clock()-LastAutoBrushAttempt < 0.4 then
        return false
    end

    AutoBrushBusy = true
    LastAutoBrushAttempt = os.clock()

    local ok,err = pcall(callback)

    if not ok then
        warn("[AUTO BRUSH] Callback error:",err)
        AutoBrushBusy = false
        return false
    end

    local start = os.clock()

    repeat
        task.wait(0.1)

        if readAutoBrushState(callback) == true then
            AutoBrushBusy = false
            print("[AUTO BRUSH] Successfully enabled")
            return true
        end
    until os.clock()-start >= 2

    AutoBrushBusy = false
    warn("[AUTO BRUSH] Callback called but state is not ON")

    return readAutoBrushState(callback) == true
end

--========================================================
-- AUTO EQUIP BEST - REAL GAME HANDLER
--========================================================

local function getEquipBestButton()
    local main = PlayerGui:FindFirstChild("Main")
    local frames = main and main:FindFirstChild("Frames")
    local equipFrame = frames and frames:FindFirstChild("EquipAnimals")
    local actionFrame = equipFrame
        and equipFrame:FindFirstChild("EquipBest/UnEquipAll")
    local bestFrame = actionFrame
        and actionFrame:FindFirstChild("EquipBest")

    return bestFrame and bestFrame:FindFirstChild("TextButton")
end

local function equipBestPets(force)
    if not AutoEquipBest and not force then
        return false
    end

    if AutoEquipBusy or os.clock()-LastAutoEquip < 2 then
        return false
    end

    if type(getconnections) ~= "function" then
        return false
    end

    local btn = getEquipBestButton()

    if not btn or not btn:IsA("GuiButton") then
        return false
    end

    local ok,connections = pcall(function()
        return getconnections(btn.Activated)
    end)

    if not ok or not connections then
        return false
    end

    AutoEquipBusy = true
    LastAutoEquip = os.clock()

    local callSuccess = false
    local callError = nil

    for _,connection in ipairs(connections) do
        local fn = connection.Function

        if connection.Enabled and type(fn) == "function" then
            callSuccess,callError = pcall(fn)
            break
        end
    end

    task.wait(0.6)

    local equippedCount = 0

    pcall(function()
        local equipFrame = PlayerGui.Main.Frames.EquipAnimals
        local list = equipFrame.EquippedIAnimals

        for _,obj in ipairs(list:GetChildren()) do
            if obj:IsA("Frame") and obj.Name ~= "UIListLayout" then
                equippedCount += 1
            end
        end
    end)

    AutoEquipBusy = false

    if callSuccess then
        CollectInfo.Text = "Auto Equip Best: "..equippedCount.." pets"
        return true
    end

    warn("[AUTO EQUIP] Failed:",callError or "Handler not found")
    CollectInfo.Text = "Auto Equip Best failed"

    return false
end

--========================================================
-- BREAK BRUSHSPOT
--========================================================

local function breakBrushSpot(spot,zoneName)
    if BreakBusy or Collecting or CollectRequest
        or not spot or not spot.Parent or not AutoBreak then
        return false
    end

    BreakBusy = true

    local generation = RecoveryGeneration
    local destroyed = false

    local ok,err = pcall(function()
        if not equipBrush() then
            setStatus("Waiting for Toothbrush")
            return
        end

        local targetCF = getSafeBrushSpotCFrame(spot)

        setStatus("Teleporting to "..zoneName)

        if not targetCF then
            error("Cannot get BrushSpot position")
        end

        if not safeTeleport(targetCF) then
            error("Teleport failed")
        end

        task.wait(0.35)

        equipBrush()
        enableAutoBrush()

        local lastTeleport = 0
        local lastUpdate = 0

        while Running and AutoBreak
            and generation == RecoveryGeneration
            and not CollectRequest
            and not Collecting do

            local hp,maxHP = getBrushSpotHealth(spot)

            if not spot.Parent or hp <= 0 then
                destroyed = true
                setStatus("Destroyed "..zoneName.." - Next Target")
                break
            end

            if not isBrushEquipped() then
                equipBrush()
                enableAutoBrush()
            end

            if os.clock()-lastUpdate > 0.25 then
                lastUpdate = os.clock()
                setStatus("Brushing "..zoneName.." | HP: "..hp.."/"..maxHP)
            end

            if os.clock()-lastTeleport > 1 then
                lastTeleport = os.clock()

                local root = getHRP()
                local pos = getBrushSpotPosition(spot)

                if root and pos and (root.Position-pos).Magnitude > 25 then
                    local cf = getSafeBrushSpotCFrame(spot)

                    if cf then
                        safeTeleport(cf)
                    end
                end
            end

            if getAutoBrushState() == false then
                enableAutoBrush()
            end

            MainHeartbeat = os.clock()
            task.wait(0.15)
        end

        local finalHP = tonumber(spot:GetAttribute("Health")) or 0

        if not spot.Parent or finalHP <= 0 then
            destroyed = true
            setStatus("BrushSpot finished - Next Target")
        elseif CollectRequest or Collecting then
            setStatus("Pet detected - Pausing Auto Break")
        end
    end)

    BreakBusy = false

    if not ok then
        setStatus("Break Error: "..tostring(err))
        warn("[AUTO BREAK]",err)
    end

    return destroyed
end

--========================================================
-- AUTO COLLECT - GROUND ANIMALS
--========================================================

local function getAreaAnimals()
    return workspace:FindFirstChild("GroundAnimals")
end

local function findAnimalLabel(model,labelName)
    if not model then return nil end

    local labelPoint = model:FindFirstChild("LabelPoint",true)
    if not labelPoint then return nil end

    local labelFrame = labelPoint:FindFirstChild("Label",true)
    if not labelFrame then
        labelFrame = labelPoint
    end

    local item = labelFrame:FindFirstChild(labelName,true)

    if item and (item:IsA("TextLabel") or item:IsA("TextButton")) then
        return item.Text
    end

    return nil
end

local function getAnimalPrompt(model)
    if not model then return nil end

    for _,obj in ipairs(model:GetDescendants()) do
        if obj:IsA("ProximityPrompt")
            and obj.Name == "PickupPrompt" then
            return obj
        end
    end

    return nil
end

local function getAnimalTargetPosition(model,prompt)
    if prompt and prompt.Parent then
        local current = prompt.Parent

        while current and current ~= model do
            if current:IsA("BasePart") then
                return current.Position
            end

            current = current.Parent
        end
    end

    local ok,pivot = pcall(function()
        return model:GetPivot()
    end)

    if ok and pivot then
        return pivot.Position
    end

    local part = model:FindFirstChildWhichIsA("BasePart",true)
    return part and part.Position
end

local function parseRate(text)
    if not text then return 0 end

    local s = tostring(text):upper()
    s = s:gsub("%$","")
    s = s:gsub(",","")
    s = s:gsub("/S","")
    s = s:gsub("%s+","")

    local number,suffix = s:match("([%d%.]+)([%a]*)")
    number = tonumber(number)

    if not number then return 0 end

    local multipliers = {
        K=1e3,
        M=1e6,
        B=1e9,
        T=1e12,
        QA=1e15,
        Q=1e15,
        QD=1e15,
        QI=1e18
    }

    return number*(multipliers[suffix or ""] or 1)
end

local function rarityMatches(rarity)
    if not rarity then return false end

    local normalized = tostring(rarity):lower()

    for _,name in ipairs(RarityOptions) do
        if name:lower() == normalized then
            return SelectedRarities[name] == true
        end
    end

    return false
end

local function getEligiblePets()
    local folder = getAreaAnimals()
    if not folder then return {} end

    local pets = {}

    for _,pet in ipairs(folder:GetChildren()) do
        if pet:IsA("Model") then
            local prompt = getAnimalPrompt(pet)

            if prompt and prompt.Parent then
                local rarity = findAnimalLabel(pet,"Rarity")
                local rateText = findAnimalLabel(pet,"Income")
                local rate = parseRate(rateText)

                if rarityMatches(rarity) and rate >= MinimumRate then
                    table.insert(pets,{
                        Model = pet,
                        Prompt = prompt,
                        Folder = folder,
                        Rarity = rarity,
                        Rate = rate,
                        RateText = rateText or "?",
                        TargetPosition = getAnimalTargetPosition(pet,prompt)
                    })
                end
            end
        end
    end

    return pets
end

-- Prompt.Enabled có thể đang false ở trạng thái scan.
-- Vẫn thử kích hoạt prompt, không loại pet chỉ vì Enabled=false.
local function activateStealPrompt(prompt)
    if not prompt or not prompt.Parent then
        return false
    end

    local attempted = false

    if type(fireproximityprompt) == "function" then
        local ok = pcall(function()
            fireproximityprompt(prompt,0.35)
        end)

        if ok then
            attempted = true
        end
    end

    if not attempted then
        local ok = pcall(function()
            prompt:InputHoldBegin()
            task.wait(math.max(prompt.HoldDuration,0.35))
            prompt:InputHoldEnd()
        end)

        attempted = ok
    end

    return attempted
end

local function hasCarryChanged(beforeAttributes,character)
    local names = {
        "CarriedAnimal",
        "CarryPredict",
        "HandsFull",
        "AnimalUid",
        "EggUid"
    }

    for _,name in ipairs(names) do
        local now = Player:GetAttribute(name)

        if now ~= beforeAttributes[name] and now ~= nil then
            return true
        end

        if character then
            local charValue = character:GetAttribute(name)

            if charValue ~= beforeAttributes["Character_"..name]
                and charValue ~= nil then
                return true
            end
        end
    end

    if character and character:FindFirstChild("LocalHeld",true) then
        return true
    end

    return false
end

local function collectPet(entry)
    if Collecting or not AutoCollect or BreakBusy then
        return false
    end

    if not entry then return false end

    local pet = entry.Model
    local prompt = entry.Prompt
    local folder = entry.Folder

    if not pet or not pet.Parent
        or not prompt or not prompt.Parent then
        return false
    end

    local character = getCharacter()
    local root = getHRP()

    if not character or not root then
        return false
    end

    Collecting = true
    CollectRequest = nil

    local activated = false
    local collected = false

    local beforeAttributes = {}

    local attributeNames = {
        "CarriedAnimal",
        "CarryPredict",
        "HandsFull",
        "AnimalUid",
        "EggUid"
    }

    for _,name in ipairs(attributeNames) do
        beforeAttributes[name] = Player:GetAttribute(name)
        beforeAttributes["Character_"..name] =
            character:GetAttribute(name)
    end

    local ok,err = pcall(function()
        local targetPosition = getAnimalTargetPosition(pet,prompt)

        if not targetPosition then
            error("Cannot find animal position")
        end

        local targetCF =
            CFrame.new(targetPosition+Vector3.new(0,0,3))
            * root.CFrame.Rotation

        setStatus("Moving to "..tostring(entry.Model:GetAttribute("Animal") or pet.Name))
        CollectInfo.Text =
            "Target: "..tostring(entry.Model:GetAttribute("Animal") or pet.Name)
            .." | "..entry.RateText

        safeTeleport(targetCF)
        task.wait(0.3)

        if not AutoCollect then
            return
        end

        -- Kích hoạt prompt lần đầu.
        activated = activateStealPrompt(prompt)

        local startWait = os.clock()
        local retryAt = startWait + 0.65

        repeat
            task.wait(0.1)

            if not pet:IsDescendantOf(folder) then
                collected = true
                break
            end

            if not prompt.Parent then
                collected = true
                break
            end

            if hasCarryChanged(beforeAttributes,getCharacter()) then
                collected = true
                break
            end

            -- Thử lại một lần nếu pet vẫn còn tại chỗ.
            if os.clock() >= retryAt and not collected then
                activateStealPrompt(prompt)
                retryAt = math.huge
            end

        until os.clock()-startWait >= 3
    end)

    -- Luôn đưa nhân vật về HOME sau khi thử nhặt.
    safeTeleport(HOME_CFRAME)

    if collected then
        CollectInfo.Text =
            "Collected: "..tostring(pet:GetAttribute("Animal") or pet.Name)
            .." | "..entry.RateText.." | HOME"

        setStatus("Pet Collected - Returning to Auto Break")

        if AutoEquipBest then
            task.spawn(function()
                task.wait(0.7)

                if Running and AutoEquipBest then
                    equipBestPets()
                end
            end)
        end
    else
        if not ok then
            CollectInfo.Text = "Collect error: "..tostring(err)
        elseif activated then
            CollectInfo.Text = "Pickup attempted: "..pet.Name.." | HOME"
        else
            CollectInfo.Text = "Pickup failed: "..pet.Name.." | HOME"
        end
    end

    Collecting = false
    return collected
end

--========================================================
-- GUI EVENTS
--========================================================

BreakButton.MouseButton1Click:Connect(function()
    AutoBreak = not AutoBreak
    SetBreakVisual(AutoBreak)
    CurrentZoneIndex = 1

    if AutoBreak then
        setStatus("Starting - Equipping Toothbrush")

        task.spawn(function()
            task.wait(0.1)

            if Running and AutoBreak then
                equipBrush()
                enableAutoBrush()
            end
        end)
    else
        setStatus("Stopped")
    end

    saveConfig()
end)

CollectButton.MouseButton1Click:Connect(function()
    AutoCollect = not AutoCollect
    SetCollectVisual(AutoCollect)

    if not AutoCollect then
        CollectRequest = nil
    end

    CollectInfo.Text = AutoCollect
        and "Auto Collect: ON"
        or "Auto Collect: OFF"

    saveConfig()
end)

AutoEquipButton.MouseButton1Click:Connect(function()
    AutoEquipBest = not AutoEquipBest
    SetAutoEquipVisual(AutoEquipBest)

    if AutoEquipBest then
        CollectInfo.Text = "Equipping best pets..."

        task.spawn(function()
            task.wait(0.15)

            if Running and AutoEquipBest then
                equipBestPets()
            end
        end)
    else
        CollectInfo.Text = "Auto Equip Best: OFF"
    end

    saveConfig()
end)

RateBox.FocusLost:Connect(function()
    MinimumRate = parseRate(RateBox.Text)
    RateBox.Text = tostring(MinimumRate)
    saveConfig()
end)

SaveButton.MouseButton1Click:Connect(function()
    saveConfig()
    ConfigInfo.Text = "Config saved!"
end)

LoadButton.MouseButton1Click:Connect(function()
    loadConfig()

    SetBreakVisual(AutoBreak)
    SetCollectVisual(AutoCollect)
    SetAutoEquipVisual(AutoEquipBest)

    refreshZoneText()
    refreshRarityButtons()

    RateBox.Text = tostring(MinimumRate)
    ConfigInfo.Text = "Config loaded!"

    if AutoEquipBest then
        task.spawn(function()
            task.wait(0.2)

            if Running and AutoEquipBest then
                equipBestPets()
            end
        end)
    end

    if AutoBreak then
        task.spawn(function()
            task.wait(0.2)

            if Running and AutoBreak then
                equipBrush()
                enableAutoBrush()
            end
        end)
    end
end)

--========================================================
-- MINIMIZE / CLOSE
--========================================================

local Minimize = button(Content,"—",
    UDim2.fromOffset(28,28),UDim2.new(1,-75,0,12))

local Close = button(Content,"×",
    UDim2.fromOffset(28,28),UDim2.new(1,-40,0,12))

local Restore = button(Gui,"Λ",
    UDim2.fromOffset(44,44),UDim2.new(1,-58,0,18))

Restore.Visible = false
Restore.ZIndex = 100
corner(Restore,8)

Minimize.MouseButton1Click:Connect(function()
    Main.Visible = false
    Restore.Visible = true
end)

Restore.MouseButton1Click:Connect(function()
    Main.Visible = true
    Restore.Visible = false
end)

Close.MouseButton1Click:Connect(function()
    saveConfig()

    Running = false
    AutoBreak = false
    AutoCollect = false
    AutoEquipBest = false
    CollectRequest = nil
    RecoveryGeneration += 1

    Gui:Destroy()
end)

--========================================================
-- MAIN LOOP - HP 0 -> NEXT ZONE
--========================================================

local function mainLoop(generation)
    while Running and Gui.Parent
        and generation == RecoveryGeneration do

        MainHeartbeat = os.clock()

        if not AutoBreak then
            task.wait(0.15)
            continue
        end

        if Collecting or CollectRequest then
            task.wait(0.08)
            continue
        end

        local ok,err = pcall(function()
            local biomes = getBiomesFolder()

            if not biomes then
                setStatus("Waiting for Workspace.Biomes")
                task.wait(1)
                return
            end

            local zone = getCurrentBreakZone()

            if not zone then
                setStatus("No Zone Selected")
                task.wait(0.5)
                return
            end

            local biome = biomes:FindFirstChild(zone)

            if not biome then
                setStatus("Zone not found: "..zone)
                advanceBreakZone()
                task.wait(0.3)
                return
            end

            local spots = biome:FindFirstChild("Spots")

            if not spots then
                setStatus("Waiting for Spots: "..zone)
                advanceBreakZone()
                task.wait(0.3)
                return
            end

            local brushSpot = findBrushSpot(zone)

            if brushSpot then
                local hp = getBrushSpotHealth(brushSpot)

                setStatus("Found BrushSpot in "..zone.." | "..hp.." HP")

                local destroyed = breakBrushSpot(brushSpot,zone)

                if destroyed
                    or not brushSpot.Parent
                    or (tonumber(brushSpot:GetAttribute("Health")) or 0) <= 0 then

                    setStatus("HP 0 - Moving to next zone")
                    advanceBreakZone()
                end
            else
                setStatus("No active BrushSpot in "..zone)
                advanceBreakZone()
                task.wait(0.25)
            end
        end)

        if not ok then
            setStatus("Main Error: "..tostring(err))
            warn("[MAIN LOOP]",err)
            task.wait(0.5)
        end

        task.wait(0.1)
    end
end

--========================================================
-- AUTO COLLECT LOOP - HIGHEST INCOME FIRST
--========================================================

local CollectCooldown = setmetatable({},{
    __mode = "k"
})

task.spawn(function()
    while Running and Gui.Parent do
        task.wait(0.25)

        if not AutoCollect then
            CollectRequest = nil
            continue
        end

        if CollectRequest then
            if not BreakBusy and not Collecting then
                local entry = CollectRequest

                if entry
                    and entry.Model
                    and entry.Model.Parent
                    and entry.Prompt
                    and entry.Prompt.Parent then

                    collectPet(entry)
                else
                    CollectRequest = nil
                end
            end

            continue
        end

        if Collecting then
            continue
        end

        local ok,err = pcall(function()
            local pets = getEligiblePets()

            if #pets == 0 then
                CollectInfo.Text = AutoEquipBest
                    and "Auto Equip Best: ON | No matching Pet"
                    or "No matching Pet"
                return
            end

            table.sort(pets,function(a,b)
                return a.Rate > b.Rate
            end)

            local best = nil

            for _,entry in ipairs(pets) do
                local model = entry.Model
                local last = CollectCooldown[model] or 0

                if os.clock()-last > 4 then
                    best = entry
                    break
                end
            end

            if best then
                CollectCooldown[best.Model] = os.clock()
                CollectRequest = best

                CollectInfo.Text =
                    "Pet Priority: "
                    ..tostring(best.Model:GetAttribute("Animal") or best.Model.Name)
                    .." | "..best.RateText

                setStatus("Pet Found - Pausing Auto Break")
            end
        end)

        if not ok then
            CollectInfo.Text = "Scan error: "..tostring(err)
            warn("[AUTO COLLECT SCAN]",err)
        end
    end
end)

--========================================================
-- AUTO BRUSH WATCHER
--========================================================

task.spawn(function()
    while Running and Gui.Parent do
        task.wait(0.5)

        if not AutoBreak then
            continue
        end

        if not isBrushEquipped() then
            equipBrush()
        end

        local state = getAutoBrushState()

        if state == false then
            enableAutoBrush()
        elseif state == nil then
            local callback = getAutoBrushCallback()

            if callback then
                local current = readAutoBrushState(callback)

                if current == false then
                    enableAutoBrush()
                end
            end
        end
    end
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

            setStatus("Recovery - Restarting")
            task.spawn(mainLoop,RecoveryGeneration)
        end
    end
end)

--========================================================
-- START
--========================================================

SetBreakVisual(AutoBreak)
SetCollectVisual(AutoCollect)
SetAutoEquipVisual(AutoEquipBest)

refreshZoneText()
refreshRarityButtons()

RateBox.Text = tostring(MinimumRate)

print("========== BRUSH AND STEAL AN EGG FIX 12.1 ==========")
print("Ground Animals:",workspace:FindFirstChild("GroundAnimals"))
print("Auto Break Zones:",#BreakZoneOptions)
print("Brush Tool:",BrushToolName)
print("Auto Break: HP 0 -> NEXT ZONE")
print("Auto Brush: REAL GAME CALLBACK + AUTO RE-ENABLE")
print("Auto Collect: GROUND ANIMALS / PICKUP PROMPT")
print("Auto Collect Filter: RARITY + MINIMUM INCOME")
print("Auto Collect Priority: HIGHEST INCOME FIRST")
print("Auto Equip Best: REAL GAME BUTTON HANDLER")
print("Home:",HOME_CFRAME)
print("===================================================")

task.spawn(mainLoop,RecoveryGeneration)

if AutoEquipBest then
    task.spawn(function()
        task.wait(1)

        if Running and AutoEquipBest then
            equipBestPets()
        end
    end)
end

if AutoBreak then
    task.spawn(function()
        task.wait(0.5)

        if Running and AutoBreak then
            equipBrush()
            enableAutoBrush()
        end
    end)
end

--========================================================
-- QUEUE TELEPORT
--========================================================

local AUTO_EXECUTE_URL =
    "https://raw.githubusercontent.com/phantuanvu285-debug/ahaha/refs/heads/main/hero"

local QueueTeleport = queue_on_teleport or queueonteleport

if type(QueueTeleport) == "function" then
    pcall(function()
        QueueTeleport(
            'loadstring(game:HttpGet("' .. AUTO_EXECUTE_URL .. '"))()'
        )
    end)
end
