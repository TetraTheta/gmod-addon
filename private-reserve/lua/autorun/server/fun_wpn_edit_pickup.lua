-- Replace picked up weapon
local cv = GetConVar("pr_edit_weapon_pickup")

---@class PickupWeaponReplacement
---@field ammo_count integer
---@field ammo_type string
---@field target_class string
local weapon_replacements = {
  weapon_ar2 = {
    ammo_count = 256,
    ammo_type = "AR2",
    target_class = "scw_mm_ar2"
  },
  weapon_shotgun = {
    ammo_count = 256,
    ammo_type = "Buckshot",
    target_class = "scw_mm_shotgun"
  },
  weapon_smg1 = {
    ammo_count = 256,
    ammo_type = "SMG1",
    target_class = "scw_mm_smg1"
  }
}
local previous_active_weapons = {}
local spawn_menu_gives = {}

--

---@param ply Player
---@param wep_cls string
local function ClearSpawnMenuGive(ply, wep_cls)
  if spawn_menu_gives[ply] == wep_cls then spawn_menu_gives[ply] = nil end
end

---@param ply Player
---@param src_cls string
---@param replacement PickupWeaponReplacement
---@param previous_wep Weapon?
local function EditPickupWeapon(ply, src_cls, replacement, previous_wep)
  if not IsValid(ply) then return end
  ply:SetSuppressPickupNotices(false)
  if not ply:Alive() or not ply:HasWeapon(src_cls) then return end

  local had_previous_wep = IsValid(previous_wep) and previous_wep ~= nil
  local should_select = false

  if had_previous_wep and previous_wep ~= nil then
    should_select = previous_wep:GetClass() == src_cls
  end

  local target_wep = ply:GetWeapon(replacement.target_class)
  local already_owned = IsValid(target_wep)

  if not already_owned then
    target_wep = ply:Give(replacement.target_class, false)
    if not IsValid(target_wep) then return end

    if not had_previous_wep or previous_wep == nil then
      should_select = true
    else
      should_select = should_select or target_wep:GetWeight() > previous_wep:GetWeight()
    end
  end

  if should_select then
    ply:SelectWeapon(replacement.target_class)
  elseif already_owned and previous_wep ~= nil and IsValid(previous_wep) then
    if ply:GetActiveWeapon() ~= previous_wep then
      ply:SelectWeapon(previous_wep:GetClass())
    end
  end

  ply:StripWeapon(src_cls)
  ply:GiveAmmo(replacement.ammo_count, replacement.ammo_type, false)
end

---@param ply Player
---@param wep_cls string
---@param spawn_info table
local function OnPlayerGiveSWEP(ply, wep_cls, spawn_info)
  local spawn_cls = spawn_info.ClassName or wep_cls
  if not weapon_replacements[spawn_cls] then return end
  spawn_menu_gives[ply] = spawn_cls
  timer.Simple(0, function() ClearSpawnMenuGive(ply, spawn_cls) end)
end

---@param wep Weapon
---@param ply Player
local function OnWeaponEquip(wep, ply)
  if not cv then cv = GetConVar("pr_edit_weapon_pickup") end
  if not cv:GetBool() then return end
  local src_cls = wep:GetClass()
  local replacement = weapon_replacements[src_cls]
  if not replacement then return end
  if spawn_menu_gives[ply] == src_cls then
    spawn_menu_gives[ply] = nil
    return
  end
  ply:SetSuppressPickupNotices(true)
  timer.Simple(0, function()
    local previous_wep = previous_active_weapons[ply]
    previous_active_weapons[ply] = nil
    EditPickupWeapon(ply, src_cls, replacement, previous_wep)
  end)
end

---@param ply Player
---@param old_wep Weapon
---@param new_wep Weapon
local function OnPlayerSwitchWeapon(ply, old_wep, new_wep)
  if not IsValid(new_wep) then return end
  local src_cls = new_wep:GetClass()
  if not weapon_replacements[src_cls] then return end
  previous_active_weapons[ply] = old_wep
end

--[[
################
#     HOOK     #
################
]]

hook.Add("PlayerGiveSWEP", "PR_EditWeaponPickup_PlayerGiveSWEP", OnPlayerGiveSWEP)
hook.Add("PlayerSwitchWeapon", "PR_EditWeaponPickup_PlayerSwitchWeapon", OnPlayerSwitchWeapon)
hook.Add("WeaponEquip", "PR_EditWeaponPickup_WeaponEquip", OnWeaponEquip)
