local math_clamp = math.Clamp
local math_max = math.max
local math_min = math.min
local math_round = math.Round
local string_lower = string.lower

local cv_can_destroy_locked = GetConVar("dd_can_destroy_locked_door")
local cv_debris_fade_time = GetConVar("dd_door_debris_fade_time")
local cv_enable = GetConVar("dd_enable")
local cv_health_metal = GetConVar("dd_door_health_metal")
local cv_health_wood = GetConVar("dd_door_health_wood")
local cv_respawn = GetConVar("dd_door_respawn")
local cv_respawn_block = GetConVar("dd_door_respawn_block")
local cv_respawn_delay = GetConVar("dd_door_respawn_delay")

local door_debris = {}
local WOOD_SKINS = { [0] = true, [1] = true, [2] = true, [3] = true, [10] = true, [11] = true }
local VALID_DOOR_MODELS = {
  ["models/props_c17/door01_left.mdl"] = true,
  ["models/props_c17/door02_double.mdl"] = true,
  ["models/props_c17/door03_left.mdl"] = true,
  ["models/props_doors/door03_slotted_left.mdl"] = true
}

---@class DDDoorDamageModel
---@field destroy_gib_01 string
---@field destroy_gib_02 string
---@field destroy_gib_03 string
---@field destroy_gib_04 string
---@field gib_01 string
---@field gib_02 string
---@field gib_03 string
---@field gib_04 string
---@field gib_05 string
---@field stage1 string
---@field stage2 string
---@field stage3 string

---@class DDDoorDamageModels
---@field metal_damage DDDoorDamageModel
---@field wood_damege DDDoorDamageModel

---@type table<string, DDDoorDamageModels>
local DAMAGE_MODELS = {
  ["models/props_c17/door01_left.mdl"] = {
    metal_damage = {
      destroy_gib_01 = "models/noob_dev2323/door_addon/metal_door_broken1.mdl",
      destroy_gib_02 = "models/noob_dev2323/door_addon/metal_door_broken2.mdl",
      destroy_gib_03 = "models/noob_dev2323/door_addon/metal_door_broken3.mdl",
      destroy_gib_04 = "models/noob_dev2323/door_addon/metal_door_broken4.mdl",
      gib_01 = "models/noob_dev2323/door_addon/metal_door_gib1.mdl",
      gib_02 = "models/noob_dev2323/door_addon/metal_door_gib2.mdl",
      gib_03 = "models/noob_dev2323/door_addon/metal_door_gib4.mdl",
      gib_04 = "models/noob_dev2323/door_addon/metal_door_gib5.mdl",
      gib_05 = "models/noob_dev2323/door_addon/metal_door_gib6.mdl",
      stage1 = "models/noob_dev2323/door_addon/metal_door_damege_01.mdl",
      stage2 = "models/noob_dev2323/door_addon/metal_door_damege_02.mdl",
      stage3 = "models/noob_dev2323/door_addon/metal_door_damege_03.mdl"
    },
    wood_damege = {
      destroy_gib_01 = "models/noob_dev2323/door_addon/door_gib4.mdl",
      destroy_gib_02 = "models/noob_dev2323/door_addon/door_gib1.mdl",
      destroy_gib_03 = "models/noob_dev2323/door_addon/door_gib3.mdl",
      destroy_gib_04 = "models/noob_dev2323/door_addon/door_gib5.mdl",
      gib_01 = "models/noob_dev2323/door_addon/door_gib6.mdl",
      gib_02 = "models/noob_dev2323/door_addon/door_gib7.mdl",
      gib_03 = "models/noob_dev2323/door_addon/door_gib8.mdl",
      gib_04 = "models/noob_dev2323/door_addon/door_gib9.mdl",
      gib_05 = "models/noob_dev2323/door_addon/door_gib10.mdl",
      stage1 = "models/noob_dev2323/door_addon/door01_left_damege_01.mdl",
      stage2 = "models/noob_dev2323/door_addon/door01_left_damege_02.mdl",
      stage3 = "models/noob_dev2323/door_addon/door01_left_damege_03.mdl"
    }
  }
}

local precache_models = {}
for model in pairs(VALID_DOOR_MODELS) do
  precache_models[model] = true
end
for original_model, damage_models in pairs(DAMAGE_MODELS) do
  precache_models[original_model] = true
  for _, door_model in pairs(damage_models) do
    for _, model in pairs(door_model) do
      precache_models[model] = true
    end
  end
end
for model in pairs(precache_models) do
  util.PrecacheModel(model)
