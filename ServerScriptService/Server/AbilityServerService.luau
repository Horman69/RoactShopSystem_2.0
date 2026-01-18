--!strict
-- src/server/AbilityServerService.luau
-- Серверная логика для синхронизации способностей между игроками

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

-- Импортируем зависимости
local ModuleLoader = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("ModuleLoader"))
local RemoteEvents = ModuleLoader.require("shared/RemoteEvents")
local AbilityConfig = ModuleLoader.require("shared/AbilityConfig")

-- Типы
export type Player = typeof(Players:GetPlayers()[1])
type ActiveEffect = {
	player: Player,
	abilityId: string,
	startTime: number,
	duration: number,
	effects: {any}
}

local AbilityServerService = {}
AbilityServerService.__index = AbilityServerService

-- Состояние активных эффектов на сервере
local activeServerEffects: {[Player]: {[string]: ActiveEffect}} = {}

-- Система rate limiting для предотвращения спама
local playerRateLimit: {[Player]: {lastActivation: number, activationCount: number}} = {}
local RATE_LIMIT_CONFIG = {
	MAX_ACTIVATIONS_PER_MINUTE = 10, -- Максимум 10 активаций в минуту
	COOLDOWN_BETWEEN_ACTIVATIONS = 1, -- Минимум 1 секунда между активациями
}

function AbilityServerService.new()
	local self = setmetatable({}, AbilityServerService)
	
	-- Инициализируем оптимизатор сетевого трафика
	local NetworkOptimizer = ModuleLoader.require("shared/NetworkOptimizer")
	self.networkOptimizer = NetworkOptimizer.new()
	
	-- Подключаем обработчики RemoteEvents
	self:setupRemoteHandlers()
	
	-- Запускаем цикл очистки истекших эффектов
	self:startEffectCleanup()
	
	-- Обработка отключения игроков
	Players.PlayerRemoving:Connect(function(player)
		self:cleanupPlayerEffects(player)
	end)
	
	print("🌐 AbilityServerService: Серверная синхронизация инициализирована")
	return self
end

-- Настройка обработчиков RemoteEvents
function AbilityServerService:setupRemoteHandlers()
	-- Обработка активации способности
	RemoteEvents.ActivateAbility.OnServerEvent:Connect(function(player: Player, abilityId: string)
		self:handleAbilityActivation(player, abilityId)
	end)
	
	-- Обработка покупки способности
	RemoteEvents.PurchaseAbility.OnServerEvent:Connect(function(player: Player, abilityId: string)
		self:handleAbilityPurchase(player, abilityId)
	end)
end

-- Обработка активации способности на сервере
function AbilityServerService:handleAbilityActivation(player: Player, abilityId: string)
	print("🌐 AbilityServerService: Игрок", player.Name, "запрашивает активацию способности", abilityId)
	
	-- 🔒 ВАЛИДАЦИЯ 1: Rate limiting (защита от спама)
	if not self:validateRateLimit(player) then
		warn("🚫 AbilityServerService: Rate limit exceeded for player", player.Name)
		return
	end
	
	-- 🔒 ВАЛИДАЦИЯ 2: Проверка существования способности
	local ability = AbilityConfig.getAbilityById(abilityId)
	if not ability then
		warn("🚫 AbilityServerService: Неизвестная способность", abilityId, "от игрока", player.Name)
		return
	end
	
	-- 🔒 ВАЛИДАЦИЯ 3: Проверка что игрок владеет способностью (заглушка - в будущем интеграция с экономикой)
	if not self:validateAbilityOwnership(player, abilityId) then
		warn("🚫 AbilityServerService: Игрок", player.Name, "не владеет способностью", abilityId)
		return
	end
	
	-- 🔒 ВАЛИДАЦИЯ 4: Проверка кулдауна на сервере
	if self:isAbilityOnCooldown(player, abilityId) then
		local timeLeft = self:getCooldownTimeLeft(player, abilityId)
		print("🚫 AbilityServerService: Способность", abilityId, "на кулдауне для", player.Name, "осталось:", timeLeft, "сек")
		return
	end
	
	-- 🔒 ВАЛИДАЦИЯ 5: Проверка персонажа
	if not player.Character or not player.Character:FindFirstChild("Humanoid") then
		warn("🚫 AbilityServerService: Персонаж не найден для игрока", player.Name)
		return
	end
	
	print("✅ AbilityServerService: Все валидации пройдены для", player.Name, "способность", abilityId)
	
	-- Регистрируем активный эффект на сервере
	self:registerActiveEffect(player, abilityId, ability)
	
	-- Применяем серверные эффекты (скорость, прыжки)
	self:applyServerEffects(player, ability)
	
	-- Синхронизируем визуальные эффекты со всеми клиентами
	self:syncVisualEffects(player, abilityId, ability, true)
	
	-- Планируем деактивацию
	self:scheduleDeactivation(player, abilityId, ability.baseDuration)
	
	-- Обновляем rate limit
	self:updateRateLimit(player)
end

