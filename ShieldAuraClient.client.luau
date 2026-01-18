--!strict
-- ShieldAuraClient.client.luau
-- 🌐 Клиентская обработка синхронизации Shield Aura для мультиплеера
-- Этот файл должен быть в StarterPlayerScripts в Roblox Studio

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Ждем загрузки общих модулей
local RemoteEvents = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("RemoteEvents"))
local ShieldAuraService = require(ReplicatedStorage:WaitForChild("src"):WaitForChild("services"):WaitForChild("ShieldAuraService"))

local ShieldAuraClient = {}

local player = Players.LocalPlayer

function ShieldAuraClient:init()
	print("🌐 ShieldAuraClient: Инициализация клиентской синхронизации")
	
	-- Обработка синхронизации визуальных эффектов
	RemoteEvents.SyncVisualEffect.OnClientEvent:Connect(function(effectType: string, data: {[string]: any})
		self:handleVisualEffectSync(effectType, data)
	end)
	
	print("✅ ShieldAuraClient: Клиентская синхронизация настроена")
end

function ShieldAuraClient:handleVisualEffectSync(effectType: string, data: {[string]: any})
	print("📨 ShieldAuraClient: Получено событие", effectType, "для игрока", data.playerId)
	
	if effectType == "shield_activate" then
		self:handleShieldActivation(data)
	elseif effectType == "shield_deactivate" then
		self:handleShieldDeactivation(data)
	else
		warn("⚠️ ShieldAuraClient: Неизвестный тип эффекта:", effectType)
	end
end

function ShieldAuraClient:handleShieldActivation(data: {[string]: any})
	local playerId = data.playerId
	local abilityId = data.abilityId
	local duration = data.duration
	
	-- Не создаем щит для самого себя (он уже создан локально)
	if playerId == player.UserId then
		print("🔄 ShieldAuraClient: Пропускаем создание щита для себя (уже создан локально)")
		return
	end
	
	local targetPlayer = Players:GetPlayerByUserId(playerId)
	if not targetPlayer then
		warn("ShieldAuraClient: Игрок не найден для ID", playerId)
		return
	end
	
	print("🛡️ ShieldAuraClient: Создаем синхронизированный щит для", targetPlayer.Name)
	
	-- Создаем щит для другого игрока
	ShieldAuraService:createShieldAura(targetPlayer, abilityId, duration)
end

function ShieldAuraClient:handleShieldDeactivation(data: {[string]: any})
	local playerId = data.playerId
	local abilityId = data.abilityId
	
	-- Не удаляем щит для самого себя (он уже удален локально)
	if playerId == player.UserId then
		print("🔄 ShieldAuraClient: Пропускаем удаление щита для себя (уже удален локально)")
		return
	end
	
	local targetPlayer = Players:GetPlayerByUserId(playerId)
	if not targetPlayer then
		warn("ShieldAuraClient: Игрок не найден для ID", playerId)
		return
	end
	
	print("🛡️ ShieldAuraClient: Удаляем синхронизированный щит для", targetPlayer.Name)
	
	-- Удаляем щит для другого игрока
	ShieldAuraService:removeShieldAura(targetPlayer, abilityId)
end

-- Автоинициализация клиента
ShieldAuraClient:init()

return ShieldAuraClient
