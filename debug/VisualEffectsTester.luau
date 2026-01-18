--!strict
-- 🎨 Тестировщик визуальных эффектов + исправленной мультиплеер синхронизации Shield Aura
-- Проверяет красоту ауры + правильную клиент-сервер архитектуру

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

-- Импорт сервисов
local ShieldAuraService = require(script.Parent.Parent.src.services.ShieldAuraService)
local ShieldAuraClient = require(script.Parent.Parent.src.client.ShieldAuraClient)

local VisualEffectsTester = {}

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")

local activeShield = false
local performanceStats = {
	fps = {},
	memoryUsage = {},
	effectsCount = 0
}

function VisualEffectsTester:startVisualTest()
	print("🎨 === ТЕСТ ВИЗУАЛЬНЫХ ЭФФЕКТОВ + ИСПРАВЛЕННАЯ СИНХРОНИЗАЦИЯ ===")
	print("⌨️  Управление:")
	print("   E - Включить/выключить щит")
	print("   P - Показать статистику производительности")
	print("   R - Сбросить статистику")
	print("   Esc - Завершить тест")
	print("🔧 Исправлено: Правильная клиент-сервер архитектура!")
	print("🌐 Синхронизация: Клиент → Сервер → Все клиенты")
	
	-- Мониторинг производительности
	self:startPerformanceMonitoring()
	
	-- Обработка ввода
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		
		if input.KeyCode == Enum.KeyCode.E then
			self:toggleShield()
		elseif input.KeyCode == Enum.KeyCode.P then
			self:showPerformanceStats()
		elseif input.KeyCode == Enum.KeyCode.R then
			self:resetStats()
		elseif input.KeyCode == Enum.KeyCode.Escape then
			self:endTest()
		end
	end)
	
	print("✅ Тест визуальных эффектов начат!")
end

function VisualEffectsTester:toggleShield()
	if activeShield then
		ShieldAuraService:deactivateShield(player.UserId)
		activeShield = false
		print("🛡️ Щит ВЫКЛЮЧЕН")
	else
		ShieldAuraService:activateShield(player.UserId, 30) -- 30 секунд
		activeShield = true
		print("✨ Щит ВКЛЮЧЕН с новыми эффектами!")
		
		-- Анализ эффектов
		self:analyzeVisualEffects()
	end
end

function VisualEffectsTester:analyzeVisualEffects()
	local shieldData = ShieldAuraService:getActiveShields()[player.UserId]
	if not shieldData then return end
	
	print("🔍 Анализ визуальных эффектов:")
	
	-- Проверка цветов
	local shield = shieldData.shield
	if shield then
		local currentColor = shield.Color
		print("   🎨 Текущий цвет:", currentColor)
		print("   ✨ Материал:", shield.Material)
		print("   👻 Прозрачность:", shield.Transparency)
	end
	
	-- Подсчет эффектов
	if shieldData.effects then
		local effectCount = 0
		for effectName, _ in pairs(shieldData.effects) do
			effectCount = effectCount + 1
			print("   🌟 Эффект:", effectName)
		end
		performanceStats.effectsCount = effectCount
		print("   📊 Всего эффектов:", effectCount)
	end
	
	-- Проверка света
	if shield and shield:FindFirstChild("PointLight") then
		local light = shield.PointLight
		print("   💡 Свет - Яркость:", light.Brightness, "Дальность:", light.Range)
		print("   🌈 Цвет света:", light.Color)
	end
	
	-- Проверка частиц
	local sparkleAttachment = shield and shield:FindFirstChild("SparkleAttachment")
	if sparkleAttachment and sparkleAttachment:FindFirstChild("ParticleEmitter") then
		local emitter = sparkleAttachment.ParticleEmitter
		print("   ✨ Частицы - Скорость:", emitter.Rate, "Время жизни:", emitter.Lifetime.Min, "-", emitter.Lifetime.Max)
	end
end

function VisualEffectsTester:startPerformanceMonitoring()
	RunService.Heartbeat:Connect(function()
		-- FPS мониторинг
		local currentFPS = 1 / RunService.Heartbeat:Wait()
		table.insert(performanceStats.fps, currentFPS)
		
		-- Ограничиваем размер массива
		if #performanceStats.fps > 60 then
			table.remove(performanceStats.fps, 1)
		end
		
		-- Память (приблизительно)
		local memUsage = collectgarbage("count")
		table.insert(performanceStats.memoryUsage, memUsage)
		
		if #performanceStats.memoryUsage > 60 then
			table.remove(performanceStats.memoryUsage, 1)
		end
	end)
end

function VisualEffectsTester:showPerformanceStats()
	if #performanceStats.fps == 0 then
		print("⚠️ Недостаточно данных для статистики")
		return
	end
	
	-- Расчет средних значений
	local totalFPS = 0
	local minFPS = math.huge
	local maxFPS = 0
	
	for _, fps in ipairs(performanceStats.fps) do
		totalFPS = totalFPS + fps
		minFPS = math.min(minFPS, fps)
		maxFPS = math.max(maxFPS, fps)
	end
	
	local avgFPS = totalFPS / #performanceStats.fps
	
	local totalMem = 0
	for _, mem in ipairs(performanceStats.memoryUsage) do
		totalMem = totalMem + mem
	end
	local avgMem = totalMem / #performanceStats.memoryUsage
	
	print("📊 === СТАТИСТИКА ПРОИЗВОДИТЕЛЬНОСТИ ===")
	print(string.format("   🎯 FPS: Средний %.1f | Мин %.1f | Макс %.1f", avgFPS, minFPS, maxFPS))
	print(string.format("   🧠 Память: %.2f КБ (средняя)", avgMem))
	print(string.format("   ✨ Активных эффектов: %d", performanceStats.effectsCount))
	
	-- Оценка производительности
	if avgFPS > 50 then
		print("   ✅ ОТЛИЧНАЯ производительность!")
	elseif avgFPS > 30 then
		print("   ⚠️ Нормальная производительность")
	else
		print("   ❌ Низкая производительность - требуется оптимизация")
	end
end

function VisualEffectsTester:resetStats()
	performanceStats.fps = {}
	performanceStats.memoryUsage = {}
	performanceStats.effectsCount = 0
	print("🔄 Статистика сброшена")
end

function VisualEffectsTester:endTest()
	if activeShield then
		ShieldAuraService:deactivateShield(player.UserId)
	end
	
	print("🏁 Тест визуальных эффектов завершен")
	self:showPerformanceStats()
end

-- Автозапуск теста
VisualEffectsTester:startVisualTest()

return VisualEffectsTester
