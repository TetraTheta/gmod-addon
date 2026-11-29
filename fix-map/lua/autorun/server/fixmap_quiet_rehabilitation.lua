--[[
Mod: Quiet Rehabilitation
]]

local ChapterTitle = {
  qr_mutual_place01 = "MUTUAL PLACE",
  qr_quiet_rehabilitation01 = "ROGUE",
  qr_underground01 = "RESTRICTION ZONE",
  qr_reinforcement01 = "''HOLD FOR REINFORCEMENTS''"
}

function CreateChapterTitle(text)
  local gt = ents.Create("game_text")
  if not IsValid(gt) then print("ERROR: Failed to create ChapterTitle game_text") end
  gt:SetPos(vector_origin)
  gt:SetKeyValue("spawnflags", "1")
  gt:SetKeyValue("message", text)
  gt:SetKeyValue("x", "-1")
  gt:SetKeyValue("y", "0.58")
  gt:SetKeyValue("effect", "2")
  gt:SetKeyValue("color", "100 100 100 255")
  gt:SetKeyValue("color2", "240 110 0 255")
  gt:SetKeyValue("fadein", "0.01")
  gt:SetKeyValue("fadeout", "1.5")
  gt:SetKeyValue("holdtime", "3.5")
  gt:SetKeyValue("fxtime", "0.25")
  gt:SetKeyValue("channel", "1")
  gt:Spawn()
  gt:Activate()
  print("INFO: ChapterTitle game_text created")
  timer.Simple(1, function()
    if not IsValid(gt) then print("ERROR: ChapterTitle game_text is not available") end
    gt:Fire("Display")
  end)
  timer.Simple(10, function()
    if IsValid(gt) then SafeRemoveEntity(gt) end
  end)
  return gt
end

hook.Add("EntityKeyValue", "FixMap_QuietRehabilitation_EntityKeyValue", function(ent, key, value)
  if not IsValid(ent) or ent:EntIndex() ~= 0 or key:lower() ~= "chaptertitle" then return end
  if not ChapterTitle[game.GetMap()] then return end
  return ""
end)

hook.Add("InitPostEntity", "FixMap_QuietRehabilitation_InitPostEntity", function()
  if not SERVER then return end
  local c = game.GetMap()
  local t = ChapterTitle[c]
  if not t then return end
  CreateChapterTitle(t)
end)