-- 🔒 Валидация rate limiting
function AbilityServerService:validateRateLimit(player: Player): boolean
	local currentTime = tick()
	
	if not playerRateLimit[player] then
		playerRateLimit[player] = {
			lastActivation = 0,
			activationCount = 0
		}
	end
	
	local rateData = playerRateLimit[player]
	
	-- Проверяем минимальный интервал между активациями
	if currentTime - rateData.lastActivation < RATE_LIMIT_CONFIG.COOLDOWN_BETWEEN_ACTIVATIONS then
		return false
	end
	
	-- Сбрасываем счетчик если прошла минута
	if currentTime - rateData.lastActivation > 60 then
		rateData.activationCount = 0
	end
	
	-- Проверяем лимит активаций в минуту
	if rateData.activationCount >= RATE_LIMIT_CONFIG.MAX_ACTIVATIONS_PER_MINUTE then
		return false
	end
	
	return true
end

-- 🔒 Обновление rate limit
function AbilityServerService:updateRateLimit(player: Player)
	local currentTime = tick()
	playerRateLimit[player].lastActivation = currentTime
	playerRateLimit[player].activationCount = playerRateLimit[player].activationCount + 1
end

-- 🔒 Валидация владения способностью (заглушка)
function AbilityServerService:validateAbilityOwnership(player: Player, abilityId: string): boolean
	-- TODO: Интеграция с экономической системой
	-- Пока что разрешаем все базовые способности
	local basicAbilities = {"speed_boost", "shield_aura", "jump_boost"}
	
	for _, basicId in ipairs(basicAbilities) do
		if abilityId == basicId then
			return true
		end
	end
	
	-- Для особых способностей нужна проверка покупки
	print("🔍 AbilityServerService: Требуется проверка владения способностью", abilityId, "для", player.Name)
	return false -- Пока что блокируем особые способности
end

-- 🔒 Проверка кулдауна на сервере
function AbilityServerService:isAbilityOnCooldown(player: Player, abilityId: string): boolean
	if not activeServerEffects[player] then
		return false
	end
	
	local effect = activeServerEffects[player][abilityId]
	if not effect then
		return false
	end
	
	local currentTime = tick()
	local effectEndTime = effect.startTime + effect.duration
	
	-- Способность на кулдауне если эффект еще активен
	return currentTime < effectEndTime
end

-- 🔒 Получить время до окончания кулдауна
function AbilityServerService:getCooldownTimeLeft(player: Player, abilityId: string): number
	if not self:isAbilityOnCooldown(player, abilityId) then
		return 0
	end
	
	local effect = activeServerEffects[player][abilityId]
	local currentTime = tick()
	local effectEndTime = effect.startTime + effect.duration
	
	return math.max(0, effectEndTime - currentTime)
end

-- Регистрация активного эффекта
function AbilityServerService:registerActiveEffect(player: Player, abilityId: string, ability)
	if not activeServerEffects[player] then
		activeServerEffects[player] = {}
	end
	
	activeServerEffects[player][abilityId] = {
		player = player,
		abilityId = abilityId,
		startTime = tick(),
		duration = ability.baseDuration,
		effects = ability.effects
	}
	
	print("📊 AbilityServerService: Зарегистрирован эффект", abilityId, "для", player.Name)
end

-- Применение серверных эффектов (характеристики персонажа)
function AbilityServerService:applyServerEffects(player: Player, ability)
	local character = player.Character
	if not character then return end
	
	local humanoid = character:FindFirstChild("Humanoid")
	if not humanoid then return end
	
	-- Применяем эффекты к характеристикам
	for _, effect in ipairs(ability.effects) do
		if effect.target == "Speed" then
			if effect.type == "Multiply" then
				humanoid.WalkSpeed = humanoid.WalkSpeed * effect.value
				print("⚡ AbilityServerService: Скорость игрока", player.Name, "изменена на", humanoid.WalkSpeed)
				
				-- 📡 ОПТИМИЗАЦИЯ: Используем NetworkOptimizer для обновления статистик
				if self.networkOptimizer then
					self.networkOptimizer:queuePlayerStatsUpdate(player, "Speed", humanoid.WalkSpeed)
				else
					RemoteEvents.UpdatePlayerStats:FireAllClients(player, "Speed", humanoid.WalkSpeed)
				end
			end
		elseif effect.target == "JumpHeight" then
			if effect.type == "Multiply" then
				humanoid.JumpHeight = humanoid.JumpHeight * effect.value
				print("🦘 AbilityServerService: Высота прыжка игрока", player.Name, "изменена на", humanoid.JumpHeight)
				
				-- 📡 ОПТИМИЗАЦИЯ: Используем NetworkOptimizer для обновления статистик
				if self.networkOptimizer then
					self.networkOptimizer:queuePlayerStatsUpdate(player, "JumpHeight", humanoid.JumpHeight)
				else
					RemoteEvents.UpdatePlayerStats:FireAllClients(player, "JumpHeight", humanoid.JumpHeight)
				end
			end
		end
	end
end

