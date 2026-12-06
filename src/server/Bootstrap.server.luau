--!strict

local ServerScriptService = game:GetService("ServerScriptService")

local Cmdr = require(ServerScriptService.ServerPackages.Cmdr)

-- Register built-in Cmdr commands (custom commands & permission hooks go in ServerScriptService.Commands)
Cmdr:RegisterDefaultCommands()

-- Start server services in explicit order here as we build them:
-- 1. DataService (ProfileStore + Replica)
-- 2. BackpackService
-- 3. RNGService

print("[Server] BackpackerRNG bootstrap complete")
