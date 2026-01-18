--!strict
-- src/shared/NetworkOptimizer.luau
-- Система оптимизации сетевого трафика для мультиплеера

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NetworkOptimizer = {}
NetworkOptimizer.__index = NetworkOptimizer

-- Конфигурация оптимизации
local OPTIMIZATION_CONFIG = {
	-- Батчинг событий
	BATCH_INTERVAL = 0.1, -- Отправляем батчи каждые 100мс
	MAX_BATCH_SIZE = 50, -- Максимум событий в одном батче
	
	-- Сжатие данных
	ENABLE_DATA_COMPRESSION = true,
	
	-- Throttling для частых событий
	POSITION_UPDATE_INTERVAL = 0.05, -- Обновления позиции каждые 50мс
	STAT_UPDATE_INTERVAL = 0.2, -- Обновления статистик каждые 200мс
}

-- Очереди для батчинга
local eventBatches = {
	visualEffects = {},
	playerStats = {},
	deactivations = {}
}

-- Последние отправленные данные (для дедупликации)
local lastSentData = {}

-- Таймеры throttling
local lastUpdateTimes = {}

function NetworkOptimizer.new()
	local self = setmetatable({}, NetworkOptimizer)
	
	-- Настройки оптимизатора
	self.enabled = true -- По умолчанию включен
	
	-- Запускаем систему батчинга
	self:startBatchSystem()
	
	print("📡 NetworkOptimizer: Система оптимизации сетевого трафика инициализирована")
	return self
end

-- Запуск системы батчинга
function NetworkOptimizer:startBatchSystem()
	spawn(function()
		while true do
			wait(OPTIMIZATION_CONFIG.BATCH_INTERVAL)
			self:processBatches()
		end
	end)
end

-- Обработка накопленных батчей
function NetworkOptimizer:processBatches()
	-- Обрабатываем визуальные эффекты
	if #eventBatches.visualEffects > 0 then
		self:sendVisualEffectsBatch()
	end
	
	-- Обрабатываем обновления статистик
	if #eventBatches.playerStats > 0 then
		self:sendPlayerStatsBatch()
	end
	
	-- Обрабатываем деактивации
	if #eventBatches.deactivations > 0 then
		self:sendDeactivationsBatch()
	end
end

-- Добавление визуального эффекта в батч
function NetworkOptimizer:queueVisualEffect(player: Player, abilityId: string, duration: number, isActivating: boolean)
	-- Проверяем что оптимизатор включен
	if not self.enabled then
		-- Fallback - отправляем напрямую
		local ModuleLoader = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("ModuleLoader"))
		local RemoteEvents = ModuleLoader.require("shared/RemoteEvents")
		RemoteEvents.SyncVisualEffect:FireAllClients(player, abilityId, duration, isActivating)
		return
	end
	
	-- Проверяем throttling
	local throttleKey = "visual_" .. player.Name .. "_" .. abilityId
	if not self:checkThrottle(throttleKey, OPTIMIZATION_CONFIG.POSITION_UPDATE_INTERVAL) then
		return -- Пропускаем если слишком частые обновления
	end
	
	-- Дедупликация - проверяем что данные изменились
	local dataKey = player.Name .. "_" .. abilityId .. "_" .. tostring(isActivating)
	if lastSentData[dataKey] == duration then
		return -- Пропускаем дублирующиеся данные
	end
	lastSentData[dataKey] = duration
	
	-- Добавляем в батч
	table.insert(eventBatches.visualEffects, {
		player = player,
		abilityId = abilityId,
		duration = duration,
		isActivating = isActivating,
		timestamp = tick()
	})
	
	-- Если батч достиг максимального размера, отправляем немедленно
	if #eventBatches.visualEffects >= OPTIMIZATION_CONFIG.MAX_BATCH_SIZE then
		self:sendVisualEffectsBatch()
	end
end

-- Добавление обновления статистик в батч
function NetworkOptimizer:queuePlayerStatsUpdate(player: Player, statType: string, newValue: number)
	-- Проверяем что оптимизатор включен
	if not self.enabled then
		-- Fallback - отправляем напрямую
		local ModuleLoader = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("ModuleLoader"))
		local RemoteEvents = ModuleLoader.require("shared/RemoteEvents")
		RemoteEvents.UpdatePlayerStats:FireAllClients(player, statType, newValue)
		return
	end
	
	-- Проверяем throttling
	local throttleKey = "stats_" .. player.Name .. "_" .. statType
	if not self:checkThrottle(throttleKey, OPTIMIZATION_CONFIG.STAT_UPDATE_INTERVAL) then
		return
	end
	
	-- Дедупликация
	local dataKey = player.Name .. "_" .. statType
	if lastSentData[dataKey] == newValue then
		return
	end
	lastSentData[dataKey] = newValue
	
	-- Добавляем в батч
	table.insert(eventBatches.playerStats, {
		player = player,
		statType = statType,
		newValue = newValue,
		timestamp = tick()
	})
	
	if #eventBatches.playerStats >= OPTIMIZATION_CONFIG.MAX_BATCH_SIZE then
		self:sendPlayerStatsBatch()
	end
