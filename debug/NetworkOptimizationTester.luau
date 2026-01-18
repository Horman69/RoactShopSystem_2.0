--!strict
-- debug/NetworkOptimizationTester.luau
-- Тестирование оптимизации сетевого трафика

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local NetworkOptimizationTester = {}

-- Загрузка модулей
local ModuleLoader = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("ModuleLoader"))

function NetworkOptimizationTester.runOptimizationTests()
	print("🔬 === ТЕСТИРОВАНИЕ ОПТИМИЗАЦИИ СЕТЕВОГО ТРАФИКА ===")
	
	-- Тест 1: Проверка загрузки NetworkOptimizer
	print("\n📡 Тест 1: Загрузка NetworkOptimizer")
	local success, NetworkOptimizer = pcall(function()
		return ModuleLoader.require("shared/NetworkOptimizer")
	end)
	
	if success and NetworkOptimizer then
		print("✅ NetworkOptimizer успешно загружен")
		
		-- Создаем экземпляр для тестирования
		local optimizer = NetworkOptimizer.new()
		
		-- Тест 2: Батчинг визуальных эффектов
		print("\n🎨 Тест 2: Батчинг визуальных эффектов")
		local testPlayer = Players:GetChildren()[1] -- Берем первого игрока для теста
		if testPlayer then
			optimizer:queueVisualEffect(testPlayer, "shield_aura", 10, true)
			optimizer:queueVisualEffect(testPlayer, "speed_boost", 5, true)
			print("✅ Визуальные эффекты добавлены в очередь")
		end
		
		-- Тест 3: Батчинг обновлений статистик
		print("\n📊 Тест 3: Батчинг обновлений статистик")
		if testPlayer then
			optimizer:queuePlayerStatsUpdate(testPlayer, "Speed", 25)
			optimizer:queuePlayerStatsUpdate(testPlayer, "JumpHeight", 15)
			print("✅ Обновления статистик добавлены в очередь")
		end
		
		-- Тест 4: Батчинг деактиваций
		print("\n🔻 Тест 4: Батчинг деактиваций")
		if testPlayer then
			optimizer:queueDeactivation(testPlayer, "shield_aura")
			optimizer:queueDeactivation(testPlayer, "speed_boost")
			print("✅ Деактивации добавлены в очередь")
		end
		
		-- Тест 5: Статистика производительности
		print("\n📈 Тест 5: Статистика производительности")
		wait(0.2) -- Ждем обработки батчей
		local stats = optimizer:getNetworkStats()
		print("📊 Статистика NetworkOptimizer:")
		for key, value in pairs(stats) do
			print("   ", key, ":", value)
		end
		
		print("✅ Все тесты оптимизации завершены")
		
	else
		print("❌ Ошибка загрузки NetworkOptimizer:", NetworkOptimizer)
	end
	
	-- Тест 6: Проверка интеграции с AbilityServerService
	print("\n🎯 Тест 6: Интеграция с AbilityServerService")
	local success2, AbilityServerService = pcall(function()
		return ModuleLoader.require("server/AbilityServerService")
	end)
	
	if success2 and AbilityServerService then
		local abilityService = AbilityServerService.new()
		if abilityService.networkOptimizer then
			print("✅ AbilityServerService успешно интегрирован с NetworkOptimizer")
			print("🔗 Тип оптимизатора:", typeof(abilityService.networkOptimizer))
		else
			print("⚠️  AbilityServerService не содержит networkOptimizer")
		end
	else
		print("❌ Ошибка загрузки AbilityServerService:", AbilityServerService)
	end
	
	print("\n🎉 === ТЕСТИРОВАНИЕ ОПТИМИЗАЦИИ ЗАВЕРШЕНО ===")
end

-- Тест производительности сетевого трафика
function NetworkOptimizationTester.performanceTest()
	print("⚡ === ТЕСТ ПРОИЗВОДИТЕЛЬНОСТИ СЕТЕВОГО ТРАФИКА ===")
	
	local optimizer = ModuleLoader.require("shared/NetworkOptimizer").new()
	local testPlayer = Players:GetChildren()[1]
	
	if not testPlayer then
		print("❌ Нет игроков для тестирования")
		return
	end
	
	-- Тест нагрузки: отправляем много событий
	print("🏃 Тест нагрузки: отправка 100 событий...")
	local startTime = tick()
	
	for i = 1, 100 do
		optimizer:queuePlayerStatsUpdate(testPlayer, "Speed", 16 + i)
		optimizer:queueVisualEffect(testPlayer, "test_effect_" .. i, 1, true)
		if i % 10 == 0 then
			optimizer:queueDeactivation(testPlayer, "test_effect_" .. (i-5))
		end
	end
	
	local endTime = tick()
	print("⏱️  Время выполнения:", (endTime - startTime) * 1000, "мс")
	
	-- Ждем обработки всех батчей
	wait(0.5)
	
	local stats = optimizer:getNetworkStats()
	print("📊 Итоговая статистика производительности:")
	for key, value in pairs(stats) do
		print("   ", key, ":", value)
	end
	
	print("✅ Тест производительности завершен")
end

-- Автоматический запуск тестов при загрузке (только на сервере)
if RunService:IsServer() then
	spawn(function()
		wait(2) -- Ждем инициализации системы
		NetworkOptimizationTester.runOptimizationTests()
		
		wait(1)
		NetworkOptimizationTester.performanceTest()
	end)
end

return NetworkOptimizationTester
