--!strict
-- src/services/ShieldAuraService.luau
-- 🛡️ ПРОДВИНУТАЯ СИСТЕМА АУРЫ БЕЗ ЛАГОВ - Использует Attachment + AlignPosition

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local ModuleLoader = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("ModuleLoader"))
local RemoteEvents = ModuleLoader.require("shared/RemoteEvents")

-- Интерфейс продвинутого сервиса ауры щита
type ShieldAuraServiceInterface = {
	createShieldAura: (self: ShieldAuraServiceInterface, player: Player, abilityId: string, duration: number) -> (),
	removeShieldAura: (self: ShieldAuraServiceInterface, player: Player, abilityId: string) -> (),
	removeAllShieldAuras: (self: ShieldAuraServiceInterface, player: Player) -> (),
}

local ShieldAuraService = {} :: ShieldAuraServiceInterface
ShieldAuraService.__index = ShieldAuraService

-- Состояние активных щитов
local activeShields: {[Player]: {[string]: {
	shield: Part, 
	attachment: Attachment,
	alignPosition: AlignPosition,
	alignOrientation: AlignOrientation,
	effects: {[string]: any}
}}} = {}

-- Конфигурация продвинутой системы
local SHIELD_CONFIG = {
	-- 🎨 УЛУЧШЕННЫЕ ВИЗУАЛЬНЫЕ ПАРАМЕТРЫ
	SIZE = Vector3.new(10, 10, 10),
	PRIMARY_COLOR = Color3.fromRGB(0, 200, 255), -- Электрический голубой
	SECONDARY_COLOR = Color3.fromRGB(100, 255, 200), -- Светло-бирюзовый
	ACCENT_COLOR = Color3.fromRGB(255, 255, 255), -- Белые искры
	TRANSPARENCY = 0.6, -- Более видимая аура
	
	-- Физика следования
	ALIGN_MAX_FORCE = 4000, -- Сила следования
	ALIGN_MAX_VELOCITY = 50, -- Максимальная скорость следования
	ALIGN_RESPONSIVENESS = 50, -- Отзывчивость (чем больше, тем точнее)
	
	-- 🎬 УЛУЧШЕННАЯ АНИМАЦИЯ
	APPEAR_TIME = 0.8, -- Более эффектное появление
	DISAPPEAR_TIME = 0.6,
	
	-- ✨ ПРОДВИНУТЫЕ ЭФФЕКТЫ
	PULSE_ENABLED = true,
	PULSE_SPEED = 2.2, -- Более динамичная пульсация
	PULSE_RANGE = 0.25,
	COLOR_PULSE_ENABLED = true, -- Пульсация цвета
	
	GLOW_ENABLED = true,
	GLOW_BRIGHTNESS = 2.0, -- Более яркое свечение
	GLOW_RANGE = 20, -- Больший радиус свечения
	
	SPARKLE_ENABLED = true, -- Эффект искр
	RIPPLE_ENABLED = true, -- Эффект волн
	
	-- 🎭 МАТЕРИАЛ И ФОРМА
	MATERIAL = Enum.Material.ForceField, -- Более красивый материал
	SHAPE = Enum.PartType.Ball,
}

function ShieldAuraService.new(): ShieldAuraServiceInterface
	local self = setmetatable({}, ShieldAuraService)
	
	-- Подписываемся на события игроков
	Players.PlayerRemoving:Connect(function(player)
		self:removeAllShieldAuras(player)
	end)
	
	print("🛡️ ShieldAuraService: Продвинутая система ауры инициализирована (БЕЗ ЛАГОВ)")
	return self
end

