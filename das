--==================================================
-- AUTO STOMP AN EGG + AUTO COLLECT
-- UI 2 COT + SETTINGS AUTO CONFIG
-- AUTO SAVE / AUTO LOAD JSON
-- INCOME FILTER + RETRY PET BI ROI
-- AUTO EQUIP BEST
-- AUTO FARM KEEP ALIVE
-- AUTO GAME AUTO STOMP SYNC
-- EGG FILTER + PRIORITY LIMITED > OMEGA
--==================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")

--==================================================
-- AUTO EXECUTE ON SERVER HOP (DELTA)
--==================================================

local AUTO_EXECUTE_URL = "https://raw.githubusercontent.com/phantuanvu285-debug/ahaha/refs/heads/main/das"

local QueueTeleport = queue_on_teleport or queueonteleport

if type(QueueTeleport) == "function" then
pcall(function()
QueueTeleport(
'loadstring(game:HttpGet("' .. AUTO_EXECUTE_URL .. '"))()'
)
end)
end

--==================================================

local Player = Players.LocalPlayer
local Eggs = workspace:WaitForChild("Eggs")

local Remotes = ReplicatedStorage:WaitForChild("StompRemotes")
local StompRemote = Remotes:WaitForChild("Stomp")
local PickupRemote = Remotes:WaitForChild("Pickup")
local DropRemote = Remotes:WaitForChild("Drop")

local ShopRemotes = ReplicatedStorage:WaitForChild("ShopRemotes")
local AskRemote = ShopRemotes:WaitForChild("Ask")

--==================================================
-- GAME AUTO STOMP BUTTON
-- ON = FRAME XANH
-- OFF = FRAME DO
--==================================================

local function getGameAutoStompButton()
local playerGui = Player:FindFirstChild("PlayerGui")
if not playerGui then
return nil
end

local hud = playerGui:FindFirstChild("StompHUD")
if not hud then
return nil
end

local button = hud:FindFirstChild("AutoStomp")
if button and button:IsA("GuiButton") then
return button
end

return nil

end

local function getGameAutoStompState()
local button = getGameAutoStompButton()
if not button then
return nil
end

local frame = nil

for _, child in ipairs(button:GetChildren()) do
if child:IsA("Frame") and child.Name == "Frame" then
frame = child
break
end
end

if not frame then
return nil
end

local color = frame.BackgroundColor3

if color.G > color.R then
return true
end

if color.R > color.G then
return false
end

return nil

end

local GameAutoStompBusy = false

local function setGameAutoStomp(enabled)
if GameAutoStompBusy then
return false
end

local button = getGameAutoStompButton()

if not button then
warn("[GAME AUTO STOMP] Khong tim thay StompHUD.AutoStomp")
return false
end

local state = getGameAutoStompState()

if state == enabled then
return true
end

GameAutoStompBusy = true

local ok, err = pcall(function()
firesignal(button.Activated)
end)

if not ok then
warn("[GAME AUTO STOMP] firesignal ERROR:", err)
GameAutoStompBusy = false
return false
end

task.wait(0.25)

local newState = getGameAutoStompState()

GameAutoStompBusy = false

if newState == enabled then
print(
"[GAME AUTO STOMP]",
enabled and "ON" or "OFF"
)
return true
end

warn(
"[GAME AUTO STOMP] Khong xac nhan duoc trang thai:",
enabled and "ON" or "OFF"
)

return false

end

--==================================================
-- AUTO EQUIP BEST
--==================================================

local EquipPending = false
local EquipBusy = false
local EquipCheckDelay = 1.2

local function runEquipBest()
if EquipBusy or not EquipPending then
return false
end

EquipBusy = true
EquipPending = false

local ok, err = pcall(function()
AskRemote:InvokeServer("EquipBest", 0)
end)

if not ok then
warn("[AUTO EQUIP BEST] ERROR:", err)
EquipPending = true
else
print("[AUTO EQUIP BEST] Equip Best SUCCESS")
end

EquipBusy = false
return ok

end

--==================================================
-- CONFIG
--==================================================

local ReturnPosition = Vector3.new(368.844, 3.338, -88.659)
local Cooldown = 0.2
local CollectCooldown = 2

local Zones = {
"Forest","Beach","Desert","Snowy",
"Candy","Swamp","CoralReef","Volcano",
"CrystalCaves","NeonCity","Galaxy","TitanIsland"
}

local Rarities = {
"Common","Uncommon","Rare","Epic",
"Legendary","Mythic","Divine","Inferno",
"Secret","Celestial","Galactic","Phantom",
"Titan","Omega","Limited","Tidal"
}

local ZonePositions = {
Forest = Vector3.new(269.68, 4, -81.85),
Beach = Vector3.new(89.68, 4, -81.85),
Desert = Vector3.new(-123.32, 4, -81.85),
Snowy = Vector3.new(-363.32, 4, -81.85),
Candy = Vector3.new(-666.82, 4, -81.85),
Swamp = Vector3.new(-1042.70, 4, -81.85),
CoralReef = Vector3.new(-1441.45, 4, -81.85),
Volcano = Vector3.new(-1857.69, 4, -81.85),
CrystalCaves = Vector3.new(-2309.57, 4, -81.85),
NeonCity = Vector3.new(-2800.82, 4, -81.85),
Galaxy = Vector3.new(-3311.45, 4, -81.85),
TitanIsland = Vector3.new(-3880.82, 4, -81.85)
}

local SelectedZones = {}
for _, v in ipairs(Zones) do
SelectedZones[v] = false
end

local SelectedRarities = {}
for _, v in ipairs(Rarities) do
SelectedRarities[v] = true
end

--==================================================
-- EGG FILTER
--==================================================

local EggFilters = {
"Turkey Egg (Limited)",
"Venom Fang Egg (Omega)",
"Frost Tusk Egg",
"Lava Horn Egg",
"Other Eggs"
}

local SelectedEggs = {
["Turkey Egg (Limited)"] = true,
["Venom Fang Egg (Omega)"] = true,
["Frost Tusk Egg"] = true,
["Lava Horn Egg"] = true,
["Other Eggs"] = true
}

local FarmEnabled = false
local CollectEnabled = false
local AutoClaimEnabled = false
local PlaytimeRejoinTriggered = false
local AutoFarmKeepAlive = false
local Running = true
local CollectBusy = false

local currentTarget = nil
local currentZoneIndex = 0
local FailedPets = {}
local lastCollectTime = 0
local RetryPet = nil
local MinIncome = 0
local FarmNeedsResume = false

--==================================================
-- AUTO SAVE / AUTO LOAD CONFIG
--==================================================

local ConfigFile = "AutoStompEgg_Config.json"

local AutoSaveEnabled = true
local AutoLoadEnabled = true
local ConfigSaveQueued = false

local function saveConfig()
if type(writefile) ~= "function" then
warn("[CONFIG] SAVE FAILED: Executor khong ho tro writefile")
return false
end

local data = {
SelectedZones = SelectedZones,
SelectedRarities = SelectedRarities,
SelectedEggs = SelectedEggs,
MinIncome = MinIncome,
FarmEnabled = FarmEnabled,
CollectEnabled = CollectEnabled,
AutoSaveEnabled = AutoSaveEnabled,
AutoLoadEnabled = AutoLoadEnabled,
AutoClaimEnabled = AutoClaimEnabled
}

