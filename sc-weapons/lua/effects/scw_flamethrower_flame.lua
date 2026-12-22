local MATS_FLAME = {
  "effects/flame",
  "effects/muzzleflash2",
  "effects/muzzleflash3",
}

local MATS_SMOKE = {
  "particle/smokesprites_0001",
  "particle/smokesprites_0002",
  "particle/smokesprites_0003",
  "particle/smokesprites_0004",
  "particle/smokesprites_0005",
  "particle/smokesprites_0006",
  "particle/smokesprites_0007",
  "particle/smokesprites_0008",
}

---@param data CEffectData
---@return nil
function EFFECT:Init(data)
  local ent = data:GetEntity()
  if not IsValid(ent) then return end

  ---@cast ent Weapon
  local start_pos = self:GetTracerShootPos(data:GetStart(), ent, data:GetAttachment())
  local hit_pos = data:GetOrigin()
  if not start_pos or not hit_pos then return end

  local emitter = ParticleEmitter(start_pos)
  if not emitter then return end

  local dir = (hit_pos - start_pos):GetNormalized()

  for _ = 1, 9 do
    local p = emitter:Add(MATS_FLAME[math.random(#MATS_FLAME)], start_pos)
    if p then
      p:SetVelocity((dir * math.random(1720, 1820)) + (VectorRand() * math.random(142, 172)))
      p:SetLifeTime(0)
      p:SetDieTime(0.52)
      p:SetStartAlpha(math.random(92, 132))
      p:SetEndAlpha(0)
      p:SetStartSize(math.random(4, 6))
      p:SetEndSize(math.random(32, 52))
      p:SetRoll(math.Rand(-360, 360))
      p:SetRollDelta(math.Rand(-7.2, 7.2))
      p:SetAirResistance(math.random(128, 256))
      p:SetCollide(true)
      p:SetGravity(Vector(0, 0, 64))
    end
  end

  for _ = 1, 3 do
    local p = emitter:Add(MATS_SMOKE[math.random(#MATS_SMOKE)], start_pos)
    if p then
      p:SetVelocity((dir * math.random(1720, 1820)) + (VectorRand() * math.random(152, 182)))
      p:SetLifeTime(0)
      p:SetDieTime(math.Rand(0.92, 1.72))
      p:SetStartAlpha(math.random(52, 92))
      p:SetEndAlpha(0)
      p:SetStartSize(math.random(8, 10))
      p:SetEndSize(math.random(62, 82))
      p:SetRoll(math.Rand(-360, 360))
      p:SetRollDelta(math.Rand(-5.2, 5.2))
      p:SetAirResistance(math.random(132, 262))
      p:SetCollide(true)
      p:SetGravity(Vector(0, 0, -92))
      p:SetLighting(true)
    end
  end

  emitter:Finish()
end

---@return nil
function EFFECT:Render()
end

---@return boolean
function EFFECT:Think()
  return false
end
