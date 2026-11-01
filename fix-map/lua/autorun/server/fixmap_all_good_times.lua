--[[
Mod: All Good Times
Map:
- ep2_agt_start
- ep2_agt_4
- ep2_agt_5
- ep2_agt_8
- ep2_agt_10
]]

---@param ent Entity
---@param key string
---@param value string
hook.Add("EntityKeyValue", "FixMap_AGT_EntityKeyValue", function(ent, key, value)
  local c = game.GetMap()
  if c == "ep2_agt_start" then
    if ent:GetClass() == "prop_physics" and key == "model" and value == "models/props/food_can/food_can_open.mdl" then
      return "models/props_junk/popcan01a.mdl"
    end
  elseif c == "ep2_agt_4" then
    if ent:GetClass() == "logic_choreographed_scene" and key == "SceneFile" and value == "scenes/al_warning_direct1.vcd" then
      return "scenes/al_direct_warning_1.vcd"
    end
  elseif c == "ep2_agt_5" then
    if ent:GetClass() == "prop_physics" and key == "model" and value == "models/props_bts/bts_clipboard.mdl" then
      return "models/props_lab/clipboard.mdl"
    end
  elseif c == "ep2_agt_8" then
    if ent:GetClass() == "prop_physics" and key == "model" and value == "models/props_bts/bts_clipboard.mdl" then
      return "models/props_lab/clipboard.mdl"
    end
  elseif c == "ep2_agt_10" then
    if ent:GetClass() == "ambient_generic" and key == "message" and value == "agt/vo/al_suit_comms1.wav" then
      return "agt.al_suit_comms1"
    end
  end
end)