end

---@param ent Entity
---@return boolean
local function IsWoodDoor(ent)
  return WOOD_SKINS[ent:GetSkin()] == true
end

---@param ent Entity
---@param pos Vector
---@param mins Vector|nil
---@param maxs Vector|nil
---@return boolean
local function IsInsideDoor(ent, pos, mins, maxs)
  if not IsValid(ent) then return false end
  local door_pos = ent:GetPos()
  local door_ang = ent:GetAngles()
  if mins and maxs then
    local local_mins = WorldToLocal(pos + mins, angle_zero, door_pos, door_ang)
    local local_maxs = WorldToLocal(pos + maxs, angle_zero, door_pos, door_ang)
    local door_mins = ent:OBBMins()
    local door_maxs = ent:OBBMaxs()
    return local_mins.x < door_maxs.x and local_maxs.x > door_mins.x and local_mins.y < door_maxs.y and local_maxs.y > door_mins.y and local_mins.z < door_maxs.z and local_maxs.z > door_mins.z
  end
  local local_pos = WorldToLocal(pos, angle_zero, door_pos, door_ang)
  mins = ent:OBBMins()
  maxs = ent:OBBMaxs()
  return local_pos.x >= mins.x and local_pos.x <= maxs.x and local_pos.y >= mins.y and local_pos.y <= maxs.y and local_pos.z >= mins.z and local_pos.z <= maxs.z
end

---@param ent Entity
---@param target Entity
---@return boolean
local function IsEntityBlockingDoor(ent, target)
  if not IsValid(target) then return false end
  local mins, maxs = target:OBBMins(), target:OBBMaxs()
  if target:IsPlayer() then
    ---@cast target Player
    mins, maxs = target:GetHull()
  end
  return IsInsideDoor(ent, target:GetPos(), mins, maxs)
end

---@param name string
---@return boolean
local function DoorGroupIsClosed(name)
  for _, door in ipairs(ents.FindByName(name)) do
    if door:GetClass() == "prop_door_rotating" and door:GetInternalVariable("m_eDoorState") ~= 0 then return false end
  end
  return true
end

---@param name string
---@return boolean
local function DoorNeedsOpenAreaPortal(name)
  for _, door in ipairs(ents.FindByName(name)) do
    if door:GetClass() == "prop_door_rotating" and (door["dd_areaPortalOpen"] or door["break"]) then return true end
  end
  return false
end

---@param ent Entity
---@param reset boolean
local function UpdateDoorHealth(ent, reset)
  local maximum = (IsWoodDoor(ent) and cv_health_wood or cv_health_metal):GetInt()
  local fraction = reset and 1 or math_clamp((ent["door_Health"] or 400) / (ent["door_MaxHealth"] or 400), 0, 1)
  ent["door_MaxHealth"] = maximum
  ent["door_Health"] = maximum * fraction
end

---@param portal Entity
---@param target string
---@param restore_timer string
local function RestoreDoorAreaPortal(portal, target, restore_timer)
  if not IsValid(portal) or portal["dd_doorTarget"] ~= target or not portal["dd_restorePending"] then
    timer.Remove(restore_timer)
    return
  end
  if DoorNeedsOpenAreaPortal(target) or not DoorGroupIsClosed(target) then return end
  portal:SetKeyValue("target", target)
  portal["dd_doorTarget"] = nil
  portal["dd_restorePending"] = nil
  timer.Remove(restore_timer)
  portal:Fire("Close")
end

---@param ent Entity
---@param open boolean
local function SetDoorAreaPortals(ent, open)
  local name = ent:GetName()
  if name == "" or (not open and DoorNeedsOpenAreaPortal(name)) then return end
  for _, portal in ipairs(ents.FindByClass("func_areaportal")) do
    local key_values = portal:GetKeyValues()
    local target = portal["dd_doorTarget"] or portal:GetInternalVariable("m_target") or portal:GetInternalVariable("target") or key_values.target
    if target == name then
      local restore_timer = "dd_PortalRestore_" .. portal:EntIndex()
      if open then
        timer.Remove(restore_timer)
        portal["dd_restorePending"] = nil
        portal["dd_doorTarget"] = target
        portal:SetKeyValue("target", "")
        portal:Fire("Open")
      else
        portal["dd_doorTarget"] = target
        portal["dd_restorePending"] = true
        portal:SetKeyValue("target", "")
        portal:Fire("Open")
        ---@return nil
        local restore = function()
          RestoreDoorAreaPortal(portal, target, restore_timer)
        end
        timer.Create(restore_timer, 0.1, 0, restore)
        timer.Simple(0, restore)
      end
    end
  end
