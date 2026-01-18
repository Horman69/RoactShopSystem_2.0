--!strict
-- src/server/ShieldSync.server.luau
-- Простая серверная синхронизация Shield Aura

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

print("🛡️ ShieldSync Server: Инициализация...")

-- Ждем загрузки системы
wait(1)

local success, result = pcall(function()
	local ModuleLoader = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("ModuleLoader"))
	local RemoteEvents = ModuleLoader.require("shared/RemoteEvents")
	
	-- Простая обработка запросов
	RemoteEvents.SyncVisualEffect.OnServerEvent:Connect(function(player: Player, effectType: string, data: {[string]: any})
		print("🔄 Server DEBUG: Получен запрос от", player.Name, "тип:", effectType, "данные:", data)
		
		-- Валидация
		if not data or not data.playerId then
			warn("🚫 Server: Невалидные данные:", data)
			return
		end
		
		if data.playerId == player.UserId then
			print("✅ Server: Синхронизация", effectType, "для", player.Name, "с остальными игроками")
			RemoteEvents.SyncVisualEffect:FireAllClients(effectType, data)
		else
			warn("🚫 Server: Несоответствие ID игрока:", data.playerId, "vs", player.UserId)
		end
	end)
	
	print("✅ ShieldSync Server: Готов к работе")
end)

if not success then
	warn("⚠️ ShieldSync Server: Ошибка:", result)
end
