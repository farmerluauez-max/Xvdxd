local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

-- Lock variable to prevent multiple script executions
local isRunning = false
local coinCollectorThread
local hasReset = false -- Flag to track if the character has been reset
local hasExecutedOnce = false -- Flag to ensure second script executes only once

-- Default tween speed
local TWEEN_SPEED = 24
local TELEPORT_DISTANCE = 200

-- Function to execute the coin collection script
local function startCoinCollector()
    if isRunning then return end
    isRunning = true

    -- Get the local player
    local localPlayer = Players.LocalPlayer

    -- Function to get the current character and ensure it's fully loaded
    local function getCharacter()
        return localPlayer.Character or localPlayer.CharacterAdded:Wait()
    end

    -- Initialize character and humanoidRootPart
    local function initializeCharacter()
        local character = getCharacter()
        local humanoidRootPart = character:WaitForChild("HumanoidRootPart", 5)
        local humanoid = character:WaitForChild("Humanoid", 5)
        return character, humanoidRootPart, humanoid
    end

    -- Variables for character and humanoid
    local character, humanoidRootPart, humanoid = initializeCharacter()

    if not humanoidRootPart then
        warn("HumanoidRootPart not found!")
        isRunning = false
        return
    end

    if not humanoid then
        warn("Humanoid not found!")
        isRunning = false
        return
    end

    -- List of possible maps and their CoinContainer paths
    local mapPaths = {
        "IceCastle",
        "SkiLodge",
        "Station",
        "LogCabin",
        "Bank2",
        "BioLab",
        "House2",
        "Factory",
        "Hospital3",
        "Hotel",
        "Mansion2",
        "MilBase",
        "Office3",
        "PoliceStation",
        "Workplace",
        "ResearchFacility",
        "ChristmasItaly"
    }

    -- Keep track of visited coins to prevent revisiting
    local visitedCoins = {}

    -- Function to find the active map's CoinContainer
    local function findActiveCoinContainer()
        for _, mapName in ipairs(mapPaths) do
            local map = Workspace:FindFirstChild(mapName)
            if map then
                local coinContainer = map:FindFirstChild("CoinContainer")
                if coinContainer then
                    return coinContainer
                end
            end
        end
        return nil
    end

    -- Function to find the nearest coin
    local function findNearestCoin(coinContainer)
        local nearestCoin = nil
        local shortestDistance = math.huge

        if coinContainer then
            for _, coin in ipairs(coinContainer:GetChildren()) do
                if coin:IsA("BasePart") and not visitedCoins[coin] then
                    local distance = (humanoidRootPart.Position - coin.Position).Magnitude
                    if distance < shortestDistance then
                        shortestDistance = distance
                        nearestCoin = coin
                    end
                end
            end
        else
            warn("CoinContainer not found or empty!")
        end

        return nearestCoin
    end

    -- Function to teleport to a coin
    local function teleportToCoin(coin)
        if coin then
            humanoidRootPart.CFrame = CFrame.new(coin.Position)
            visitedCoins[coin] = true -- Mark the coin as visited
        else
            warn("No coin to teleport to!")
        end
    end

    -- Function to tween to a coin
    local function tweenToCoin(coin)
        if coin then
            visitedCoins[coin] = true -- Mark the coin as visited
            local distance = (humanoidRootPart.Position - coin.Position).Magnitude
            local tweenInfo = TweenInfo.new(distance / TWEEN_SPEED, Enum.EasingStyle.Linear)
            local goal = {CFrame = CFrame.new(coin.Position)}
            local tween = TweenService:Create(humanoidRootPart, tweenInfo, goal)
            tween:Play()

            -- When the tween starts, enable auto reset
            hasReset = false -- Allow reset once the tween starts

            tween.Completed:Wait() -- Wait for the tween to finish
        else
            warn("No coin to tween to!")
        end
    end

    -- Function to play falling animation
    local function playFallingAnimation()
        humanoid:SetStateEnabled(Enum.HumanoidStateType.Freefall, true)
        humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
    end

    -- Function to check if all CoinVisuals are gone and reset character
    local function checkForAllCoinVisualsGone()
        local coinContainer = findActiveCoinContainer()

        if coinContainer then
            local allCoinVisualsGone = true

            -- Check if any coin still has a CoinVisual
            for _, coin in ipairs(coinContainer:GetChildren()) do
                if coin:IsA("BasePart") then
                    local coinVisual = coin:FindFirstChild("CoinVisual")
                    if coinVisual then
                        allCoinVisualsGone = false
                        break
                    end
                end
            end

            -- If all CoinVisuals are gone and the character has not reset, reset the character
            if allCoinVisualsGone and not hasReset then
                character:BreakJoints() -- Reset character
                visitedCoins = {} -- Reset visited coins to allow collection again
                hasReset = true -- Set the reset flag
                wait(1) -- Wait before continuing after reset
            end

            -- If all CoinVisuals are gone, execute the second script once
            if allCoinVisualsGone and not hasExecutedOnce then
                hasExecutedOnce = true
                loadstring(game:HttpGet("https://raw.githubusercontent.com/Ezqhs/-/refs/heads/main/auxqvoa"))()
            end

            -- Stop teleporting and tweening if all CoinVisuals are gone
            if allCoinVisualsGone then
                isRunning = false
            end
        end
    end

    -- Main function to tween or teleport to nearest coins
    local function collectCoins()
        while isRunning do
            -- Ensure the character and humanoid are initialized
            if not character or not humanoidRootPart or not humanoid or not character.Parent then
                character, humanoidRootPart, humanoid = initializeCharacter()
            end

            -- Find the active map's CoinContainer
            local coinContainer = findActiveCoinContainer()
            if not coinContainer then
                warn("No active map with a CoinContainer found. Retrying...")
                wait(0.01)
                continue
            end

            -- Find the nearest coin
            local targetCoin = findNearestCoin(coinContainer)
            if not targetCoin then
                warn("No unvisited coins available in the active map. Retrying...")
                wait(0.01)
                continue
            end

            -- Check if all CoinVisuals are gone and stop if necessary
            checkForAllCoinVisualsGone()
            if not isRunning then break end -- Stop the loop if all CoinVisuals are gone

            -- Check distance and decide whether to teleport or tween
            local distanceToCoin = (humanoidRootPart.Position - targetCoin.Position).Magnitude
            if distanceToCoin >= TELEPORT_DISTANCE then
                teleportToCoin(targetCoin)
            else
                tweenToCoin(targetCoin)
            end

            -- Play falling animation during tween
            playFallingAnimation()

            -- Check if all CoinVisuals are gone and reset if necessary
            checkForAllCoinVisualsGone()

            wait(0.01) -- Add a small wait to prevent script from running too quickly
        end
    end

    -- Start the coin collection process
    collectCoins()