end

---@param ent Entity
local function KillInDoorway(ent)
  if not IsValid(ent) then return end
  local door_center = ent:GetPos() + ent:OBBCenter()
  for _, ply in ipairs(player.GetAll()) do
    if IsValid(ply) and ply:Alive() and IsEntityBlockingDoor(ent, ply) then
      local dmginfo = DamageInfo()
      dmginfo:SetDamage(999999)
      dmginfo:SetAttacker(ent)
      dmginfo:SetInflictor(ent)
      dmginfo:SetDamageType(DMG_CRUSH)
      local fling_dir = (ply:GetPos() - door_center):GetNormalized()
      fling_dir.z = 0.3
      fling_dir:Normalize()
      dmginfo:SetDamageForce(fling_dir * 80000)
      dmginfo:SetDamagePosition(ply:GetPos())
      ply:TakeDamageInfo(dmginfo)
      ply:SetVelocity(fling_dir * 500 + Vector(0, 0, 200))
    end
  end
  for _, target in ipairs(ents.FindInBox(ent:GetPos() + ent:OBBMins(), ent:GetPos() + ent:OBBMaxs())) do
    if IsValid(target) and (target:IsNPC() or target:IsNextBot()) and IsEntityBlockingDoor(ent, target) then
      local dmginfo = DamageInfo()
      dmginfo:SetDamage(999999)
      dmginfo:SetAttacker(ent)
      dmginfo:SetInflictor(ent)
      dmginfo:SetDamageType(DMG_CRUSH)
      local fling_dir = (target:GetPos() - door_center):GetNormalized()
      fling_dir.z = 0.3
      fling_dir:Normalize()
      dmginfo:SetDamageForce(fling_dir * 60000)
      dmginfo:SetDamagePosition(target:GetPos())
      target:TakeDamageInfo(dmginfo)
    end
  end
end

---@param ent Entity
local function DoRespawn(ent)
  if not IsValid(ent) or not ent["break"] then return end
  if door_debris[ent] then
    for debris in pairs(door_debris[ent]) do
      if IsValid(debris) then debris:Remove() end
    end
    door_debris[ent] = nil
  end
  ent:SetModel(ent["door_origModel"])
  UpdateDoorHealth(ent, true)
  ent["break"] = false
  ent["door_breakSound"] = nil
  ent["gib"] = false
  ent["gib2"] = false
  ent["gib3"] = false
  ent["dd_areaPortalOpen"] = false
  ent:RemoveEFlags(EFL_NO_GAME_PHYSICS_SIMULATION)
  ent:SetKeyValue("spawnflags", tostring(ent["door_origFlags"]))
  ent:SetCollisionGroup(COLLISION_GROUP_NONE)
  ent:SetSolid(SOLID_VPHYSICS)
  ent:SetNotSolid(false)
  ent:PhysicsInitShadow(false, false)
  ent:EnableCustomCollisions()
  if ent["door_origLocked"] then ent:Fire("Lock") else ent:Fire("Unlock") end
  ent:Fire("AddOutput", "SoundMoveOverride DoorsMove.Null")
  ent:Fire("AddOutput", "SoundOpenOverride DoorsMove.Null")
  ent:Fire("AddOutput", "SoundCloseOverride DoorsMove.Null")
  ent:Fire("Close")
  ent:SetNoDraw(false)
  SetDoorAreaPortals(ent, false)
  ---@return nil
  local restore_sound = function()
    if not IsValid(ent) then return end
    ent:Fire("AddOutput", "SoundMoveOverride " .. (ent["door_origSoundMove"] or ""))
    ent:Fire("AddOutput", "SoundOpenOverride " .. (ent["door_origSoundOpen"] or ""))
    ent:Fire("AddOutput", "SoundCloseOverride " .. (ent["door_origSoundClose"] or ""))
    ent:EmitSound("ambient/materials/concrete_break1.wav")
  end
  timer.Simple(0.1, restore_sound)
end

