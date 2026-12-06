--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ReplicaClient = require(ReplicatedStorage.ReplicaClient)
local Vide = require(ReplicatedStorage.Packages.Vide)

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

-- Auto-scale UIStroke across mobile, tablet, and desktop viewports
require(script.Parent.Lib.UIStrokeAdjuster)

-- Bind Cmdr client console (F2) once replicated by the server
task.spawn(function()
	local cmdrClientModule = ReplicatedStorage:WaitForChild("CmdrClient", 10)
	if cmdrClientModule and cmdrClientModule:IsA("ModuleScript") then
		local CmdrClient = require(cmdrClientModule) :: any
		CmdrClient:SetActivationKeys({ Enum.KeyCode.F2 })
	end
end)

-- Request initial replicated player state from ReplicaServer
ReplicaClient.RequestData()

-- Mount root Vide UI
local App = require(script.Parent.UI.App)
Vide.mount(function()
	return App()
end, playerGui)

print("[Client] BackpackerRNG bootstrap complete")
