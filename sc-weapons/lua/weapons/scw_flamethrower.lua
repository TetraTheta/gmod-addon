if SERVER then AddCSLuaFile() end
--
SWEP.AdminOnly = false
SWEP.Author = "TetraTheta"
SWEP.AutoSwitchFrom = true
SWEP.AutoSwitchTo = true
SWEP.BounceWeaponIcon = false
SWEP.Category = "SC Weapon"
SWEP.DrawAmmo = true
SWEP.IconOverride = "materials/entities/scw_flamethrower.png"
SWEP.Instructions = "Simple Flamethrower"
SWEP.PrintName = "Flamethrower"
SWEP.Purpose = "Flamethrower"
SWEP.Slot = 3
SWEP.SlotPos = 3
SWEP.Spawnable = true
SWEP.UseHands = true
SWEP.ViewModel = "models/weapons/v_physcannon.mdl"
SWEP.ViewModelFOV = 54
SWEP.Weight = 5
SWEP.WepSelectIcon = CLIENT and surface.GetTextureID("weapons/scw_flamethrower") or ""
SWEP.WorldModel = "models/weapons/w_physics.mdl"
SWEP.CFG_HoldType = "smg"
SWEP.CFG_SND_Deploy = "ambient/machines/keyboard2_clicks.wav"
SWEP.CFG_SND_FireEnd = "ambient/fire/mtov_flame2.wav"
SWEP.CFG_SND_FireLoop = "ambient/fire/mtov_flame2.wav"
SWEP.CFG_SND_FireStart = "ambient/machines/thumper_dust.wav"
-- SWEP Primary Fire
SWEP.Primary.Ammo = "ar2"
SWEP.Primary.Automatic = true
SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = 150
SWEP.Primary.CFG_Damage = 10
SWEP.Primary.CFG_DamageRadius = 128
SWEP.Primary.CFG_Delay = 0.08
SWEP.Primary.CFG_Duration = 10
SWEP.Primary.CFG_FlameSpeed = 1520
SWEP.Primary.CFG_MaxRange = 1024
SWEP.Primary.CFG_Range = 520
SWEP.Primary.CFG_ShotsPerAmmo = 10
SWEP.Primary.CFG_Spread = Vector(0.015, 0.015, 0)
SWEP.Primary.CFG_TickInterval = 0.1
-- SWEP Secondary Fire (None)
SWEP.Secondary.Ammo = ""
SWEP.Secondary.Automatic = false
SWEP.Secondary.ClipSize = 0
SWEP.Secondary.DefaultClip = 0
--
util.PrecacheModel(SWEP.ViewModel)
util.PrecacheModel(SWEP.WorldModel)
util.PrecacheSound(SWEP.CFG_SND_Deploy)
util.PrecacheSound(SWEP.CFG_SND_FireEnd)
util.PrecacheSound(SWEP.CFG_SND_FireLoop)
util.PrecacheSound(SWEP.CFG_SND_FireStart)
--
--[[
######################
#    SWEP UTILITY    #
######################
]]

---@param target Entity
---@param amount number
---@return nil
function SWEP:_ApplyBurnDamage(target, amount)
  if not SERVER or not IsValid(self) then return end
  local owner = self:GetOwner()
  if not IsValid(owner) or self:_IsOwnerRelated(target, owner) then return end

  local dmg = DamageInfo()
  dmg:SetAttacker(owner)
  dmg:SetDamage(amount)
  dmg:SetDamageType(DMG_BURN)
  dmg:SetInflictor(self)
  target:TakeDamageInfo(dmg)
end

---@return TraceResult
function SWEP:_GetAimTrace()
  local owner = self:GetOwner()
  ---@cast owner NPC|Player
  local start_pos = owner:GetShootPos()
  local aim_dir = owner:GetAimVector()
  local aim_ang = aim_dir:Angle()
  local spread = self.Primary.CFG_Spread
  -- Apply uniform angular offset on local Right/Up axes so trace and flame FX share the same ray
  local spread_dir = (aim_dir + aim_ang:Right() * math.Rand(-spread.x, spread.x) + aim_ang:Up() * math.Rand(-spread.y, spread.y)):GetNormalized()
  return util.TraceLine({
    start = start_pos,
    endpos = start_pos + spread_dir * self.Primary.CFG_MaxRange,
    filter = { owner, self }
  })
end

---@param trace TraceResult
---@return nil
function SWEP:_Ignite(trace)
  if not IsValid(self) then return end
  local owner = self:GetOwner()
  if not IsValid(owner) or self:_IsOwnerRelated(trace.Entity, owner) and not trace.HitWorld then return end

  -- Hit World
  if trace.HitWorld then
    for _, ent in ipairs(ents.FindInSphere(trace.HitPos, self.Primary.CFG_DamageRadius)) do
      if not self:_IsOwnerRelated(ent, owner) then
        self:_IgniteEntity(ent)
      end
    end
  end

  -- Hit Entity
  if not self:_IsOwnerRelated(trace.Entity, owner) then
    self:_IgniteEntity(trace.Entity)
  end

  if SERVER then
    local fx = EffectData()
    fx:SetOrigin(trace.HitPos)
    util.Effect("scw_flamethrower_explosion", fx, true, true)
  end