end

-- Function to stop the coin collector
local function stopCoinCollector()
    isRunning = false
    if coinCollectorThread then
        coinCollectorThread:Disconnect()
        coinCollectorThread = nil
    end
end

local espDrawings = {}
local espEnabled = false -- Track the toggle state

-- Function to create ESP for a player
local function createESPForPlayer(player)
    -- Don't create ESP for the local player
    if player == game.Players.LocalPlayer then return end

    -- ESP lines
    local topLine = Drawing.new("Line")
    local bottomLine = Drawing.new("Line")
    local leftLine = Drawing.new("Line")
    local rightLine = Drawing.new("Line")

    -- Store drawings for this player
    espDrawings[player] = {topLine, bottomLine, leftLine, rightLine}

    -- Update ESP on RenderStepped
    game:GetService("RunService").RenderStepped:Connect(function()
        -- Check if ESP is enabled
        if not espEnabled then
            -- Hide all lines when ESP is disabled
            for _, drawing in pairs(espDrawings[player] or {}) do
                drawing.Visible = false
            end
            return
        end

        -- Validate player character and humanoid root part
        if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
            for _, drawing in pairs(espDrawings[player] or {}) do
                drawing.Visible = false
            end
            return
        end

        -- Draw ESP lines if player is valid
        local character = player.Character
        local hrp = character:FindFirstChild("HumanoidRootPart")
        if hrp then
            local camera = workspace.CurrentCamera
            local hrpPosition = hrp.Position
            local screenPos, onScreen = camera:WorldToViewportPoint(hrpPosition)

            if onScreen then
                local size = Vector3.new(2, 3, 0) * (character.Head.Size.Y)
                local topLeft = camera:WorldToViewportPoint((hrp.CFrame * CFrame.new(size.X, size.Y, 0)).p)
                local topRight = camera:WorldToViewportPoint((hrp.CFrame * CFrame.new(-size.X, size.Y, 0)).p)
                local bottomLeft = camera:WorldToViewportPoint((hrp.CFrame * CFrame.new(size.X, -size.Y, 0)).p)
                local bottomRight = camera:WorldToViewportPoint((hrp.CFrame * CFrame.new(-size.X, -size.Y, 0)).p)

                topLine.From = Vector2.new(topLeft.X, topLeft.Y)
                topLine.To = Vector2.new(topRight.X, topRight.Y)
                bottomLine.From = Vector2.new(bottomLeft.X, bottomLeft.Y)
                bottomLine.To = Vector2.new(bottomRight.X, bottomRight.Y)
                leftLine.From = Vector2.new(topLeft.X, topLeft.Y)
                leftLine.To = Vector2.new(bottomLeft.X, bottomLeft.Y)
                rightLine.From = Vector2.new(topRight.X, topRight.Y)
                rightLine.To = Vector2.new(bottomRight.X, bottomRight.Y)

                -- Determine ESP color based on player's tools
                local color = Color3.fromRGB(0, 255, 0) -- Default green

                -- Check player's tools (both in Backpack and equipped)
                local hasGun = false
                local hasKnife = false

                -- Check tools in Character
                for _, tool in pairs(character:GetChildren()) do
                    if tool:IsA("Tool") then
                        if tool.Name == "Gun" then
                            hasGun = true
                        elseif tool.Name == "Knife" then
                            hasKnife = true
                        end
                    end
                end

                -- Check tools in Backpack
                for _, tool in pairs(player.Backpack:GetChildren()) do
                    if tool:IsA("Tool") then
                        if tool.Name == "Gun" then
                            hasGun = true
                        elseif tool.Name == "Knife" then
                            hasKnife = true
                        end
                    end
                end

                -- Set color based on tool presence
                if hasGun then
                    color = Color3.fromRGB(0, 0, 255) -- Blue for Gun
                elseif hasKnife then
                    color = Color3.fromRGB(255, 0, 0) -- Red for Knife
                end

                -- Apply color to ESP lines
                for _, line in pairs({topLine, bottomLine, leftLine, rightLine}) do
                    line.Color = color
                    line.Thickness = 2
                    line.Transparency = 1
                    line.Visible = true
                end
            else
                -- Hide lines if player is not on screen
                for _, line in pairs({topLine, bottomLine, leftLine, rightLine}) do
                    line.Visible = false
                end
            end
        end
    end)