-- 🚀 ПРОДВИНУТЫЙ ПОДХОД: Attachment + AlignPosition
function ShieldAuraService:createShieldAura(player: Player, abilityId: string, duration: number)
	-- Удаляем предыдущий щит если есть
	self:removeShieldAura(player, abilityId)
	
	local character = player.Character
	if not character then
		warn("ShieldAuraService: Персонаж не найден для", player.Name)
		return
	end
	
	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoidRootPart then
		warn("ShieldAuraService: HumanoidRootPart не найден для", player.Name)
		return
	end
	
	print("🛡️ ShieldAuraService: Создаем ПРОДВИНУТУЮ ауру для", player.Name)
	
	-- 🎯 СОЗДАЕМ СИСТЕМУ С ATTACHMENT
	local shieldData = self:_createAttachmentShield(humanoidRootPart)
	
	-- Анимация появления
	self:_animateShieldAppear(shieldData.shield)
	
	-- Добавляем эффекты
	local effects = self:_addAdvancedEffects(shieldData.shield)
	shieldData.effects = effects
	
	-- Сохраняем состояние
	if not activeShields[player] then
		activeShields[player] = {}
	end
	
	activeShields[player][abilityId] = shieldData
	
	-- 🌐 ОТПРАВЛЯЕМ ЗАПРОС НА СЕРВЕР для синхронизации с другими игроками
	local success, result = pcall(function()
		RemoteEvents.SyncVisualEffect:FireServer("shield_activate", {
			playerId = player.UserId,
			abilityId = abilityId,
			duration = duration
		})
	end)
	
	if not success then
		warn("⚠️ ShieldAuraService: Ошибка синхронизации:", result)
	end
	
	-- Автоматическое удаление
	spawn(function()
		wait(duration)
		self:removeShieldAura(player, abilityId)
	end)
	
	print("✅ ShieldAuraService: Продвинутая аура создана с Attachment системой + запрос синхронизации")
end

-- Удалить ауру щита
function ShieldAuraService:removeShieldAura(player: Player, abilityId: string)
	if not activeShields[player] or not activeShields[player][abilityId] then
		return
	end
	
	local shieldData = activeShields[player][abilityId]
	
	print("🛡️ ShieldAuraService: Удаляем продвинутую ауру для", player.Name)
	
	-- Останавливаем эффекты
	self:_stopAdvancedEffects(shieldData.effects)
	
	-- Анимация исчезновения
	self:_animateShieldDisappear(shieldData.shield)
	
	-- 🌐 ОТПРАВЛЯЕМ ЗАПРОС НА СЕРВЕР для синхронизации удаления
	local success, result = pcall(function()
		RemoteEvents.SyncVisualEffect:FireServer("shield_deactivate", {
			playerId = player.UserId,
			abilityId = abilityId
		})
	end)
	
	if not success then
		warn("⚠️ ShieldAuraService: Ошибка синхронизации удаления:", result)
	end
	
	-- Удаляем из состояния
	activeShields[player][abilityId] = nil
	
	print("✅ ShieldAuraService: Продвинутая аура удалена")
end

-- Удалить все ауры
function ShieldAuraService:removeAllShieldAuras(player: Player)
	if not activeShields[player] then
		return
	end
	
	for abilityId, _ in pairs(activeShields[player]) do
		self:removeShieldAura(player, abilityId)
	end
	
	activeShields[player] = nil
	print("🧹 ShieldAuraService: Все продвинутые ауры игрока", player.Name, "удалены")
end

-- 🔥 КЛЮЧЕВОЙ МЕТОД: Создание щита с Attachment системой
function ShieldAuraService:_createAttachmentShield(humanoidRootPart: Part)
	-- 1. Создаем основной щит с улучшенным дизайном
	local shield = Instance.new("Part")
	shield.Name = "AdvancedShieldAura_" .. tick()
	shield.Shape = SHIELD_CONFIG.SHAPE
	shield.Material = SHIELD_CONFIG.MATERIAL
	shield.Size = SHIELD_CONFIG.SIZE
	shield.Color = SHIELD_CONFIG.PRIMARY_COLOR -- Электрический голубой
	shield.Transparency = 1
	shield.CanCollide = false
	shield.CanTouch = false
	shield.Anchored = false -- НЕ anchored!
	shield.TopSurface = Enum.SurfaceType.Smooth
	shield.BottomSurface = Enum.SurfaceType.Smooth
	
	-- Начальная позиция
	shield.CFrame = humanoidRootPart.CFrame
	shield.Parent = workspace
	
	-- 2. Создаем Attachment на игроке
	local playerAttachment = Instance.new("Attachment")
	playerAttachment.Name = "ShieldAnchor"
	playerAttachment.Parent = humanoidRootPart
	
	-- 3. Создаем Attachment на щите
	local shieldAttachment = Instance.new("Attachment")
	shieldAttachment.Name = "ShieldCenter"
	shieldAttachment.Parent = shield
	
	-- 4. 🚀 МАГИЯ: AlignPosition для ИДЕАЛЬНОГО следования позиции
	local alignPosition = Instance.new("AlignPosition")
	alignPosition.Attachment0 = shieldAttachment
	alignPosition.Attachment1 = playerAttachment
	alignPosition.MaxForce = SHIELD_CONFIG.ALIGN_MAX_FORCE
	alignPosition.MaxVelocity = SHIELD_CONFIG.ALIGN_MAX_VELOCITY
	alignPosition.Responsiveness = SHIELD_CONFIG.ALIGN_RESPONSIVENESS
	alignPosition.RigidityEnabled = true -- Жесткое следование
	alignPosition.Parent = shield
	
	-- 5. 🌟 ДОПОЛНИТЕЛЬНО: AlignOrientation для синхронизации поворота
	local alignOrientation = Instance.new("AlignOrientation")
	alignOrientation.Attachment0 = shieldAttachment
	alignOrientation.Attachment1 = playerAttachment
	alignOrientation.MaxTorque = 2000
	alignOrientation.MaxAngularVelocity = 10
	alignOrientation.Responsiveness = 30
	alignOrientation.RigidityEnabled = false -- Позволяем небольшое отставание для плавности
	alignOrientation.Parent = shield
	
	-- Добавляем тег
	local tag = Instance.new("StringValue")
	tag.Name = "AdvancedShieldTag"
	tag.Value = "AttachmentShield"
	tag.Parent = shield
	
	print("🔗 Создана Attachment система для идеального следования")
	
	return {
		shield = shield,
		attachment = playerAttachment,
		alignPosition = alignPosition,
		alignOrientation = alignOrientation,
		effects = {}
	}