local ok, err = pcall(function()
local json = HttpService:JSONEncode(data)
writefile(ConfigFile, json)

if type(readfile) == "function" then    
    local saved = readfile(ConfigFile)    
    local decoded = HttpService:JSONDecode(saved)    

    if type(decoded) ~= "table" then    
        error("File JSON khong doc lai duoc")    
    end    
end

end)

if not ok then
warn("[CONFIG] SAVE ERROR:", err)
return false
end

print("[CONFIG] SAVE SUCCESS:", ConfigFile)
return true

end

local function loadConfig(force, startup)
if not force and not AutoLoadEnabled then
return false
end

if type(isfile) ~= "function"
or type(readfile) ~= "function" then
warn("[CONFIG] LOAD FAILED: Executor can isfile va readfile")
return false
end

local existsOK, exists = pcall(function()
return isfile(ConfigFile)
end)

if not existsOK or not exists then
print("[CONFIG] Chua co file config")
return false
end

local ok, data = pcall(function()
return HttpService:JSONDecode(readfile(ConfigFile))
end)

if not ok or type(data) ~= "table" then
warn("[CONFIG] File config khong hop le")
return false
end

if type(data.AutoSaveEnabled) == "boolean" then
AutoSaveEnabled = data.AutoSaveEnabled
end

if type(data.AutoLoadEnabled) == "boolean" then
AutoLoadEnabled = data.AutoLoadEnabled
end

if type(data.AutoClaimEnabled) == "boolean" then
AutoClaimEnabled = data.AutoClaimEnabled
end

if startup and not AutoLoadEnabled then
print("[CONFIG] Auto Load dang OFF - bo qua nap config")
return true
end

if type(data.SelectedZones) == "table" then
for _, zone in ipairs(Zones) do
if type(data.SelectedZones[zone]) == "boolean" then
SelectedZones[zone] = data.SelectedZones[zone]
end
end
end

if type(data.SelectedRarities) == "table" then
for _, rarity in ipairs(Rarities) do
if type(data.SelectedRarities[rarity]) == "boolean" then
SelectedRarities[rarity] = data.SelectedRarities[rarity]
end
end
end

-- LOAD EGG FILTER
if type(data.SelectedEggs) == "table" then
for _, eggName in ipairs(EggFilters) do
if type(data.SelectedEggs[eggName]) == "boolean" then
SelectedEggs[eggName] = data.SelectedEggs[eggName]
end
end
end

if type(data.MinIncome) == "number" and data.MinIncome >= 0 then
MinIncome = data.MinIncome
end

if type(data.FarmEnabled) == "boolean" then
FarmEnabled = data.FarmEnabled
end

if type(data.CollectEnabled) == "boolean" then
CollectEnabled = data.CollectEnabled
end

print("[CONFIG] LOAD SUCCESS:", ConfigFile)
print("[CONFIG] Farm:", FarmEnabled, "| Collect:", CollectEnabled)

return true

end

local function scheduleSave()
if not AutoSaveEnabled or ConfigSaveQueued then
return
end

ConfigSaveQueued = true

task.delay(0.5, function()
ConfigSaveQueued = false

if Running and AutoSaveEnabled then    
    saveConfig()    
end

end)

end

loadConfig(false, true)

--==================================================
-- PARSE INCOME
--==================================================

local function parseIncome(value)
if type(value) == "number" then
return value
end

if type(value) ~= "string" then
return nil
end

local s = value:lower()
s = s:gsub("%s+", "")
s = s:gsub("/s", "")
s = s:gsub(",", "")

local number = tonumber(s:match("[%d%.]+"))
if not number then
return nil
end

local suffix = s:match("[kmbt]")
local multiplier = 1

if suffix == "k" then
multiplier = 1e3
elseif suffix == "m" then
multiplier = 1e6
elseif suffix == "b" then
multiplier = 1e9
elseif suffix == "t" then
multiplier = 1e12
end

return number * multiplier

end

local function getPetIncome(pet)
return parseIncome(pet:GetAttribute("Income"))
end

local function setStatus(...)
end

--==================================================
-- FORCE DISABLE GAMEPLAY PAUSED
--==================================================

task.spawn(function()
while Running and task.wait() do
if not Player.Parent then
break
end

pcall(function()
Player.GameplayPaused = false
end)
end

end)

--==================================================
-- XOA GUI CU
--==================================================

pcall(function()
local old = CoreGui:FindFirstChild("AutoStompEggUI")
if old then
old:Destroy()
end
end)

--==================================================
-- GUI CHINH
--==================================================

local gui = Instance.new("ScreenGui")
gui.Name = "AutoStompEggUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = CoreGui

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.new(0,550,0,430)
main.Position = UDim2.new(0.5,-275,0.5,-215)
main.BackgroundColor3 = Color3.fromRGB(22,24,32)
main.BorderSizePixel = 0
main.Parent = gui

Instance.new("UICorner",main).CornerRadius = UDim.new(0,12)

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(65,75,100)
mainStroke.Thickness = 1
mainStroke.Parent = main

--==================================================
-- BUTTON HELPER
--==================================================

local function makeButton(parent, text, size, position, color)
local b = Instance.new("TextButton")
b.Size = size
b.Position = position
b.BackgroundColor3 = color
b.BorderSizePixel = 0
b.Text = text
b.TextColor3 = Color3.new(1,1,1)
b.Font = Enum.Font.GothamBold
b.TextSize = 12
b.AutoButtonColor = true
b.Parent = parent

Instance.new("UICorner",b).CornerRadius = UDim.new(0,7)
return b

end

--==================================================
-- TITLE BAR
--==================================================

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1,-150,0,42)
title.Position = UDim2.new(0,14,0,0)
title.BackgroundTransparency = 1
title.Text = "AUTO STOMP AN EGG"
title.TextColor3 = Color3.new(1,1,1)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = main

local settingsBtn = makeButton(
main,"SET",
UDim2.new(0,38,0,30),
UDim2.new(1,-124,0,6),
Color3.fromRGB(65,95,135)
)

local hideBtn = makeButton(
main,"−",
UDim2.new(0,30,0,30),
UDim2.new(1,-78,0,6),
Color3.fromRGB(55,65,85)
)

local closeBtn = makeButton(
main,"X",
UDim2.new(0,30,0,30),
UDim2.new(1,-40,0,6),
Color3.fromRGB(150,55,60)
)

--==================================================
-- 2 PANEL
--==================================================

local function makePanel(name, x, accent)
local panel = Instance.new("Frame")
panel.Name = name
panel.Size = UDim2.new(0,256,0,320)
panel.Position = UDim2.new(0,x,0,48)
panel.BackgroundColor3 = Color3.fromRGB(30,33,44)
panel.BorderSizePixel = 0
panel.Parent = main

Instance.new("UICorner",panel).CornerRadius = UDim.new(0,9)

local stroke = Instance.new("UIStroke")
stroke.Color = accent
stroke.Thickness = 1
stroke.Transparency = 0.35
stroke.Parent = panel

