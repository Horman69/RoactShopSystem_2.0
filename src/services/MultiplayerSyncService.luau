--!strict
-- src/services/MultiplayerSyncService.luau
-- Клиентский сервис для синхронизации с сервером и другими игроками

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

-- Импортируем зависимости
local ModuleLoader = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("ModuleLoader"))
local RemoteEvents = ModuleLoader.require("shared/RemoteEvents")

-- Получаем сервисы
local ShieldAuraService = ModuleLoader.require("services/ShieldAuraService")
local PlayerStatsService = ModuleLoader.require("services/PlayerStatsService")

local MultiplayerSyncService = {}
MultiplayerSyncService.__index = MultiplayerSyncService

-- Кэш визуальных эффектов других игроков
local otherPlayersEffects: {[Player]: {[string]: any}} = {}

function MultiplayerSyncService.new()
	local self = setmetatable({}, MultiplayerSyncService)
	
	-- Подключаем обработчики серверных событий
	self:setupServerEventHandlers()
	
	print("🔄 MultiplayerSyncService: Клиентская синхронизация инициализирована")
	return self
end

-- Настройка обработчиков серверных событий
function MultiplayerSyncService:setupServerEventHandlers()
	-- Обработка синхронизации визуальных эффектов (поддержка батчевых операций)
	RemoteEvents.SyncVisualEffect.OnClientEvent:Connect(function(player, abilityId, duration, isActivating)
		-- 📡 Поддержка батчевых визуальных эффектов от NetworkOptimizer
		if player == "BATCH" and type(abilityId) == "table" then
			-- Обрабатываем батч визуальных эффектов
			for _, effectData in ipairs(abilityId) do
				if effectData.player and effectData.abilityId then
					self:handleVisualEffectSync(
						effectData.player, 
						effectData.abilityId, 
						effectData.duration or 0, 
						effectData.isActivating or false
					)
				end
			end
		else
			-- Обычный одиночный визуальный эффект
			self:handleVisualEffectSync(player, abilityId, duration, isActivating)
		end
	end)
	
	-- Обработка обновления характеристик других игроков (поддержка батчевых операций)
	RemoteEvents.UpdatePlayerStats.OnClientEvent:Connect(function(player, statType, newValue)
		-- 📡 Поддержка батчевых обновлений статистик от NetworkOptimizer
		if player == "BATCH" and type(statType) == "table" then
			-- Обрабатываем батч обновлений статистик
			for _, statData in ipairs(statType) do
				if statData.player and statData.statType and statData.newValue then
					self:handlePlayerStatsUpdate(statData.player, statData.statType, statData.newValue)
				end
			end
		else
			-- Обычное одиночное обновление статистик
			self:handlePlayerStatsUpdate(player, statType, newValue)
		end
	end)
	
	-- Обработка деактивации способностей (поддержка батчевых операций)
	RemoteEvents.DeactivateAbility.OnClientEvent:Connect(function(player, abilityId)
		-- 📡 Поддержка батчевых деактиваций от NetworkOptimizer
		if player == "BATCH" and type(abilityId) == "table" then
			-- Обрабатываем батч деактиваций
			for _, deactivationData in ipairs(abilityId) do
				if deactivationData.player and deactivationData.abilityId then
					self:handleAbilityDeactivation(deactivationData.player, deactivationData.abilityId)
				end
			end
		else
			-- Обычная одиночная деактивация
			self:handleAbilityDeactivation(player, abilityId)
		end
	end)
	
	-- Очистка эффектов при отключении игроков
	Players.PlayerRemoving:Connect(function(player)
		self:cleanupPlayerEffects(player)
	end)
end

-- Отправка активации способности на сервер
function MultiplayerSyncService:requestAbilityActivation(abilityId: string)
	RemoteEvents.ActivateAbility:FireServer(abilityId)
	print("📤 MultiplayerSyncService: Отправлен запрос на активацию способности", abilityId)
end

-- Обработка синхронизации визуальных эффектов
function MultiplayerSyncService:handleVisualEffectSync(player: Player, abilityId: string, duration: number, isActivating: boolean)
	local localPlayer = Players.LocalPlayer
	
	-- Не обрабатываем эффекты для самого себя (они уже есть)
	if player == localPlayer then
		return
	end
	
	print("🎨 MultiplayerSyncService: Синхронизация визуального эффекта", abilityId, "для игрока", player.Name, "активация:", isActivating)
	
	if isActivating then
		-- Создаем визуальный эффект для другого игрока
		self:createVisualEffectForPlayer(player, abilityId, duration)
	else
		-- Удаляем визуальный эффект
		self:removeVisualEffectForPlayer(player, abilityId)
	end