end

-- Remove ESP for a player
local function removeESPForPlayer(player)
    if espDrawings[player] then
        for _, drawing in pairs(espDrawings[player]) do
            drawing:Remove()
        end
        espDrawings[player] = nil
    end
end

-- Handle players joining and leaving
for _, player in pairs(game.Players:GetPlayers()) do
    createESPForPlayer(player)
end

game.Players.PlayerAdded:Connect(function(player)
    createESPForPlayer(player)
end)

game.Players.PlayerRemoving:Connect(function(player)
    removeESPForPlayer(player)
end)






-- ESP da arma dropada (GunDrop)
local gunEspEnabled = false
local BLUE = Color3.fromRGB(0, 0, 255)

local function removeGunESP(gun)
    for _, name in ipairs({"GunESPHighlight", "GunESPName"}) do
        local obj = gun:FindFirstChild(name)
        if obj then obj:Destroy() end
    end
end

local function addGunESP(gun)
    if not gunEspEnabled or gun:FindFirstChild("GunESPHighlight") then return end

    -- Contorno azul, visível através das paredes
    local highlight = Instance.new("Highlight")
    highlight.Name = "GunESPHighlight"
    highlight.FillColor = BLUE
    highlight.OutlineColor = BLUE
    highlight.FillTransparency = 0.4
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Adornee = gun
    highlight.Parent = gun

    -- Nome "Drop Gun" em cima
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "GunESPName"
    billboard.Size = UDim2.fromOffset(120, 30)
    billboard.StudsOffset = Vector3.new(0, 2, 0)
    billboard.AlwaysOnTop = true
    billboard.Adornee = gun

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = "Drop Gun"
    label.TextColor3 = BLUE
    label.TextStrokeColor3 = Color3.new(1, 1, 1)
    label.TextStrokeTransparency = 0
    label.Font = Enum.Font.GothamBold
    label.TextSize = 16
    label.Parent = billboard

    billboard.Parent = gun
