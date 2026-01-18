--!strict
-- debug/ShieldAuraSpeedTester.luau
-- Тестер плавности ауры щита при высокой скорости

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ShieldAuraSpeedTester = {}

-- Загрузка модулей
local ModuleLoader = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("ModuleLoader"))

function ShieldAuraSpeedTester.testShieldAuraSmoothness()
	print("🧪 === ТЕСТИРОВАНИЕ ПЛАВНОСТИ АУРЫ ЩИТА ===")
	
	local player = Players.LocalPlayer
	if not player or not player.Character then
		warn("❌ Игрок или персонаж не найден")
		return
	end
	
	-- Загружаем сервисы
	local ShieldAuraService = ModuleLoader.require("services/ShieldAuraService")
	local shieldService = ShieldAuraService.new()
	
	print("🛡️ Тест 1: Создание ауры щита")
	shieldService:createShieldAura(player, "speed_test_shield", 30)
	
	wait(2)
	
	print("⚡ Тест 2: Симуляция высокой скорости")
	local character = player.Character
	local humanoid = character:FindFirstChild("Humanoid")
	
	if humanoid then
		-- Сохраняем оригинальную скорость
		local originalSpeed = humanoid.WalkSpeed
		
		-- Тестируем разные скорости
		local testSpeeds = {25, 50, 75, 100, 150, 200}
		
		for _, speed in ipairs(testSpeeds) do
			print(string.format("🏃 Тест скорости: %d studs/sec", speed))
			humanoid.WalkSpeed = speed
			
			-- Даем время на наблюдение
			wait(3)
			
			-- Проверяем позицию ауры относительно игрока
			local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
			if humanoidRootPart then
				-- Находим ауру в workspace
				for _, obj in ipairs(workspace:GetChildren()) do
					if obj.Name == "ShieldAura" and obj:IsA("Part") then
						local distance = (obj.Position - humanoidRootPart.Position).Magnitude
						print(string.format("  📏 Расстояние ауры от игрока: %.2f studs", distance))
						
						if distance > 5 then
							print("  ⚠️  ПРЕДУПРЕЖДЕНИЕ: Аура отстает от игрока!")
						else
							print("  ✅ Аура следует плавно")
						end
						break
					end
				end
			end
		end
		
		-- Восстанавливаем оригинальную скорость
		humanoid.WalkSpeed = originalSpeed
		print("🔄 Скорость восстановлена")
	end
	
	wait(2)
	
	print("🛡️ Тест 3: Удаление ауры")
	shieldService:removeShieldAura(player, "speed_test_shield")
	
	print("✅ Тестирование плавности ауры завершено")
end

-- Тест производительности ауры при движении
function ShieldAuraSpeedTester.performanceTest()
	print("⚡ === ТЕСТ ПРОИЗВОДИТЕЛЬНОСТИ АУРЫ ===")
	
	local player = Players.LocalPlayer
	if not player or not player.Character then
		warn("❌ Игрок или персонаж не найден")
		return
	end
	
	local ShieldAuraService = ModuleLoader.require("services/ShieldAuraService")
	local shieldService = ShieldAuraService.new()
	
	-- Создаем несколько аур для нагрузочного тестирования
	print("🛡️ Создаем 5 аур одновременно")
	for i = 1, 5 do
		shieldService:createShieldAura(player, "performance_test_" .. i, 15)
	end
	
	-- Мониторим FPS
	local frameCount = 0
	local startTime = tick()
	
	local connection
	connection = RunService.Heartbeat:Connect(function()
		frameCount = frameCount + 1
		
		local elapsed = tick() - startTime
		if elapsed >= 5 then -- Тестируем 5 секунд
			local fps = frameCount / elapsed
			print(string.format("📊 Средний FPS с 5 аурами: %.1f", fps))
			
			if fps < 45 then
				print("⚠️  ПРЕДУПРЕЖДЕНИЕ: FPS ниже 45, возможны проблемы производительности")
			else
				print("✅ Производительность в норме")
			end
			
			connection:Disconnect()
			
			-- Очищаем тестовые ауры
			for i = 1, 5 do
				shieldService:removeShieldAura(player, "performance_test_" .. i)
			end
			
			print("🧹 Тестовые ауры удалены")
		end
	end)
	
	print("⏱️  Мониторинг производительности 5 секунд...")
end

-- Тест различных вариантов аур
function ShieldAuraSpeedTester.testDifferentVariants()
	print("🎨 === ТЕСТ РАЗНЫХ ВАРИАНТОВ АУР ===")
	
	local player = Players.LocalPlayer
	if not player then
		warn("❌ Игрок не найден")
		return
	end
	
	local ShieldAuraService = ModuleLoader.require("services/ShieldAuraService")
	local shieldService = ShieldAuraService.new()
	
	local variants = {"shield_aura", "speed_boost_aura", "jump_boost_aura"}
	
	for i, variant in ipairs(variants) do
		print(string.format("🛡️ Тест варианта %d: %s", i, variant))
		
		shieldService:createShieldAura(player, variant, 5)
		wait(6) -- Даем время на наблюдение
		shieldService:removeShieldAura(player, variant)
		wait(1)
	end
	
	print("✅ Тест вариантов завершен")
end

-- Автоматический запуск тестов (только для клиента)
if RunService:IsClient() then
	spawn(function()
		wait(3) -- Ждем загрузки игры
		
		print("🔬 Запуск автоматического тестирования ауры щита")
		print("📝 Для ручного запуска используйте:")
		print("   ShieldAuraSpeedTester.testShieldAuraSmoothness()")
		print("   ShieldAuraSpeedTester.performanceTest()")
		print("   ShieldAuraSpeedTester.testDifferentVariants()")
	end)
end

return ShieldAuraSpeedTester
