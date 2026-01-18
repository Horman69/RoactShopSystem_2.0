--!strict
-- src/services/ShieldAuraService_New.luau
-- 🛡️ НОВАЯ СИСТЕМА АУРЫ БЕЗ ЛАГОВ - Использует Weld соединения

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local ModuleLoader = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("ModuleLoader"))

-- Интерфейс нового сервиса ауры щита
type ShieldAuraServiceInterface = {
	createShieldAura: (self: ShieldAuraServiceInterface, player: Player, abilityId: string, duration: number) -> (),
	removeShieldAura: (self: ShieldAuraServiceInterface, player: Player, abilityId: string) -> (),
	removeAllShieldAuras: (self: ShieldAuraServiceInterface, player: Player) -> (),
}

local ShieldAuraService = {} :: ShieldAuraServiceInterface
ShieldAuraService.__index = ShieldAuraService

-- Состояние активных щитов
local activeShields: {[Player]: {[string]: {shield: Part, weld: WeldConstraint, effects: {[string]: any}}}} = {}

-- Конфигурация новой системы
local SHIELD_CONFIG = {
	-- Визуальные параметры
	SIZE = Vector3.new(10, 10, 10),
	COLOR = Color3.fromRGB(0, 255, 150), -- Ярко-зеленый
	TRANSPARENCY = 0.7,
	
	-- Анимация появления/исчезновения
	APPEAR_TIME = 0.4,
	DISAPPEAR_TIME = 0.3,
	
	-- Эффекты
	ENABLE_PULSE = true,
	PULSE_SPEED = 2.0,
	PULSE_INTENSITY = 0.15,
	
	ENABLE_ROTATION = true,
	ROTATION_SPEED = 0.5,
	
	-- Материал и физика
	MATERIAL = Enum.Material.ForceField,
	SHAPE = Enum.PartType.Ball,
}

function ShieldAuraService.new(): ShieldAuraServiceInterface
	local self = setmetatable({}, ShieldAuraService)
	
	-- Подписываемся на события игроков
	Players.PlayerRemoving:Connect(function(player)
		self:removeAllShieldAuras(player)
	end)
	
	print("🛡️ ShieldAuraService_New: Новая система ауры инициализирована (БЕЗ ЛАГОВ)")
	return self
end

-- 🚀 НОВЫЙ ПОДХОД: Создание ауры с Weld соединением
function ShieldAuraService:createShieldAura(player: Player, abilityId: string, duration: number)
	-- Удаляем предыдущий щит если есть
	self:removeShieldAura(player, abilityId)
	
	local character = player.Character
	if not character then
		warn("ShieldAuraService_New: Персонаж не найден для", player.Name)
		return
	end
	
	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoidRootPart then
		warn("ShieldAuraService_New: HumanoidRootPart не найден для", player.Name)
		return
	end
	
	print("🛡️ ShieldAuraService_New: Создаем НОВУЮ ауру щита для", player.Name)
	
	-- 🎯 КЛЮЧЕВОЕ ОТЛИЧИЕ: Создаем щит с жестким соединением
	local shieldData = self:_createWeldedShield(humanoidRootPart)
	local shield = shieldData.shield
	local weld = shieldData.weld
	
	-- Анимация появления
	self:_animateShieldAppear(shield)
	
	-- Добавляем визуальные эффекты (без изменения позиции!)
	local effects = self:_addVisualEffects(shield)
	
	-- Сохраняем состояние
	if not activeShields[player] then
		activeShields[player] = {}
	end
	
	activeShields[player][abilityId] = {
		shield = shield,
		weld = weld,
		effects = effects
	}
	
	-- Автоматическое удаление через заданное время
	Debris:AddItem(shield, duration)
	spawn(function()
		wait(duration)
		self:removeShieldAura(player, abilityId)
	end)
	
	print("✅ ShieldAuraService_New: Новая аура создана и закреплена через Weld")
end

-- Удалить ауру щита
function ShieldAuraService:removeShieldAura(player: Player, abilityId: string)
	if not activeShields[player] or not activeShields[player][abilityId] then
		return
	end
	
	local shieldData = activeShields[player][abilityId]
	local shield = shieldData.shield
	
	print("🛡️ ShieldAuraService_New: Удаляем ауру щита для", player.Name)
	
	-- Останавливаем все эффекты
	self:_stopVisualEffects(shieldData.effects)
	
	-- Анимация исчезновения
	self:_animateShieldDisappear(shield)
	
	-- Удаляем из состояния
	activeShields[player][abilityId] = nil
	
	print("✅ ShieldAuraService_New: Аура удалена")
end

-- Удалить все ауры щитов игрока
function ShieldAuraService:removeAllShieldAuras(player: Player)
	if not activeShields[player] then
		return
	end
	
	for abilityId, _ in pairs(activeShields[player]) do
		self:removeShieldAura(player, abilityId)
	end
	
	activeShields[player] = nil
	print("🧹 ShieldAuraService_New: Все ауры игрока", player.Name, "удалены")