-- Синхронизация визуальных эффектов со всеми клиентами
function AbilityServerService:syncVisualEffects(player: Player, abilityId: string, ability, isActivating: boolean)
	-- Определяем, какие эффекты нужно синхронизировать
	local hasVisualEffects = false
	
	for _, effect in ipairs(ability.effects) do
		if effect.target == "Shield" then
			hasVisualEffects = true
			break
		end
	end
	
	if hasVisualEffects then
		-- 📡 ОПТИМИЗАЦИЯ: Используем NetworkOptimizer для батчинга
		if self.networkOptimizer then
			self.networkOptimizer:queueVisualEffect(player, abilityId, ability.baseDuration, isActivating)
			print("📡 AbilityServerService: Визуальный эффект добавлен в очередь для оптимизированной отправки")
		else
			-- Fallback: прямая отправка
			RemoteEvents.SyncVisualEffect:FireAllClients(player, abilityId, ability.baseDuration, isActivating)
			print("🎨 AbilityServerService: Синхронизированы визуальные эффекты (прямая отправка)")
		end
	end
end

-- Планирование деактивации способности
function AbilityServerService:scheduleDeactivation(player: Player, abilityId: string, duration: number)
	spawn(function()
		wait(duration)
		self:deactivateAbility(player, abilityId)
	end)
end

-- Деактивация способности
function AbilityServerService:deactivateAbility(player: Player, abilityId: string)
	if not activeServerEffects[player] or not activeServerEffects[player][abilityId] then
		return
	end
	
	local effect = activeServerEffects[player][abilityId]
	print("🔚 AbilityServerService: Деактивация способности", abilityId, "для", player.Name)
	
	-- Восстанавливаем характеристики
	self:restorePlayerStats(player, effect)
	
	-- Удаляем визуальные эффекты
	self:syncVisualEffects(player, abilityId, {effects = effect.effects, baseDuration = 0}, false)
	
	-- 📡 ОПТИМИЗАЦИЯ: Используем NetworkOptimizer для деактивации
	if self.networkOptimizer then
		self.networkOptimizer:queueDeactivation(player, abilityId)
	else
		RemoteEvents.DeactivateAbility:FireAllClients(player, abilityId)
	end
	
	-- Удаляем из активных эффектов
	activeServerEffects[player][abilityId] = nil
end

-- Восстановление характеристик игрока
function AbilityServerService:restorePlayerStats(player: Player, effect: ActiveEffect)
	local character = player.Character
	if not character then return end
	
	local humanoid = character:FindFirstChild("Humanoid")
	if not humanoid then return end
	
	-- Восстанавливаем исходные значения (реверс эффектов)
	for _, abilityEffect in ipairs(effect.effects) do
		if abilityEffect.target == "Speed" and abilityEffect.type == "Multiply" then
			humanoid.WalkSpeed = humanoid.WalkSpeed / abilityEffect.value
			
			-- 📡 ОПТИМИЗАЦИЯ: Используем NetworkOptimizer
			if self.networkOptimizer then
				self.networkOptimizer:queuePlayerStatsUpdate(player, "Speed", humanoid.WalkSpeed)
			else
				RemoteEvents.UpdatePlayerStats:FireAllClients(player, "Speed", humanoid.WalkSpeed)
			end
			print("⚡ AbilityServerService: Скорость игрока", player.Name, "восстановлена до", humanoid.WalkSpeed)
		elseif abilityEffect.target == "JumpHeight" and abilityEffect.type == "Multiply" then
			humanoid.JumpHeight = humanoid.JumpHeight / abilityEffect.value
			
			-- 📡 ОПТИМИЗАЦИЯ: Используем NetworkOptimizer
			if self.networkOptimizer then
				self.networkOptimizer:queuePlayerStatsUpdate(player, "JumpHeight", humanoid.JumpHeight)
			else
				RemoteEvents.UpdatePlayerStats:FireAllClients(player, "JumpHeight", humanoid.JumpHeight)
			end
			print("🦘 AbilityServerService: Высота прыжка игрока", player.Name, "восстановлена до", humanoid.JumpHeight)
		end
	end
end

-- Очистка эффектов при отключении игрока
function AbilityServerService:cleanupPlayerEffects(player: Player)
	if activeServerEffects[player] then
		activeServerEffects[player] = nil
		print("🧹 AbilityServerService: Очищены эффекты для отключившегося игрока", player.Name)
	end
	
	-- Очищаем rate limit данные
	if playerRateLimit[player] then
		playerRateLimit[player] = nil
		print("🧹 AbilityServerService: Очищен rate limit для отключившегося игрока", player.Name)
	end
end

-- Цикл очистки истекших эффектов
function AbilityServerService:startEffectCleanup()
	spawn(function()
		while true do
			wait(1) -- Проверяем каждую секунду
			
			local currentTime = tick()
			for player, effects in pairs(activeServerEffects) do
				for abilityId, effect in pairs(effects) do
					if currentTime - effect.startTime >= effect.duration then
						self:deactivateAbility(player, abilityId)
					end
				end
			end
		end
	end)
end

-- Обработка покупки способности (заглушка)
function AbilityServerService:handleAbilityPurchase(player: Player, abilityId: string)
	print("💰 AbilityServerService: Игрок", player.Name, "покупает способность", abilityId)
	-- TODO: Интеграция с экономической системой
end

return AbilityServerService
