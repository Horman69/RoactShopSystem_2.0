--!strict
-- debug/MultiplayerTester.luau
-- Тестер мультиплеерной синхронизации способностей

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local MultiplayerTester = {}

function MultiplayerTester.testMultiplayerSync()
	local player = Players.LocalPlayer
	if not player then
		warn("❌ MultiplayerTester: Игрок не найден")
		return
	end
	
	print("🌐 === ТЕСТ МУЛЬТИПЛЕЕРНОЙ СИНХРОНИЗАЦИИ ===")
	print("📅 Время:", os.date("%H:%M:%S"))
	
	-- Загружаем сервисы
	local success, ModuleLoader = pcall(function()
		return require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("ModuleLoader"))
	end)
	
	if not success then
		warn("❌ Ошибка загрузки ModuleLoader:", ModuleLoader)
		return
	end
	
	local AbilityService = ModuleLoader.require("services/AbilityService").new()
	local MultiplayerSyncService = ModuleLoader.require("services/MultiplayerSyncService").new()
	
	print("✅ Сервисы загружены")
	print("👥 Количество игроков в игре:", #Players:GetPlayers())
	
	-- Показываем инструкции
	print("\n🎮 ИНСТРУКЦИИ ДЛЯ ТЕСТИРОВАНИЯ:")
	print("1. Запустите эту игру в двух окнах или пригласите друга")
	print("2. Нажмите клавиши для активации способностей:")
	print("   [Q] - Ускорение (должно быть видно всем)")
	print("   [E] - Щит (аура должна быть видна всем)")
	print("   [R] - Прыжок (должно быть видно всем)")
	print("3. Наблюдайте за другими игроками - их эффекты должны быть видны!")
	
	-- Выдаем все способности для тестирования
	print("\n🔧 Выдаем способности для тестирования...")
	AbilityService:grantAbility(player, "speed_boost")
	AbilityService:grantAbility(player, "shield_aura")
	AbilityService:grantAbility(player, "jump_boost")
	print("✅ Способности выданы")
	
	-- Настройка горячих клавиш
	local connection
	connection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		
		if input.KeyCode == Enum.KeyCode.Q then
			print("🏃 Тестируем ускорение...")
			local result = AbilityService:activateAbility(player, "speed_boost")
			if result.success then
				print("✅ Ускорение активировано - другие игроки должны видеть увеличенную скорость!")
			else
				print("❌ Ошибка активации ускорения:", result.message)
			end
			
		elseif input.KeyCode == Enum.KeyCode.E then
			print("🛡️ Тестируем щит...")
			local result = AbilityService:activateAbility(player, "shield_aura")
			if result.success then
				print("✅ Щит активирован - другие игроки должны видеть зеленую ауру!")
			else
				print("❌ Ошибка активации щита:", result.message)
			end
			
		elseif input.KeyCode == Enum.KeyCode.R then
			print("🦘 Тестируем прыжок...")
			local result = AbilityService:activateAbility(player, "jump_boost")
			if result.success then
				print("✅ Прыжок активирован - другие игроки должны видеть увеличенную высоту прыжка!")
			else
				print("❌ Ошибка активации прыжка:", result.message)
			end
			
		elseif input.KeyCode == Enum.KeyCode.X then
			print("📊 Статистика других игроков:")
			local otherEffects = MultiplayerSyncService:getOtherPlayersEffects()
			local count = 0
			for player, effects in pairs(otherEffects) do
				for abilityId, effect in pairs(effects) do
					print("  👤", player.Name, "- активна способность:", abilityId, "тип:", effect.type)
					count = count + 1
				end
			end
			if count == 0 then
				print("  📭 Нет активных эффектов других игроков")
			end
			
		elseif input.KeyCode == Enum.KeyCode.T then
			print("🔚 Отключение тестера...")
			connection:Disconnect()
			print("✅ Тестер отключен")
		end
	end)
	
	print("\n⌨️ ГОРЯЧИЕ КЛАВИШИ:")
	print("   [Q] - Тест ускорения")
	print("   [E] - Тест щита") 
	print("   [R] - Тест прыжка")
	print("   [X] - Статистика эффектов других игроков")
	print("   [T] - Отключить тестер")
	
	-- Мониторинг подключений/отключений игроков
	Players.PlayerAdded:Connect(function(newPlayer)
		if newPlayer ~= player then
			print("👋 Игрок подключился:", newPlayer.Name, "- теперь можно тестировать синхронизацию!")
		end
	end)
	
	Players.PlayerRemoving:Connect(function(leavingPlayer)
		if leavingPlayer ~= player then
			print("👋 Игрок отключился:", leavingPlayer.Name)
		end
	end)
	
	print("\n🎯 Тестер готов! Активируйте способности и наблюдайте за синхронизацией!")
end

return MultiplayerTester
