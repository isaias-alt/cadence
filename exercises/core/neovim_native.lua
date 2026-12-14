return {
  {
    id = "native-fold-close-zc",
    title = "Close fold under cursor with zc",
    description = "Close the indented function body fold on line 2 using zc.",
    stage = "native",
    topic = "neovim-native",
    kind = "focused",
    difficulty = 2,
    skills = { "folds" },
    hints = {
      "Use a z-prefix fold command.",
      "Press zc to close the fold at the cursor.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = {
        "function demo()",
        "  local a = 1",
        "  local b = 2",
        "  return a + b",
        "end",
      },
      cursor = { 2, 2 },
      mode = "n",
      buffer_options = {
        shiftwidth = 2,
      },
      window_options = {
        foldenable = true,
        foldmethod = "indent",
        foldlevel = 99,
      },
    },
    target_state = {
      lines = {
        "function demo()",
        "  local a = 1",
        "  local b = 2",
        "  return a + b",
        "end",
      },
      fold_closed_at = 2,
      mode = "n",
    },
    expected_operations = {
      { kind = "fold_op", key = "zc" },
    },
    relevant_keys = {
      { mode = "n", lhs = "z" },
    },
  },
  {
    id = "native-fold-open-zo",
    title = "Open fold under cursor with zo",
    description = "Open the closed fold on line 2 using zo.",
    stage = "native",
    topic = "neovim-native",
    kind = "focused",
    difficulty = 2,
    skills = { "folds" },
    hints = {
      "Press zo to open the fold under the cursor.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = {
        "function demo()",
        "  local a = 1",
        "  local b = 2",
        "  return a + b",
        "end",
      },
      cursor = { 2, 0 },
      mode = "n",
      buffer_options = {
        shiftwidth = 2,
      },
      window_options = {
        foldenable = true,
        foldmethod = "indent",
        foldlevel = 0,
      },
    },
    target_state = {
      lines = {
        "function demo()",
        "  local a = 1",
        "  local b = 2",
        "  return a + b",
        "end",
      },
      fold_open_at = 2,
      mode = "n",
    },
    expected_operations = {
      { kind = "fold_op", key = "zo" },
    },
    relevant_keys = {
      { mode = "n", lhs = "z" },
    },
  },
  {
    id = "native-quickfix-cnext",
    title = "Jump to next quickfix entry with :cnext",
    description = "Move to the second quickfix location on line 3 using :cnext.",
    stage = "native",
    topic = "neovim-native",
    kind = "focused",
    difficulty = 2,
    skills = { "quickfix", "ex_commands" },
    hints = {
      "Use the native quickfix navigation command :cnext (or :cn).",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "first match", "middle line", "second match" },
      cursor = { 1, 0 },
      mode = "n",
      quickfix = {
        { lnum = 1, col = 1, text = "first issue" },
        { lnum = 3, col = 1, text = "second issue" },
      },
    },
    target_state = {
      lines = { "first match", "middle line", "second match" },
      cursor = { 3, 0 },
      mode = "n",
    },
    expected_operations = {
      { kind = "ex_command", pattern = "^cn" },
    },
  },
  {
    id = "native-loclist-lnext",
    title = "Jump to next location list entry with :lnext",
    description = "Move to the second window-local location entry on line 3 using :lnext (or :lne).",
    stage = "native",
    topic = "neovim-native",
    kind = "focused",
    difficulty = 2,
    skills = { "loclist", "ex_commands" },
    hints = {
      "Location lists are window-local counterparts to quickfix.",
      "Run :lnext (or :lne). Note: :ln is :lnoremap, not :lnext.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "first loc match", "middle line", "second loc match" },
      cursor = { 1, 0 },
      mode = "n",
      loclist = {
        { lnum = 1, col = 1, text = "first warning" },
        { lnum = 3, col = 1, text = "second warning" },
      },
    },
    target_state = {
      lines = { "first loc match", "middle line", "second loc match" },
      cursor = { 3, 0 },
      mode = "n",
    },
    expected_operations = {
      { kind = "ex_command", pattern = "^lne" },
    },
  },
  {
    id = "native-loclist-lprev",
    title = "Jump to previous location list entry with :lprev",
    description = "Move back from line 3 to the first location entry on line 1 using :lprev (or :lp).",
    stage = "native",
    topic = "neovim-native",
    kind = "focused",
    difficulty = 2,
    skills = { "loclist", "ex_commands" },
    hints = {
      "Use :lprev (or :lp / :lN) to step backward in the location list.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "first loc match", "middle line", "second loc match" },
      cursor = { 3, 0 },
      mode = "n",
      loclist = {
        { lnum = 1, col = 1, text = "first warning" },
        { lnum = 3, col = 1, text = "second warning" },
      },
      loclist_idx = 2,
    },
    target_state = {
      lines = { "first loc match", "middle line", "second loc match" },
      cursor = { 1, 0 },
      mode = "n",
    },
    expected_operations = {
      { kind = "ex_command", pattern = "^l[pN]" },
    },
  },
}
