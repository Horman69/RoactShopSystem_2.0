--!strict
-- debug/NewShieldAuraTester.luau
-- Тестер новой системы ауры с Attachment

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local NewShieldAuraTester = {}

-- Загрузка модулей
local ModuleLoader = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("ModuleLoader"))

function NewShieldAuraTester.testNewAuraSystem()
	print("🧪 === ТЕСТИРОВАНИЕ НОВОЙ СИСТЕМЫ АУРЫ ===")
	
	local player = Players.LocalPlayer
	if not player or not player.Character then
		warn("❌ Игрок или персонаж не найден")
		return
	end
	
	-- Загружаем новый сервис
	local ShieldAuraService = ModuleLoader.require("services/ShieldAuraService")
	local auraService = ShieldAuraService.new()
	
	print("🛡️ Тест 1: Создание новой ауры с Attachment")
	auraService:createShieldAura(player, "attachment_test", 15)
	
	wait(3)
	
	print("⚡ Тест 2: Проверка следования при движении")
	local character = player.Character
	local humanoid = character:FindFirstChild("Humanoid")
	
	if humanoid then
		local originalSpeed = humanoid.WalkSpeed
		
		-- Тестируем высокую скорость
		print("🏃 Устанавливаем высокую скорость: 150")
		humanoid.WalkSpeed = 150
		
		wait(5) -- Время для движения и наблюдения
		
		-- Проверяем качество следования
		local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
		if humanoidRootPart then
			for _, obj in ipairs(workspace:GetChildren()) do
				if obj.Name:find("AdvancedShieldAura") and obj:IsA("Part") then
					local distance = (obj.Position - humanoidRootPart.Position).Magnitude
					print(string.format("📏 Расстояние новой ауры от игрока: %.3f studs", distance))
					
					if distance < 1.0 then
						print("✅ ОТЛИЧНО: Новая аура идеально следует!")
					elseif distance < 3.0 then
						print("✅ ХОРОШО: Аура следует с минимальным отставанием")
					else
						print("⚠️  ВНИМАНИЕ: Аура отстает на", distance, "studs")
					end
					break
				end
			end
		end
		
		-- Восстанавливаем скорость
		humanoid.WalkSpeed = originalSpeed
		print("🔄 Скорость восстановлена")
	end
	
	wait(2)
	
	print("🛡️ Тест 3: Удаление ауры")
	auraService:removeShieldAura(player, "attachment_test")
	
	print("✅ Тестирование новой системы ауры завершено")
end

-- Сравнительный тест
function NewShieldAuraTester.compareAuraSystems()
	print("⚔️ === СРАВНИТЕЛЬНЫЙ ТЕСТ СИСТЕМ АУР ===")
	
	local player = Players.LocalPlayer
	if not player or not player.Character then
		warn("❌ Игрок или персонаж не найден")
		return
	end
	
	local ShieldAuraService = ModuleLoader.require("services/ShieldAuraService")
	local auraService = ShieldAuraService.new()
	
	print("🛡️ Создаем новую ауру с Attachment системой")
	auraService:createShieldAura(player, "comparison_test", 20)
	
	print("📊 Мониторинг качества следования...")
	
	local monitoringTime = 10
	local startTime = tick()
	local maxDistance = 0
	local averageDistance = 0
	local measurements = 0
	
	local character = player.Character
	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	
	if humanoidRootPart then
		-- Устанавливаем высокую скорость для стресс-теста
		local humanoid = character:FindFirstChild("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = 200
		end
		
		local connection
		connection = RunService.Heartbeat:Connect(function()
			local elapsed = tick() - startTime
			
			if elapsed >= monitoringTime then
				connection:Disconnect()
				
				-- Выводим результаты
				print("📊 === РЕЗУЛЬТАТЫ ТЕСТИРОВАНИЯ ===")
				print(string.format("⏱️  Время тестирования: %.1f секунд", elapsed))
				print(string.format("📏 Максимальное отставание: %.3f studs", maxDistance))
				print(string.format("📊 Среднее отставание: %.3f studs", averageDistance / measurements))
				print(string.format("🔢 Количество измерений: %d", measurements))
				
				if maxDistance < 0.5 then
					print("🎉 ПРЕВОСХОДНО: Аура следует практически идеально!")
				elseif maxDistance < 2.0 then
					print("✅ ОТЛИЧНО: Качество следования высокое")
				elseif maxDistance < 5.0 then
					print("👍 ХОРОШО: Приемлемое качество следования")
				else
					print("⚠️  ТРЕБУЕТ УЛУЧШЕНИЯ: Заметное отставание ауры")
				end
				
				-- Восстанавливаем скорость
				if humanoid then
					humanoid.WalkSpeed = 16
				end
				
				return
			end
			
			-- Измеряем расстояние до ауры
			for _, obj in ipairs(workspace:GetChildren()) do
				if obj.Name:find("AdvancedShieldAura") and obj:IsA("Part") then
					local distance = (obj.Position - humanoidRootPart.Position).Magnitude
					
					maxDistance = math.max(maxDistance, distance)
					averageDistance = averageDistance + distance
					measurements = measurements + 1
					
					break
				end
			end
		end)
	end
end

-- Автоматический запуск тестов
if RunService:IsClient() then
	spawn(function()
		wait(3)
		
		print("🔬 Тестер новой системы ауры готов!")
		print("📝 Доступные команды:")
		print("   NewShieldAuraTester.testNewAuraSystem()")
		print("   NewShieldAuraTester.compareAuraSystems()")
	end)
end

return NewShieldAuraTester
