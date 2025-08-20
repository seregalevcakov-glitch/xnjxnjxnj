-- Results Menu LocalScript для Roblox
-- Поместить в StarterGui или StarterPlayerScripts
-- Стилизован под твой игровой интерфейс

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Ждем RemoteEvent'ы
local RoundResultsEvent = ReplicatedStorage:WaitForChild("RoundResultsEvent")
local LevelChosenNotification = ReplicatedStorage:WaitForChild("LevelChosenNotification", 10)

-- Переменные для отслеживания
local currentGui = nil
local backgroundMusic = nil
local isMenuOpen = false
local currentMapName = "Стандартная арена"

-- Конфигурация карт (сопоставление с именами от level spawner'а)
local MAPS_CONFIG = {
    ["level1"] = {
        name = "Заброшенный город",
        image = "rbxassetid://0" -- Замени на ID картинки
    },
    ["level2"] = {
        name = "Темный лес",
        image = "rbxassetid://0" -- Замени на ID картинки
    },
    ["level3"] = {
        name = "Индустриальная зона", 
        image = "rbxassetid://0" -- Замени на ID картинки
    },
    ["level4"] = {
        name = "Пустынные руины",
        image = "rbxassetid://0" -- Замени на ID картинки
    },
    ["level5"] = {
        name = "Ледяные пещеры",
        image = "rbxassetid://0" -- Замени на ID картинки
    },
    ["level6"] = {
        name = "Вулканическая база",
        image = "rbxassetid://0" -- Замени на ID картинки
    }
}

-- Конфигурация цветов (серая схема)
local COLORS = {
    background = Color3.fromRGB(55, 55, 65),           -- Темно-серый фон
    cardBackground = Color3.fromRGB(70, 70, 80),       -- Фон карточек
    primary = Color3.fromRGB(120, 120, 130),           -- Основной серый
    secondary = Color3.fromRGB(140, 140, 150),         -- Светлый серый
    accent = Color3.fromRGB(200, 180, 100),            -- Золотой акцент
    green = Color3.fromRGB(16, 185, 129),              -- Зеленый для выживших
    red = Color3.fromRGB(239, 68, 68),                 -- Красный для поражения
    white = Color3.fromRGB(255, 255, 255),             -- Белый текст
    gray = Color3.fromRGB(200, 200, 210),              -- Серый текст
    darkGray = Color3.fromRGB(90, 90, 100)             -- Темно-серый
}

-- Создание GUI
local function createResultsGUI()
    -- Удаляем любые существующие Results GUI (защита от перезагрузки скрипта)
    local existingGuis = playerGui:GetChildren()
    for _, gui in pairs(existingGuis) do
        if gui.Name == "ResultsMenuGui" then
            gui:Destroy()
            print("[Results GUI] Удален старый GUI при перезагрузке скрипта")
        end
    end
    
    if currentGui then
        currentGui:Destroy()
    end
    
    -- Основной ScreenGui - работает даже если игрок мертв
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "ResultsMenuGui"
    screenGui.Parent = playerGui
    screenGui.ResetOnSpawn = false
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.IgnoreGuiInset = false
    screenGui.DisplayOrder = 10 -- Поверх других GUI
    
    -- Убираем затемненный фон для бесцветных тонов
    
    -- Основной фрейм меню
    local mainFrame = Instance.new("Frame")
    mainFrame.Name = "MainFrame"
    mainFrame.Size = UDim2.new(0, 400, 0, 520)
    mainFrame.Position = UDim2.new(0.5, -200, 0.5, -260)
    mainFrame.BackgroundColor3 = COLORS.background
    mainFrame.BorderSizePixel = 0
    mainFrame.Parent = screenGui
    
    -- Скругленные углы
    local mainCorner = Instance.new("UICorner")
    mainCorner.CornerRadius = UDim.new(0, 16)
    mainCorner.Parent = mainFrame
    
    -- Градиент фона (серый)
    local gradient = Instance.new("UIGradient")
    gradient.Color = ColorSequence.new{
        ColorSequenceKeypoint.new(0, COLORS.background),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 70, 85))
    }
    gradient.Rotation = 45
    gradient.Parent = mainFrame
    
    -- Обводка
    local stroke = Instance.new("UIStroke")
    stroke.Color = COLORS.primary
    stroke.Thickness = 2
    stroke.Transparency = 0.3
    stroke.Parent = mainFrame
    
    -- Кнопка закрытия
    local closeButton = Instance.new("TextButton")
    closeButton.Name = "CloseButton"
    closeButton.Size = UDim2.new(0, 32, 0, 32)
    closeButton.Position = UDim2.new(1, -40, 0, 8)
    closeButton.BackgroundColor3 = COLORS.red
    closeButton.BackgroundTransparency = 0.2
    closeButton.Text = "✕"
    closeButton.TextColor3 = COLORS.white
    closeButton.TextSize = 16
    closeButton.Font = Enum.Font.GothamBold
    closeButton.Parent = mainFrame
    
    local closeCorner = Instance.new("UICorner")
    closeCorner.CornerRadius = UDim.new(1, 0)
    closeCorner.Parent = closeButton
    
    -- Иконка результата
    local iconFrame = Instance.new("Frame")
    iconFrame.Name = "IconFrame"
    iconFrame.Size = UDim2.new(0, 80, 0, 80)
    iconFrame.Position = UDim2.new(0.5, -40, 0, 20)
    iconFrame.BackgroundColor3 = COLORS.primary
    iconFrame.BorderSizePixel = 0
    iconFrame.Parent = mainFrame
    
    local iconCorner = Instance.new("UICorner")
    iconCorner.CornerRadius = UDim.new(1, 0)
    iconCorner.Parent = iconFrame
    
    local iconGradient = Instance.new("UIGradient")
    iconGradient.Color = ColorSequence.new{
        ColorSequenceKeypoint.new(0, COLORS.primary),
        ColorSequenceKeypoint.new(1, COLORS.secondary)
    }
    iconGradient.Rotation = 45
    iconGradient.Parent = iconFrame
    
    -- Текст иконки (эмодзи)
    local iconLabel = Instance.new("TextLabel")
    iconLabel.Name = "IconLabel"
    iconLabel.Size = UDim2.new(1, 0, 1, 0)
    iconLabel.Position = UDim2.new(0, 0, 0, 0)
    iconLabel.BackgroundTransparency = 1
    iconLabel.Text = "🏆"
    iconLabel.TextColor3 = COLORS.white
    iconLabel.TextSize = 32
    iconLabel.Font = Enum.Font.GothamBold
    iconLabel.Parent = iconFrame
    
    -- Заголовок результата
    local titleLabel = Instance.new("TextLabel")
    titleLabel.Name = "TitleLabel"
    titleLabel.Size = UDim2.new(1, -40, 0, 60)
    titleLabel.Position = UDim2.new(0, 20, 0, 110)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Text = "WINNER!"
    titleLabel.TextColor3 = COLORS.accent
    titleLabel.TextSize = 36
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.TextStrokeTransparency = 0.5
    titleLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    titleLabel.Parent = mainFrame
    
    -- Картинка уровня с красивой анимацией
    local levelImageFrame = Instance.new("Frame")
    levelImageFrame.Name = "LevelImageFrame"
    levelImageFrame.Size = UDim2.new(1, -40, 0, 80)
    levelImageFrame.Position = UDim2.new(0, 20, 0, 180)
    levelImageFrame.BackgroundColor3 = COLORS.cardBackground
    levelImageFrame.BorderSizePixel = 0
    levelImageFrame.Parent = mainFrame
    
    local levelImageCorner = Instance.new("UICorner")
    levelImageCorner.CornerRadius = UDim.new(0, 12)
    levelImageCorner.Parent = levelImageFrame
    
    local levelImage = Instance.new("ImageLabel")
    levelImage.Name = "LevelImage"
    levelImage.Size = UDim2.new(1, 0, 1, 0)
    levelImage.Position = UDim2.new(0, 0, 0, 0)
    levelImage.BackgroundTransparency = 1
    levelImage.Image = "rbxassetid://0" -- Будет установлено позже
    levelImage.ScaleType = Enum.ScaleType.Crop
    levelImage.Parent = levelImageFrame
    
    local levelImageCorner2 = Instance.new("UICorner")
    levelImageCorner2.CornerRadius = UDim.new(0, 12)
    levelImageCorner2.Parent = levelImage
    
    -- Градиент поверх изображения для текста
    local imageOverlay = Instance.new("Frame")
    imageOverlay.Size = UDim2.new(1, 0, 1, 0)
    imageOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    imageOverlay.BackgroundTransparency = 0.4
    imageOverlay.BorderSizePixel = 0
    imageOverlay.Parent = levelImage
    
    local overlayCorner = Instance.new("UICorner")
    overlayCorner.CornerRadius = UDim.new(0, 12)
    overlayCorner.Parent = imageOverlay
    
    -- Название карты поверх изображения
    local mapNameLabel = Instance.new("TextLabel")
    mapNameLabel.Name = "MapNameLabel"
    mapNameLabel.Size = UDim2.new(1, -20, 1, 0)
    mapNameLabel.Position = UDim2.new(0, 10, 0, 0)
    mapNameLabel.BackgroundTransparency = 1
    mapNameLabel.Text = currentMapName
    mapNameLabel.TextColor3 = COLORS.white
    mapNameLabel.TextSize = 16
    mapNameLabel.Font = Enum.Font.GothamBold
    mapNameLabel.TextXAlignment = Enum.TextXAlignment.Left
    mapNameLabel.TextYAlignment = Enum.TextYAlignment.Center
    mapNameLabel.TextStrokeTransparency = 0.3
    mapNameLabel.Parent = levelImage

    -- Контейнер для статистики (смещен ниже картинки)
    local statsFrame = Instance.new("ScrollingFrame")
    statsFrame.Name = "StatsFrame"
    statsFrame.Size = UDim2.new(1, -40, 0, 190) -- Уменьшил высоту из-за картинки
    statsFrame.Position = UDim2.new(0, 20, 0, 270) -- Опустил ниже картинки
    statsFrame.BackgroundTransparency = 1
    statsFrame.BorderSizePixel = 0
    statsFrame.ScrollBarThickness = 4
    statsFrame.ScrollBarImageColor3 = COLORS.primary
    statsFrame.ScrollingDirection = Enum.ScrollingDirection.Y
    statsFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
    statsFrame.Parent = mainFrame
    
    -- Кнопка продолжить
    local continueButton = Instance.new("TextButton")
    continueButton.Name = "ContinueButton"
    continueButton.Size = UDim2.new(1, -40, 0, 50)
    continueButton.Position = UDim2.new(0, 20, 1, -70)
    continueButton.BackgroundColor3 = COLORS.primary
    continueButton.Text = "Продолжить"
    continueButton.TextColor3 = COLORS.white
    continueButton.TextSize = 18
    continueButton.Font = Enum.Font.GothamBold
    continueButton.Parent = mainFrame
    
    local continueCorner = Instance.new("UICorner")
    continueCorner.CornerRadius = UDim.new(0, 12)
    continueCorner.Parent = continueButton
    
    local continueGradient = Instance.new("UIGradient")
    continueGradient.Color = ColorSequence.new{
        ColorSequenceKeypoint.new(0, COLORS.primary),
        ColorSequenceKeypoint.new(1, COLORS.secondary)
    }
    continueGradient.Rotation = 45
    continueGradient.Parent = continueButton
    
    currentGui = screenGui
    
    return {
        screenGui = screenGui,
        mainFrame = mainFrame,
        iconFrame = iconFrame,
        iconLabel = iconLabel,
        titleLabel = titleLabel,
        statsFrame = statsFrame,
        closeButton = closeButton,
        continueButton = continueButton,
        levelImageFrame = levelImageFrame,
        levelImage = levelImage,
        mapNameLabel = mapNameLabel
    }
