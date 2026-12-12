return {
  {
    id = "combined-move-and-change",
    title = "Move down and replace word",
    description = "Move down with j and replace 'target' with 'fixed' using ciw.",
    stage = "native",
    topic = "combined",
    kind = "combined",
    difficulty = 2,
    skills = { "basic_navigation", "operators", "text_objects" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "alpha beta gamma", "alpha target gamma" },
      cursor = { 1, 6 },
      mode = "n",
    },
    target_state = {
      lines = { "alpha beta gamma", "alpha fixed gamma" },
      mode = "n",
    },
    expected_operations = {
      { kind = "motion", key = "j" },
      { kind = "operator_text_object", operator = "c", text_object = "iw" },
    },
    relevant_keys = {
      { mode = "n", lhs = "j" },
      { mode = "n", lhs = "c" },
    },
  },
}
