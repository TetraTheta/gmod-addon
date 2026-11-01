--[[
Mod: Attack Slug Collection
Map:
- bemusement
- profaned_fortress
]]

hook.Add("InitPostEntity", "FixMap_ASC_InitPostEntity", function()
  if not SERVER then return end
  local c = game.GetMap()
  -- profaned_fortress
  if c == "profaned_fortress" then
    local cbow = ents.FindByClass("weapon_crossbow")[1]
    ---@cast cbow Weapon
    if not IsValid(cbow) then return end
    hook.Add("Think", "FixMap_AttackSlugCollection_ProfanedFortress_CBowPickup", function()
      if not IsValid(cbow) then
        hook.Remove("Think", "FixMap_AttackSlugCollection_ProfanedFortress_CBowPickup")
      end
      for _, p in ipairs(player.GetAll()) do
        if IsValid(p) and p:Alive() then
          if p:GetPos():DistToSqr(cbow:GetPos()) <= (60 * 60) then
            if not p:HasWeapon("weapon_crossbow") then
              p:PickupWeapon(cbow)
              hook.Remove("Think", "FixMap_AttackSlugCollection_ProfanedFortress_CBowPickup")
            end
          end
        end
      end
    end)
  elseif c == "frozen_fortress" then
    local plank_elev_1 = FindByClassAndOrigin("prop_physics", Vector(1144, 2120, 129))
    local plank_elev_2 = FindByClassAndOrigin("prop_physics", Vector(1184, 2120, 129))
    local plank_elev_3 = FindByClassAndOrigin("prop_physics", Vector(1150, 2128, 136))
    plank_elev_1:Input("AddOutput", plank_elev_1, nil, "OnBreak elevcounter,Add,1,0,-1")
    plank_elev_2:Input("AddOutput", plank_elev_2, nil, "OnBreak elevcounter,Add,1,0,-1")
    plank_elev_3:Input("AddOutput", plank_elev_3, nil, "OnBreak elevcounter,Add,1,0,-1")
  end
end)

hook.Add("PlayerSpawn", "FixMap_ASC_PlayerSpawn", function(ply, _)
  local c = game.GetMap()
  -- bemusement
  if c == "bemusement" then
    ply:SetPos(Vector(-544, -272, 0))
    ply:SetEyeAngles(Angle(0, 90, 0))
  end
end)