local heading = Instance.new("TextLabel")
heading.Size = UDim2.new(1,-16,0,34)
heading.Position = UDim2.new(0,8,0,3)
heading.BackgroundTransparency = 1
heading.Text = name
heading.TextColor3 = accent
heading.Font = Enum.Font.GothamBold
heading.TextSize = 14
heading.TextXAlignment = Enum.TextXAlignment.Left
heading.Parent = panel

local scroll = Instance.new("ScrollingFrame")
scroll.Name = "List"
scroll.Size = UDim2.new(1,-16,0,220)
scroll.Position = UDim2.new(0,8,0,40)
scroll.BackgroundColor3 = Color3.fromRGB(23,26,35)
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 4
scroll.ScrollBarImageColor3 = accent
scroll.CanvasSize = UDim2.new(0,0,0,0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.Parent = panel

Instance.new("UICorner",scroll).CornerRadius = UDim.new(0,7)

local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0,5)
padding.PaddingBottom = UDim.new(0,5)
padding.PaddingLeft = UDim.new(0,5)
padding.PaddingRight = UDim.new(0,5)
padding.Parent = scroll

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0,4)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = scroll

local all = makeButton(
panel,"CHỌN TẤT CẢ",
UDim2.new(0.48,0,0,29),
UDim2.new(0,8,0,269),
Color3.fromRGB(45,100,145)
)

local clear = makeButton(
panel,"BỎ CHỌN",
UDim2.new(0.48,0,0,29),
UDim2.new(0.52,0,0,269),
Color3.fromRGB(105,60,65)
)

return panel, scroll, all, clear

end

local farmPanel, zoneScroll, zoneAll, zoneClear =
makePanel("AUTO FARM - ZONE",10,Color3.fromRGB(70,180,120))

local collectPanel, rarityScroll, rarityAll, rarityClear =
makePanel("AUTO COLLECT - RARITY",284,Color3.fromRGB(65,165,220))

--==================================================
-- INCOME INPUT
--==================================================

local incomeLabel = Instance.new("TextLabel")
incomeLabel.Size = UDim2.new(1,-16,0,18)
incomeLabel.Position = UDim2.new(0,8,0,38)
incomeLabel.BackgroundTransparency = 1
incomeLabel.Text = "MIN INCOME / SEC"
incomeLabel.TextColor3 = Color3.fromRGB(170,190,210)
incomeLabel.Font = Enum.Font.GothamBold
incomeLabel.TextSize = 10
incomeLabel.TextXAlignment = Enum.TextXAlignment.Left
incomeLabel.Parent = collectPanel

local incomeBox = Instance.new("TextBox")
incomeBox.Name = "IncomeInput"
incomeBox.Size = UDim2.new(1,-16,0,29)
incomeBox.Position = UDim2.new(0,8,0,56)
incomeBox.BackgroundColor3 = Color3.fromRGB(23,26,35)
incomeBox.BorderSizePixel = 0
incomeBox.Text = tostring(MinIncome)
incomeBox.PlaceholderText = "VD: 1b, 500m, 100k"
incomeBox.TextColor3 = Color3.new(1,1,1)
incomeBox.PlaceholderColor3 = Color3.fromRGB(130,135,150)
incomeBox.Font = Enum.Font.Gotham
incomeBox.TextSize = 12
incomeBox.ClearTextOnFocus = false
incomeBox.Parent = collectPanel

Instance.new("UICorner",incomeBox).CornerRadius = UDim.new(0,6)

local incomeStroke = Instance.new("UIStroke")
incomeStroke.Color = Color3.fromRGB(65,165,220)
incomeStroke.Thickness = 1
incomeStroke.Transparency = 0.4
incomeStroke.Parent = incomeBox

rarityScroll.Position = UDim2.new(0,8,0,91)
rarityScroll.Size = UDim2.new(1,-16,0,169)

incomeBox.FocusLost:Connect(function()
local parsed = parseIncome(incomeBox.Text)

if parsed and parsed >= 0 then
MinIncome = parsed
else
MinIncome = 0
incomeBox.Text = "0"
end

scheduleSave()

end)

--==================================================
-- TAO DANH SACH LUA CHON
--==================================================

local function createItems(scroll, list, selected, accent)
local buttons = {}

for index,name in ipairs(list) do
local b = Instance.new("TextButton")
b.Name = name
b.Size = UDim2.new(1,-2,0,29)
b.BackgroundColor3 = Color3.fromRGB(48,52,65)
b.BorderSizePixel = 0
b.TextColor3 = Color3.new(1,1,1)
b.Font = Enum.Font.Gotham
b.TextSize = 12
b.LayoutOrder = index
b.Parent = scroll

Instance.new("UICorner",b).CornerRadius = UDim.new(0,5)    
buttons[name] = b    

local function refresh()    
    local active = selected[name] == true    
    b.Text = (active and "✓  " or "□  ")..name    
    b.BackgroundColor3 = active    
        and Color3.fromRGB(35,95,70)    
        or Color3.fromRGB(48,52,65)    
end    

b.MouseButton1Click:Connect(function()    
    selected[name] = not selected[name]    
    refresh()    
    scheduleSave()    
end)    

refresh()

end

return buttons

end

local zoneButtons = createItems(
zoneScroll,Zones,SelectedZones,
Color3.fromRGB(70,180,120)
)

local rarityButtons = createItems(
rarityScroll,Rarities,SelectedRarities,
Color3.fromRGB(65,165,220)
)

--==================================================
-- EGG FILTER UI - THEM VAO CUOI DANH SACH ZONE
--==================================================

local eggFilterTitle = Instance.new("TextLabel")
eggFilterTitle.Name = "EggFilterTitle"
eggFilterTitle.Size = UDim2.new(1,-2,0,27)
eggFilterTitle.BackgroundColor3 = Color3.fromRGB(45,65,85)
eggFilterTitle.BorderSizePixel = 0
eggFilterTitle.Text = "──── EGG FILTER ────"
eggFilterTitle.TextColor3 = Color3.fromRGB(255,205,100)
eggFilterTitle.Font = Enum.Font.GothamBold
eggFilterTitle.TextSize = 11
eggFilterTitle.LayoutOrder = 100
eggFilterTitle.Parent = zoneScroll

Instance.new("UICorner",eggFilterTitle).CornerRadius = UDim.new(0,5)

local eggFilterButtons = {}

local function refreshEggFilterButtons()
for name,b in pairs(eggFilterButtons) do
local active = SelectedEggs[name] == true

b.Text = (active and "✓  " or "□  ")..name
b.BackgroundColor3 = active
and Color3.fromRGB(105,75,30)
or Color3.fromRGB(48,52,65)
end

end

for index,name in ipairs(EggFilters) do
local b = Instance.new("TextButton")
b.Name = "EggFilter_"..index
b.Size = UDim2.new(1,-2,0,29)
b.BackgroundColor3 = Color3.fromRGB(48,52,65)
b.BorderSizePixel = 0
b.TextColor3 = Color3.new(1,1,1)
b.Font = Enum.Font.Gotham
b.TextSize = 11
b.LayoutOrder = 100 + index
b.Parent = zoneScroll

Instance.new("UICorner",b).CornerRadius = UDim.new(0,5)

eggFilterButtons[name] = b

b.MouseButton1Click:Connect(function()
SelectedEggs[name] = not SelectedEggs[name]
refreshEggFilterButtons()
scheduleSave()
end)

