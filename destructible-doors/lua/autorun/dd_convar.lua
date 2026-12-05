---@param convar string
---@param description string
---@param def string
---@param min number
---@param max number
local function _CreateConVar(convar, description, def, min, max)
  local flags = { FCVAR_ARCHIVE, FCVAR_SERVER_CAN_EXECUTE, FCVAR_REPLICATED, FCVAR_NOTIFY }
  if not ConVarExists(convar) then CreateConVar(convar, def, flags, description, min, max) end
end

--[[
Server ConVar

dd_can_destroy_locked_door <0|1> - Allow destroying locked doors.
dd_door_debris_fade_time <seconds> - How long debris lasts before fading. 0 = no debris.
dd_door_health_metal <health> - Maximum health of metal doors.
dd_door_health_wood <health> - Maximum health of wooden doors.
dd_door_respawn <0|1> - Enable door respawning after destruction.
dd_door_respawn_block <0|1> - Kill players in the door when it respawns. 0 = wait, 1 = kill.
dd_door_respawn_delay <seconds> - Seconds before a destroyed door respawns.
dd_enable <0|1> - Enable or disable destructible doors.
]]
if SERVER then
  _CreateConVar("dd_can_destroy_locked_door", "Allow destroying locked doors.", "0", 0, 1)
  _CreateConVar("dd_door_debris_fade_time", "How long debris lasts before fading. 0 = no debris.", "30", 0, 1000)
  _CreateConVar("dd_door_health_metal", "Maximum health of metal doors.", "800", 1, 10000)
  _CreateConVar("dd_door_health_wood", "Maximum health of wooden doors.", "400", 1, 10000)
  _CreateConVar("dd_door_respawn", "Enable door respawning after destruction.", "1", 0, 1)
  _CreateConVar("dd_door_respawn_block", "Kill players in the door when it respawns. 0 = wait, 1 = kill.", "1", 0, 1)
  _CreateConVar("dd_door_respawn_delay", "Seconds before a destroyed door respawns.", "30", 1, 600)
  _CreateConVar("dd_enable", "Enable or disable destructible doors.", "1", 0, 1)
end
