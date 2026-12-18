-- Some ConVar doesn't applied with CFG files

hook.Add("InitPostEntity", "PR_FixInitConVar", function()
  -- Engine ConVar cannot be written with `ConVar` object...
  RunConsoleCommand("hl2_episodic", "1")
end)