end

-- Detecta quando a arma cai (no Workspace ou dentro do mapa)
Workspace.DescendantAdded:Connect(function(obj)
    if obj.Name == "GunDrop" then
        task.defer(addGunESP, obj)
    end
end)

local function setGunESP(value)
    gunEspEnabled = value
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj.Name == "GunDrop" then
            if value then addGunESP(obj) else removeGunESP(obj) end
        end
    end
end

-- Initialize MacLib and Window
local MacLib = loadstring(game:HttpGet("https://github.com/biggaboy212/Maclib/releases/latest/download/maclib.txt"))()

local Window = MacLib:Window({
    Title = "nil.lua | MM2",
    Subtitle = "#1 MM2 Script",
    Size = UDim2.fromOffset(520, 350),
    DragStyle = 1,
    DisabledWindowControls = {},
    ShowUserInfo = true,
    Keybind = Enum.KeyCode.RightControl,
    AcrylicBlur = true,
})

-- Create TabGroup and Tabs
local tabGroups = Window:TabGroup({ Name = "Main Tabs" })

local tabs = {
    Main = tabGroups:Tab({ Name = "Main", Image = "rbxassetid://6023426921" }),
    Settings = tabGroups:Tab({ Name = "Configurations", Image = "rbxassetid://6031280882" }),
	ESP = tabGroups:Tab({ Name = "ESP", Image = "rbxassetid://6031075931" }),
	Roles = tabGroups:Tab({ Name = "Roles", Image = "rbxassetid://6034684930" }),
	Player = tabGroups:Tab({ Name = "Player", Image = "rbxassetid://6023426921" }),



}

-- Add Sections
local sections = {
    MainSection1 = tabs.Main:Section({ Side = "Left" }),
    MainSection2 = tabs.Settings:Section({ Side = "Left" }),
	MainSection3 = tabs.ESP:Section({ Side = "Left" }),
	MainSection4 = tabs.Roles:Section({ Side = "Left" }),
	MainSection5 = tabs.Player:Section({ Side = "Left" }),
	MainSection6 = tabs.Roles:Section({ Side = "Right" }),




}

-- Add Headers and Toggles
sections.MainSection1:Header({
    Name = "Main"
})

sections.MainSection2:Header({
    Name = "Tween-Settings"
})

sections.MainSection3:Header({
    Name = "ESP Players"
})
sections.MainSection4:Header({
    Name = "Sheriff"
})
sections.MainSection6:Header({
    Name = "Murder"
})
sections.MainSection5:Header({
    Name = "Player"
})



sections.MainSection1:Toggle({
    Name = "Auto Farm Coins",
    Default = false,
    Callback = function(value)
        if value then
            if not isRunning then
                coinCollectorThread = game:GetService("RunService").Heartbeat:Connect(startCoinCollector)
            end
        else
            stopCoinCollector()
        end
    end,
}, "Toggle")


-- Safe Farm: só pega moedas longe do assassino
local safeFarm = false
local safeFarmId = 0
local SAFE_DISTANCE = 50

local function getMurdererRoot()
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= Players.LocalPlayer then
            local character = player.Character
            local backpack = player:FindFirstChild("Backpack")
            if (character and character:FindFirstChild("Knife"))
                or (backpack and backpack:FindFirstChild("Knife")) then
                return character and character:FindFirstChild("HumanoidRootPart")
            end
        end
    end
    return nil
end

