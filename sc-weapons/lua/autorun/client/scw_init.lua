local WeaponModes = {
  [1] = "Explosion Mode",
  [2] = "Airboat Gun Mode",
  [3] = "Combine Ball Mode",
  [4] = "Crossbow Bolt Mode",
  [5] = "Grenade Mode"
}

local function _NetMessage(className)
  net.Receive(className .. "_ChangeMode", function()
    local new = net.ReadUInt(3)
    if new > 5 or new < 1 then return end
    notification.AddLegacy(WeaponModes[new], NOTIFY_UNDO, 2)
    surface.PlaySound("buttons/button15.wav")
  end)
end

surface.CreateFont("CSD", {
  font = "csd",
  size = 64,
  additive = true
})

--
-- killicon.AddFont("env_explosion", "HL2MPTypeDeath", "7", Color(255, 80, 0, 255), 0.35)
killicon.Add("env_explosion", "effects/killicons/explosion", Color(255, 80, 0, 255)) -- Color(255, 80, 0, 255)
killicon.AddFont("crossbow_bolt", "HL2MPTypeDeath", "1", Color(255, 80, 0, 255), 0.52)
killicon.AddFont("npc_grenade_frag", "HL2MPTypeDeath", "4", Color(255, 80, 0, 255), 0.56)
--
killicon.Add("scw_flamethrower", "effects/killicons/fire", Color(255, 80, 0, 255)) -- Color(255, 80, 0, 255)
killicon.AddFont("scaw_mp5", "CSD", "x", Color(255, 80, 0, 255), 0.52)
killicon.AddFont("scaw_mp5_clean", "CSD", "x", Color(255, 80, 0, 255), 0.52)
killicon.AddFont("scaw_mp5sd", "CSD", "x", Color(255, 80, 0, 255), 0.52)
killicon.AddFont("scaw_mp5sd_clean", "CSD", "x", Color(255, 80, 0, 255), 0.52)
killicon.AddFont("scaw_pistol", "HL2MPTypeDeath", "-", Color(255, 80, 0, 255), 0.52)
killicon.AddFont("scaw_pistol_clean", "HL2MPTypeDeath", "-", Color(255, 80, 0, 255), 0.52)
killicon.AddFont("scw_fastcrowbar", "HL2MPTypeDeath", "6", Color(255, 80, 0, 255), 0.52)
killicon.AddFont("scw_mm_ar2", "HL2MPTypeDeath", "2", Color(255, 80, 0, 255), 0.52)
killicon.AddFont("scw_mm_shotgun", "HL2MPTypeDeath", "0", Color(255, 80, 0, 255), 0.52)
killicon.AddFont("scw_mm_smg1", "HL2MPTypeDeath", "/", Color(255, 80, 0, 255), 0.52)
killicon.AddFont("scw_mp5sd", "CSD", "x", Color(255, 80, 0, 255), 0.52)
killicon.AddFont("scw_scar20", "CSD", "i", Color(255, 80, 0, 255), 0.52)

_NetMessage("scaw_mp5")
_NetMessage("scaw_mp5_clean")
_NetMessage("scaw_mp5sd")
_NetMessage("scaw_mp5sd_clean")
_NetMessage("scaw_pistol")
_NetMessage("scaw_pistol_clean")