end

-- ✨ Анимация появления с плавным цветовым переходом
function ShieldAuraService:_animateShieldAppear(shield: Part)
	-- Начинаем с маленького размера, полной прозрачности и одного цвета
	shield.Size = Vector3.new(0.1, 0.1, 0.1)
	shield.Transparency = 1
	shield.Color = SHIELD_CONFIG.PRIMARY_COLOR -- Начинаем с основного цвета
	
	-- Первая фаза: плавное расширение с основным цветом
	local expandTween = TweenService:Create(shield,
		TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{
			Size = SHIELD_CONFIG.SIZE,
			Transparency = SHIELD_CONFIG.TRANSPARENCY
		}
	)
	
	-- Вторая фаза: стабилизация и подготовка к эффектам
	local stabilizeTween = TweenService:Create(shield,
		TweenInfo.new(SHIELD_CONFIG.APPEAR_TIME - 0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
		{
			-- Размер остается стабильным, готовимся к динамическим эффектам
		}
	)
	
	-- Цепочка анимаций
	expandTween.Completed:Connect(function()
		stabilizeTween:Play()
		
		-- После завершения базовой анимации активируем цветовые эффекты
		stabilizeTween.Completed:Connect(function()
			print("✨ Щит стабилизирован, цветовые эффекты активны")
		end)
	end)
	
	expandTween:Play()
	return stabilizeTween
end

-- � Анимация плавного исчезновения
function ShieldAuraService:_animateShieldDisappear(shield: Part)
	-- Плавное исчезновение без резких вспышек
	local disappearTween = TweenService:Create(shield,
		TweenInfo.new(SHIELD_CONFIG.DISAPPEAR_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{
			Transparency = 1,
			Size = Vector3.new(0.2, 0.2, 0.2),
			-- Плавный переход к более темному оттенку того же цвета
			Color = SHIELD_CONFIG.PRIMARY_COLOR:lerp(Color3.new(0, 0, 0), 0.3)
		}
	)
	
	disappearTween.Completed:Connect(function()
		shield:Destroy()
	end)
	
	disappearTween:Play()
end

-- 🎨 Продвинутые визуальные эффекты
function ShieldAuraService:_addAdvancedEffects(shield: Part): {[string]: any}
	local effects = {}
	
	-- 🌊 Эффект пульсации с цветовой анимацией
	if SHIELD_CONFIG.PULSE_ENABLED then
		local baseSize = SHIELD_CONFIG.SIZE
		
		local pulseConnection = RunService.Heartbeat:Connect(function()
			if not shield.Parent then
				return
			end
			
			local time = tick()
			local pulse = math.sin(time * SHIELD_CONFIG.PULSE_SPEED) * SHIELD_CONFIG.PULSE_RANGE
			
			-- Пульсация размера
			local sizeMultiplier = 1 + pulse * 0.15
			shield.Size = baseSize * sizeMultiplier
			
			-- Плавная смена цветов между PRIMARY и SECONDARY
			local colorPulse = (math.sin(time * 2.5) + 1) / 2 -- 0 to 1
			local primaryColor = SHIELD_CONFIG.PRIMARY_COLOR
			local secondaryColor = SHIELD_CONFIG.SECONDARY_COLOR
			
			shield.Color = primaryColor:lerp(secondaryColor, colorPulse)
			
			-- Динамическая прозрачность
			local transparencyPulse = pulse * 0.08
			local targetTransparency = SHIELD_CONFIG.TRANSPARENCY + transparencyPulse
			targetTransparency = math.max(0.5, math.min(0.85, targetTransparency))
			shield.Transparency = targetTransparency
		end)
		
		effects["pulse"] = pulseConnection
	end
	
	-- ✨ Эффект искрения (Sparkle)
	if SHIELD_CONFIG.SPARKLE_ENABLED then
		local sparkleAttachment = Instance.new("Attachment")
		sparkleAttachment.Name = "SparkleAttachment"
		sparkleAttachment.Parent = shield
		
		local sparkleEmitter = Instance.new("ParticleEmitter")
		sparkleEmitter.Parent = sparkleAttachment
		sparkleEmitter.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, SHIELD_CONFIG.PRIMARY_COLOR),
			ColorSequenceKeypoint.new(0.5, SHIELD_CONFIG.SECONDARY_COLOR),
			ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1))
		})
		sparkleEmitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.5, 0.3),
			NumberSequenceKeypoint.new(1, 0)
		})
		sparkleEmitter.Lifetime = NumberRange.new(0.8, 1.5)
		sparkleEmitter.Rate = 25
		sparkleEmitter.Speed = NumberRange.new(2, 5)
		sparkleEmitter.SpreadAngle = Vector2.new(360, 360)
		sparkleEmitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.3),
			NumberSequenceKeypoint.new(0.8, 0.7),
			NumberSequenceKeypoint.new(1, 1)
		})
		
		effects["sparkle"] = sparkleEmitter
	end
	
	-- 🌟 Улучшенный световой эффект
	if SHIELD_CONFIG.GLOW_ENABLED then
		local pointLight = Instance.new("PointLight")
		pointLight.Color = SHIELD_CONFIG.PRIMARY_COLOR
		pointLight.Brightness = SHIELD_CONFIG.GLOW_BRIGHTNESS
		pointLight.Range = SHIELD_CONFIG.GLOW_RANGE
		pointLight.Parent = shield
		
		-- Динамическое изменение цвета света
		local lightConnection = RunService.Heartbeat:Connect(function()
			if not pointLight.Parent then
				return
			end
			
			local time = tick()
			local colorPulse = (math.sin(time * 3) + 1) / 2
			pointLight.Color = SHIELD_CONFIG.PRIMARY_COLOR:lerp(SHIELD_CONFIG.SECONDARY_COLOR, colorPulse)
			
			-- Пульсация яркости
			local brightnessPulse = math.sin(time * 4) * 0.3
			pointLight.Brightness = SHIELD_CONFIG.GLOW_BRIGHTNESS + brightnessPulse
		end)
		
		effects["light"] = pointLight
		effects["lightAnimation"] = lightConnection
	end
	
	-- 🌊 Эффект ряби (Ripple)
	if SHIELD_CONFIG.RIPPLE_ENABLED then
		local rippleConnection = RunService.Heartbeat:Connect(function()
			if not shield.Parent then
				return
			end
			
			-- Создаем эффект волн на поверхности
			local time = tick()
			local rippleIntensity = math.sin(time * 6) * 0.02
			
			-- Небольшое изменение формы для эффекта ряби
			local baseSize = SHIELD_CONFIG.SIZE
			local rippleX = baseSize.X + math.sin(time * 8) * rippleIntensity
			local rippleY = baseSize.Y + math.cos(time * 6) * rippleIntensity
			local rippleZ = baseSize.Z + math.sin(time * 7) * rippleIntensity
			
			shield.Size = Vector3.new(rippleX, rippleY, rippleZ)
		end)
		
		effects["ripple"] = rippleConnection
	end
	
	print("🎨 Продвинутые эффекты добавлены:", table.getn(effects), "эффектов")
	return effects
end

-- Остановка продвинутых эффектов
function ShieldAuraService:_stopAdvancedEffects(effects: {[string]: any})
	for effectName, effect in pairs(effects) do
		if typeof(effect) == "RBXScriptConnection" then
			effect:Disconnect()
		elseif typeof(effect) == "Instance" then
			effect:Destroy()
		end
		print("🛑 Остановлен продвинутый эффект:", effectName)
	end
end

return ShieldAuraService