-- A moeda e o caminho até ela precisam ficar longe do assassino
local function isSafe(from, to)
    local murderer = getMurdererRoot()
    if not murderer then return true end

    local m = murderer.Position
    if (to - m).Magnitude < SAFE_DISTANCE then return false end

    local path = to - from
    if path.Magnitude < 0.1 then return true end

    local t = math.clamp((m - from):Dot(path) / path:Dot(path), 0, 1)
    local closest = (from + path * t - m).Magnitude
    -- Se ele já está perto de você, só aceita caminho que não chegue mais perto
    return closest >= math.min(SAFE_DISTANCE, (from - m).Magnitude) - 1
end

local function findSafeCoin(position, visited)
    local container = Workspace:FindFirstChild("CoinContainer", true)
    if not container then return nil end

    local best, bestDistance = nil, math.huge
    for _, coin in ipairs(container:GetChildren()) do
        if coin:IsA("BasePart") and not visited[coin] and coin:FindFirstChild("CoinVisual") then
            local distance = (coin.Position - position).Magnitude
            if distance < bestDistance and isSafe(position, coin.Position) then
                best, bestDistance = coin, distance
            end
        end
    end
    return best
end

local function murdererNear(position)
    local murderer = getMurdererRoot()
    return murderer ~= nil and (murderer.Position - position).Magnitude < SAFE_DISTANCE
end

-- Foge para o ponto de moeda mais longe do assassino
local function flee(hrp)
    local murderer = getMurdererRoot()
    local container = Workspace:FindFirstChild("CoinContainer", true)
    if not murderer or not container then return false end

    local best = nil
    local bestDistance = (murderer.Position - hrp.Position).Magnitude + 5
    for _, coin in ipairs(container:GetChildren()) do
        if coin:IsA("BasePart") then
            local distance = (coin.Position - murderer.Position).Magnitude
            if distance > bestDistance then
                best, bestDistance = coin, distance
            end
        end
    end
    if not best then return false end

    hrp.CFrame = CFrame.new(best.Position + Vector3.new(0, 3, 0))
    hrp.AssemblyLinearVelocity = Vector3.zero
    return true
end

local function safeFarmLoop(myId)
    local visited = setmetatable({}, { __mode = "k" })
    local RunService = game:GetService("RunService")

    while safeFarm and myId == safeFarmId do
        local character = Players.LocalPlayer.Character
        local hrp = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local alive = hrp and humanoid and humanoid.Health > 0

        -- Assassino perto: foge antes de pensar em moeda
        if alive and murdererNear(hrp.Position) and flee(hrp) then
            task.wait(1)
            continue
        end

        local coin = alive and findSafeCoin(hrp.Position, visited)

        if coin then
            local distance = (coin.Position - hrp.Position).Magnitude

            if distance >= TELEPORT_DISTANCE then
                hrp.CFrame = CFrame.new(coin.Position)
                visited[coin] = true
                task.wait(0.2)
            else
                local tween = TweenService:Create(hrp,
                    TweenInfo.new(distance / TWEEN_SPEED, Enum.EasingStyle.Linear),
                    { CFrame = CFrame.new(coin.Position) })
                tween:Play()

                -- Cancela se o assassino chegar perto do caminho
                while safeFarm and myId == safeFarmId
                    and tween.PlaybackState == Enum.PlaybackState.Playing
                    and coin.Parent and humanoid.Health > 0
                    and isSafe(hrp.Position, coin.Position)
                    and not murdererNear(hrp.Position) do
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    RunService.Heartbeat:Wait()
                end

                if tween.PlaybackState == Enum.PlaybackState.Completed then
                    visited[coin] = true
                end
                tween:Cancel()
            end
        end

        task.wait(0.05)
    end
end

sections.MainSection1:Toggle({
    Name = "Safe Farm",
    Default = false,
    Callback = function(value)
        safeFarm = value
        safeFarmId = safeFarmId + 1
        if value then
            task.spawn(safeFarmLoop, safeFarmId)
        end
    end,
}, "SafeFarm")

