local sub_tbl = {
  {
    snd = "SIMPLEST_SUBTITLE_TEST_1",
    subject = "Civil Protection",
    text = "*chuckle*",
    duration = 3,
    range = 512
  },
  {
    snd = "SIMPLEST_SUBTITLE_TEST_2",
    subject = "World",
    subjectcol = Color(25, 25, 255),
    text = "Null",
    duration = 3,
    range = 512
  },
  {
    snd = "SIMPLEST_SUBTITLE_TEST_3",
    subject = "",
    text = "*EXPLOSION*",
    textcol = Color(255, 25, 25),
    closedcaption = true,
    duration = 4,
    range = 512
  },
  {
    snd = "SIMPLEST_SUBTITLE_TEST_4",
    subject = "Style",
    subjectcol = Color(25, 25, 255),
    text = "<clr:255,0,0>This line starts red.<clr:255,255,255><cr><I>Italic <B>and bold</B></I> formatting.",
    duration = 5,
    range = 512
  },
  {
    snd = "SIMPLEST_SUBTITLE_TEST_5",
    subject = "Pendulum",
    subjectcol = Color(25, 255, 25),
    text = "We would go from the emerald verge to the waterfront.",
    textcol = Color(255, 255, 0),
    duration = 5,
    range = 512
  },
  {
    snd = "SIMPLEST_SUBTITLE_TEST_6",
    subject = "Duration override",
    text = "<len:1.5>This caption uses its length tag instead of duration = 5.",
    duration = 5,
    range = 512
  },
  {
    snd = "SIMPLEST_SUBTITLE_TEST_7",
    subject = "Explicit chain",
    text = "The next caption starts two seconds after this one.",
    chain = "SIMPLEST_SUBTITLE_TEST_8",
    chain_delay = 2,
    duration = 5,
    range = 512
  },
  {
    snd = "SIMPLEST_SUBTITLE_TEST_8",
    subject = "Explicit chain",
    text = "This is the chained caption.",
    duration = 3,
    range = 512
  },
  {
    snd = "SIMPLEST_SUBTITLE_TEST_9",
    subject = "Timed segments",
    text = "<clr:74,116,146><len:1.5>First segment.<delay:2><clr:255,176,0><len:1>Second segment.<delay:4><playerclr:255,176,0:255,255,255>Final segment.",
    duration = 7,
    range = 512
  },
  {
    snd = "SIMPLEST_SUBTITLE_TEST_10",
    subject = "Repeat limit",
    text = "<norepeat:5>This subtitle cannot repeat for five seconds.",
    duration = 3,
    range = 512
  }
}

table.insert(Subtitles_Table, sub_tbl)