end

-- Добавление деактивации в батч
function NetworkOptimizer:queueDeactivation(player: Player, abilityId: string)
	table.insert(eventBatches.deactivations, {
		player = player,
		abilityId = abilityId,
		timestamp = tick()
	})
	
	if #eventBatches.deactivations >= OPTIMIZATION_CONFIG.MAX_BATCH_SIZE then
		self:sendDeactivationsBatch()
	end
end

-- Проверка throttling
function NetworkOptimizer:checkThrottle(key: string, interval: number): boolean
	local currentTime = tick()
	local lastTime = lastUpdateTimes[key] or 0
	
	if currentTime - lastTime < interval then
		return false
	end
	
	lastUpdateTimes[key] = currentTime
	return true
end

-- Отправка батча визуальных эффектов
function NetworkOptimizer:sendVisualEffectsBatch()
	if #eventBatches.visualEffects == 0 then return end
	
	-- Импортируем RemoteEvents
	local ModuleLoader = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("ModuleLoader"))
	local RemoteEvents = ModuleLoader.require("shared/RemoteEvents")
	
	-- Сжимаем данные если включено
	local batchData = eventBatches.visualEffects
	if OPTIMIZATION_CONFIG.ENABLE_DATA_COMPRESSION then
		batchData = self:compressVisualEffectsData(batchData)
	end
	
	-- Отправляем батч всем клиентам
	RemoteEvents.SyncVisualEffect:FireAllClients("BATCH", batchData)
	
	print("📡 NetworkOptimizer: Отправлен батч визуальных эффектов:", #eventBatches.visualEffects, "событий")
	
	-- Очищаем батч
	eventBatches.visualEffects = {}
end

-- Отправка батча обновлений статистик
function NetworkOptimizer:sendPlayerStatsBatch()
	if #eventBatches.playerStats == 0 then return end
	
	local ModuleLoader = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("ModuleLoader"))
	local RemoteEvents = ModuleLoader.require("shared/RemoteEvents")
	
	local batchData = eventBatches.playerStats
	if OPTIMIZATION_CONFIG.ENABLE_DATA_COMPRESSION then
		batchData = self:compressPlayerStatsData(batchData)
	end
	
	RemoteEvents.UpdatePlayerStats:FireAllClients("BATCH", batchData)
	
	print("📡 NetworkOptimizer: Отправлен батч обновлений статистик:", #eventBatches.playerStats, "событий")
	
	eventBatches.playerStats = {}
end

-- Отправка батча деактиваций
function NetworkOptimizer:sendDeactivationsBatch()
	if #eventBatches.deactivations == 0 then return end
	
	local ModuleLoader = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("ModuleLoader"))
	local RemoteEvents = ModuleLoader.require("shared/RemoteEvents")
	
	RemoteEvents.DeactivateAbility:FireAllClients("BATCH", eventBatches.deactivations)
	
	print("📡 NetworkOptimizer: Отправлен батч деактиваций:", #eventBatches.deactivations, "событий")
	
	eventBatches.deactivations = {}
end

-- Сжатие данных визуальных эффектов
function NetworkOptimizer:compressVisualEffectsData(data)
	-- Простое сжатие - группируем одинаковые события
	local compressed = {}
	local grouped = {}
	
	for _, event in ipairs(data) do
		local key = event.abilityId .. "_" .. tostring(event.isActivating)
		if not grouped[key] then
			grouped[key] = {
				abilityId = event.abilityId,
				isActivating = event.isActivating,
				players = {},
				duration = event.duration
			}
		end
		table.insert(grouped[key].players, event.player)
	end
	
	for _, group in pairs(grouped) do
		table.insert(compressed, group)
	end
	
	return compressed
end

-- Сжатие данных статистик
function NetworkOptimizer:compressPlayerStatsData(data)
	-- Группируем по типу статистики
	local compressed = {}
	local grouped = {}
	
	for _, event in ipairs(data) do
		if not grouped[event.statType] then
			grouped[event.statType] = {
				statType = event.statType,
				updates = {}
			}
		end
		table.insert(grouped[event.statType].updates, {
			player = event.player,
			value = event.newValue
		})
	end
	
	for _, group in pairs(grouped) do
		table.insert(compressed, group)
	end
	
	return compressed
end

-- Получить статистику сетевого трафика
function NetworkOptimizer:getNetworkStats()
	return {
		visualEffectsQueued = #eventBatches.visualEffects,
		playerStatsQueued = #eventBatches.playerStats,
		deactivationsQueued = #eventBatches.deactivations,
		throttleKeys = 0, -- TODO: подсчет активных throttle ключей
		compressionEnabled = OPTIMIZATION_CONFIG.ENABLE_DATA_COMPRESSION
	}
end

return NetworkOptimizer
