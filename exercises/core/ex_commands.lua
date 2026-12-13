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
}
