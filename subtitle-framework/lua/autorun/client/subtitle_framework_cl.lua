if file.Exists("autorun/subtitles.lua", "LUA") then return end -- already have original

---@class SimplestSubtitle
---@field snd string
---@field subject string?
---@field subjectcol Color?
---@field text string
---@field textcol Color?
---@field closedcaption boolean?
---@field chain string?
---@field chain_delay number?
---@field duration number?
---@field range number?
---@field norepeat number?
---@field last_caption_time number?

--

local DUPLICATE_WINDOW = 0.25 -- Merges one sound reported through multiple emit paths.
local DEFAULT_DURATION = 3
---@type table<SimplestSubtitle, number>
local last_sub_time = {}
---@type table<string, SimplestSubtitle>
local snd_to_sub = {}

Subtitles_Table = Subtitles_Table or {}

---Returns a phrase lookup result without replacing literal caption text.
---@param text string
---@return string
local function GetSubtitlePhrase(text)
  if text:sub(1, 1) ~= "#" then return text end
  local phrase = language.GetPhrase(text:sub(2))
  if phrase == text:sub(2) then return text:sub(2) end
  return phrase
end

---Checks subtitle timing and duplicate suppression without displaying it.
---@param sub SimplestSubtitle
---@param now number
---@return boolean
local function ShouldDisplaySubtitle(sub, now)
  local caption_time = sub.last_caption_time
  if caption_time and sub.norepeat and now - caption_time < sub.norepeat then return false end
  local last_time = last_sub_time[sub]
  if last_time and now - last_time < DUPLICATE_WINDOW then return false end
  last_sub_time[sub] = now
  sub.last_caption_time = now
  return true
end

---Formats a localized phrase for the caption renderer.
---@param text string
---@param col Color
---@param prefix string?
---@param suffix string?
---@return string
local function FormatPhrase(text, col, prefix, suffix)
  local phrase = GetSubtitlePhrase(text):gsub("\r", ""):gsub("\n", "<cr>")
  return string.format("<clr:%d,%d,%d>%s%s%s", col.r, col.g, col.b, prefix or "", phrase, suffix or "")
end