end

refreshEggFilterButtons()

local function refreshItems(buttons, selected)
for name,b in pairs(buttons) do
local active = selected[name] == true
b.Text = (active and "✓  " or "□  ")..name
b.BackgroundColor3 = active
and Color3.fromRGB(35,95,70)
or Color3.fromRGB(48,52,65)
end
end

zoneAll.MouseButton1Click:Connect(function()
for _,name in ipairs(Zones) do
SelectedZones[name] = true
end
refreshItems(zoneButtons,SelectedZones)
scheduleSave()
end)

zoneClear.MouseButton1Click:Connect(function()
for _,name in ipairs(Zones) do
SelectedZones[name] = false
end
refreshItems(zoneButtons,SelectedZones)
scheduleSave()
end)

rarityAll.MouseButton1Click:Connect(function()
for _,name in ipairs(Rarities) do
SelectedRarities[name] = true
end
refreshItems(rarityButtons,SelectedRarities)
scheduleSave()
end)

rarityClear.MouseButton1Click:Connect(function()
for _,name in ipairs(Rarities) do
SelectedRarities[name] = false
end
refreshItems(rarityButtons,SelectedRarities)
scheduleSave()
end)

--==================================================
-- 2 NUT FARM / COLLECT
--==================================================

local farmBtn = makeButton(
main,"AUTO FARM: OFF",
UDim2.new(0,256,0,42),
UDim2.new(0,10,0,378),
Color3.fromRGB(65,65,75)
)

local collectBtn = makeButton(
main,"AUTO COLLECT: OFF",
UDim2.new(0,256,0,42),
UDim2.new(0,284,0,378),
Color3.fromRGB(65,65,75)
)

local function updateToggleButtons()
farmBtn.Text = FarmEnabled and "AUTO FARM: ON" or "AUTO FARM: OFF"
farmBtn.BackgroundColor3 = FarmEnabled
and Color3.fromRGB(25,145,85)
or Color3.fromRGB(65,65,75)

collectBtn.Text = CollectEnabled
and "AUTO COLLECT: ON"
or "AUTO COLLECT: OFF"

collectBtn.BackgroundColor3 = CollectEnabled
and Color3.fromRGB(25,115,160)
or Color3.fromRGB(65,65,75)

end

local function selectedZoneCount()
local n = 0
for _,z in ipairs(Zones) do
if SelectedZones[z] then
n += 1
end
end
return n
end

farmBtn.MouseButton1Click:Connect(function()
if not FarmEnabled and selectedZoneCount() == 0 then
farmBtn.Text = "HÃY CHỌN ZONE!"

task.delay(1.2,function()
if farmBtn and farmBtn.Parent then
updateToggleButtons()
end
end)

return

end

FarmEnabled = not FarmEnabled
AutoFarmKeepAlive = FarmEnabled
currentTarget = nil

if FarmEnabled then
currentZoneIndex = 0
end

task.spawn(function()
setGameAutoStomp(FarmEnabled)
end)

updateToggleButtons()
scheduleSave()

end)

collectBtn.MouseButton1Click:Connect(function()
CollectEnabled = not CollectEnabled
updateToggleButtons()
scheduleSave()
end)

updateToggleButtons()

--==================================================
-- AUTO FARM KEEP ALIVE
--==================================================

task.spawn(function()
while Running and gui.Parent do
task.wait(0.5)

if AutoFarmKeepAlive and not FarmEnabled then
FarmEnabled = true
currentTarget = nil

task.spawn(function()    
        setGameAutoStomp(true)    
    end)    

    updateToggleButtons()    
    print("[AUTO FARM] Da tu dong bat lai")    
end

end

end)

--==================================================
-- SETTINGS PANEL - AUTO CONFIG
--==================================================

local settingsPanel = Instance.new("Frame")
settingsPanel.Name = "SettingsPanel"
settingsPanel.Size = UDim2.new(0,530,0,360)
settingsPanel.Position = UDim2.new(0,10,0,48)
settingsPanel.BackgroundColor3 = Color3.fromRGB(30,33,44)
settingsPanel.BorderSizePixel = 0
settingsPanel.Visible = false
settingsPanel.Parent = main

Instance.new("UICorner",settingsPanel).CornerRadius = UDim.new(0,9)

local settingsStroke = Instance.new("UIStroke")
settingsStroke.Color = Color3.fromRGB(100,145,200)
settingsStroke.Thickness = 1
settingsStroke.Transparency = 0.3
settingsStroke.Parent = settingsPanel

local settingsTitle = Instance.new("TextLabel")
settingsTitle.Size = UDim2.new(1,-20,0,35)
settingsTitle.Position = UDim2.new(0,12,0,8)
settingsTitle.BackgroundTransparency = 1
settingsTitle.Text = "SETTINGS - AUTO CONFIG"
settingsTitle.TextColor3 = Color3.fromRGB(120,190,255)
settingsTitle.Font = Enum.Font.GothamBold
settingsTitle.TextSize = 15
settingsTitle.TextXAlignment = Enum.TextXAlignment.Left
settingsTitle.Parent = settingsPanel

local configInfo = Instance.new("TextLabel")
configInfo.Size = UDim2.new(1,-24,0,35)
configInfo.Position = UDim2.new(0,12,0,43)
configInfo.BackgroundTransparency = 1
configInfo.Text = "FILE: "..ConfigFile
configInfo.TextColor3 = Color3.fromRGB(175,185,200)
configInfo.Font = Enum.Font.Gotham
configInfo.TextSize = 11
configInfo.TextXAlignment = Enum.TextXAlignment.Left
configInfo.Parent = settingsPanel

local autoSaveBtn = makeButton(
settingsPanel,"AUTO SAVE: ON",
UDim2.new(0,240,0,42),
UDim2.new(0,14,0,92),
Color3.fromRGB(25,125,85)
)

local autoLoadBtn = makeButton(
settingsPanel,"AUTO LOAD: ON",
UDim2.new(0,240,0,42),
UDim2.new(0,276,0,92),
Color3.fromRGB(35,105,155)
)

local autoClaimBtn = makeButton(
settingsPanel,"AUTO CLAIM PLAYTIME: OFF",
UDim2.new(0,502,0,38),
UDim2.new(0,14,0,202),
Color3.fromRGB(75,75,85)
)

local saveNowBtn = makeButton(
settingsPanel,"SAVE NOW",
UDim2.new(0,240,0,42),
UDim2.new(0,14,0,150),
Color3.fromRGB(45,115,85)
)

local loadNowBtn = makeButton(
settingsPanel,"LOAD NOW",
UDim2.new(0,240,0,42),
UDim2.new(0,276,0,150),
Color3.fromRGB(55,95,155)
)

local backSettingsBtn = makeButton(
settingsPanel,"BACK",
UDim2.new(0,120,0,34),
UDim2.new(0.5,-60,1,-48),
Color3.fromRGB(75,80,100)
)

local configStatus = Instance.new("TextLabel")
configStatus.Size = UDim2.new(1,-24,0,25)
configStatus.Position = UDim2.new(0,12,0,252)
configStatus.BackgroundTransparency = 1
configStatus.Text = "Config tu dong luu khi co thay doi."
configStatus.TextColor3 = Color3.fromRGB(175,190,205)
configStatus.Font = Enum.Font.Gotham
configStatus.TextSize = 11
configStatus.TextXAlignment = Enum.TextXAlignment.Center
configStatus.Parent = settingsPanel

