--!strict
-- src/shared/RemoteEvents.luau
-- Централизованное управление RemoteEvents для синхронизации

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Создаем папку для RemoteEvents если её нет
local remoteEventsFolder = ReplicatedStorage:FindFirstChild("RemoteEvents")
if not remoteEventsFolder then
	remoteEventsFolder = Instance.new("Folder")
	remoteEventsFolder.Name = "RemoteEvents"
	remoteEventsFolder.Parent = ReplicatedStorage
end

-- Создаем RemoteEvents для способностей
local function createRemoteEvent(name: string): RemoteEvent
	local existing = remoteEventsFolder:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		return existing
	end
	
	local remoteEvent = Instance.new("RemoteEvent")
	remoteEvent.Name = name
	remoteEvent.Parent = remoteEventsFolder
	return remoteEvent
end

-- События для синхронизации способностей
local RemoteEvents = {
	-- Активация способности (клиент → сервер → все клиенты)
	ActivateAbility = createRemoteEvent("ActivateAbility"),
	
	-- Деактивация способности (сервер → все клиенты)
	DeactivateAbility = createRemoteEvent("DeactivateAbility"),
	
	-- Синхронизация визуальных эффектов (сервер → все клиенты)
	SyncVisualEffect = createRemoteEvent("SyncVisualEffect"),
	
	-- Обновление характеристик игрока (сервер → все клиенты)
	UpdatePlayerStats = createRemoteEvent("UpdatePlayerStats"),
	
	-- Покупка способности (клиент → сервер)
	PurchaseAbility = createRemoteEvent("PurchaseAbility"),
	
	-- 🛡️ События для Shield Aura синхронизации
	ShieldActivate = createRemoteEvent("ShieldActivate"),
	ShieldDeactivate = createRemoteEvent("ShieldDeactivate"),
}

print("✅ RemoteEvents: Инициализированы события для мультиплеера")

return RemoteEvents