---Splits a raw Source caption into timed phrases while preserving inline formatting.
---@param text string
---@param default_duration number?
---@return table<table>
local function ParseCaptionSegments(text, default_duration)
  local segments = {}
  local cursor = 1
  local start_delay = 0
  for phrase, delay, finish in text:gmatch("(.-)<delay:([%d%.]+)>()") do
    local clean_phrase, duration, norepeat = ParseCaptionDirectives(phrase, default_duration)
    if string.Trim(clean_phrase) ~= "" then
      segments[#segments + 1] = { delay = tonumber(delay), duration = duration, norepeat = norepeat, text = clean_phrase }
    end
    start_delay = tonumber(delay) or start_delay
    cursor = finish
  end

  local final_phrase, duration, norepeat = ParseCaptionDirectives(text:sub(cursor), default_duration)
  if string.Trim(final_phrase) ~= "" then
    segments[#segments + 1] = { delay = start_delay, duration = duration, norepeat = norepeat, text = final_phrase }
  end
  return segments
end

---Displays the built-in subtitle samples and exercises duplicate suppression.
local function TestSubtitles()
  table.Empty(last_sub_time)
  local norepeat_sub = GetSimplestSubtitle("SIMPLEST_SUBTITLE_TEST_10", "")
  if norepeat_sub then norepeat_sub.last_caption_time = nil end

  chat.AddText("[Subtitle Framework] Subtitle Test is started.")
  assert(CallSimplestSubtitle("SIMPLEST_SUBTITLE_TEST_1", "", LocalPlayer()), "Subtitle test data was not loaded")
  assert(not CallSimplestSubtitle("SIMPLEST_SUBTITLE_TEST_1", "", LocalPlayer()), "Duplicate subtitle was displayed")

  timer.Simple(3.1, function()
    CallSimplestSubtitle("SIMPLEST_SUBTITLE_TEST_2", "", LocalPlayer())
  end)

  timer.Simple(6.2, function()
    CallSimplestSubtitle("SIMPLEST_SUBTITLE_TEST_3", "", LocalPlayer())
  end)

  timer.Simple(10.3, function()
    CallSimplestSubtitle("SIMPLEST_SUBTITLE_TEST_4", "", LocalPlayer())
  end)

  timer.Simple(15.4, function()
    CallSimplestSubtitle("SIMPLEST_SUBTITLE_TEST_5", "", LocalPlayer())
  end)

  timer.Simple(20.5, function()
    CallSimplestSubtitle("SIMPLEST_SUBTITLE_TEST_6", "", LocalPlayer())
  end)

  timer.Simple(22.1, function()
    CallSimplestSubtitle("SIMPLEST_SUBTITLE_TEST_7", "", LocalPlayer())
  end)

  timer.Simple(27.2, function()
    CallSimplestSubtitle("SIMPLEST_SUBTITLE_TEST_9", "", LocalPlayer())
  end)

  timer.Simple(40.5, function()
    assert(CallSimplestSubtitle("SIMPLEST_SUBTITLE_TEST_10", "", LocalPlayer()), "norepeat test subtitle was not displayed")
  end)

  timer.Simple(42, function()
    assert(not CallSimplestSubtitle("SIMPLEST_SUBTITLE_TEST_10", "", LocalPlayer()), "norepeat directive was ignored")
  end)

  timer.Simple(43, function()
    chat.AddText("[Subtitle Framework] Subtitle Test is complete.")
  end)
end

---Translates literal spans while keeping Source caption tags intact.
---@param text string
---@return string
local function TranslateCaption(text)
  return (text:gsub("([^<]*)(<[^>]*>|$)", function(literal, tag)
    if literal == "" then return tag end
    local phrase = literal:gsub("([^#]*)#([^#]*)", function(before, key)
      return before .. GetSubtitlePhrase("#" .. key)
    end)
    return phrase .. tag
  end))
end

---Displays the subtitle registered for a sound.
---@param script string?
---@param path string?
---@param ent Entity?
---@return boolean displayed
function CallSimplestSubtitle(script, path, ent)
  local sub = GetSimplestSubtitle(script or "", path or "")
  if not sub then return false end

  if sub.range and ent and IsValid(ent) and LocalPlayer():GetPos():DistToSqr(ent:GetPos()) > sub.range * sub.range then
    return false
  end

  if not ShouldDisplaySubtitle(sub, SysTime()) then return false end

  local is_self = IsValid(ent) and ent == LocalPlayer()
  local text, duration = ParseCaptionDirectives(sub.text, sub.duration, is_self)
  gui.AddCaption(text, duration, is_self)

  if sub.chain and sub.chain ~= "" and sub.duration then
    local next_sub = sub.chain
    -- Displays a chained subtitle after the current one finishes.
    timer.Simple(sub.chain_delay or duration, function()
      CallSimplestSubtitle(next_sub, "", ent)
    end)
  end
  return true
end

---Returns the subtitle registered for a sound script or file path.
---@param script string?
---@param path string?
---@return SimplestSubtitle?
function GetSimplestSubtitle(script, path)
  return snd_to_sub[script or ""] or snd_to_sub[path or ""]
end

---Removes Source caption directives and extracts their display timing.
---@param text string
---@param default_duration number?
---@param is_self boolean?
---@return string caption
---@return number duration
---@return number? norepeat
function ParseCaptionDirectives(text, default_duration, is_self)
  local duration = default_duration or DEFAULT_DURATION
  local norepeat
  text = text:gsub("<len:([%d%.]+)>", function(value)
    duration = tonumber(value) or duration
    return ""
  end)
  text = text:gsub("<norepeat:([%d%.]+)>", function(value)
    norepeat = tonumber(value)
    return ""
  end)
  text = text:gsub("<delay:[%d%.]+>", "")
  if is_self ~= nil then
    text = text:gsub("<playerclr:([%d]+),%s*([%d]+),%s*([%d]+):([%d]+),%s*([%d]+),%s*([%d]+)>", function(r1, g1, b1, r2, g2, b2)
      return string.format("<clr:%d,%d,%d>", tonumber(is_self and r1 or r2), tonumber(is_self and g1 or g2), tonumber(is_self and b1 or b2))
    end)
  end
  text = text:gsub("<clr:([%d]+),%s*([%d]+),%s*([%d]+)>", function(r, g, b)
    return string.format("<clr:%d,%d,%d>", tonumber(r), tonumber(g), tonumber(b))
  end)
  text = text:gsub("<[/]?([iIbB])>", function(tag)
    return string.format("<%s>", tag:upper())
  end)
  text = text:gsub("(<clr:[^>]+>)(<cr>)", "%2%1")
  return text, duration, norepeat
end

---Registers a subtitle for a sound script and its resolved file paths.
---@param snd string
---@param text string
---@param duration number?
---@param range number?
---@param chain string?
---@param chain_delay number?
---@param norepeat number?
function RegisterSimplestSubtitle(snd, text, duration, range, chain, chain_delay, norepeat)
  local sub = { chain = chain, chain_delay = chain_delay, duration = duration, norepeat = norepeat, range = range, text = text }
  snd_to_sub[snd] = sub

  local props = sound.GetProperties(snd)
  if not props then return end

  local snd_paths = props.sound
  if type(snd_paths) == "table" then
    for _, path in ipairs(snd_paths) do
      snd_to_sub[path] = sub
    end
  elseif type(snd_paths) == "string" then
    snd_to_sub[snd_paths] = sub
  end
end

---Reloads every legacy subtitle definition.
local function LoadSubtitles()
  table.Empty(last_sub_time)
  table.Empty(Subtitles_Table)
  table.Empty(snd_to_sub)

  hook.Run("SimplestSubtitles_PreRegister", snd_to_sub)

  for _, file_name in ipairs(file.Find("subtitles/*.lua", "LUA")) do
    local chunk = CompileFile("subtitles/" .. file_name)
    if chunk then ProtectedCall(chunk) end
  end

  for _, sub_group in pairs(Subtitles_Table) do
    for _, sub_data in pairs(sub_group) do
      if sub_data.snd and sub_data.text then
        local segments = ParseCaptionSegments(sub_data.text, sub_data.duration)
        local chain_base = sub_data.snd

        for index, segment in ipairs(segments) do
          local snd = index == 1 and chain_base or chain_base .. "__chain" .. index
          local chain = index < #segments and (chain_base .. "__chain" .. index + 1) or nil
          local caption = sub_data.closedcaption and "<sfx>" or ""
          local col = sub_data.textcol or color_white
          local phrase = TranslateCaption(segment.text):gsub("\r", ""):gsub("\n", "<cr>")
          if sub_data.subject and sub_data.subject ~= "" then
            caption = caption .. FormatPhrase(sub_data.subject, sub_data.subjectcol or color_white, "[", "]") .. " "
          end
          caption = caption .. string.format("<clr:%d,%d,%d>%s", col.r, col.g, col.b, phrase)
          local chain_delay = chain and segment.delay or sub_data.chain_delay
          RegisterSimplestSubtitle(snd, caption, segment.duration, sub_data.range, chain or sub_data.chain, chain_delay, segment.norepeat)
        end
      end
    end
  end

  hook.Run("SimplestSubtitles_PostRegister", snd_to_sub)
  table.Empty(Subtitles_Table) -- do not pollute memory after parsing legacy table
  SIMPLEST_SUBTITLES_INITIALIZED = true
end

---@param data EmitSoundInfo
hook.Add("EntityEmitSound", "SIMPLEST_SUBTITLE_EMIT", function(data)
  CallSimplestSubtitle(data.OriginalSoundName, data.SoundName, data.Entity)
end)

hook.Add("InitPostEntity", "SIMPLEST_SUBTITLES_REGISTER", LoadSubtitles)

---Receives sounds that only emitted on the server.
net.Receive("SIMPLEST_SUBTITLE_SOUND", function()
  CallSimplestSubtitle(net.ReadString(), net.ReadString(), net.ReadEntity())
end)

concommand.Add("subtitles_reload", LoadSubtitles)
concommand.Add("subtitles_test", TestSubtitles)

if SIMPLEST_SUBTITLES_INITIALIZED then LoadSubtitles() end