---@param ent Entity
---@param retries number|nil
local function RespawnDoor(ent, retries)
  if not IsValid(ent) or not ent["break"] then return end
  retries = retries or 0
  local blocked = false
  local door_mins = ent:GetPos() + ent:OBBMins()
  local door_maxs = ent:GetPos() + ent:OBBMaxs()
  for _, ply in ipairs(player.GetAll()) do
    if IsValid(ply) and IsEntityBlockingDoor(ent, ply) then blocked = true break end
  end
  if not blocked then
    for _, target in ipairs(ents.FindInBox(door_mins, door_maxs)) do
      if IsValid(target) and (target:IsNPC() or target:IsNextBot()) and IsEntityBlockingDoor(ent, target) then blocked = true break end
    end
  end
  if not blocked then
    DoRespawn(ent)
    return
  end
  if cv_respawn_block:GetBool() or retries >= 30 then
    KillInDoorway(ent)
    ---@return nil
    local retry = function()
      RespawnDoor(ent, 0)
    end
    timer.Simple(0.5, retry)
    return
  end
  ---@return nil
  local retry = function()
    RespawnDoor(ent, retries + 1)
  end
  timer.Simple(2, retry)
end

---@param ent Entity
---@param dmginfo CTakeDamageInfo|nil
---@param model string
local function SpawnDoorDebris(ent, model, dmginfo)
  local fade_time = cv_debris_fade_time:GetFloat()
  if fade_time <= 0 or model == nil then return end
  local debris = ents.Create("prop_physics")
  if not IsValid(debris) then return end
  local wood = IsWoodDoor(ent)
  local force = dmginfo and dmginfo:GetDamageForce() or vector_origin
  local direction = force:GetNormalized()
  if force:LengthSqr() == 0 then
    local attacker = dmginfo and dmginfo:GetAttacker()
    if IsValid(attacker) then
      ---@cast attacker Entity
      direction = (ent:WorldSpaceCenter() - attacker:WorldSpaceCenter()):GetNormalized()
    end
    if direction:LengthSqr() == 0 then direction = ent:GetForward() end
  end
  debris:SetPos(ent:GetPos() + direction * 1.5)
  debris:SetAngles(ent:GetAngles())
  debris:SetModel(model)
  debris:SetSkin(ent:GetSkin())
  debris:SetColor(ent:GetColor())
  debris:SetMaterial(ent:GetMaterial())
  debris:SetCollisionGroup(COLLISION_GROUP_WORLD)
  debris:Spawn()
  local phys = debris:GetPhysicsObject()
  if IsValid(phys) then
    local damage = dmginfo and dmginfo:GetDamage() or 0
    local speed = math_clamp(force:Length() / math_max(phys:GetMass(), 1) * 0.04 + damage * 0.4, 50, wood and 300 or 200)
    if dmginfo and dmginfo:IsDamageType(DMG_BLAST) then speed = speed * 1.5 end
    phys:Wake()
    phys:SetVelocity(ent:GetVelocity() + direction * speed + VectorRand() * (wood and 60 or 30) + Vector(0, 0, wood and 80 or 35))
    phys:AddAngleVelocity(VectorRand() * (wood and 180 or 90))
  end
  door_debris[ent] = door_debris[ent] or {}
  door_debris[ent][debris] = true
  local fade_timer = "dd_DebrisFade_" .. debris:EntIndex()
  ---@param removed Entity
  local cleanup = function(removed)
    timer.Remove(fade_timer)
    local tracked = door_debris[ent]
    if not tracked then return end
    tracked[removed] = nil
    if next(tracked) == nil then door_debris[ent] = nil end
  end
  debris:CallOnRemove("dd_DebrisCleanup", cleanup)
  local fade_duration = math_min(1, fade_time)
  local remove_at = CurTime() + fade_time
  ---@return nil
  local start_fade = function()
    if not IsValid(debris) then return end
    local color = debris:GetColor()
    debris:SetRenderMode(RENDERMODE_TRANSCOLOR)
    ---@return nil
    local fade_step = function()
      if not IsValid(debris) then timer.Remove(fade_timer) return end
      local alpha = math_round(color.a * math_clamp((remove_at - CurTime()) / fade_duration, 0, 1))
      debris:SetColor(Color(color.r, color.g, color.b, alpha))
    end
    timer.Create(fade_timer, fade_duration / 10, 10, fade_step)
  end
  timer.Simple(fade_time - fade_duration, start_fade)
  SafeRemoveEntityDelayed(debris, fade_time)
end

