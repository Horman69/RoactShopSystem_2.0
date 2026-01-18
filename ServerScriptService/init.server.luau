--!strict
-- ServerScriptService/init.server.luau
-- Главный серверный скрипт для RoactShopSystem

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

print("🌐 Server: Запуск серверной логики RoactShopSystem...")

-- Ждем загрузки общих модулей
local ModuleLoader = ReplicatedStorage:WaitForChild("shared"):WaitForChild("ModuleLoader")

-- Инициализируем серверные сервисы
local AbilityServerService = require(ServerScriptService:WaitForChild("Server"):WaitForChild("AbilityServerService"))
local ShieldAuraServer = require(ServerScriptService:WaitForChild("Server"):WaitForChild("ShieldAuraServer"))

-- Запускаем серверную систему способностей
local abilityServer = AbilityServerService.new()

print("✅ Server: Серверная логика инициализирована!")
print("✅ AbilityServerService: Готов к работе")
print("✅ ShieldAuraServer: Синхронизация настроена")
