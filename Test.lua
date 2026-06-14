--[[
    Floating ESP + Invisibility Menu
    Управление двумя кнопками на экране.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer

local espEnabled = false
local invisibleEnabled = false
local espObjects = {}
local transparencyConnections = {}

-- Создание ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "FloatingMenuGUI"
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.ResetOnSpawn = false
pcall(function() screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end)

-- Функции
local function setCharacterVisibility(state, character)
    if not character then return end
    local targetTransparency = state and 1 or 0
    for _, descendant in ipairs(character:GetDescendants()) do
        if descendant:IsA("BasePart") or descendant:IsA("Decal") then
            if state then
                descendant.LocalTransparencyModifier = targetTransparency
                local connection
                connection = descendant:GetPropertyChangedSignal("LocalTransparencyModifier"):Connect(function()
                    if invisibleEnabled then
                        descendant.LocalTransparencyModifier = 1
                    end
                end)
                table.insert(transparencyConnections, connection)
            else
                descendant.LocalTransparencyModifier = 0
                for _, conn in ipairs(transparencyConnections) do
                    if conn and conn.Connected then conn:Disconnect() end
                end
                transparencyConnections = {}
            end
        end
    end
end

local function updateInvisibility()
    local character = LocalPlayer.Character
    if not character then
        local playerAddedConnection
        playerAddedConnection = LocalPlayer.CharacterAdded:Connect(function(newChar)
            setCharacterVisibility(invisibleEnabled, newChar)
            if playerAddedConnection then playerAddedConnection:Disconnect() end
        end)
        return
    end
    setCharacterVisibility(invisibleEnabled, character)
end

local function updateESP()
    if espEnabled then
        for _, v in ipairs(espObjects) do if v and v.Remove then v:Remove() end end
        espObjects = {}
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                local character = player.Character
                if character and character:FindFirstChild("HumanoidRootPart") then
                    local box = Instance.new("BoxHandleAdornment")
                    box.Name = "ESPBox_" .. player.Name
                    box.Size = Vector3.new(4, 5, 2)
                    box.Color3 = player.TeamColor and player.TeamColor.Color or Color3.fromRGB(255, 0, 0)
                    box.AlwaysOnTop = true
                    box.ZIndex = 10
                    box.Visible = true
                    box.Adornee = character:FindFirstChild("HumanoidRootPart")
                    box.Parent = character
                    table.insert(espObjects, box)
                    local billboard = Instance.new("BillboardGui")
                    billboard.Name = "ESPBillboard_" .. player.Name
                    billboard.Size = UDim2.new(0, 100, 0, 30)
                    billboard.StudsOffset = Vector3.new(0, 2.5, 0)
                    billboard.AlwaysOnTop = true
                    local textLabel = Instance.new("TextLabel", billboard)
                    textLabel.Size = UDim2.new(1, 0, 1, 0)
                    textLabel.BackgroundTransparency = 1
                    textLabel.Text = player.Name
                    textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
                    textLabel.TextStrokeTransparency = 0.5
                    textLabel.Font = Enum.Font.GothomBold
                    textLabel.TextSize = 14
                    billboard.Parent = character
                    table.insert(espObjects, billboard)
                end
            end
        end
    else
        for _, obj in ipairs(espObjects) do
            pcall(function() if obj and obj.Parent then obj:Remove() end end)
        end
        espObjects = {}
    end
end

LocalPlayer.CharacterAdded:Connect(function()
    if invisibleEnabled then updateInvisibility() end
end)
Players.PlayerAdded:Connect(function() if espEnabled then updateESP() end end)
Players.PlayerRemoving:Connect(function() if espEnabled then updateESP() end end)

RunService.RenderStepped:Connect(function()
    if espEnabled then
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                local character = player.Character
                if character then
                    local hrp = character:FindFirstChild("HumanoidRootPart")
                    local box = character:FindFirstChild("ESPBox_" .. player.Name)
                    if box and hrp then
                        box.Adornee = hrp
                        box.Color3 = player.TeamColor and player.TeamColor.Color or Color3.fromRGB(255, 0, 0)
                    elseif hrp and not box then
                        updateESP()
                        break
                    end
                end
            end
        end
    end
end)

-- Создание перетаскиваемой кнопки
local function createFloatingButton(name, text, color, toggleCallback, initialX, initialY)
    local button = Instance.new("ImageButton")
    button.Name = name
    button.Size = UDim2.new(0, 60, 0, 60)
    button.Position = UDim2.new(0, initialX or 100, 0, initialY or 100)
    button.BackgroundColor3 = color
    button.BackgroundTransparency = 0.2
    button.BorderSizePixel = 0
    local corner = Instance.new("UICorner", button)
    corner.CornerRadius = UDim.new(1, 0)
    local shadow = Instance.new("UIShadow", button)
    local textLabel = Instance.new("TextLabel", button)
    textLabel.Size = UDim2.new(1, 0, 1, 0)
    textLabel.BackgroundTransparency = 1
    textLabel.Text = text
    textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    textLabel.TextSize = 14
    textLabel.Font = Enum.Font.GothomBold
    button.Parent = screenGui
    local dragToggle, dragInput, dragStart, startPos
    local function update(input)
        local delta = input.Position - dragStart
        local newPosition = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        button.Position = newPosition
    end
    button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragToggle = true
            dragStart = input.Position
            startPos = button.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragToggle = false end
            end)
        end
    end)
    button.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragToggle then
            update(input)
        end
    end)
    local isOn = false
    local tweenIn = TweenService:Create(button, TweenInfo.new(0.2), {BackgroundTransparency = 0.05})
    local tweenOut = TweenService:Create(button, TweenInfo.new(0.2), {BackgroundTransparency = 0.2})
    button.MouseEnter:Connect(function() tweenIn:Play() end)
    button.MouseLeave:Connect(function() tweenOut:Play() end)
    button.MouseButton1Click:Connect(function()
        isOn = not isOn
        toggleCallback(isOn)
        local colorTween
        if isOn then
            colorTween = TweenService:Create(button, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(0, 255, 0)})
        else
            colorTween = TweenService:Create(button, TweenInfo.new(0.2), {BackgroundColor3 = color})
        end
        colorTween:Play()
        task.wait(0.2)
        local revertTween = TweenService:Create(button, TweenInfo.new(0.2), {BackgroundColor3 = color})
        revertTween:Play()
    end)
    return button
end

createFloatingButton("ESPButton", "ESP", Color3.fromRGB(66, 135, 245), function(state)
    espEnabled = state
    updateESP()
end, 100, 100)

createFloatingButton("InvisButton", "INV", Color3.fromRGB(245, 66, 66), function(state)
    invisibleEnabled = state
    updateInvisibility()
end, 180, 100)