local function updateSettingsButtons()
autoSaveBtn.Text = AutoSaveEnabled and "AUTO SAVE: ON" or "AUTO SAVE: OFF"
autoSaveBtn.BackgroundColor3 = AutoSaveEnabled
and Color3.fromRGB(25,125,85)
or Color3.fromRGB(75,75,85)

autoLoadBtn.Text = AutoLoadEnabled and "AUTO LOAD: ON" or "AUTO LOAD: OFF"
autoLoadBtn.BackgroundColor3 = AutoLoadEnabled
and Color3.fromRGB(35,105,155)
or Color3.fromRGB(75,75,85)

autoClaimBtn.Text = AutoClaimEnabled and "AUTO CLAIM PLAYTIME: ON" or "AUTO CLAIM PLAYTIME: OFF"
autoClaimBtn.BackgroundColor3 = AutoClaimEnabled
and Color3.fromRGB(25,135,90)
or Color3.fromRGB(75,75,85)

end

local function refreshConfigUI()
refreshItems(zoneButtons,SelectedZones)
refreshItems(rarityButtons,SelectedRarities)
refreshEggFilterButtons()
incomeBox.Text = tostring(MinIncome)
updateToggleButtons()
updateSettingsButtons()
end


--==================================================
-- AUTO CLAIM PLAYTIME
-- Hidden Remote claim first; fallback to opening the
-- Playtime Gifts panel and activating the visible button.
--==================================================

local PlaytimeThresholds = {120, 300, 600, 900, 1200, 1800}

local function getPlaytimeInfo()
    local callOK, serverOK, info = pcall(function()
        return AskRemote:InvokeServer("PlaytimeInfo")
    end)

    if not callOK or serverOK ~= true or type(info) ~= "table" then
        return nil
    end

    return info
end

local function isPlaytimeClaimed(info, index)
    if type(info) ~= "table" or type(info.claimed) ~= "table" then
        return false
    end

    return info.claimed[index] == true
        or info.claimed[tostring(index)] == true
end

local function getPlaytimeElapsed()
    local started = Player:GetAttribute("PlaytimeStart")
    if type(started) ~= "number" then
        return 0
    end

    local ok, now = pcall(function()
        return workspace:GetServerTimeNow()
    end)

    if not ok or type(now) ~= "number" then
        return 0
    end

    return math.max(0, now - started)
end

local function activatePlaytimeButton(button, verifyFn)
    if not button or not button:IsA("GuiButton") then
        return false
    end

    local function verified()
        if type(verifyFn) ~= "function" then
            return false
        end
        local ok, result = pcall(verifyFn)
        return ok and result == true
    end

    -- Thu su kien click chuot truoc, sau do kiem tra hanh dong co xay ra khong.
    if type(firesignal) == "function" then
        local ok = pcall(function()
            firesignal(button.MouseButton1Click)
        end)
        if ok then
            for _ = 1, 10 do
                task.wait(0.1)
                if verified() then
                    return true
                end
            end
        end

        -- Chi thu Activated neu MouseButton1Click chua tao ra ket qua mong doi.
        ok = pcall(function()
            firesignal(button.Activated)
        end)
        if ok then
            for _ = 1, 10 do
                task.wait(0.1)
                if verified() then
                    return true
                end
            end
        end
    end

    -- Fallback cuoi cung.
    pcall(function()
        button:Activate()
    end)

    for _ = 1, 10 do
        task.wait(0.1)
        if verified() then
            return true
        end
    end

    return false
end

local function getPlaytimeGui()
    local playerGui = Player:FindFirstChild("PlayerGui")
    if not playerGui then
        return nil
    end

    local root = playerGui:FindFirstChild("PlaytimeGifts")
    if not root then
        return nil
    end

    local panel = root:FindFirstChild("Playtime")
    local openHolder = root:FindFirstChild("PlaytimeBtn")
    local openButton = openHolder and openHolder:FindFirstChild("Btn")

    return root, panel, openButton
end

local function openPlaytimeRewards()
    local root, panel, openButton = getPlaytimeGui()
    if not root or not panel or not openButton then
        warn("[AUTO CLAIM] Khong tim thay PlaytimeGifts / PlaytimeBtn.Btn")
        return nil, nil
    end

    if not panel.Visible then
        print("[AUTO CLAIM] Dang bam mo tab Playtime...")
        local opened = activatePlaytimeButton(openButton, function()
            return panel.Visible
        end)

        if not opened and not panel.Visible then
            warn("[AUTO CLAIM] Da thu bam nut mo nhung tab van chua hien")
            return root, panel
        end
    end

    -- Doi UI render xong truoc khi tim nut Claim.
    for _ = 1, 20 do
        if panel.Visible then
            break
        end
        task.wait(0.1)
    end

    if not panel.Visible then
        warn("[AUTO CLAIM] Tab Playtime chua mo duoc")
        return root, panel
    end

    print("[AUTO CLAIM] Tab Playtime da mo")
    return root, panel
end

local function tryPlaytimeGuiClaim(index)
    local root, panel = openPlaytimeRewards()
    if not root or not panel or not panel.Visible then
        return false
    end

    local claimButton
    for _ = 1, 40 do
        local body = panel:FindFirstChild("Body")
        local frame = body and body:FindFirstChild("Frame")
        local gift = frame and frame:FindFirstChild("Gift" .. index)
        claimButton = gift and gift:FindFirstChild("Claim")

        if claimButton and claimButton.Visible and claimButton.Active then
            break
        end
        task.wait(0.25)
    end

    if not claimButton or not claimButton.Visible or not claimButton.Active then
        warn("[AUTO CLAIM] Gift" .. index .. " chua co nut Claim hien/Active - chua du thoi gian hoac chua san sang")
        return false
    end

    print("[AUTO CLAIM] Dang bam Gift" .. index .. ".Claim...")
    local clicked = activatePlaytimeButton(claimButton, function()
        local latestInfo = getPlaytimeInfo()
        return isPlaytimeClaimed(latestInfo, index)
    end)

    -- Kiem tra lai server, khong dua vao viec firesignal tra ve khong loi.
    for _ = 1, 20 do
        task.wait(0.25)
        local latestInfo = getPlaytimeInfo()
        if isPlaytimeClaimed(latestInfo, index) then
            print("[AUTO CLAIM] SERVER XAC NHAN DA NHAN MOC:", index)
            if panel.Visible then
                task.wait(5)
                local header = panel:FindFirstChild("Header")
                local closeButton = header and header:FindFirstChild("Close")
                if closeButton then
                    activatePlaytimeButton(closeButton, function()
                        return not panel.Visible
                    end)
                end
            end
            return true
        end
    end

    local latestInfo = getPlaytimeInfo()
    if isPlaytimeClaimed(latestInfo, index) then
        return true
    end

    if not clicked then
        warn("[AUTO CLAIM] Khong kich hoat duoc nut Claim moc:", index)
    else
        warn("[AUTO CLAIM] Da thu bam Claim nhung server chua xac nhan moc:", index)
    end

    -- Khong tu dong dong bang khi claim that bai de nguoi dung co the kiem tra.
    return false