end

---@param ent Entity
---@return nil
function SWEP:_IgniteEntity(ent)
  if not SERVER or not IsValid(self) then return end
  local owner = self:GetOwner()
  if not IsValid(owner) or self:_IsOwnerRelated(ent, owner) then return end
  ---@cast owner NPC|Player

  self:_ApplyBurnDamage(ent, self.Primary.CFG_Damage)

  if ent:IsPlayer() then
    ent:Ignite(1, 0)
  elseif ent:IsNPC() then
    local dur = math.random(8, 12)
    -- Keep both Fire() and Ignite() because some SNPCs do not implement Ignite() alone
    ent:Fire("IgniteLifetime", tostring(dur), 0)
    ent:Ignite(dur, 0)
  elseif ent:IsNextBot() then
    self:_RefreshNextBotBurn(ent, owner)
  else
    -- Objects (Props)
    local dur = math.random(12, 20)
    ent:Fire("IgniteLifetime", tostring(dur), 0)
    ent:Ignite(dur, 0)
  end
end

---@param ent Entity
---@param owner Entity
---@return boolean
function SWEP:_IsOwnerRelated(ent, owner)
  return not IsValid(ent) or ent == owner or ent == self or ent:GetOwner() == owner or ent:GetParent() == owner or ent:GetClass() == "entityflame"
end

---@param target Entity
---@param owner NPC|Player
---@return nil
function SWEP:_RefreshNextBotBurn(target, owner)
  if not SERVER or not IsValid(self) or not IsValid(owner) or self:_IsOwnerRelated(target, owner) then return end

  local dur = math.max(0.1, self.Primary.CFG_Duration)
  local interval = math.max(0.01, self.Primary.CFG_TickInterval)
  local delay = math.max(0.01, self.Primary.CFG_Delay)
  local reps = math.max(1, math.floor(dur / interval))
  local dps = self.Primary.CFG_Damage / delay
  local burn_ratio = 0.75
  local tick_dmg = (dps * dur * burn_ratio) / reps

  target:Fire("IgniteLifetime", tostring(dur), 0)
  target:Ignite(dur, 0)

  local timer_name = "scw_nb_burn_" .. self:EntIndex() .. "_" .. target:EntIndex()
  self._nb_burn_timers = self._nb_burn_timers or {}
  if timer.Exists(timer_name) then timer.Remove(timer_name) end
  self._nb_burn_timers[timer_name] = true

  timer.Create(timer_name, interval, reps, function()
    if not IsValid(self) or not IsValid(owner) or self:_IsOwnerRelated(target, owner) or target:Health() <= 0 then
      timer.Remove(timer_name)
      if IsValid(self) and self._nb_burn_timers then self._nb_burn_timers[timer_name] = nil end
      return
    end

    self:_ApplyBurnDamage(target, tick_dmg)

    local fx = EffectData()
    fx:SetOrigin(target:WorldSpaceCenter())
    util.Effect("scw_flamethrower_explosion", fx, true, true)

    if timer.RepsLeft(timer_name) <= 0 and self._nb_burn_timers then
      self._nb_burn_timers[timer_name] = nil
    end
  end)
end

--[[
#######################
#    SWEP FUNCTION    #
#######################
]]

---@return boolean
function SWEP:CanBePickedUpByNPCs()
  return true
end

---This weapon doesn't use clip, so this must be overridden.
---@return boolean
function SWEP:CanPrimaryAttack()
  local owner = self:GetOwner()
  if not IsValid(owner) then return false end
  if owner:IsNPC() then return true end
  if self:Ammo1() <= 0 then
    self:EmitSound("Weapon_Pistol.Empty")
    self:SetNextPrimaryFire(CurTime() + 0.2)
    return false
  end
  return true
end

---@return table
function SWEP:CustomAmmoDisplay()
  self.AmmoDisplay = self.AmmoDisplay or {}
  self.AmmoDisplay.Draw = true
  self.AmmoDisplay.PrimaryAmmo = nil
  self.AmmoDisplay.PrimaryClip = self:Ammo1()
  self.AmmoDisplay.SecondaryAmmo = nil
  self.AmmoDisplay.SecondaryClip = nil
  return self.AmmoDisplay
end

---@return boolean
function SWEP:Deploy()
  self:SendWeaponAnim(ACT_VM_DRAW)
  if SERVER then self:GetOwner():EmitSound(self.CFG_SND_Deploy, 42, 100) end
  return true
end

---@return boolean
function SWEP:Holster()
  -- I'm lazy, so I'll call `OnRemove()` on here
  self:OnRemove()
  return true
end

-- No DataTables. It just doesn't work. Fuck it. I'm so fed up with this.
-- If anyone suggests it, just reply to him, "I'm so fed up with NetworkVar that doesn't work."
---@return nil
function SWEP:Initialize()
  self._nb_burn_timers = {}
  self:SetHoldType(self.CFG_HoldType)
