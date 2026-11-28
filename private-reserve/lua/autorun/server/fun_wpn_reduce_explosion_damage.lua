local cv = GetConVar("pr_reduce_explosion_damage")
--
--[[
##############
#    HOOK    #
##############
]]
---@param ent Entity
---@param dmg CTakeDamageInfo
hook.Add("EntityTakeDamage", "PR_ReduceExplosionDamage", function(ent, dmg)
  if not cv then cv = GetConVar("pr_reduce_explosion_damage") end
  if not cv or cv:GetFloat() <= 0 or not ent:IsValid() or not ent:IsPlayer() then return end
  if not dmg:IsDamageType(DMG_BLAST) then return end
  local attacker = dmg:GetAttacker()
  local inflictor = dmg:GetInflictor()
  if not (attacker:IsValid() and attacker:IsPlayer() and inflictor:IsValid()) then return end
  local reduction = cv:GetFloat()
  local damage = dmg:GetDamage() * (1 - reduction / 100)
  dmg:SetDamage(damage)
  if reduction >= 100 then dmg:SetMaxDamage(0) end
end)