---@param ent Entity
---@param dmginfo CTakeDamageInfo
---@param door_model DDDoorDamageModel
local function DestroyDoor(ent, dmginfo, door_model)
  SetDoorAreaPortals(ent, true)
  SpawnDoorDebris(ent, door_model.destroy_gib_01, dmginfo)
  SpawnDoorDebris(ent, door_model.destroy_gib_02, dmginfo)
  SpawnDoorDebris(ent, door_model.destroy_gib_03, dmginfo)
  SpawnDoorDebris(ent, door_model.destroy_gib_04, dmginfo)
  ent:SetNoDraw(true)
  ent:SetNotSolid(true)
  ent:SetSolid(SOLID_NONE)
  ent:Extinguish()
  ---@return nil
  local destroy_physics = function()
    if IsValid(ent) and ent["break"] then ent:PhysicsDestroy() end
  end
  timer.Simple(0, destroy_physics)
  ent:Fire("Lock")
  ent:SetKeyValue("spawnflags", tostring(bit.bor(ent["door_origFlags"], 32768)))
  ent:AddEFlags(EFL_NO_GAME_PHYSICS_SIMULATION)
  ent:Fire("AddOutput", "SoundMoveOverride DoorsMove.Null")
  ent:Fire("AddOutput", "SoundOpenOverride DoorsMove.Null")
  ent:Fire("AddOutput", "SoundCloseOverride DoorsMove.Null")
  ent:Fire("Close")
  ---@return nil
  local keep_physics_disabled = function()
    if IsValid(ent) and ent["break"] then ent:AddEFlags(EFL_NO_GAME_PHYSICS_SIMULATION) end
  end
  timer.Simple(0.5, keep_physics_disabled)
  if not cv_respawn:GetBool() then return end
  ---@return nil
  local respawn = function()
    RespawnDoor(ent, 0)
  end
  timer.Simple(cv_respawn_delay:GetFloat(), respawn)
end

---@param ent Entity
---@param input string
---@return boolean|nil
local function AcceptInput(ent, input)
  if ent:GetClass() ~= "func_areaportal" or not ent["dd_doorTarget"] then return end
  input = string_lower(input)
  if input ~= "close" and input ~= "toggle" and input ~= "turnon" then return end
  if ent["dd_restorePending"] or DoorNeedsOpenAreaPortal(ent["dd_doorTarget"]) then return true end
end