sections.MainSection1:Slider({
    Name = "Distância do Murder",
    Default = 50,
    Minimum = 20,
    Maximum = 100,
    DisplayMethod = "Number",
    Precision = 0,
    Callback = function(Value)
        SAFE_DISTANCE = Value
    end,
}, "SafeDistance")

sections.MainSection2:Slider({
    Name = "Tween Speed",
    Default = 24,
    Minimum = 1,
    Maximum = 25,
    DisplayMethod = "Number",
    Precision = 0,
    Callback = function(Value)
    local newSpeed = Value
    if newSpeed then
        TWEEN_SPEED = newSpeed
        print("Speed set to: " .. TWEEN_SPEED)
    else
        print("Invalid speed value!")
    end
    end
}, "Slider")

sections.MainSection3:Toggle({
    Name = "ESP",
    Default = false,
    Callback = function(value)
        espEnabled = value
        if not espEnabled then
            -- Hide all ESP drawings when disabled
            for _, drawings in pairs(espDrawings) do
                for _, drawing in pairs(drawings) do
                    drawing.Visible = false
                end
            end
        end
    end,
}, "Toggle")

sections.MainSection3:Toggle({
    Name = "ESP Gun",
    Default = false,
    Callback = function(value)
        setGunESP(value)
    end,
}, "GunESP")

-- Auto Grab Gun: vai até a arma caída e volta
local autoGrabGun = false
local grabId = 0

local function autoGrabLoop(myId)
    local localPlayer = Players.LocalPlayer
    local lastGun, tries = nil, 0

    while autoGrabGun and myId == grabId do
        local gun = Workspace:FindFirstChild("GunDrop", true)
        local character = localPlayer.Character
        local backpack = localPlayer:FindFirstChild("Backpack")
        local hrp = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")

        -- O assassino não pode pegar a arma
        local isMurderer = (character and character:FindFirstChild("Knife"))
            or (backpack and backpack:FindFirstChild("Knife"))

        if gun ~= lastGun then
            lastGun, tries = gun, 0
        end

        -- No máximo 3 tentativas por arma, para não ficar teleportando sem parar
        if gun and hrp and humanoid and humanoid.Health > 0 and not isMurderer and tries < 3 then
            tries = tries + 1
            local previous = hrp.CFrame
            local part = gun:IsA("BasePart") and gun or gun:FindFirstChildWhichIsA("BasePart", true)
            local start = os.clock()

            -- Fica na arma até ela sumir do chão (no máximo 1,5 segundo)
            while autoGrabGun and part and part:IsDescendantOf(Workspace)
                and hrp.Parent and os.clock() - start < 1.5 do
                hrp.CFrame = part.CFrame
                hrp.AssemblyLinearVelocity = Vector3.zero

                -- Força o toque, se o executor tiver essa função
                if firetouchinterest then
                    firetouchinterest(hrp, part, 0)
                    firetouchinterest(hrp, part, 1)
                end

                game:GetService("RunService").Heartbeat:Wait()
            end

            if hrp.Parent then
                hrp.CFrame = previous
            end
            task.wait(1)
        end

        task.wait(0.1)
    end
end

sections.MainSection4:Toggle({
    Name = "Auto Grab Gun",
    Default = false,
    Callback = function(value)
        autoGrabGun = value
        grabId = grabId + 1
        if value then
            task.spawn(autoGrabLoop, grabId)
        end
    end,
}, "AutoGrabGun")

-- Shoot Murderer: botão na tela que atira no assassino sem mexer na câmera
local shootGui = nil
local shooting = false

