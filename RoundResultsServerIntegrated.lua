-- Серверный скрипт для системы итогов раунда (интегрируется с твоими существующими скриптами)
-- Поместить в ServerScriptService

---------------------------
-- SERVICES & REMOTES
---------------------------
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

-- Создаем RemoteEvent для отправки итогов раунда
local function getOrCreateRemote(name)
        local remote = ReplicatedStorage:FindFirstChild(name)
        if not remote then
                remote = Instance.new("RemoteEvent")
                remote.Name = name
                remote.Parent = ReplicatedStorage
        end
        return remote
end

local RoundResultsEvent = getOrCreateRemote("RoundResultsEvent")

-- Ждем существующие RemoteEvent'ы из твоего основного скрипта
local RoundStateEvent = ReplicatedStorage:WaitForChild("RoundStateEvent")
local ShowSurvivorsEvent = ReplicatedStorage:WaitForChild("ShowSurvivorsEvent")

-- Ждем LevelChosenNotification из рандом левел спавнера
local LevelChosenNotification = ReplicatedStorage:WaitForChild("LevelChosenNotification", 10)
if not LevelChosenNotification then
        LevelChosenNotification = getOrCreateRemote("LevelChosenNotification")
        print("[Results Server] Создал LevelChosenNotification RemoteEvent")
else
        print("[Results Server] LevelChosenNotification найден!")
end

---------------------------
-- ГЛОБАЛЬНЫЕ ПЕРЕМЕННЫЕ ДЛЯ ОТСЛЕЖИВАНИЯ
---------------------------
local currentRoundData = {
        startTime = 0,
        currentMap = "Неизвестная карта",
        participatingPlayers = {},
        deadPlayers = {},
        playerDeathTimes = {},
        roundDuration = 0
}

---------------------------
-- КОНФИГУРАЦИЯ КАРТ
---------------------------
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
        -- Добавь свои карты здесь
        default = {
                name = "Стандартная арена",
                image = "rbxassetid://0"
        }
}

---------------------------
-- ФУНКЦИИ ОТСЛЕЖИВАНИЯ РАУНДА
---------------------------

-- Слушаем уведомления о выбранной карте
LevelChosenNotification.OnServerEvent:Connect(function(levelName)
        print("[RoundResults] Получено название карты: '" .. tostring(levelName) .. "'")
        
        -- Пробуем найти карту по разным вариантам
        local mapKey = nil
        if MAPS_CONFIG[levelName] then
                mapKey = levelName
        elseif MAPS_CONFIG[levelName:lower()] then
                mapKey = levelName:lower()
        elseif levelName:find("level") and MAPS_CONFIG[levelName] then
                mapKey = levelName
        end
        
        if mapKey then
                currentRoundData.currentMap = mapKey
                print("[RoundResults] Выбрана карта: " .. levelName .. " -> " .. MAPS_CONFIG[mapKey].name)
        else
                currentRoundData.currentMap = "default"
                print("[RoundResults] Неизвестная карта: '" .. levelName .. "', используется стандартная")
                print("[RoundResults] Доступные карты:", table.concat({"level1", "level2", "level3", "level4"}, ", "))
        end
end)

-- Отслеживаем Value в Workspace для состояния раунда
local RoundValue = Workspace:FindFirstChild("Value")
if not RoundValue then
        warn("[RoundResults] Value не найдена в Workspace! Создаем новую...")
        RoundValue = Instance.new("NumberValue")
        RoundValue.Name = "Value"
        RoundValue.Value = 0
        RoundValue.Parent = Workspace
end