end

-- Создание визуального эффекта для другого игрока
function MultiplayerSyncService:createVisualEffectForPlayer(player: Player, abilityId: string, duration: number)
	if not player.Character then
		warn("MultiplayerSyncService: Персонаж не найден для игрока", player.Name)
		return
	end
	
	-- Инициализируем кэш для игрока если нужно
	if not otherPlayersEffects[player] then
		otherPlayersEffects[player] = {}
	end
	
	-- Создаем эффект в зависимости от типа способности
	if abilityId == "shield_aura" then
		-- Создаем ауру щита для другого игрока
		local shieldAuraService = ShieldAuraService.new()
		shieldAuraService:createShieldAura(player, abilityId .. "_multiplayer", duration)
		
		-- Сохраняем ссылку для последующего удаления
		otherPlayersEffects[player][abilityId] = {
			type = "shield",
			service = shieldAuraService,
			startTime = tick(),
			duration = duration
		}
		
		print("🛡️ MultiplayerSyncService: Создана аура щита для игрока", player.Name)
		
		-- Планируем автоматическое удаление
		spawn(function()
			wait(duration)
			self:removeVisualEffectForPlayer(player, abilityId)
		end)
		
	elseif abilityId == "speed_boost" then
		-- Для способности скорости можем добавить визуальный эффект (частицы, свечение и т.п.)
		print("⚡ MultiplayerSyncService: Игрок", player.Name, "использует ускорение")
		-- TODO: Добавить визуальные эффекты для скорости
		
	elseif abilityId == "jump_boost" then
		-- Для способности прыжка можем добавить визуальный эффект
		print("🦘 MultiplayerSyncService: Игрок", player.Name, "использует улучшение прыжка")
		-- TODO: Добавить визуальные эффекты для прыжка
	end
end

-- Удаление визуального эффекта для другого игрока
function MultiplayerSyncService:removeVisualEffectForPlayer(player: Player, abilityId: string)
	if not otherPlayersEffects[player] or not otherPlayersEffects[player][abilityId] then
		return
	end
	
	local effect = otherPlayersEffects[player][abilityId]
	
	if effect.type == "shield" and effect.service then
		-- Удаляем ауру щита
		effect.service:removeShieldAura(player, abilityId .. "_multiplayer")
		print("🛡️ MultiplayerSyncService: Удалена аура щита для игрока", player.Name)
	end
	
	-- Удаляем из кэша
	otherPlayersEffects[player][abilityId] = nil
end

-- Обработка обновления характеристик других игроков
function MultiplayerSyncService:handlePlayerStatsUpdate(player: Player, statType: string, newValue: number)
	local localPlayer = Players.LocalPlayer
	
	-- Не обрабатываем обновления для самого себя
	if player == localPlayer then
		return
	end
	
	print("📊 MultiplayerSyncService: Обновление характеристик игрока", player.Name, "-", statType, "=", newValue)
	
	-- Обновляем характеристики в PlayerStatsService для корректного отображения
	if player.Character then
		local humanoid = player.Character:FindFirstChild("Humanoid")
		if humanoid then
			if statType == "Speed" then
				humanoid.WalkSpeed = newValue
			elseif statType == "JumpHeight" then
				humanoid.JumpHeight = newValue
			end
		end
	end
end

-- Обработка деактивации способностей
function MultiplayerSyncService:handleAbilityDeactivation(player: Player, abilityId: string)
	local localPlayer = Players.LocalPlayer
	
	-- Не обрабатываем деактивацию для самого себя
	if player == localPlayer then
		return
	end
	
	print("🔚 MultiplayerSyncService: Деактивация способности", abilityId, "для игрока", player.Name)
	
	-- Удаляем визуальные эффекты
	self:removeVisualEffectForPlayer(player, abilityId)
end

-- Очистка эффектов при отключении игрока
function MultiplayerSyncService:cleanupPlayerEffects(player: Player)
	if otherPlayersEffects[player] then
		-- Удаляем все активные эффекты игрока
		for abilityId, _ in pairs(otherPlayersEffects[player]) do
			self:removeVisualEffectForPlayer(player, abilityId)
		end
		
		otherPlayersEffects[player] = nil
		print("🧹 MultiplayerSyncService: Очищены эффекты для отключившегося игрока", player.Name)
	end
end

-- Получить активные эффекты других игроков (для отладки)
function MultiplayerSyncService:getOtherPlayersEffects()
	return otherPlayersEffects
end

return MultiplayerSyncService
