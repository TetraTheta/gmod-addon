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
  local origin = data:GetOrigin()
  sound.Play("ambient/fire/ignite.wav", origin, 54, math.random(82, 112))

  local emitter = ParticleEmitter(origin)
  if not emitter then return end

  for _ = 1, 17 do
    local p = emitter:Add(MATS_FLAME[math.random(#MATS_FLAME)], origin)
    if p then
      p:SetVelocity(VectorRand() * 172)
      p:SetLifeTime(0)
      p:SetDieTime(0.72)
      p:SetStartAlpha(210)
      p:SetEndAlpha(0)
      p:SetStartSize(0)
      p:SetEndSize(64)
      p:SetRoll(math.Rand(-210, 210))
      p:SetRollDelta(math.Rand(-3.2, 3.2))
      p:SetAirResistance(350)
      p:SetGravity(Vector(0, 0, 64))
    end
  end

  for _ = 1, 5 do
    local p = emitter:Add(MATS_SMOKE[math.random(#MATS_SMOKE)], origin)
    if p then
      p:SetVelocity(VectorRand() * 210)
      p:SetLifeTime(0)
      p:SetDieTime(math.Rand(1.92, 2.82))
      p:SetStartAlpha(82)
      p:SetEndAlpha(0)
      p:SetStartSize(21)
      p:SetEndSize(82)
      p:SetRoll(math.Rand(-320, 320))
      p:SetRollDelta(math.Rand(-1.32, 1.32))
      p:SetAirResistance(420)
      p:SetGravity(Vector(0, 0, math.random(112, 132)))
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