---@param cmd string
---@param args string
---@return string[]
local function CompleteSetDoorHealth(cmd, args)
  local prefix = string_lower((args or ""):match("^%s*(.-)%s*$") or "")
  if prefix == "" then return { cmd .. " metal", cmd .. " wood" } end
  if prefix:find("%s") then return {} end
  local completions = {}
  for _, material in ipairs({ "metal", "wood" }) do
    if material:sub(1, #prefix) == prefix then completions[#completions + 1] = cmd .. " " .. material end
  end
  return completions
end

---@param ent Entity
---@param dmginfo CTakeDamageInfo
local function EntityTakeDamage(ent, dmginfo)
  if ent:GetClass() ~= "prop_door_rotating" or not ent["destrutible_door"] or ent["break"] then return end
  local damage_models = DAMAGE_MODELS[ent["door_origModel"]]
  if not damage_models then return end
  if ent:GetInternalVariable("m_bLocked") == true and not cv_can_destroy_locked:GetBool() then return end
  local damage = dmginfo:GetDamage()
  if damage <= 0 then return end
  if dmginfo:IsDamageType(DMG_BLAST) then damage = damage * 3 end
  UpdateDoorHealth(ent, false)
  ent["door_Health"] = ent["door_Health"] - damage
  ent["dd_areaPortalOpen"] = true
  SetDoorAreaPortals(ent, true)
  ---@type DDDoorDamageModel
  local door_model
  local shed_debris = false
  if IsWoodDoor(ent) then
    door_model = damage_models.wood_damege
    ent["door_breakSound"] = "door_destroying"
  else
    door_model = damage_models.metal_damage
    ent["door_breakSound"] = "door_destroying_metal"
  end
  if ent["door_Health"] <= ent["door_MaxHealth"] * 0.875 and not ent["gib3"] then
    ent:SetModel(door_model.stage1)
    SpawnDoorDebris(ent, door_model.gib_01, dmginfo)
    shed_debris = true
    ent["gib3"] = true
  end
  if ent["door_Health"] <= ent["door_MaxHealth"] * 0.5 and not ent["gib"] then
    ent:SetModel(door_model.stage2)
    SpawnDoorDebris(ent, door_model.gib_02, dmginfo)
    shed_debris = true
    ent["gib"] = true
  end
  if ent["door_Health"] <= ent["door_MaxHealth"] * 0.25 and not ent["gib2"] then
    ent:SetModel(door_model.stage3)
    shed_debris = true
    SpawnDoorDebris(ent, door_model.gib_03, dmginfo)
    SpawnDoorDebris(ent, door_model.gib_04, dmginfo)
    SpawnDoorDebris(ent, door_model.gib_05, dmginfo)
    ent["gib2"] = true
    ent:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
  end
  if ent["door_Health"] <= 0 then
    ent["break"] = true
    DestroyDoor(ent, dmginfo, door_model)
    ent:EmitSound(ent["door_breakSound"])
  elseif shed_debris then
    ent:EmitSound(ent["door_breakSound"])
  end
end

---@param ent Entity
---@return nil
local function OnEntityCreated(ent)
  if ent:GetClass() ~= "prop_door_rotating" or not cv_enable:GetBool() then return end
  ---@return nil
  local setup = function()
    if not IsValid(ent) or not VALID_DOOR_MODELS[ent:GetModel()] then return end
    UpdateDoorHealth(ent, true)
    ent["door_origFlags"] = ent:GetSpawnFlags()
    ent["door_origLocked"] = ent:GetInternalVariable("m_bLocked")
    ent["door_origModel"] = ent:GetModel()
    ent["door_origSoundClose"] = ent:GetInternalVariable("m_SoundClose")
    ent["door_origSoundMove"] = ent:GetInternalVariable("m_SoundMoving")
    ent["door_origSoundOpen"] = ent:GetInternalVariable("m_SoundOpen")
    ent["destrutible_door"] = true
    ent["gib"] = false
    ent["gib2"] = false
    ent["gib3"] = false
    ent["break"] = false
    ent:SetCollisionGroup(COLLISION_GROUP_NONE)
  end
  timer.Simple(0.01, setup)
end

---@param ply Player|nil
local function ResetDefaults(ply)
  ---@cast ply Player
  if IsValid(ply) and not ply:IsAdmin() then return end
  RunConsoleCommand("dd_enable", "1")
  RunConsoleCommand("dd_can_destroy_locked_door", "0")
  RunConsoleCommand("dd_door_debris_fade_time", "30")
  RunConsoleCommand("dd_door_respawn", "1")
  RunConsoleCommand("dd_door_respawn_block", "1")
  RunConsoleCommand("dd_door_respawn_delay", "30")
  RunConsoleCommand("dd_door_health_metal", "800")
  RunConsoleCommand("dd_door_health_wood", "400")
  if IsValid(ply) then
    ---@cast ply Player
    ply:ChatPrint("[DD] All settings reset to defaults.")
  else
    print("[DD] All settings reset to defaults.")
  end
end

---@param ply Player|nil
local function RespawnAllDoors(ply)
  ---@cast ply Player
  if IsValid(ply) and not ply:IsAdmin() then return end
  local count = 0
  for _, ent in ipairs(ents.GetAll()) do
    if ent:GetClass() == "prop_door_rotating" and ent["break"] then RespawnDoor(ent, 0) count = count + 1 end
  end
  if IsValid(ply) then
    ---@cast ply Player
    ply:ChatPrint("[DD] Respawned " .. count .. " door(s).")
  else
    print("[DD] Respawned " .. count .. " door(s).")
  end
end

---@param ply Player|nil
---@param args string[]
local function SetDoorHealth(ply, args)
  ---@cast ply Player
  if IsValid(ply) and not ply:IsAdmin() then return end
  local convar = ({ metal = cv_health_metal, wood = cv_health_wood })[args[1]]
  local value = tonumber(args[2])
  if not convar or not value or value ~= value then return end
  convar:SetInt(math_clamp(math_round(value), 1, 10000))
end

--[[
##############
#    HOOK    #
##############
]]
hook.Add("AcceptInput", "dd_KeepDamagedDoorPortalOpen", AcceptInput)
hook.Add("EntityTakeDamage", "dd_DoorDamage", EntityTakeDamage)
hook.Add("OnEntityCreated", "dd_SetupDoor", OnEntityCreated)

--[[
##########################
#    COMMAND REGISTER    #
##########################
]]
concommand.Add("dd_door_respawn_now", RespawnAllDoors, nil, "Immediately respawn all destroyed doors. Admin only.", { FCVAR_NONE })
concommand.Add("dd_reset_defaults", ResetDefaults, nil, "Reset all DD ConVars to default values. Admin only.", { FCVAR_NONE })
concommand.Add("dd_set_door_health", SetDoorHealth, CompleteSetDoorHealth, "Set metal or wood door health (1-10000). Admin only.", { FCVAR_NONE })
