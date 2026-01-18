--!strict
-- src/services/ShieldAuraService_Advanced.luau
-- 🛡️ ПРОДВИНУТАЯ СИСТЕМА АУРЫ - Использует Attachment + AlignPosition (ИДЕАЛЬНАЯ)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local ModuleLoader = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("ModuleLoader"))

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
	-- Визуальные параметры
	SIZE = Vector3.new(9, 9, 9),
	COLOR = Color3.fromRGB(100, 255, 100), -- Салатовый
	TRANSPARENCY = 0.75,
	
	-- Физика следования
	ALIGN_MAX_FORCE = 4000, -- Сила следования
	ALIGN_MAX_VELOCITY = 50, -- Максимальная скорость следования
	ALIGN_RESPONSIVENESS = 50, -- Отзывчивость (чем больше, тем точнее)
	
	-- Анимация
	APPEAR_TIME = 0.5,
	DISAPPEAR_TIME = 0.4,
	
	-- Эффекты
	PULSE_ENABLED = true,
	PULSE_SPEED = 1.8,
	PULSE_RANGE = 0.2,
	
	GLOW_ENABLED = true,
	GLOW_BRIGHTNESS = 1.5,
	
	-- Материал
	MATERIAL = Enum.Material.Neon, -- Светящийся материал
	SHAPE = Enum.PartType.Ball,
}

function ShieldAuraService.new(): ShieldAuraServiceInterface
	local self = setmetatable({}, ShieldAuraService)
	
	-- Подписываемся на события игроков
	Players.PlayerRemoving:Connect(function(player)
		self:removeAllShieldAuras(player)
	end)
	
	print("🛡️ ShieldAuraService_Advanced: Продвинутая система ауры инициализирована")
	return self
end

-- 🚀 ПРОДВИНУТЫЙ ПОДХОД: Attachment + AlignPosition
function ShieldAuraService:createShieldAura(player: Player, abilityId: string, duration: number)
	-- Удаляем предыдущий щит если есть
	self:removeShieldAura(player, abilityId)
	
	local character = player.Character
	if not character then
		warn("ShieldAuraService_Advanced: Персонаж не найден для", player.Name)
		return
	end
	
	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoidRootPart then
		warn("ShieldAuraService_Advanced: HumanoidRootPart не найден для", player.Name)
		return
	end
	
	print("🛡️ ShieldAuraService_Advanced: Создаем ПРОДВИНУТУЮ ауру для", player.Name)
	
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
	
	-- Автоматическое удаление
	spawn(function()
		wait(duration)
		self:removeShieldAura(player, abilityId)
	end)
	
	print("✅ ShieldAuraService_Advanced: Продвинутая аура создана с Attachment системой")
end

-- Удалить ауру щита
function ShieldAuraService:removeShieldAura(player: Player, abilityId: string)
	if not activeShields[player] or not activeShields[player][abilityId] then
		return
	end
	
	local shieldData = activeShields[player][abilityId]
	
	print("🛡️ ShieldAuraService_Advanced: Удаляем продвинутую ауру для", player.Name)
	
	-- Останавливаем эффекты
	self:_stopAdvancedEffects(shieldData.effects)
	
	-- Анимация исчезновения
	self:_animateShieldDisappear(shieldData.shield)
	
	-- Удаляем из состояния
	activeShields[player][abilityId] = nil
	
	print("✅ ShieldAuraService_Advanced: Продвинутая аура удалена")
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
	print("🧹 ShieldAuraService_Advanced: Все продвинутые ауры игрока", player.Name, "удалены")
end

-- 🔥 КЛЮЧЕВОЙ МЕТОД: Создание щита с Attachment системой
function ShieldAuraService:_createAttachmentShield(humanoidRootPart: Part)
	-- 1. Создаем щит
	local shield = Instance.new("Part")
	shield.Name = "AdvancedShieldAura_" .. tick()
	shield.Shape = SHIELD_CONFIG.SHAPE
	shield.Material = SHIELD_CONFIG.MATERIAL
	shield.Size = SHIELD_CONFIG.SIZE
	shield.Color = SHIELD_CONFIG.COLOR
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

-- Анимация появления
function ShieldAuraService:_animateShieldAppear(shield: Part)
	-- Начинаем с маленького размера
	shield.Size = Vector3.new(0.1, 0.1, 0.1)
	
	local appearTween = TweenService:Create(shield,
		TweenInfo.new(SHIELD_CONFIG.APPEAR_TIME, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out),
		{
			Transparency = SHIELD_CONFIG.TRANSPARENCY,
			Size = SHIELD_CONFIG.SIZE
		}
	)
	
	appearTween:Play()
	return appearTween
end

-- Анимация исчезновения
function ShieldAuraService:_animateShieldDisappear(shield: Part)
	local disappearTween = TweenService:Create(shield,
		TweenInfo.new(SHIELD_CONFIG.DISAPPEAR_TIME, Enum.EasingStyle.Back, Enum.EasingDirection.In),
		{
			Transparency = 1,
			Size = Vector3.new(0.1, 0.1, 0.1)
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
	
	-- Эффект пульсации с изменением размера
	if SHIELD_CONFIG.PULSE_ENABLED then
		local baseSize = SHIELD_CONFIG.SIZE
		
		local pulseConnection = RunService.Heartbeat:Connect(function()
			if not shield.Parent then
				return
			end
			
			local time = tick()
			local pulse = math.sin(time * SHIELD_CONFIG.PULSE_SPEED) * SHIELD_CONFIG.PULSE_RANGE
			
			-- Пульсация размера
			local sizeMultiplier = 1 + pulse * 0.1
			shield.Size = baseSize * sizeMultiplier
			
			-- Пульсация прозрачности
			local transparencyPulse = pulse * 0.1
			local targetTransparency = SHIELD_CONFIG.TRANSPARENCY + transparencyPulse
			targetTransparency = math.max(0.6, math.min(0.9, targetTransparency))
			shield.Transparency = targetTransparency
		end)
		
		effects["pulse"] = pulseConnection
	end
	
	-- Световой эффект
	if SHIELD_CONFIG.GLOW_ENABLED then
		local pointLight = Instance.new("PointLight")
		pointLight.Color = SHIELD_CONFIG.COLOR
		pointLight.Brightness = SHIELD_CONFIG.GLOW_BRIGHTNESS
		pointLight.Range = 15
		pointLight.Parent = shield
		
		effects["light"] = pointLight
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
