local menu_lib = include("autorun/client/menu_lib_dd.lua") or SC_MenuLib
local setter_cmd = "sc_setservercvar"

local AddSettingsMenu
local PopulateToolMenu
local ResetDefaults
local RespawnDoors

--

---@param panel DForm
AddSettingsMenu = function(panel)
  panel:Clear()
  menu_lib.AddServerCheckBox(panel, "Enable destructible doors", "dd_enable", setter_cmd, "Enables damage and destruction for supported prop_door_rotating entities.")
  menu_lib.AddServerCheckBox(panel, "Allow destroying locked doors", "dd_can_destroy_locked_door", setter_cmd, "Allows damage to destroy locked doors.")
  menu_lib.AddServerSlider(panel, "Debris fade time (seconds)", "dd_door_debris_fade_time", setter_cmd, 0, 1000, 0, "Controls how long spawned door fragments remain. Set to 0 to disable fragments.")
  menu_lib.AddServerSlider(panel, "Wood door health", "dd_door_health_wood", setter_cmd, 1, 10000, 0, "Sets the maximum health of wooden doors.")
  menu_lib.AddServerSlider(panel, "Metal door health", "dd_door_health_metal", setter_cmd, 1, 10000, 0, "Sets the maximum health of metal doors.")
  menu_lib.AddServerCheckBox(panel, "Enable door respawn", "dd_door_respawn", setter_cmd, "Respawns destroyed doors after the configured delay.")
  menu_lib.AddServerSlider(panel, "Respawn delay (seconds)", "dd_door_respawn_delay", setter_cmd, 1, 600, 0, "Sets the delay before a destroyed door respawns.")
  menu_lib.AddServerCheckBox(panel, "Kill players in door on respawn", "dd_door_respawn_block", setter_cmd, "Kills blocking players immediately when enabled; otherwise the respawn waits, then kills them after 30 retries.")
  if not LocalPlayer():IsSuperAdmin() then return end
  local respawn_button = panel:Button("Respawn All Doors Now")
  ---@diagnostic disable-next-line: inject-field -- DButton supports DoClick callbacks.
  respawn_button.DoClick = RespawnDoors
  local reset_button = panel:Button("Reset to Defaults")
  ---@diagnostic disable-next-line: inject-field -- DButton supports DoClick callbacks.
  reset_button.DoClick = ResetDefaults
end

---@return nil
PopulateToolMenu = function()
  ---@diagnostic disable-next-line: deprecated -- Deprecation is for 6th argument(config).
  spawnmenu.AddToolMenuOption("Utilities", "Simple Destructible Doors", "dd_settings", "Settings", nil, nil, AddSettingsMenu)
end

---@param button DButton
ResetDefaults = function(button)
  RunConsoleCommand("dd_reset_defaults")
end

---@param button DButton
RespawnDoors = function(button)
  RunConsoleCommand("dd_door_respawn_now")
end

--[[
##############
#    MENU    #
##############
]]
hook.Add("PopulateToolMenu", "DD_SettingsMenu", PopulateToolMenu)
