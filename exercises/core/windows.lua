return {
  {
    id = "win-vsplit",
    title = "Create a vertical split with <C-w>v",
    description = "Split the current window vertically using <C-w>v.",
    stage = "native",
    topic = "windows",
    kind = "focused",
    difficulty = 1,
    skills = { "windows" },
    hints = {
      "Window commands start with Ctrl-w.",
      "Press <C-w>v to open a vertical split.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "split me vertically" },
      cursor = { 1, 0 },
      mode = "n",
      isolated_tab = true,
    },
    target_state = {
      lines = { "split me vertically" },
      window_count = 2,
      mode = "n",
    },
    expected_operations = {
      { kind = "window_op", key = "v" },
    },
  },
  {
    id = "win-navigate-right",
    title = "Move focus to right split with <C-w>l",
    description = "Switch window focus from the left split to the right split using <C-w>l.",
    stage = "native",
    topic = "windows",
    kind = "focused",
    difficulty = 1,
    skills = { "windows" },
    hints = {
      "Press <C-w>l to move to the window on the right.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "left pane" },
      cursor = { 1, 0 },
      mode = "n",
      isolated_tab = true,
      splits = {
        { direction = "vertical", lines = { "right pane" } },
      },
    },
    target_state = {
      lines = { "left pane" },
      window_count = 2,
      active_window_lines = { "right pane" },
      mode = "n",
    },
    expected_operations = {
      { kind = "window_op", key = "l" },
    },
  },
  {
    id = "win-close-split",
    title = "Close active split with <C-w>q",
    description = "Close the currently focused split using <C-w>q.",
    stage = "native",
    topic = "windows",
    kind = "focused",
    difficulty = 1,
    skills = { "windows" },
    hints = {
      "Press <C-w>q to close the active window.",
    },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "close this split" },
      cursor = { 1, 0 },
      mode = "n",
      isolated_tab = true,
      splits = {
        { direction = "vertical", lines = { "keep this split" } },
      },
    },
    target_state = {
      lines = { "keep this split" },
      window_count = 1,
      active_window_lines = { "keep this split" },
      mode = "n",
    },
    expected_operations = {
      { kind = "window_op", key = "q" },
    },
  },
}