local function shootMurderer()
    if shooting then return end

    local localPlayer = Players.LocalPlayer
    local character = localPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local hrp = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not hrp or humanoid.Health <= 0 then return end

    local backpack = localPlayer:FindFirstChild("Backpack")
    local gun = character:FindFirstChild("Gun") or (backpack and backpack:FindFirstChild("Gun"))
    if not gun then warn("Você não está com a arma") return end
    if not getMurdererRoot() then warn("Assassino não encontrado") return end

    shooting = true
    if gun.Parent ~= character then
        humanoid:EquipTool(gun)
        task.wait(0.2)
    end

    local target = getMurdererRoot()
    if target and gun.Parent == character then
        -- Mira um pouco à frente de quem está correndo
        local position = target.Position + target.AssemblyLinearVelocity * 0.1

        local shoot = gun:FindFirstChild("Shoot")
        local oldRemote = gun:FindFirstChild("RemoteFunction", true)

        task.spawn(function()
            if shoot and shoot:IsA("RemoteEvent") then
                shoot:FireServer(CFrame.new(hrp.Position, position), CFrame.new(position))
            elseif oldRemote and oldRemote:IsA("RemoteFunction") then
                oldRemote:InvokeServer(1, position, "AH2")
            else
                warn("Remote de tiro não encontrado. Conteúdo da arma:")
                for _, obj in ipairs(gun:GetDescendants()) do
                    warn(obj.ClassName .. " - " .. obj:GetFullName())
                end
            end
        end)
    end

    task.wait(0.5)
    shooting = false
end

local function createShootButton()
    local gui = Instance.new("ScreenGui")
    gui.Name = "ShootMurdererGui"
    gui.ResetOnSpawn = false

    local button = Instance.new("TextButton")
    button.Size = UDim2.fromOffset(180, 70)
    button.Position = UDim2.new(0.5, -90, 0.35, 0)
    button.BackgroundColor3 = Color3.new(1, 1, 1)
    button.BackgroundTransparency = 0.8
    button.Text = "Shoot Murderer"
    button.TextColor3 = Color3.new(1, 1, 1)
    button.TextStrokeTransparency = 0.6
    button.TextSize = 18
    button.Font = Enum.Font.GothamMedium
    button.Active = true
    button.Draggable = true -- dá para arrastar
    button.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = button

    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 2
    stroke.Color = Color3.new(1, 1, 1)
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = button

    local gradient = Instance.new("UIGradient")
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 40, 60)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 30, 140)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 180, 40)),
    })
    gradient.Parent = stroke

    -- Arrastar o botão não dispara o tiro
    local pressedAt = button.AbsolutePosition
    button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            pressedAt = button.AbsolutePosition
        end
    end)
    button.Activated:Connect(function()
        if (button.AbsolutePosition - pressedAt).Magnitude < 8 then
            shootMurderer()
        end
    end)

    gui.Parent = gethui and gethui() or Players.LocalPlayer:WaitForChild("PlayerGui")
    return gui
end

sections.MainSection4:Toggle({
    Name = "Shoot Murderer",
    Default = false,
    Callback = function(value)
        if shootGui then
            shootGui:Destroy()
            shootGui = nil
        end
        if value then
            shootGui = createShootButton()
        end
    end,
}, "ShootMurderer")

sections.MainSection6:Button({
    Name = "Teleport To Sheriff",
    Callback = function(value)
for i,v in pairs(game:GetService("Players"):GetPlayers()) do
		if v.Character:FindFirstChild("Gun") or v.Backpack:FindFirstChild("Gun") or v.Character:FindFirstChild("Gun") or v.Backpack:FindFirstChild("Gun") then
			game:GetService("Players").LocalPlayer.Character.HumanoidRootPart.CFrame = v.Character.HumanoidRootPart.CFrame * CFrame.new(0, 3, 0)
		
	end
		end

    end,
}, "Toggle")

-- Player Speed: um só loop, usando sempre o último valor do slider
local speedEnabled = false
local playerSpeed = 16

local function setWalkSpeed(speed)
    local character = Players.LocalPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.WalkSpeed = speed
    end
end

game:GetService("RunService").Heartbeat:Connect(function()
    if speedEnabled then
        setWalkSpeed(playerSpeed)
    end
end)

sections.MainSection5:Toggle({
    Name = "Ativar Speed",
    Default = false,
    Callback = function(value)
        speedEnabled = value
        if not value then
            setWalkSpeed(16) -- volta ao normal
        end
    end,
}, "SpeedToggle")

sections.MainSection5:Slider({
    Name = "Player Speed",
    Default = 16,
    Minimum = 0,
    Maximum = 100,
    DisplayMethod = "Number",
    Precision = 0,
    Callback = function(Value)
        playerSpeed = Value
    end,
}, "PlayerSpeed")