end

local function claimPlaytimeReward(index)
    local beforeInfo = getPlaytimeInfo()
    if isPlaytimeClaimed(beforeInfo, index) then
        return true, false
    end

    -- Open the Playtime Gifts tab first, then press the actual Claim button.
    -- The hidden remote-only attempt is intentionally removed because this
    -- game may require its reward panel to be opened before the claim is accepted.
    local guiSuccess = false
    pcall(function()
        guiSuccess = tryPlaytimeGuiClaim(index)
    end)

    if guiSuccess then
        print("[AUTO CLAIM] Da mo tab va nhan moc Playtime:", index)
        return true, true
    end

    -- One final direct verification/retry in case the server accepted the GUI
    -- click slightly later than the first response.
    task.wait(0.5)
    local finalInfo = getPlaytimeInfo()
    if isPlaytimeClaimed(finalInfo, index) then
        print("[AUTO CLAIM] Da xac minh moc Playtime:", index)
        return true, true
    end

    warn("[AUTO CLAIM] Chua nhan duoc moc:", index)
    return false
end

local function rejoinAfterFinalPlaytimeClaim()
    if PlaytimeRejoinTriggered then
        return
    end

    PlaytimeRejoinTriggered = true
    print("[AUTO CLAIM] Da nhan moc 30 phut. Dang rejoin...")
    saveConfig()
    task.wait(1.5)

    local ok, err = pcall(function()
        TeleportService:Teleport(game.PlaceId, Player)
    end)

    if not ok then
        warn("[AUTO CLAIM] Teleport loi, thu lai:", err)
        pcall(function()
            TeleportService:Teleport(game.PlaceId)
        end)
    end
end

autoClaimBtn.MouseButton1Click:Connect(function()
    AutoClaimEnabled = not AutoClaimEnabled
    updateSettingsButtons()
    scheduleSave()

    configStatus.Text = AutoClaimEnabled
        and "Auto Claim Playtime da bat."
        or "Auto Claim Playtime da tat."
end)

task.spawn(function()
    while Running and gui.Parent do
        if AutoClaimEnabled then
            local ok, err = pcall(function()
                local info = getPlaytimeInfo()
                if not info then
                    return
                end

                local elapsed = getPlaytimeElapsed()

                for index, requiredSeconds in ipairs(PlaytimeThresholds) do
                    if not Running or not AutoClaimEnabled then
                        break
                    end

                    if elapsed >= requiredSeconds
                    and not isPlaytimeClaimed(info, index) then
                        local claimed, newlyClaimed = claimPlaytimeReward(index)

                        if claimed then
                            info = getPlaytimeInfo() or info

                            if index == 6 and newlyClaimed then
                                rejoinAfterFinalPlaytimeClaim()
                                break
                            end
                        end

                        task.wait(0.35)
                    end
                end
            end)

            if not ok then
                warn("[AUTO CLAIM] LOOP ERROR:", err)
            end

            task.wait(3)
        else
            task.wait(0.5)
        end
    end
end)


local function showSettings(show)
settingsPanel.Visible = show
farmPanel.Visible = not show
collectPanel.Visible = not show
farmBtn.Visible = not show
collectBtn.Visible = not show
end

settingsBtn.MouseButton1Click:Connect(function()
showSettings(not settingsPanel.Visible)
end)

backSettingsBtn.MouseButton1Click:Connect(function()
showSettings(false)
end)

autoSaveBtn.MouseButton1Click:Connect(function()
AutoSaveEnabled = not AutoSaveEnabled
updateSettingsButtons()

local success = saveConfig()

configStatus.Text = success
and (AutoSaveEnabled and "Auto Save da bat." or "Auto Save da tat.")
or "Khong luu duoc - kiem tra writefile."

end)

autoLoadBtn.MouseButton1Click:Connect(function()
AutoLoadEnabled = not AutoLoadEnabled
updateSettingsButtons()

local success = saveConfig()

configStatus.Text = success
and (AutoLoadEnabled and "Auto Load da bat." or "Auto Load da tat.")
or "Khong luu duoc - kiem tra writefile."

end)

saveNowBtn.MouseButton1Click:Connect(function()
local success = saveConfig()

configStatus.Text = success
and "Da luu config vao file JSON!"
or "Luu that bai - kiem tra executor."

end)

loadNowBtn.MouseButton1Click:Connect(function()
local success = loadConfig(true, false)

if success then
refreshConfigUI()

task.spawn(function()    
    setGameAutoStomp(FarmEnabled)    
end)    

configStatus.Text = "Da tai config tu file JSON!"

else
configStatus.Text = "Khong tai duoc config - kiem tra file."
end

end)

updateSettingsButtons()
refreshConfigUI()

--==================================================
-- DONG BO KHI KHOI DONG GUI
--==================================================

task.spawn(function()
task.wait(1)

if Running and gui.Parent then
setGameAutoStomp(FarmEnabled)
end

end)

--==================================================
-- NUT TRON AN / HIEN
--==================================================

local floating = Instance.new("TextButton")
floating.Name = "FloatingButton"
floating.Size = UDim2.new(0,48,0,48)
floating.Position = UDim2.new(0,18,0.5,-24)
floating.BackgroundColor3 = Color3.fromRGB(35,125,190)
floating.BorderSizePixel = 0
floating.Text = "●"
floating.TextColor3 = Color3.new(1,1,1)
floating.Font = Enum.Font.GothamBold
floating.TextSize = 23
floating.Visible = false
floating.Parent = gui

Instance.new("UICorner",floating).CornerRadius = UDim.new(1,0)

local floatingStroke = Instance.new("UIStroke")
floatingStroke.Color = Color3.fromRGB(130,210,255)
floatingStroke.Thickness = 2
floatingStroke.Parent = floating

local minimized = false

hideBtn.MouseButton1Click:Connect(function()
minimized = true
main.Visible = false
floating.Visible = true
end)

floating.MouseButton1Click:Connect(function()
minimized = false
main.Visible = true
floating.Visible = false
end)

--==================================================
-- NHAN VAT
--==================================================

local function getRoot()
local char = Player.Character
return char and char:FindFirstChild("HumanoidRootPart")
end

local function getHumanoid()
local char = Player.Character
return char and char:FindFirstChildOfClass("Humanoid")
end

--==================================================
-- TIM ZONE TIEP THEO
--==================================================

