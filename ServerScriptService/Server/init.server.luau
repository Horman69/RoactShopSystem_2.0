--!strict
-- src/server/init.server.luau
-- Главный серверный скрипт

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

print("🌐 Server: Запуск серверной логики...")

-- Ждем загрузки общих модулей
local ModuleLoader = ReplicatedStorage:WaitForChild("shared"):WaitForChild("ModuleLoader")

-- Инициализируем серверные сервисы через прямое подключение
local AbilityServerService = require(ServerScriptService:WaitForChild("Server"):WaitForChild("AbilityServerService"))
local ShieldAuraServer = require(ServerScriptService:WaitForChild("Server"):WaitForChild("ShieldAuraServer"))

-- Запускаем серверную систему способностей
local abilityServer = AbilityServerService.new()

print("✅ Server: Серверная логика инициализирована!")