---------------------------
-- ФУНКЦИЯ ОТПРАВКИ РЕЗУЛЬТАТОВ (определяем заранее)
---------------------------
local function sendRoundResultsToAll()
        for userId, player in pairs(currentRoundData.participatingPlayers) do
                if player and player.Parent then -- Проверяем, что игрок все еще в игре
                        local survived = not currentRoundData.deadPlayers[userId]
                        local survivedTime = currentRoundData.roundDuration or 0
                        local coinsEarned = 0
                        
                        -- Если игрок умер, рассчитываем время выживания
                        if currentRoundData.deadPlayers[userId] and currentRoundData.playerDeathTimes[userId] and currentRoundData.startTime then
                                survivedTime = math.floor(currentRoundData.playerDeathTimes[userId] - currentRoundData.startTime)
                                survivedTime = math.max(0, survivedTime) -- Не может быть отрицательным
                        end
                        
                        -- Рассчитываем награду
                        if survived then
                                coinsEarned = 10 -- Базовая награда за выживание
                        else
                                -- Небольшая награда за участие
                                coinsEarned = math.max(0, math.floor(survivedTime / 30))
                        end
                        
                        -- Получаем данные о карте
                        local mapData = MAPS_CONFIG[currentRoundData.currentMap] or MAPS_CONFIG.default
                        
                        local resultData = {
                                survived = survived,
                                roundDuration = currentRoundData.roundDuration,
                                survivedTime = survivedTime,
                                coinsEarned = coinsEarned,
                                currentMap = {
                                        name = mapData.name,
                                        image = mapData.image
                                }
                        }
                        
                        -- Отправляем результаты игроку
                        RoundResultsEvent:FireClient(player, resultData)
                        print("[RoundResults] Отправлены результаты игроку " .. player.Name .. 
                                  " (Выжил: " .. tostring(survived) .. 
                                  ", Время: " .. survivedTime .. "сек" ..
                                  ", Монеты: " .. coinsEarned .. ")")
                end
        end
end

-- Создаем дополнительное отслеживание раннего завершения через собственную переменную
local lastRoundEndTime = 0

-- Функция для отправки результатов с проверкой дублирования
local function sendResultsIfNeeded()
        local currentTime = os.clock()
        -- Проверяем что прошло достаточно времени с последней отправки (избегаем дублирования)
        if currentTime - lastRoundEndTime > 2 and currentRoundData.startTime > 0 then
                lastRoundEndTime = currentTime
                currentRoundData.roundDuration = math.floor(os.clock() - currentRoundData.startTime)
                sendRoundResultsToAll()
                print("[RoundResults] Результаты отправлены (защита от дублирования)")
                
                -- Сбрасываем данные раунда после отправки
                task.spawn(function()
                        task.wait(3) -- Даем время на обработку
                        currentRoundData.startTime = 0
                        currentRoundData.participatingPlayers = {}
                        currentRoundData.deadPlayers = {}
                        currentRoundData.playerDeathTimes = {}
                        print("[RoundResults] Данные раунда сброшены")
                end)
                
                return true
        end
        return false
end

-- Слушаем изменения значения раунда
RoundValue:GetPropertyChangedSignal("Value"):Connect(function()
        if RoundValue.Value == 1 then
                -- Раунд начался
                currentRoundData.startTime = os.clock()
                currentRoundData.participatingPlayers = {}
                currentRoundData.deadPlayers = {}
                currentRoundData.playerDeathTimes = {}
                
                -- Записываем всех активных игроков
                for _, player in Players:GetPlayers() do
                        if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
                                currentRoundData.participatingPlayers[player.UserId] = player
                        end
                end
                
                local participantCount = 0
                for _ in pairs(currentRoundData.participatingPlayers) do
                        participantCount = participantCount + 1
                end
                print("[RoundResults] Раунд начался (Value = 1), участников: " .. participantCount)
                
        elseif RoundValue.Value == 0 then
                -- Раунд закончился, отправляем результаты (работает для обычного и раннего завершения)
                sendResultsIfNeeded()
                print("[RoundResults] Раунд закончился (Value = 0)")
        end
end)

-- Обработчик получения названия карты от level spawner'а
LevelChosenNotification.OnServerEvent:Connect(function(player, levelName)
        print("[Results Server] Получено название карты от level spawner'а:", levelName)
        if levelName and MAPS_CONFIG[levelName] then
                currentRoundData.currentMap = levelName
                print("[Results Server] Карта установлена:", levelName, "->", MAPS_CONFIG[levelName].name)
        else
                currentRoundData.currentMap = levelName or "standard arena"
                print("[Results Server] Использую стандартное название:", currentRoundData.currentMap)
        end
end)