local function nextSelectedZone()
for i=1,#Zones do
local index = ((currentZoneIndex+i-1)%#Zones)+1
local zone = Zones[index]

if SelectedZones[zone] then
currentZoneIndex = index
return zone
end
end

return nil

end

--==================================================
-- EGG FILTER LOGIC
--==================================================

local function getEggName(egg)
if not egg then
return ""
end

local eggName = egg:GetAttribute("EggName")

if type(eggName) == "string" and eggName ~= "" then
return eggName
end

return egg.Name

end

local function getEggRarity(egg)
if not egg then
return ""
end

local rarity = egg:GetAttribute("Rarity")

if type(rarity) == "string" then
return rarity
end

return ""

end

local function isEggSelected(egg)
if not egg then
return false
end

local name = getEggName(egg)
local rarity = getEggRarity(egg)

-- LIMITED
if name == "Turkey Egg"
or rarity == "Limited" then
return SelectedEggs["Turkey Egg (Limited)"] == true
end

-- OMEGA
if name == "Venom Fang Egg"
or rarity == "Omega" then
return SelectedEggs["Venom Fang Egg (Omega)"] == true
end

-- FROST TUSK
if name == "Frost Tusk Egg" then
return SelectedEggs["Frost Tusk Egg"] == true
end

-- LAVA HORN
if name == "Lava Horn Egg" then
return SelectedEggs["Lava Horn Egg"] == true
end

-- CAC TRUNG CON LAI
return SelectedEggs["Other Eggs"] == true

end

local function getEggPriority(egg)
local name = getEggName(egg)
local rarity = getEggRarity(egg)

-- Uu tien 1: LIMITED
if name == "Turkey Egg"
or rarity == "Limited" then
return 1
end

-- Uu tien 2: OMEGA
if name == "Venom Fang Egg"
or rarity == "Omega" then
return 2
end

-- Uu tien 3: HAI TRUNG TITAN
if name == "Frost Tusk Egg"
or name == "Lava Horn Egg" then
return 3
end

-- Uu tien 4: CAC TRUNG KHAC
return 4

end

--==================================================
-- TIM EGG TRONG ZONE
-- CHON EGG CO DO UU TIEN CAO NHAT
--==================================================

local function findEgg(zoneName)
local folder = Eggs:FindFirstChild(zoneName)
if not folder then
return nil
end

local bestEgg = nil
local bestPriority = math.huge

for _,egg in ipairs(folder:GetChildren()) do
if egg:IsA("Model")
and egg:GetAttribute("State") == "Idle"
and egg.PrimaryPart
and isEggSelected(egg) then

local priority = getEggPriority(egg)    

    if priority < bestPriority then    
        bestPriority = priority    
        bestEgg = egg    
    end    
end

end

return bestEgg

end

--==================================================
-- TIM LIMITED / OMEGA TREN TAT CA ZONE DA CHON
-- LIMITED LUON DUOC TIM TRUOC OMEGA
--==================================================

local function findPriorityEgg()
local bestEgg = nil
local bestZone = nil
local bestPriority = 3

for _,zoneName in ipairs(Zones) do
if SelectedZones[zoneName] then
local folder = Eggs:FindFirstChild(zoneName)

if folder then    
        for _,egg in ipairs(folder:GetChildren()) do    
            if egg:IsA("Model")    
            and egg:GetAttribute("State") == "Idle"    
            and egg.PrimaryPart    
            and isEggSelected(egg) then    

                local priority = getEggPriority(egg)    

                if priority <= 2 and priority < bestPriority then    
                    bestPriority = priority    
                    bestEgg = egg    
                    bestZone = zoneName    

                    if bestPriority == 1 then    
                        return bestEgg, bestZone    
                    end    
                end    
            end    
        end    
    end    
end

end

return bestEgg, bestZone

end

local function teleportToEgg(egg)
local root = getRoot()

if not root or not egg or not egg.PrimaryPart then
return false
end

root.CFrame = CFrame.new(
egg.PrimaryPart.Position + Vector3.new(0,3,0)
)

return true

end

--==================================================
-- TIM PET + LOC INCOME
--==================================================

local function isRaritySelected(pet)
local rarity = pet:GetAttribute("Rarity")
if not rarity then
return false
end

return SelectedRarities[rarity] == true

end

local function isIncomeSelected(pet)
if MinIncome <= 0 then
return true
end

local income = getPetIncome(pet)

if income == nil then
return false
end

return income >= MinIncome

end

local function isPetSelected(pet)
return isRaritySelected(pet)
and isIncomeSelected(pet)
end

local function findPet()
local folder = workspace:FindFirstChild("HatchedPets")
if not folder then
return nil
end

for _,pet in ipairs(folder:GetChildren()) do
if pet:IsA("Configuration")
and isPetSelected(pet) then

local retryAt = FailedPets[pet.Name] or 0    

    if os.clock() >= retryAt then    
        local ending = pet:GetAttribute("End")    

        if not ending or type(ending) ~= "number"    
        or ending > os.time() then    
            return pet    
        end    
    end    
end

end

return nil

end

local function waitForCarry(expected, timeout)
local started = os.clock()

while os.clock()-started < timeout do
if Player:GetAttribute("Carry") == expected then
return true
end
task.wait(0.05)
end

return Player:GetAttribute("Carry") == expected

end

--==================================================
-- TRA PET VE THA
--==================================================

local function returnCarriedPet(pet)
if pet then
RetryPet = pet
end

if not Player:GetAttribute("Carry") then
    RetryPet = nil

    if pet then
        EquipPending = true
        FarmNeedsResume = true
    end

    return pet ~= nil
end

while Running and Player:GetAttribute("Carry") do
local root = getRoot()

if not root then    
    task.wait(0.15)    
    continue    
end    

root.CFrame = CFrame.new(ReturnPosition)    
task.wait(0.25)    

if not Player:GetAttribute("Carry") then
    RetryPet = nil

    if pet then
        EquipPending = true
        FarmNeedsResume = true
    end

    return true
end    

pcall(function()    
    DropRemote:FireServer()    
end)    

if waitForCarry(false,0.5) then
    RetryPet = nil

    if pet then
        EquipPending = true
        FarmNeedsResume = true
    end

    return true
end

task.wait(0.2)

end

return false

end

--==================================================
-- NHAT PET - TU DONG THU LAI NEU BI ROI
--==================================================

local function collectPet(pet)
if not pet or not pet.Parent then
return false
end

local from = pet:GetAttribute("From")

if typeof(from) ~= "Vector3" then
return false
end

local heights = {3,5,7,9,12,15}

for _,height in ipairs(heights) do
if not Running then
return false
end

if Player:GetAttribute("Carry") then    
    return returnCarriedPet(pet)    
end    

if not CollectEnabled and not EquipPending and RetryPet ~= pet then    
    return false    
end    

if not pet.Parent then    
    return false    
end    

local root = getRoot()    

if not root then    
    task.wait(0.15)    
    continue    
end    

root.CFrame = CFrame.new(    
    from+Vector3.new(0,height,0)    
)    

task.wait(0.12)    

if Player:GetAttribute("Carry") then    
    return returnCarriedPet(pet)    
end    

pcall(function()    
    PickupRemote:FireServer(pet.Name)    
end)    

local started = os.clock()    

while os.clock()-started < 0.8 do    
    if Player:GetAttribute("Carry") then    
        RetryPet = pet    
        task.wait(0.15)    

        local success = returnCarriedPet(pet)    

        if success then    
            return true    
        end    

        break    
    end    

    task.wait(0.04)    
end

end

if RetryPet ~= pet then
FailedPets[pet.Name] = os.clock()+CollectCooldown
end

return false

end

--==================================================
-- XU LY COLLECT + AUTO EQUIP BEST
--==================================================

local function processAutoCollect()
if Player:GetAttribute("Carry") then
returnCarriedPet(RetryPet)
return true
end

if CollectBusy or EquipBusy then
return true
end

local pet = nil

if RetryPet and RetryPet.Parent
and isPetSelected(RetryPet) then
pet = RetryPet
else
RetryPet = nil

if CollectEnabled then    
    pet = findPet()    
end

end

if pet then
CollectBusy = true

local ok, err = pcall(function()    
    collectPet(pet)    
end)    

if not ok then    
    warn("[AUTO COLLECT] ERROR:", err)    
end    

CollectBusy = false    
return true

end

if EquipPending then
task.wait(EquipCheckDelay)

if not Running then    
    return true    
end    

if Player:GetAttribute("Carry") then    
    returnCarriedPet(RetryPet)    
    return true    
end    

if CollectEnabled then    
    pet = findPet()    
end    

if pet then    
    CollectBusy = true    

    local ok, err = pcall(function()    
        collectPet(pet)    
    end)    

    if not ok then    
        warn("[AUTO COLLECT] ERROR:", err)    
    end    

    CollectBusy = false    
    return true    
end    

runEquipBest()    
return true

end

return false

end

--==================================================
-- LOAD ZONE - TELEPORT RETRY
--==================================================

local function loadZone(zoneName)
local pos = ZonePositions[zoneName]

if not pos then
return false
end

currentTarget = nil

for attempt = 1, 5 do
if not FarmEnabled or not Running then
return false
end

local char = Player.Character    
local root = char and char:FindFirstChild("HumanoidRootPart")    

if not root then    
    task.wait(0.3)    
    continue    
end    

pcall(function()    
    root.AssemblyLinearVelocity = Vector3.zero    
    root.CFrame = CFrame.new(pos)    
end)    

for i = 1, 10 do    
    task.wait(0.15)    

    if not FarmEnabled or not Running then    
        return false    
    end    

    char = Player.Character    
    root = char and char:FindFirstChild("HumanoidRootPart")    

    if root and (root.Position - pos).Magnitude <= 15 then    
        break    
    end    
end    

char = Player.Character    
root = char and char:FindFirstChild("HumanoidRootPart")    

if root and (root.Position - pos).Magnitude <= 15 then    
    print("[TELEPORT] Den zone:", zoneName)    
    task.wait(0.3)    
    return true    
end    

warn("[TELEPORT] Thu lai:", zoneName, attempt, "/5")    
task.wait(0.3)

end

warn("[TELEPORT] That bai:", zoneName)
return false

end

--==================================================
-- FARM MOT BUOC
--==================================================

local function farmStep(activeZone)
if not FarmEnabled then
    return activeZone
end

-- SAU KHI THA PET: QUAY LAI ZONE FARM
if FarmNeedsResume then
    FarmNeedsResume = false
    currentTarget = nil

    if activeZone and SelectedZones[activeZone] then
        print("[AUTO FARM] Pet da tha - dang quay lai zone:", activeZone)

        local loaded = loadZone(activeZone)
        if not loaded then
            FarmNeedsResume = true
            return nil
        end

        return activeZone
    end
end

if Player:GetAttribute("Carry") then
return activeZone
end

if CollectEnabled and findPet() then
return activeZone
end

local root = getRoot()
if not root then
return activeZone
end

--==================================================
-- UU TIEN TIM LIMITED TRUOC, SAU DO DEN OMEGA
-- CHI TIM TRONG CAC ZONE DA DUOC CHON
--==================================================

local priorityEgg, priorityZone = findPriorityEgg()

if priorityEgg and priorityZone then
if activeZone ~= priorityZone then
activeZone = priorityZone

local loaded = loadZone(activeZone)    
    if not loaded then    
        return nil    
    end    
end    

currentTarget = priorityEgg

end

--==================================================
-- NEU CHUA CO ZONE THI CHON ZONE TIEP THEO
--==================================================

if not activeZone or not SelectedZones[activeZone] then
activeZone = nextSelectedZone()

if activeZone then    
    local loaded = loadZone(activeZone)    
    if not loaded then    
        return nil    
    end    
else    
    return nil    
end

end

if CollectEnabled and findPet() then
return activeZone
end

local folder = Eggs:FindFirstChild(activeZone)

if not folder then
task.wait(0.5)
return activeZone
end

if not currentTarget
or not currentTarget.Parent
or currentTarget:GetAttribute("State") ~= "Idle"
or not currentTarget.PrimaryPart
or not isEggSelected(currentTarget) then

currentTarget = findEgg(activeZone)

end

if not currentTarget then
task.wait(0.5)
return activeZone
end

if (root.Position-currentTarget.PrimaryPart.Position).Magnitude > 7 then
teleportToEgg(currentTarget)
task.wait(0.2)
end

if CollectEnabled and findPet() then
currentTarget = nil
return activeZone
end

if not FarmEnabled or Player:GetAttribute("Carry") then
return activeZone
end

if currentTarget
and currentTarget.Parent
and currentTarget:GetAttribute("State") == "Idle"
and isEggSelected(currentTarget) then

pcall(function()    
    StompRemote:FireServer()    
end)

end

task.wait(Cooldown)
return activeZone

end

--==================================================
-- MAIN LOOP
--==================================================

task.spawn(function()
local activeZone = nil

while Running and gui.Parent do
local hum = getHumanoid()
local root = getRoot()

if not hum or hum.Health <= 0 or not root then    
    task.wait(0.5)    
else    
    if Player:GetAttribute("Carry") then    
        returnCarriedPet(RetryPet)    
    else    
        local handled = false    

        if CollectEnabled or RetryPet or EquipPending then    
            handled = processAutoCollect()    
        end    

        if not handled    
        and not CollectBusy    
        and not Player:GetAttribute("Carry")    
        and not RetryPet    
        and not EquipPending    
        and FarmEnabled then    

            activeZone = farmStep(activeZone)    
        end    
    end    
end    

task.wait(0.05)

end

end)

--==================================================
-- CLOSE
--==================================================

closeBtn.MouseButton1Click:Connect(function()
local saved = saveConfig()
print("[CONFIG] CLOSE SAVE:", saved)

FarmEnabled = false
AutoFarmKeepAlive = false
CollectEnabled = false

task.spawn(function()
setGameAutoStomp(false)
end)

if Player:GetAttribute("Carry") then
task.spawn(function()
returnCarriedPet(RetryPet)
Running = false
gui:Destroy()
end)
else
Running = false
gui:Destroy()
end

end)

--==================================================
-- KEO GUI - DRAG
--==================================================

local dragging = false
local dragStart
local startPos

title.InputBegan:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1
or input.UserInputType == Enum.UserInputType.Touch then

dragging = true
dragStart = input.Position
startPos = main.Position
end

end)

UIS.InputChanged:Connect(function(input)
if dragging and (
input.UserInputType == Enum.UserInputType.MouseMovement
or input.UserInputType == Enum.UserInputType.Touch
) then

local delta = input.Position-dragStart

main.Position = UDim2.new(    
    startPos.X.Scale,    
    startPos.X.Offset+delta.X,    
    startPos.Y.Scale,    
    startPos.Y.Offset+delta.Y    
)

end

end)

UIS.InputEnded:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1
or input.UserInputType == Enum.UserInputType.Touch then

dragging = false
end

end)

print("AUTO STOMP + AUTO COLLECT + AUTO EQUIP + AUTO CLAIM PLAYTIME + CONFIG + EGG FILTER READY")