end

-- Создание элемента статистики
local function createStatItem(parent, iconText, labelText, valueText, yPosition)
    local statFrame = Instance.new("Frame")
    statFrame.Name = "StatFrame"
    statFrame.Size = UDim2.new(1, 0, 0, 60)
    statFrame.Position = UDim2.new(0, 0, 0, yPosition)
    statFrame.BackgroundColor3 = COLORS.cardBackground
    statFrame.BorderSizePixel = 0
    statFrame.Parent = parent
    
    local statCorner = Instance.new("UICorner")
    statCorner.CornerRadius = UDim.new(0, 12)
    statCorner.Parent = statFrame
    
    -- Тонкая обводка
    local statStroke = Instance.new("UIStroke")
    statStroke.Color = COLORS.primary
    statStroke.Thickness = 1
    statStroke.Transparency = 0.7
    statStroke.Parent = statFrame
    
    -- Иконка статистики
    local iconFrame = Instance.new("Frame")
    iconFrame.Size = UDim2.new(0, 40, 0, 40)
    iconFrame.Position = UDim2.new(0, 15, 0.5, -20)
    iconFrame.BackgroundColor3 = COLORS.primary
    iconFrame.BorderSizePixel = 0
    iconFrame.Parent = statFrame
    
    local iconCorner = Instance.new("UICorner")
    iconCorner.CornerRadius = UDim.new(0, 8)
    iconCorner.Parent = iconFrame
    
    local iconLabel = Instance.new("TextLabel")
    iconLabel.Size = UDim2.new(1, 0, 1, 0)
    iconLabel.BackgroundTransparency = 1
    iconLabel.Text = iconText
    iconLabel.TextColor3 = COLORS.white
    iconLabel.TextSize = 20
    iconLabel.Font = Enum.Font.GothamBold
    iconLabel.Parent = iconFrame
    
    -- Текст названия
    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(0, 120, 1, 0)
    nameLabel.Position = UDim2.new(0, 70, 0, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = labelText
    nameLabel.TextColor3 = COLORS.gray
    nameLabel.TextSize = 16
    nameLabel.Font = Enum.Font.Gotham
    nameLabel.TextXAlignment = Enum.TextXAlignment.Left
    nameLabel.Parent = statFrame
    
    -- Текст значения
    local valueLabel = Instance.new("TextLabel")
    valueLabel.Size = UDim2.new(0, 150, 1, 0)
    valueLabel.Position = UDim2.new(1, -165, 0, 0)
    valueLabel.BackgroundTransparency = 1
    valueLabel.Text = valueText
    valueLabel.TextColor3 = COLORS.accent
    valueLabel.TextSize = 16
    valueLabel.Font = Enum.Font.GothamBold
    valueLabel.TextXAlignment = Enum.TextXAlignment.Right
    valueLabel.Parent = statFrame
    
    return statFrame
end

-- Создание списка выживших
local function createSurvivorsList(parent, survivors, yPosition)
    if #survivors == 0 then
        return yPosition
    end
    
    local survivorsFrame = Instance.new("Frame")
    survivorsFrame.Name = "SurvivorsFrame"
    survivorsFrame.Size = UDim2.new(1, 0, 0, 50 + #survivors * 30)
    survivorsFrame.Position = UDim2.new(0, 0, 0, yPosition)
    survivorsFrame.BackgroundColor3 = COLORS.cardBackground
    survivorsFrame.BorderSizePixel = 0
    survivorsFrame.Parent = parent
    
    local survivorsCorner = Instance.new("UICorner")
    survivorsCorner.CornerRadius = UDim.new(0, 12)
    survivorsCorner.Parent = survivorsFrame
    
    local survivorsStroke = Instance.new("UIStroke")
    survivorsStroke.Color = COLORS.green
    survivorsStroke.Thickness = 1
    survivorsStroke.Transparency = 0.7
    survivorsStroke.Parent = survivorsFrame
    
    -- Заголовок выживших
    local titleFrame = Instance.new("Frame")
    titleFrame.Size = UDim2.new(1, 0, 0, 50)
    titleFrame.BackgroundTransparency = 1
    titleFrame.Parent = survivorsFrame
    
    local iconFrame = Instance.new("Frame")
    iconFrame.Size = UDim2.new(0, 40, 0, 40)
    iconFrame.Position = UDim2.new(0, 15, 0, 5)
    iconFrame.BackgroundColor3 = COLORS.green
    iconFrame.BorderSizePixel = 0
    iconFrame.Parent = titleFrame
    
    local iconCorner = Instance.new("UICorner")
    iconCorner.CornerRadius = UDim.new(0, 8)
    iconCorner.Parent = iconFrame
    
    local iconLabel = Instance.new("TextLabel")
    iconLabel.Size = UDim2.new(1, 0, 1, 0)
    iconLabel.BackgroundTransparency = 1
    iconLabel.Text = "👥"
    iconLabel.TextColor3 = COLORS.white
    iconLabel.TextSize = 20
    iconLabel.Font = Enum.Font.GothamBold
    iconLabel.Parent = iconFrame
    
    local titleLabel = Instance.new("TextLabel")
    titleLabel.Size = UDim2.new(1, -70, 1, 0)
    titleLabel.Position = UDim2.new(0, 70, 0, 0)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Text = "Выжившие игроки"
    titleLabel.TextColor3 = COLORS.gray
    titleLabel.TextSize = 16
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    titleLabel.Parent = titleFrame
    
    -- Список игроков
    for i, survivorName in ipairs(survivors) do
        local playerLabel = Instance.new("TextLabel")
        playerLabel.Size = UDim2.new(1, -30, 0, 25)
        playerLabel.Position = UDim2.new(0, 30, 0, 45 + (i-1) * 30)
        playerLabel.BackgroundTransparency = 1
        playerLabel.Text = "• " .. survivorName
        playerLabel.TextColor3 = COLORS.green
        playerLabel.TextSize = 14
        playerLabel.Font = Enum.Font.Gotham
        playerLabel.TextXAlignment = Enum.TextXAlignment.Left
        playerLabel.Parent = survivorsFrame
    end
    
    return yPosition + 60 + #survivors * 30
end

-- Функция отображения результатов
local function showResults(resultData)
    print("[Results GUI] Показ результатов, игрок мертв:", not player.Character or player.Character.Humanoid.Health <= 0)
    
    local guiElements = createResultsGUI()
    isMenuOpen = true
    
    -- Обработчик закрытия меню (упрощенный для работы с мертвыми игроками)
    local function closeMenu()
        print("[Results GUI] Закрытие меню...")
        isMenuOpen = false
        
        -- Останавливаем музыку
        if backgroundMusic then
            backgroundMusic:Stop()
            backgroundMusic:Destroy()
            backgroundMusic = nil
        end
        
        -- Прямое удаление GUI без анимации для мертвых игроков
        local isPlayerDead = not player.Character or player.Character.Humanoid.Health <= 0
        
        if isPlayerDead then
            print("[Results GUI] Игрок мертв - прямое закрытие")
            if currentGui then
                currentGui:Destroy()
                currentGui = nil
                print("[Results GUI] Меню закрыто (прямое)!")
            end
        else
            -- Анимация закрытия для живых игроков
            local closeTween = TweenService:Create(
                guiElements.mainFrame,
                TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In),
                {
                    Size = UDim2.new(0, 0, 0, 0),
                    Position = UDim2.new(0.5, 0, 0.5, 0)
                }
            )
            closeTween:Play()
            
            closeTween.Completed:Connect(function()
                if currentGui then
                    currentGui:Destroy()
                    currentGui = nil
                    print("[Results GUI] Меню закрыто (с анимацией)!")
                end
            end)
        end
    end
    
    -- Подключаем обработчики кнопок с усиленной отладкой
    if guiElements.closeButton then
        guiElements.closeButton.MouseButton1Click:Connect(function()
            print("[Results GUI] Нажата кнопка закрытия")
            closeMenu()
        end)
        print("[Results GUI] Обработчик кнопки закрытия подключен")
    else
        print("[Results GUI] ОШИБКА: Кнопка закрытия не найдена!")
    end
    
    if guiElements.continueButton then
        guiElements.continueButton.MouseButton1Click:Connect(function()
            print("[Results GUI] Нажата кнопка продолжить")
            closeMenu()
        end)
        print("[Results GUI] Обработчик кнопки продолжить подключен")
    else
        print("[Results GUI] ОШИБКА: Кнопка продолжить не найдена!")
    end
    
    -- Настройка в зависимости от результата
    if resultData.survived then
        -- Победа
        guiElements.iconLabel.Text = "🏆"
        guiElements.titleLabel.Text = "WINNER!"
        guiElements.titleLabel.TextColor3 = COLORS.accent
        guiElements.iconFrame.BackgroundColor3 = COLORS.primary
        
        -- Музыка победы
        if backgroundMusic then
            backgroundMusic:Stop()
        end
        backgroundMusic = Instance.new("Sound")
        backgroundMusic.SoundId = "rbxasset://sounds/electronicpingsharp.wav" -- Замени на свой ID
        backgroundMusic.Volume = 0.3
        backgroundMusic.Looped = true
        backgroundMusic.Parent = SoundService
        backgroundMusic:Play()
    else
        -- Поражение
        guiElements.iconLabel.Text = "💀"
        guiElements.titleLabel.Text = "LOSE"
        guiElements.titleLabel.TextColor3 = COLORS.red
        guiElements.iconFrame.BackgroundColor3 = COLORS.red
        
        -- Убираем проблемный звук воды
        if backgroundMusic then
            backgroundMusic:Stop()
            backgroundMusic:Destroy()
            backgroundMusic = nil
        end
    end
    
    -- Добавляем статистику
    local yPos = 10
    
    -- Время выживания
    local timeText = string.format("%d:%02d", math.floor(resultData.survivedTime / 60), resultData.survivedTime % 60)
    createStatItem(guiElements.statsFrame, "⏱️", "Время выживания", timeText, yPos)
    yPos = yPos + 70
    
    -- Заработанные деньги
    createStatItem(guiElements.statsFrame, "💰", "Заработано", "+" .. resultData.coinsEarned .. " монет", yPos)
    yPos = yPos + 70
    
    -- Карта убираем из статистики, так как теперь она в картинке
    -- createStatItem(guiElements.statsFrame, "🗺️", "Карта", currentMapName, yPos)
    -- yPos = yPos + 70
    
    -- Выжившие (показываем всегда если есть данные)
    if resultData.survivors and #resultData.survivors > 0 then
        yPos = createSurvivorsList(guiElements.statsFrame, resultData.survivors, yPos) + 20
    end
    
    -- Обновляем размер scroll frame
    guiElements.statsFrame.CanvasSize = UDim2.new(0, 0, 0, yPos)
    
    -- Обновляем картинку уровня с текущей картой
    if MAPS_CONFIG[currentMapName] then
        local mapConfig = MAPS_CONFIG[currentMapName]
        guiElements.levelImage.Image = mapConfig.image
        guiElements.mapNameLabel.Text = mapConfig.name
    else
        -- Поиск по значению если передано полное имя
        for levelKey, config in pairs(MAPS_CONFIG) do
            if config.name == currentMapName then
                guiElements.levelImage.Image = config.image
                guiElements.mapNameLabel.Text = config.name
                break
            end
        end
        -- Если не найдено, используем название как есть
        if guiElements.mapNameLabel.Text == currentMapName then
            guiElements.mapNameLabel.Text = currentMapName
        end
    end
    
    -- Анимация появления основного GUI
    guiElements.mainFrame.Size = UDim2.new(0, 0, 0, 0)
    guiElements.mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
    
    local appearTween = TweenService:Create(
        guiElements.mainFrame,
        TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        {
            Size = UDim2.new(0, 400, 0, 520),
            Position = UDim2.new(0.5, -200, 0.5, -260)
        }
    )
    appearTween:Play()
    
    -- Анимация выдвижения картинки уровня с задержкой
    guiElements.levelImageFrame.Position = UDim2.new(-1, 20, 0, 180) -- Начинаем слева за экраном
    
    spawn(function()
        wait(0.3) -- Ждем пока основной GUI появится
        local imageSlideInTween = TweenService:Create(
            guiElements.levelImageFrame,
            TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
            {
                Position = UDim2.new(0, 20, 0, 180) -- Выдвигаем в нормальную позицию
            }
        )
        imageSlideInTween:Play()
    end)
    
    -- Анимация иконки
    spawn(function()
        wait(0.3)
        while isMenuOpen do
            local iconTween = TweenService:Create(
                guiElements.iconFrame,
                TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                {Rotation = 5}
            )
            iconTween:Play()
            iconTween.Completed:Wait()
            
            local iconTween2 = TweenService:Create(
                guiElements.iconFrame,
                TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                {Rotation = -5}
            )
            iconTween2:Play()
            iconTween2.Completed:Wait()
        end
    end)
    
    -- Hover эффекты для кнопки продолжить
    guiElements.continueButton.MouseEnter:Connect(function()
        TweenService:Create(guiElements.continueButton, TweenInfo.new(0.2), {
            Size = UDim2.new(1, -36, 0, 54)
        }):Play()
    end)
    
    guiElements.continueButton.MouseLeave:Connect(function()
        TweenService:Create(guiElements.continueButton, TweenInfo.new(0.2), {
            Size = UDim2.new(1, -40, 0, 50)
        }):Play()
    end)
end

-- Подключение к событию результатов
RoundResultsEvent.OnClientEvent:Connect(function(resultData)
    showResults(resultData)
end)

-- Обработчик выбора карты от level spawner'а
if LevelChosenNotification then
    LevelChosenNotification.OnClientEvent:Connect(function(levelName)
        print("[Results GUI] Получено название карты:", levelName)
        if MAPS_CONFIG[levelName] then
            currentMapName = levelName -- Сохраняем ключ для поиска в конфигурации
            print("[Results GUI] Карта установлена:", levelName, "->", MAPS_CONFIG[levelName].name)
        else
            currentMapName = levelName or "Неизвестная карта"
            print("[Results GUI] Использую исходное название:", currentMapName)
        end
    end)
end

-- Закрытие по ESC (адаптированное для мертвых игроков)
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    if input.KeyCode == Enum.KeyCode.Escape and isMenuOpen then
        if currentGui then
            -- Прямой вызов функции закрытия через поиск GUI элементов
            local mainFrame = currentGui:FindFirstChild("MainFrame")
            if mainFrame then
                local closeButton = mainFrame:FindFirstChild("CloseButton")
                if closeButton then
                    closeButton.MouseButton1Click:Fire()
                end
            end
        end
    end
end)

-- Защита от перезагрузки скрипта при смерти
-- Удаляем старые GUI если скрипт перезагрузился
spawn(function()
    wait(0.1) -- Небольшая задержка для инициализации
    local existingGuis = playerGui:GetChildren()
    for _, gui in pairs(existingGuis) do
        if gui.Name == "ResultsMenuGui" and gui ~= currentGui then
            gui:Destroy()
            print("[Results GUI] Очищен старый GUI после перезагрузки скрипта")
        end
    end
end)

-- Улучшенное отслеживание состояния игрока
local lastHealthState = true -- true = жив, false = мертв
if player.Character and player.Character:FindFirstChild("Humanoid") then
    lastHealthState = player.Character.Humanoid.Health > 0
end

-- Отслеживаем смерть игрока для корректной работы GUI
player.CharacterAdded:Connect(function(character)
    local humanoid = character:WaitForChild("Humanoid")
    lastHealthState = true
    
    humanoid.Died:Connect(function()
        lastHealthState = false
        print("[Results GUI] Игрок умер - GUI будет работать в упрощенном режиме")
    end)
end)

print("[Results GUI] Loaded successfully! Styled for your game interface.")