-- Если level spawner использует Fire() (просто Fire без указания игрока), создадим отслеживание
spawn(function()
        -- Создаем BindableEvent для внутреннего использования если level spawner не работает напрямую
        local internalLevelEvent = Instance.new("BindableEvent")
        internalLevelEvent.Name = "InternalLevelEvent"
        internalLevelEvent.Parent = ServerStorage
        
        internalLevelEvent.Event:Connect(function(levelName)
                print("[Results Server] Получено название карты через internal event:", levelName)
                if levelName and MAPS_CONFIG[levelName] then
                        currentRoundData.currentMap = levelName
                        print("[Results Server] Карта установлена:", levelName, "->", MAPS_CONFIG[levelName].name)
                else
                        currentRoundData.currentMap = levelName or "standard arena"
                        print("[Results Server] Использую стандартное название:", currentRoundData.currentMap)
                end
        end)
end)

-- Интеграция с системой отслеживания смерти
local function setupDeathTracking()
        -- Проверяем наличие BindableFunction для получения мертвых игроков
        local getDeadPlayersBindable = ReplicatedStorage:FindFirstChild("GetDeadPlayersBindable")
        if getDeadPlayersBindable then
                -- Создаем функцию для предоставления данных о мертвых игроках
                getDeadPlayersBindable.OnInvoke = function()
                        return currentRoundData.deadPlayers
                end
        end
        
        -- Отслеживаем смерти игроков
        Players.PlayerRemoving:Connect(function(player)
                if currentRoundData.participatingPlayers[player.UserId] and not currentRoundData.deadPlayers[player.UserId] then
                        currentRoundData.deadPlayers[player.UserId] = true
                        currentRoundData.playerDeathTimes[player.UserId] = os.clock()
                end
        end)
        
        -- Отслеживаем смерти через Humanoid.Died
        Players.PlayerAdded:Connect(function(player)
                player.CharacterAdded:Connect(function(character)
                        local humanoid = character:WaitForChild("Humanoid", 5)
                        if humanoid then
                                humanoid.Died:Connect(function()
                                        if currentRoundData.participatingPlayers[player.UserId] and not currentRoundData.deadPlayers[player.UserId] then
                                                currentRoundData.deadPlayers[player.UserId] = true
                                                currentRoundData.playerDeathTimes[player.UserId] = os.clock()
                                                print("[RoundResults] Игрок " .. player.Name .. " умер")
                                        end
                                end)
                        end
                end)
                
                -- Если игрок уже в игре
                if player.Character then
                        local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
                        if humanoid then
                                humanoid.Died:Connect(function()
                                        if currentRoundData.participatingPlayers[player.UserId] and not currentRoundData.deadPlayers[player.UserId] then
                                                currentRoundData.deadPlayers[player.UserId] = true
                                                currentRoundData.playerDeathTimes[player.UserId] = os.clock()
                                                print("[RoundResults] Игрок " .. player.Name .. " умер")
                                        end
                                end)
                        end
                end
        end)
        
        -- Применяем к существующим игрокам
        for _, player in Players:GetPlayers() do
                if player.Character then
                        local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
                        if humanoid then
                                humanoid.Died:Connect(function()
                                        if currentRoundData.participatingPlayers[player.UserId] and not currentRoundData.deadPlayers[player.UserId] then
                                                currentRoundData.deadPlayers[player.UserId] = true
                                                currentRoundData.playerDeathTimes[player.UserId] = os.clock()
                                                print("[RoundResults] Игрок " .. player.Name .. " умер")
                                        end
                                end)
                        end
                end
        end
end



-- Дополнительная функция для ручной отправки результатов (для отладки)
local function sendResultsToPlayer(player, survived, roundDuration, survivedTime, coinsEarned)
        local mapData = MAPS_CONFIG[currentRoundData.currentMap] or MAPS_CONFIG.default
        
        local resultData = {
                survived = survived,
                roundDuration = roundDuration,
                survivedTime = survivedTime,
                coinsEarned = coinsEarned,
                currentMap = {
                        name = mapData.name,
                        image = mapData.image
                }
        }
        
        RoundResultsEvent:FireClient(player, resultData)
end

---------------------------
-- ИНИЦИАЛИЗАЦИЯ
---------------------------
setupDeathTracking()

-- Создаем функцию для внешнего вызова (если понадобится)
_G.SendRoundResults = sendResultsToPlayer

print("[RoundResults] Система итогов раунда инициализирована!")