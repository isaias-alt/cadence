return {
  {
    id = "visual-delete-word",
    title = "Select word in Visual mode and delete",
    description = "Select 'beta' with viw and delete it with d.",
    stage = "native",
    topic = "visual-editing",
    kind = "focused",
    difficulty = 2,
    skills = { "visual_editing", "text_objects" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "alpha beta gamma" },
      cursor = { 1, 6 },
      mode = "n",
    },
    target_state = {
      lines = { "alpha  gamma" },
      mode = "n",
    },
    expected_operations = {
      { kind = "visual_operator", operator = "d", text_object = "iw", visual_mode = "v" },
    },
    relevant_keys = {
      { mode = "n", lhs = "v" },
    },
  },
  {
    id = "visual-line-delete",
    title = "Delete line using Visual Line mode",
    description = "Select the current line with V and delete it with d.",
    stage = "native",
    topic = "visual-editing",
    kind = "focused",
    difficulty = 1,
    skills = { "visual_editing" },
    evaluation_mode = "skill",
    initial_state = {
      lines = { "keep one", "drop two", "keep three" },
      cursor = { 2, 3 },
      mode = "n",
    },
    target_state = {
      lines = { "keep one", "keep three" },
      mode = "n",
    },
    expected_operations = {
      { kind = "visual_operator", operator = "d", visual_mode = "V" },
    },
    relevant_keys = {
      { mode = "n", lhs = "V" },
    },
  },
}
