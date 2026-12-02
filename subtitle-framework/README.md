# Subtitle Framework

Subtitle Framework displays on-screen captions when sounds play in Garry's Mod. You can use it to add dialogue, identify a speaker, show sound effects, and display a long line as timed caption segments.

## Add a subtitle file

Create a Lua file under `lua/subtitles/`, for example `lua/subtitles/my_map.lua`. Put your subtitle entries in a table and add that table to `Subtitles_Table`:

```lua
local subtitles = {
  {
    snd = "npc_citizen.voices",
    text = "Welcome to the station.",
    subject = "Citizen",
    duration = 4,
    range = 1200
  }
}

table.insert(Subtitles_Table, subtitles)
```

Use the sound's script name for `snd` when possible. The framework also associates a subtitle with the sound file paths declared by that sound script. Files in `lua/subtitles/` are loaded when the client initializes; after changing a file in-game, run `subtitles_reload` in the console to reload the subtitle tables.

The framework also supports `subtitles_test`, which plays its built-in sample entries.

## Subtitle fields

Each entry is a table with the following fields:

| Field | Required | Meaning |
| --- | --- | --- |
| `snd` | Yes | Sound script name that triggers the subtitle. |
| `text` | Yes | Caption text. It can be literal text or a phrase registered with Garry's Mod's language system. Source caption tags can be included here. |
| `duration` | No | How many seconds the caption stays visible. Defaults to 3 seconds. A `<len:...>` tag in `text` takes precedence. |
| `range` | No | Maximum distance, in Source units, from the local player to the sound-emitting entity. Sounds beyond this distance do not show the subtitle. If omitted, no distance check is applied. |
| `subject` | No | Speaker label shown before the caption, in square brackets. For example, `subject = "Citizen"` displays `[Citizen]`. |
| `subjectcol` | No | `Color(r, g, b)` used for the speaker label. Defaults to white. |
| `textcol` | No | `Color(r, g, b)` used for the caption text. Defaults to white. An inline `<clr:...>` tag can set a color within the text. |
| `closedcaption` | No | Set to `true` to mark the caption as a sound effect by adding Source's `<sfx>` marker. |
| `chain` | No | Sound key of another subtitle to show after this one. |
| `chain_delay` | No | Seconds from the start of this caption until the chained subtitle starts. Defaults to this caption's effective duration. |

For example, `text = "<len:3>Wait here."` with `duration = 5` displays for **3 seconds**. The `<len:3>` instruction is removed before display. If there is no `<len>` tag, `duration` is used; if neither is supplied, the caption lasts 3 seconds.

`range` is checked only when the sound event provides a valid emitting entity. If there is no entity to measure, the range check cannot reject the caption.

## Caption instructions

Instructions go inside the `text` string. Timing and repeat instructions are interpreted by the framework; visual formatting tags are passed to Garry's Mod's caption renderer.

| Instruction | Effect |
| --- | --- |
| `<len:SECONDS>` | Sets the display duration for the current caption segment and is removed from the displayed text. It overrides the entry's `duration`. When a segment contains more than one `<len>` tag, the last one sets its duration. |
| `<delay:SECONDS>` | Ends the current segment and starts the following segment after the given number of seconds. The tag is not displayed. Each segment becomes part of an automatic chain. |
| `<norepeat:SECONDS>` | Suppresses the same subtitle from playing again for the given number of seconds. It does not change caption duration. |
| `<clr:R,G,B>` | Sets the text color at that point in the caption. Each channel is from 0 to 255. |
| `<playerclr:PLAYER_R,PLAYER_G,PLAYER_B:OTHER_R,OTHER_G,OTHER_B>` | Uses the first color when the sound is emitted by the local player, and the second color for other emitters. |
| `<I>` / `</I>` | Starts or ends italic text. |
| `<B>` / `</B>` | Starts or ends bold text. |
| `<cr>` | Starts a new caption line. |
| `<sfx>` | Marks text as a sound-effect caption. You can use `closedcaption = true` instead. |

RGB examples: `<clr:74,116,146>` and `<playerclr:255,176,0:255,255,255>`.

### Timed multi-part captions

Put `<delay:...>` between phrases to make them appear in sequence. Each phrase can have its own `<len:...>`, color, and other instructions:

```lua
{
  snd = "prison.sradio_coast_bunker1",
  text = "<clr:74,116,146><I><len:5>Hardpoint Nomad, reactivate perimeter restrictors and report."
      .. "<delay:6.5><clr:74,116,146><I><len:5>Hardpoint Nomad, reactivate your perimeter restrictors and report."
      .. "<delay:13><clr:74,116,146><I><len:4.5>Nomad, get those restrictors back on line, your sector shows active biotics.",
  duration = 3,
  range = 9999
}
```

The first phrase appears immediately and stays for 5 seconds. The second starts 6.5 seconds after the first starts and stays for 5 seconds. The third starts 13 seconds after the second starts and stays for 4.5 seconds. Each `<len>` overrides `duration` for its own phrase. A `<delay>` value is measured from the start of the preceding phrase, not added to the preceding delay.

You can also define a chain explicitly with `chain` and `chain_delay`:

```lua
local subtitles = {
  {
    snd = "radio.message.start",
    text = "Stand by.",
    duration = 2,
    chain = "radio.message.end",
    chain_delay = 3
  },
  {
    snd = "radio.message.end",
    text = "The channel is clear.",
    duration = 3
  }
}

table.insert(Subtitles_Table, subtitles)
```

The second entry starts 3 seconds after the first starts. If `chain_delay` is omitted, it starts after the first entry's effective duration. The next sound key must also be registered as a subtitle.

## Localized text

The framework only passes text prefixed with `#` through Garry's Mod's phrase lookup. Text without that prefix is shown literally, even when a matching language phrase exists. The prefix is removed before the lookup. This lets you distinguish literal captions from language phrase keys:

```lua
{
  snd = "npc_citizen.voices",
  text = "#my_map.citizen_greeting",
  subject = "#my_map.citizen_name"
}
```

For caption text, each `#`-prefixed phrase is looked up separately while inline caption tags stay in place. If a translated phrase needs formatting, include the tags in the language properties value, for example `Portal=<I>포털</I>` and use `text = "#Portal"`.

## Notes

- `duration`, `<len>`, `<delay>`, and `<norepeat>` are measured in seconds.
- Inline `<clr>` instructions can change color within a caption; `textcol` provides the initial color for the entry.
- `<delay>` automatically creates chained entries when the subtitle file is loaded. Do not add manual `chain` entries for those same phrases.
- Subtitle display depends on Garry's Mod's caption renderer and sound event data. Check the result in-game for your specific addon and sounds.
