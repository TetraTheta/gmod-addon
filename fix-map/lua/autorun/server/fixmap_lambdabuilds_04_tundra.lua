--[[
Mod: LambdaBuilds #04: Tundra
Map:
- lb_c4_frozen_fortress
- lb_c4_hiperborea_2
- lb_c4_hiperborea_3
- lb_c4_sun_god
]]

---@param class string
---@param origin Vector
---@param name string|nil
---@return Entity
local function FindByClassAndOrigin(class, origin, name)
  local classes = ents.FindByClass(class)
  for _, v in ipairs(classes) do
    if v:GetPos() == origin then
      if name ~= nil then
        if v:GetName() == name then return v end
      else
        return v
      end
    end
  end
  local target = ""
  if name == nil then
    target = string.format("%s (%s, %s, %s)", class, origin.x, origin.y, origin.z)
  else
    target = string.format("%s (%s, %s, %s) [%s]", class, origin.x, origin.y, origin.z, name)
  end
  MsgC(Color(255, 0, 0), "ERROR: Could not find " .. target)
  return NULL
end

---@param ent Entity
---@param key string
---@param value string
---@return string|nil
hook.Add("EntityKeyValue", "FixMap_LB04_EntityKeyValue", function(ent, key, value)
  if game.GetMap() ~= "lb_c4_sun_god" or ent:GetClass() ~= "trigger_once" then return end
  if key ~= "OnStartTouch" and key ~= "OnTrigger" then return end
  if ent:GetPos() ~= Vector(-446.5, 941, 4653) then return end
  return (value:gsub("([,\27])47([,\27][^,\27]+)$", "%15%2"):gsub("([,\27])6([,\27][^,\27]+)$", "%13%2"))
end)

---@return nil
hook.Add("InitPostEntity", "FixMap_LB04_InitPostEntity", function()
  if not SERVER then return end
  local c = game.GetMap()
  if c == "lb_c4_frozen_fortress" then
    local plank_elev_1 = FindByClassAndOrigin("prop_physics", Vector(1144, 2120, 129))
    local plank_elev_2 = FindByClassAndOrigin("prop_physics", Vector(1184, 2120, 129))
    local plank_elev_3 = FindByClassAndOrigin("prop_physics", Vector(1150, 2128, 136))
    plank_elev_1:Input("AddOutput", plank_elev_1, nil, "OnBreak elevcounter,Add,1,0,-1")
    plank_elev_2:Input("AddOutput", plank_elev_2, nil, "OnBreak elevcounter,Add,1,0,-1")
    plank_elev_3:Input("AddOutput", plank_elev_3, nil, "OnBreak elevcounter,Add,1,0,-1")
  elseif c == "lb_c4_hiperborea_2" then
    -- NOTE: This doesn't work. Fast Zombies still don't move.
    local btn = FindByClassAndOrigin("func_button", Vector(4833, 4318, -299))
    if not IsValid(btn) or IsValid(ents.FindByName("fixmap_lb04_hiperborean_wake")[1]) then return end
    local relay = ents.Create("logic_relay")
    if not IsValid(relay) then return end
    relay:SetName("fixmap_lb04_hiperborean_wake")
    relay:Spawn()
    relay:Activate()
    relay:Input("AddOutput", relay, nil, "OnTrigger relation_player_hiperborean,RevertToDefaultRelationship,,0,-1")
    for i = 1, 8 do
      relay:Input("AddOutput", relay, nil, "OnTrigger hiperborean" .. i .. ",SetRelationship,!player D_HT 99,0.01,-1")
      relay:Input("AddOutput", relay, nil, "OnTrigger hiperborean" .. i .. ",Wake,,0.02,-1")
      relay:Input("AddOutput", relay, nil, "OnTrigger hiperborean" .. i .. ",UpdateEnemyMemory,!player,0.03,-1")
    end
    btn:Input("AddOutput", btn, nil, "OnPressed fixmap_lb04_hiperborean_wake,Trigger,,45.3,-1")
    -- Just skip Fast Zombies ambush
    btn:Input("AddOutput", btn, nil, "OnPressed counter2,Add,8,45.3,-1")
  elseif c == "lb_c4_hiperborea_3" then
    local zombie = ents.Create("npc_zombie")
    if not IsValid(zombie) then return end
    zombie:SetPos(Vector(1783, -5900, -310))
    zombie:SetAngles(Angle(0, 90, 0))
    zombie:SetName("ancient_walker")
    --
    zombie:SetHealth(800)
    zombie:SetModel("models/model_hiperborea/walker.mdl")
    zombie:SetSpawnFlags(33282)
    zombie:SetKeyValue("squadname", "boss_enemies")
    zombie:Spawn()
    zombie:Input("AddOutput", zombie, nil, "OnDeath hiperborean1_spawn,Kill,,0,-1")
    zombie:Input("AddOutput", zombie, nil, "OnDeath hiperborean2_spawn,Kill,,0,-1")
    zombie:Input("AddOutput", zombie, nil, "OnDeath hiperborean3_spawn,Kill,,0,-1")
    zombie:Input("AddOutput", zombie, nil, "OnDeath hiperborean4_spawn,Kill,,0,-1")
    zombie:Input("AddOutput", zombie, nil, "OnDeath ballsocket,Break,,0,-1")
    zombie:Input("AddOutput", zombie, nil, "OnDeath gearrope,Break,,0,-1")
    zombie:Input("AddOutput", zombie, nil, "OnDeath rope_cut,PlaySound,,0,-1")
    zombie:Input("AddOutput", zombie, nil, "OnDeath boss_door1,Close,,0,-1")
    zombie:Input("AddOutput", zombie, nil, "OnDeath button2,EnableMotion,,0,-1")
    zombie:Input("AddOutput", zombie, nil, "OnDeath boss_FIGHT_MUSIC,FadeOut,2,0,-1")
  end
end)
