--!strict
-- ShieldAuraServer.server.luau
-- 🌐 Серверная обработка синхронизации Shield Aura для мультиплеера
-- Этот файл должен быть в ServerScriptService в Roblox Studio

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Ждем загрузки общих модулей
local RemoteEvents = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("RemoteEvents"))

local ShieldAuraServer = {}

function ShieldAuraServer:init()
	print("🌐 ShieldAuraServer: Инициализация серверной синхронизации")
	
	-- Обработка запросов на синхронизацию визуальных эффектов
	RemoteEvents.SyncVisualEffect.OnServerEvent:Connect(function(player: Player, effectType: string, data: {[string]: any})
		print("📨 ShieldAuraServer: Получен запрос от", player.Name, "тип:", effectType)
		self:handleVisualEffectRequest(player, effectType, data)
	end)
	
	print("✅ ShieldAuraServer: Серверная синхронизация настроена")
	print("🔗 ShieldAuraServer: Подключен к SyncVisualEffect.OnServerEvent")
end

function ShieldAuraServer:handleVisualEffectRequest(requester: Player, effectType: string, data: {[string]: any})
	print("🔄 ShieldAuraServer: Обработка запроса", effectType, "от игрока", requester.Name)
	
	-- Валидация запроса
	if not self:validateRequest(requester, effectType, data) then
		warn("⚠️ ShieldAuraServer: Невалидный запрос от", requester.Name)
		return
	end
	
	-- Отправляем всем клиентам (включая отправителя для консистентности)
	if effectType == "shield_activate" then
		self:broadcastShieldActivation(data)
	elseif effectType == "shield_deactivate" then
		self:broadcastShieldDeactivation(data)
	end
end

function ShieldAuraServer:validateRequest(requester: Player, effectType: string, data: {[string]: any}): boolean
	-- Проверяем, что игрок запрашивает действие для самого себя
	if data.playerId ~= requester.UserId then
		warn("🚨 ShieldAuraServer: Игрок", requester.Name, "пытается управлять щитом другого игрока!")
		return false
	end
	
	-- Проверяем валидность типа эффекта
	if effectType ~= "shield_activate" and effectType ~= "shield_deactivate" then
		warn("🚨 ShieldAuraServer: Неизвестный тип эффекта:", effectType)
		return false
	end
	
	-- Проверяем наличие необходимых данных
	if not data.playerId or not data.abilityId then
		warn("🚨 ShieldAuraServer: Отсутствуют обязательные данные")
		return false
	end
	
	return true
end

function ShieldAuraServer:broadcastShieldActivation(data: {[string]: any})
	print("📡 ShieldAuraServer: Отправка shield_activate всем клиентам для игрока", data.playerId)
	
	-- Отправляем всем клиентам
	RemoteEvents.SyncVisualEffect:FireAllClients("shield_activate", data)
end

function ShieldAuraServer:broadcastShieldDeactivation(data: {[string]: any})
	print("📡 ShieldAuraServer: Отправка shield_deactivate всем клиентам для игрока", data.playerId)
	
	-- Отправляем всем клиентам  
	RemoteEvents.SyncVisualEffect:FireAllClients("shield_deactivate", data)
end

-- Автоинициализация сервера
ShieldAuraServer:init()

return ShieldAuraServer