end

-- 🔥 КЛЮЧЕВОЙ МЕТОД: Создание щита с Weld соединением
function ShieldAuraService:_createWeldedShield(humanoidRootPart: Part): {shield: Part, weld: WeldConstraint}
	-- Создаем щит
	local shield = Instance.new("Part")
	shield.Name = "ShieldAura_Welded_" .. tick()
	shield.Shape = SHIELD_CONFIG.SHAPE
	shield.Material = SHIELD_CONFIG.MATERIAL
	shield.Size = SHIELD_CONFIG.SIZE
	shield.Color = SHIELD_CONFIG.COLOR
	shield.Transparency = 1 -- Начинаем с полной прозрачности
	shield.CanCollide = false
	shield.CanTouch = false
	shield.Anchored = false -- ВАЖНО: НЕ anchored для Weld
	shield.TopSurface = Enum.SurfaceType.Smooth
	shield.BottomSurface = Enum.SurfaceType.Smooth
	
	-- Позиционируем в центре игрока
	shield.CFrame = humanoidRootPart.CFrame
	shield.Parent = workspace
	
	-- 🚀 МАГИЯ: Создаем WeldConstraint для жесткого соединения
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = humanoidRootPart
	weld.Part1 = shield
	weld.Parent = shield
	
	-- Добавляем тег для идентификации
	local tag = Instance.new("StringValue")
	tag.Name = "ShieldTag"
	tag.Value = "NewPlayerShield"
	tag.Parent = shield
	
	print("🔗 Создан Weld между", humanoidRootPart.Name, "и", shield.Name)
	
	return {shield = shield, weld = weld}
end

-- Анимация появления щита
function ShieldAuraService:_animateShieldAppear(shield: Part)
	local appearTween = TweenService:Create(shield,
		TweenInfo.new(SHIELD_CONFIG.APPEAR_TIME, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{
			Transparency = SHIELD_CONFIG.TRANSPARENCY,
			Size = SHIELD_CONFIG.SIZE
		}
	)
	
	appearTween:Play()
	return appearTween
end

-- Анимация исчезновения щита
function ShieldAuraService:_animateShieldDisappear(shield: Part)
	local disappearTween = TweenService:Create(shield,
		TweenInfo.new(SHIELD_CONFIG.DISAPPEAR_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{
			Transparency = 1,
			Size = Vector3.new(0.5, 0.5, 0.5)
		}
	)
	
	disappearTween.Completed:Connect(function()
		shield:Destroy()
	end)
	
	disappearTween:Play()
end

-- 🎨 Добавление визуальных эффектов (БЕЗ изменения позиции)
function ShieldAuraService:_addVisualEffects(shield: Part): {[string]: any}
	local effects = {}
	
	-- Эффект пульсации (только прозрачность)
	if SHIELD_CONFIG.ENABLE_PULSE then
		local pulseConnection = RunService.Heartbeat:Connect(function()
			if not shield.Parent then
				return
			end
			
			local time = tick()
			local pulse = math.sin(time * SHIELD_CONFIG.PULSE_SPEED) * SHIELD_CONFIG.PULSE_INTENSITY
			local targetTransparency = SHIELD_CONFIG.TRANSPARENCY + pulse
			
			-- Ограничиваем диапазон
			targetTransparency = math.max(0.5, math.min(0.9, targetTransparency))
			shield.Transparency = targetTransparency
		end)
		
		effects["pulse"] = pulseConnection
	end
	
	-- Эффект вращения (только поворот, НЕ позиция)
	if SHIELD_CONFIG.ENABLE_ROTATION then
		local rotationConnection = RunService.Heartbeat:Connect(function()
			if not shield.Parent then
				return
			end
			
			local time = tick()
			local rotation = time * SHIELD_CONFIG.ROTATION_SPEED
			
			-- Применяем только локальное вращение
			local humanoidRootPart = shield.Parent:FindFirstChild("HumanoidRootPart")
			if humanoidRootPart then
				-- Сохраняем позицию, меняем только поворот
				local position = humanoidRootPart.Position
				shield.CFrame = CFrame.new(position) * CFrame.Angles(0, rotation, 0)
			end
		end)
		
		effects["rotation"] = rotationConnection
	end
	
	print("🎨 Визуальные эффекты добавлены:", #effects, "эффектов")
	return effects
end

-- Остановка всех визуальных эффектов
function ShieldAuraService:_stopVisualEffects(effects: {[string]: any})
	for effectName, connection in pairs(effects) do
		if typeof(connection) == "RBXScriptConnection" then
			connection:Disconnect()
			print("🛑 Остановлен эффект:", effectName)
		end
	end
end

return ShieldAuraService
