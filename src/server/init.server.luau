<<<<<<< HEAD
print("Hello world, from server!")
=======
--!strict
-- src/server/init.server.luau
-- Главный серверный скрипт

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

print("🌐 Server: Запуск серверной логики...")

-- Ждем загрузки общих модулей
local ModuleLoader = ReplicatedStorage:WaitForChild("shared"):WaitForChild("ModuleLoader")

-- Безопасно инициализируем серверные сервисы
local success, result = pcall(function()
	local AbilityServerService = require(ServerScriptService:WaitForChild("Server"):WaitForChild("AbilityServerService"))
	local abilityServer = AbilityServerService.new()
	return abilityServer
end)

if success then
	print("✅ Server: Серверная логика инициализирована!")
else
	print("⚠️ Server: Ошибка инициализации:", result)
end
>>>>>>> 92cc805 (🧹 Clean up: Remove excessive documentation, keep only README.md)
