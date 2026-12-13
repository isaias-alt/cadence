return {
  {
    id = "ex-sort-lines",
    title = "Sort buffer lines with :sort",
    description = "Sort all lines alphabetically using :sort.",
    stage = "native",
    topic = "ex-commands",
    kind = "focused",
    difficulty = 1,
    skills = { "ex_commands" },
    hints = {
      "Use the native :sort Ex command.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "cherry", "apple", "banana" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "apple", "banana", "cherry" },
      mode = "n",
    },
    expected_operations = {
      { kind = "ex_command", pattern = "^%%?sort" },
    },
  },
  {
    id = "ex-global-delete",
    title = "Delete matching lines with :g",
    description = "Delete every line containing 'DEBUG' using :g/DEBUG/d.",
    stage = "native",
    topic = "ex-commands",
    kind = "applied",
    difficulty = 2,
    skills = { "ex_commands" },
    hints = {
      "Use the :global command with a pattern and the delete action.",
      "Run :g/DEBUG/d.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "keep 1", "DEBUG drop", "keep 2", "DEBUG drop 2" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "keep 1", "keep 2" },
      mode = "n",
    },
    expected_operations = {
      { kind = "ex_command", pattern = "^g/DEBUG/d" },
    },
  },
  {
    id = "ex-join-range",
    title = "Join a range of lines with :join",
    description = "Join lines 1 and 2 using :1,2join.",
    stage = "native",
    topic = "ex-commands",
    kind = "focused",
    difficulty = 2,
    skills = { "ex_commands" },
    hints = {
      "Prefix the :join command with a line range.",
      "Run :1,2join.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "hello", "world", "done" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "hello world", "done" },
      mode = "n",
    },
    expected_operations = {
      { kind = "ex_command", pattern = "^1,2j" },
    },
  },
  {
    id = "ex-normal-append",
    title = "Run Normal command over range with :normal",
    description = "Append ';' to all three lines using :1,3norm! A; (or :%norm! A;).",
    stage = "native",
    topic = "ex-commands",
    kind = "applied",
    difficulty = 3,
    skills = { "ex_commands" },
    hints = {
      "Use :normal over the line range 1,3 or %.",
      "Run :1,3norm! A;.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "local a = 1", "local b = 2", "local c = 3" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "local a = 1;", "local b = 2;", "local c = 3;" },
      mode = "n",
    },
    expected_operations = {
      { kind = "ex_command", pattern = "norm" },
    },
  },
  {
    id = "ex-move-line",
    title = "Move a line with :move",
    description = "Move line 1 below line 3 using :1m3 (or :1move 3).",
    stage = "native",
    topic = "ex-commands",
    kind = "focused",
    difficulty = 2,
    skills = { "ex_commands" },
    hints = {
      "Use :move (short form :m) with a source line and destination line.",
      "Run :1m3.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "third", "first", "second" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "first", "second", "third" },
      mode = "n",
    },
    expected_operations = {
      { kind = "ex_command", pattern = "^1m" },
    },
  },
  {
    id = "ex-copy-line",
    title = "Duplicate a line below with :t / :copy",
    description = "Copy line 1 below line 2 using :1t2 (or :1copy 2).",
    stage = "native",
    topic = "ex-commands",
    kind = "focused",
    difficulty = 2,
    skills = { "ex_commands" },
    hints = {
      "Use :t (alias for :copy) with source line 1 and destination 2.",
      "Run :1t2.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "header", "body" },
      cursor = { 1, 0 },
      mode = "n",
    },
    target_state = {
      lines = { "header", "body", "header" },
      mode = "n",
    },
    expected_operations = {
      { kind = "ex_command", pattern = "^1[tc]" },
    },
  },
}