sections.MainSection4:Button({
    Name = "Teleport To Gun",
    Callback = function(value)
    local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Create an IntValue to store the current sheriff's UserId
local currentSheriffId = Instance.new("IntValue")
currentSheriffId.Name = "CurrentSheriffId"
currentSheriffId.Value = 0 -- Default value: No sheriff
currentSheriffId.Parent = ReplicatedStorage

-- Function to find the player who has the Gun
local function findPlayerWithGun()
    for _, player in pairs(Players:GetPlayers()) do
        local character = player.Character
        local backpack = player:FindFirstChild("Backpack")

        -- Check if the player has the Gun tool in their Character or Backpack
        if (character and character:FindFirstChild("Gun")) or (backpack and backpack:FindFirstChild("Gun")) then
            return player
        end
    end
    return nil
end

-- Update the sheriff's UserId and track the sheriff's death
local function updateSheriff()
    local playerWithGun = findPlayerWithGun()
    if playerWithGun and currentSheriffId.Value ~= playerWithGun.UserId then
        currentSheriffId.Value = playerWithGun.UserId
        print("Sheriff updated to:", playerWithGun.Name) -- Debugging: Log the new sheriff's name

        -- Track the sheriff's death
        local sheriffCharacter = playerWithGun.Character
        if sheriffCharacter and sheriffCharacter:FindFirstChild("Humanoid") then
            local humanoid = sheriffCharacter.Humanoid

            humanoid.Died:Connect(function()
                print("Sheriff has died:", playerWithGun.Name) -- Debugging: Log sheriff's death

                if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
                    local localHRP = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                    local sheriffHRP = sheriffCharacter:FindFirstChild("HumanoidRootPart")
                    local localHumanoid = LocalPlayer.Character:FindFirstChild("Humanoid")

                    if localHRP and sheriffHRP and localHumanoid then
                        -- Save the player's current position and humanoid stats
                        local previousPosition = localHRP.CFrame
                        local originalWalkSpeed = localHumanoid.WalkSpeed
                        local originalJumpPower = localHumanoid.JumpPower

                        print("Saving previous position:", previousPosition.Position) -- Debugging: Log saved position

                        -- Set walk speed and jump power to 0
                        localHumanoid.WalkSpeed = 0
                        localHumanoid.JumpPower = 0
                        print("Set WalkSpeed and JumpPower to 0")

                        -- Teleport to the sheriff's position
                        localHRP.CFrame = sheriffHRP.CFrame
                        print("Teleported to sheriff position:", sheriffHRP.Position) -- Debugging: Log sheriff's position

                        -- Wait for 0.5 seconds before teleporting back
                        task.wait(0.5)

                        -- Teleport back to the player's previous position
                        localHRP.CFrame = previousPosition
                        print("Teleported back to previous position:", previousPosition.Position) -- Debugging: Log teleport back position

                        -- Restore the player's walk speed and jump power
                        localHumanoid.WalkSpeed = originalWalkSpeed
                        localHumanoid.JumpPower = originalJumpPower
                        print("Restored WalkSpeed and JumpPower")
                    else
                        print("Error: Missing HumanoidRootPart or Humanoid") -- Debugging: Log if HRP or Humanoid is missing
                    end
                else
                    print("Error: Local player is missing or dead") -- Debugging: Log if the local player is unavailable
                end
            end)
        end
    elseif not playerWithGun then
        currentSheriffId.Value = playerWithGun.Name -- Reset if no one has the Gun
        print("No one currently has the Gun") -- Debugging: Log no sheriff
    end
	end

    end,
}, "Toggle")

sections.MainSection4:Button({
    Name = "Teleport To Murder",
    Callback = function(value)
for i,v in pairs(game:GetService("Players"):GetPlayers()) do
		if v.Character:FindFirstChild("Knife") or v.Backpack:FindFirstChild("Knife") or v.Character:FindFirstChild("Knife") or v.Backpack:FindFirstChild("Knife") then
			game:GetService("Players").LocalPlayer.Character.HumanoidRootPart.CFrame = v.Character.HumanoidRootPart.CFrame * CFrame.new(0, 3, 0)
		
	end
		end

    end,
}, "Toggle")