end

---@return nil
function SWEP:OnRemove()
  self._is_firing = false
  if not SERVER or not self._nb_burn_timers then return end
  for timer_name in pairs(self._nb_burn_timers) do
    if timer.Exists(timer_name) then timer.Remove(timer_name) end
  end
  self._nb_burn_timers = nil
end

---@return nil
function SWEP:Think()
  local owner = self:GetOwner()
  if not IsValid(owner) or not SERVER then return end
  if owner:IsPlayer() then
    ---@cast owner Player
    if owner:KeyPressed(IN_ATTACK) and self:CanPrimaryAttack() then
      self._is_firing = true
      self._last_fire_time = CurTime()
      self:EmitSound(self.CFG_SND_FireStart, 46, 100)
    elseif self._is_firing and (owner:KeyReleased(IN_ATTACK) or not self:CanPrimaryAttack()) then
      self._is_firing = false
      self:EmitSound(self.CFG_SND_FireEnd, 24, 100)
    end
  elseif owner:IsNPC() then
    if self._is_firing and CurTime() - (self._last_fire_time or 0) > (self.Primary.CFG_Delay * 2.5) then
      self._is_firing = false
      self:EmitSound(self.CFG_SND_FireEnd, 24, 100)
    end
  end
end

--[[
######################
#    PRIMARY FIRE    #
######################
]]

---@return nil
function SWEP:PrimaryAttack()
  if game.SinglePlayer() then self:CallOnClient("PrimaryAttack") end
  local owner = self:GetOwner()
  if not IsValid(owner) or not (owner:IsPlayer() or owner:IsNPC()) then return end
  ---@cast owner NPC|Player

  if owner:IsPlayer() and not IsFirstTimePredicted() then return end
  if not self:CanPrimaryAttack() then return end

  local was_firing = self._is_firing
  self._is_firing = true
  self._last_fire_time = CurTime()

  if SERVER and owner:IsNPC() and not was_firing then
    self:EmitSound(self.CFG_SND_FireStart, 46, 100)
  end

  if owner:IsPlayer() then
    self._shots_since_ammo = (self._shots_since_ammo or 0) + 1
    if self._shots_since_ammo >= self.Primary.CFG_ShotsPerAmmo then
      self:TakePrimaryAmmo(1)
      self._shots_since_ammo = 0
    end
  end

  self:ShootEffects()
  self:SetNextPrimaryFire(CurTime() + self.Primary.CFG_Delay)

  if SERVER then
    self:EmitSound(self.CFG_SND_FireLoop, math.random(27, 35), math.random(32, 152))

    local trace = self:_GetAimTrace()
    local distance = trace.StartPos:Distance(trace.HitPos)
    if distance < self.Primary.CFG_Range then
      local fx = EffectData()
      fx:SetAttachment(1)
      fx:SetEntity(self)
      fx:SetOrigin(trace.HitPos)
      fx:SetStart(trace.StartPos)
      util.Effect("scw_flamethrower_flame", fx, true, true)

      timer.Simple(distance / self.Primary.CFG_FlameSpeed, function()
        if not IsValid(self) or not IsValid(owner) then return end
        self:_Ignite(trace)
      end)
    end
  end
end

--[[
########################
#    SECONDARY FIRE    #
########################
]]

---@return nil
function SWEP:SecondaryAttack()
end

---@class scw_flamethrower : Weapon
---@field _is_firing boolean|nil
---@field _last_fire_time number|nil
---@field _nb_burn_timers table<string, boolean>|nil
---@field _shots_since_ammo number|nil
---@field _ApplyBurnDamage fun(self: scw_flamethrower, target: Entity, amount: number)
---@field _GetAimTrace fun(self: scw_flamethrower): TraceResult
---@field _Ignite fun(self: scw_flamethrower, trace: TraceResult)
---@field _IgniteEntity fun(self: scw_flamethrower, ent: Entity)
---@field _IsOwnerRelated fun(self: scw_flamethrower, ent: Entity, owner: Entity): boolean
---@field _RefreshNextBotBurn fun(self: scw_flamethrower, target: Entity, owner: NPC|Player)
---@field CFG_HoldType string
---@field CFG_SND_Deploy string
---@field CFG_SND_FireEnd string
---@field CFG_SND_FireLoop string
---@field CFG_SND_FireStart string
---@field Primary scw_flamethrower_primary

---@class scw_flamethrower_primary
---@field Ammo string
---@field Automatic boolean
---@field ClipSize number
---@field DefaultClip number
---@field CFG_Damage number
---@field CFG_DamageRadius number
---@field CFG_Delay number
---@field CFG_Duration number
---@field CFG_FlameSpeed number
---@field CFG_MaxRange number
---@field CFG_Range number
---@field CFG_ShotsPerAmmo number
---@field CFG_Spread Vector
---@field CFG_TickInterval number
