local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local evidence = require("cadence.evaluation.evidence")

describe("evaluation.evidence", function()
  it("attributes native dw with high confidence", function()
    local summary = evidence.analyze({
      { kind = "on_key", key = "d", typed = "d", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "n", to = "no", operator = "d", in_exercise_buf = true },
      { kind = "on_key", key = "w", typed = "w", typed_empty = false, mode = "no", exec = "", in_exercise_buf = true },
      { kind = "text_yank", operator = "d", regname = "", regtype = "v", visual = false, in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 2, start_row = 0, start_col = 0, old_end_row = 0, old_end_col = 6, new_end_row = 0, new_end_col = 0 },
      { kind = "mode_changed", from = "no", to = "n", operator = "d", in_exercise_buf = true },
    }, {})

    assert.equal(summary.confidence, "high")
    assert.equal(#summary.operations, 1)
    assert.equal(summary.operations[1].kind, "operator_motion")
    assert.equal(summary.operations[1].operator, "d")
    assert.equal(summary.operations[1].motion, "w")
    assert.equal(summary.operations[1].certainty, "direct")
  end)

  it("attributes ciw as operator_text_object with high confidence", function()
    local summary = evidence.analyze({
      { kind = "on_key", key = "c", typed = "c", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "n", to = "no", operator = "c", in_exercise_buf = true },
      { kind = "on_key", key = "i", typed = "i", typed_empty = false, mode = "no", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "w", typed = "w", typed_empty = false, mode = "no", exec = "", in_exercise_buf = true },
      { kind = "text_yank", operator = "c", regname = "", regtype = "v", visual = false, in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 4, start_row = 0, start_col = 6, old_end_row = 0, old_end_col = 4, new_end_row = 0, new_end_col = 0 },
      { kind = "mode_changed", from = "no", to = "i", operator = "c", in_exercise_buf = true },
      { kind = "on_key", key = "x", typed = "x", typed_empty = false, mode = "i", exec = "", in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 5, start_row = 0, start_col = 6, old_end_row = 0, old_end_col = 0, new_end_row = 0, new_end_col = 1 },
      { kind = "on_key", key = "<Esc>", typed = "<Esc>", typed_empty = false, mode = "i", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "i", to = "n", operator = "c", in_exercise_buf = true },
    }, {})

    assert.equal(summary.confidence, "high")
    assert.equal(summary.operations[1].kind, "operator_text_object")
    assert.equal(summary.operations[1].operator, "c")
    assert.equal(summary.operations[1].text_object, "iw")
  end)

  it("attributes black-hole delete as inferred and degrades confidence to medium", function()
    local summary = evidence.analyze({
      { kind = "on_key", key = '"', typed = '"', typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "_", typed = "_", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "d", typed = "d", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "n", to = "no", operator = "d", in_exercise_buf = true },
      { kind = "on_key", key = "w", typed = "w", typed_empty = false, mode = "no", exec = "", in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 9, start_row = 0, start_col = 0, old_end_row = 0, old_end_col = 6, new_end_row = 0, new_end_col = 0 },
      { kind = "mode_changed", from = "no", to = "n", operator = "d", in_exercise_buf = true },
    }, {})

    assert.equal(summary.confidence, "medium")
    assert.equal(summary.operations[1].kind, "operator_motion")
    assert.equal(summary.operations[1].certainty, "inferred")
  end)

  it("drops confidence to low on opaque Lua callback affecting buffer", function()
    local summary = evidence.analyze({
      { kind = "on_key", key = "<t_<fd>g>", typed = ",x", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 3, start_row = 0, start_col = 0, old_end_row = 1, old_end_col = 0, new_end_row = 1, new_end_col = 0 },
    }, {})

    assert.equal(summary.confidence, "low")
    assert.equal(summary.stats.opaque_callbacks, 1)
    assert.equal(summary.operations[1].kind, "opaque_callback")
    assert.equal(summary.operations[1].certainty, "opaque")
  end)

  it("drops confidence to low on unattributed external API buffer mutation", function()
    local summary = evidence.analyze({
      { kind = "buffer_bytes", tick = 7, start_row = 0, start_col = 0, old_end_row = 1, old_end_col = 0, new_end_row = 1, new_end_col = 0 },
    }, {})

    assert.equal(summary.confidence, "low")
    assert.equal(summary.stats.external_mutations, 1)
    assert.equal(summary.operations[1].kind, "external_mutation")
  end)

  it("captures normal motion and ignores aborted operator sequences", function()
    local summary = evidence.analyze({
      { kind = "on_key", key = "d", typed = "d", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "n", to = "no", operator = "d", in_exercise_buf = true },
      { kind = "on_key", key = "<Esc>", typed = "<Esc>", typed_empty = false, mode = "no", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "no", to = "n", operator = "d", in_exercise_buf = true },
      { kind = "on_key", key = "w", typed = "w", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
    }, {})

    assert.equal(summary.confidence, "high")
    assert.equal(#summary.operations, 1)
    assert.equal(summary.operations[1].kind, "motion")
    assert.equal(summary.operations[1].key, "w")
  end)

  it("drops confidence to low when a relevant key is shadowed by an opaque Lua callback", function()
    local summary = evidence.analyze({}, {
      { mode = "n", lhs = "w", kind = "opaque_lua_callback" },
    })

    assert.equal(summary.confidence, "low")
  end)

  it("attributes RHS mapping expansion, dot-repeat, visual operator, and Ex command", function()
    local rhs_summary = evidence.analyze({
      { kind = "on_key", key = "d", typed = ",d", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "n", to = "no", operator = "d", in_exercise_buf = true },
      { kind = "on_key", key = "w", typed = "", typed_empty = true, mode = "no", exec = "", in_exercise_buf = true },
      { kind = "text_yank", operator = "d", regname = "", regtype = "v", visual = false, in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 2, start_row = 0, start_col = 0, old_end_row = 0, old_end_col = 6, new_end_row = 0, new_end_col = 0 },
      { kind = "mode_changed", from = "no", to = "n", operator = "d", in_exercise_buf = true },
    }, {})
    assert.equal(rhs_summary.confidence, "high")
    assert.equal(rhs_summary.operations[1].kind, "operator_motion")
    assert.equal(rhs_summary.operations[1].via_mapping, ",d")

    local dot_summary = evidence.analyze({
      { kind = "on_key", key = ".", typed = ".", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "d", typed = "", typed_empty = true, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "n", to = "no", operator = "d", in_exercise_buf = true },
      { kind = "on_key", key = "w", typed = "", typed_empty = true, mode = "no", exec = "", in_exercise_buf = true },
      { kind = "text_yank", operator = "d", regname = "", regtype = "v", visual = false, in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 3, start_row = 0, start_col = 0, old_end_row = 0, old_end_col = 5, new_end_row = 0, new_end_col = 0 },
      { kind = "mode_changed", from = "no", to = "n", operator = "d", in_exercise_buf = true },
    }, {})
    assert.equal(dot_summary.confidence, "medium")
    assert.equal(dot_summary.operations[1].certainty, "inferred")
    assert.equal(dot_summary.operations[1].via_dot, true)

    local visual_summary = evidence.analyze({
      { kind = "on_key", key = "v", typed = "v", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "n", to = "v", operator = "", in_exercise_buf = true },
      { kind = "on_key", key = "i", typed = "i", typed_empty = false, mode = "v", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "w", typed = "w", typed_empty = false, mode = "v", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "d", typed = "d", typed_empty = false, mode = "v", exec = "", in_exercise_buf = true },
      { kind = "text_yank", operator = "d", regname = "", regtype = "v", visual = true, in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 4, start_row = 0, start_col = 6, old_end_row = 0, old_end_col = 4, new_end_row = 0, new_end_col = 0 },
      { kind = "mode_changed", from = "v", to = "n", operator = "d", in_exercise_buf = true },
    }, {})
    assert.equal(visual_summary.operations[1].kind, "visual_operator")
    assert.equal(visual_summary.operations[1].operator, "d")
    assert.equal(visual_summary.operations[1].text_object, "iw")

    local ex_summary = evidence.analyze({
      { kind = "cmdline_leave", cmdtype = ":", cmdline = "s/beta/BETA/", abort = false, in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 5, in_ex_cmd = true, start_row = 0, start_col = 6, old_end_row = 0, old_end_col = 4, new_end_row = 0, new_end_col = 4 },
      { kind = "buffer_bytes", tick = 6, in_ex_cmd = true, start_row = 1, start_col = 0, old_end_row = 0, old_end_col = 4, new_end_row = 0, new_end_col = 4 },
    }, {})
    assert.equal(ex_summary.confidence, "high")
    assert.equal(ex_summary.stats.external_mutations, 0)
    assert.equal(ex_summary.operations[1].kind, "ex_command")
    assert.equal(ex_summary.operations[1].cmdline, "s/beta/BETA/")
  end)

  it("tracks count-prefixed motions while preserving 0 as line-start motion", function()
    local summary = evidence.analyze({
      { kind = "on_key", key = "3", typed = "3", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "j", typed = "j", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "0", typed = "0", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
    }, {})

    assert.equal(summary.confidence, "high")
    assert.equal(#summary.operations, 2)
    assert.equal(summary.operations[1].kind, "motion")
    assert.equal(summary.operations[1].key, "j")
    assert.equal(summary.operations[1].count, 3)
    assert.equal(summary.operations[2].kind, "motion")
    assert.equal(summary.operations[2].key, "0")
    assert.equal(summary.operations[2].count, nil)
  end)

  it("attributes search, replace_char, named register yank, and paste operations", function()
    local search_summary = evidence.analyze({
      { kind = "cmdline_leave", cmdtype = "/", cmdline = "target", abort = false, in_exercise_buf = true },
    }, {})
    assert.equal(search_summary.operations[1].kind, "search")
    assert.equal(search_summary.operations[1].direction, "/")
    assert.equal(search_summary.operations[1].pattern, "target")

    local replace_summary = evidence.analyze({
      { kind = "on_key", key = "r", typed = "r", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "c", typed = "c", typed_empty = false, mode = "R", exec = "", in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 2, start_row = 0, start_col = 0, old_end_row = 0, old_end_col = 1, new_end_row = 0, new_end_col = 1 },
    }, {})
    assert.equal(replace_summary.operations[1].kind, "replace_char")
    assert.equal(replace_summary.operations[1].char, "c")

    local reg_summary = evidence.analyze({
      { kind = "on_key", key = '"', typed = '"', typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "a", typed = "a", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "y", typed = "y", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "n", to = "no", operator = "y", in_exercise_buf = true },
      { kind = "on_key", key = "i", typed = "i", typed_empty = false, mode = "no", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "w", typed = "w", typed_empty = false, mode = "no", exec = "", in_exercise_buf = true },
      { kind = "text_yank", operator = "y", regname = "a", regtype = "v", visual = false, in_exercise_buf = true },
      { kind = "mode_changed", from = "no", to = "n", operator = "y", in_exercise_buf = true },
      { kind = "on_key", key = '"', typed = '"', typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "a", typed = "a", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "p", typed = "p", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 3, start_row = 1, start_col = 0, old_end_row = 0, old_end_col = 0, new_end_row = 0, new_end_col = 5 },
    }, {})
    assert.equal(#reg_summary.operations, 2)
    assert.equal(reg_summary.operations[1].kind, "operator_text_object")
    assert.equal(reg_summary.operations[1].register, "a")
    assert.equal(reg_summary.operations[2].kind, "register_op")
    assert.equal(reg_summary.operations[2].operator, "p")
    assert.equal(reg_summary.operations[2].register, "a")
  end)

  it("attributes mark_set, mark_jump, and jump list motions", function()
    local summary = evidence.analyze({
      { kind = "on_key", key = "m", typed = "m", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "a", typed = "a", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "G", typed = "G", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "'", typed = "'", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "a", typed = "a", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "<C-o>", typed = "<C-o>", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
    }, {})

    assert.equal(summary.confidence, "high")
    assert.equal(#summary.operations, 4)
    assert.equal(summary.operations[1].kind, "mark_set")
    assert.equal(summary.operations[1].mark, "a")
    assert.equal(summary.operations[2].kind, "motion")
    assert.equal(summary.operations[2].key, "G")
    assert.equal(summary.operations[3].kind, "mark_jump")
    assert.equal(summary.operations[3].style, "'")
    assert.equal(summary.operations[3].mark, "a")
    assert.equal(summary.operations[4].kind, "motion")
    assert.equal(summary.operations[4].key, "<C-O>")
  end)

  it("attributes direct Normal-to-Insert entries without firing on operator-pending changes", function()
    local summary = evidence.analyze({
      { kind = "on_key", key = "A", typed = "A", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "n", to = "i", operator = "", in_exercise_buf = true },
      { kind = "on_key", key = ";", typed = ";", typed_empty = false, mode = "i", exec = "", in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 2, start_row = 0, start_col = 5, old_end_row = 0, old_end_col = 0, new_end_row = 0, new_end_col = 1 },
      { kind = "on_key", key = "<Esc>", typed = "<Esc>", typed_empty = false, mode = "i", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "i", to = "n", operator = "", in_exercise_buf = true },
    }, {})

    assert.equal(summary.confidence, "high")
    assert.equal(#summary.operations, 1)
    assert.equal(summary.operations[1].kind, "insert_entry")
    assert.equal(summary.operations[1].key, "A")
  end)

  it("attributes macro_record and macro_exec from rec and exec flags", function()
    local summary = evidence.analyze({
      { kind = "on_key", key = "q", typed = "q", typed_empty = false, mode = "n", rec = "", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "a", typed = "a", typed_empty = false, mode = "n", rec = "", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "j", typed = "j", typed_empty = false, mode = "n", rec = "a", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "q", typed = "q", typed_empty = false, mode = "n", rec = "a", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "@", typed = "@", typed_empty = false, mode = "n", rec = "", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "a", typed = "a", typed_empty = false, mode = "n", rec = "", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "j", typed = "", typed_empty = true, mode = "n", rec = "", exec = "a", in_exercise_buf = true },
    }, {})

    assert.equal(summary.confidence, "high")
    local kinds = {}
    for _, op in ipairs(summary.operations) do
      table.insert(kinds, op.kind)
    end
    assert.deep_equal(kinds, { "motion", "macro_record", "macro_exec", "motion" })
    assert.equal(summary.operations[2].register, "a")
    assert.equal(summary.operations[3].register, "a")
  end)

  it("attributes z-prefix fold operations", function()
    local summary = evidence.analyze({
      { kind = "on_key", key = "z", typed = "z", typed_empty = false, mode = "n", rec = "", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "c", typed = "c", typed_empty = false, mode = "n", rec = "", exec = "", in_exercise_buf = true },
    }, {})

    assert.equal(summary.confidence, "high")
    assert.equal(#summary.operations, 1)
    assert.equal(summary.operations[1].kind, "fold_op")
    assert.equal(summary.operations[1].key, "zc")
  end)

  it("attributes Neovim 0.12 built-in ]d and [d diagnostic jumps without internal m'/zv noise", function()
    local summary = evidence.analyze({
      { kind = "on_key", key = "<t_<fd>g>", typed = "]d", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "m", typed = "", typed_empty = true, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "'", typed = "", typed_empty = true, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "z", typed = "", typed_empty = true, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "v", typed = "", typed_empty = true, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "<t_<fd>g>", typed = "[d", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "m", typed = "", typed_empty = true, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "'", typed = "", typed_empty = true, mode = "n", exec = "", in_exercise_buf = true },
    }, {})

    assert.equal(summary.confidence, "high")
    assert.equal(summary.stats.opaque_callbacks, 0)
    assert.equal(#summary.operations, 2)
    assert.equal(summary.operations[1].kind, "diagnostic_jump")
    assert.equal(summary.operations[1].direction, "next")
    assert.equal(summary.operations[2].kind, "diagnostic_jump")
    assert.equal(summary.operations[2].direction, "prev")
  end)

  it("attributes <C-w> window commands", function()
    local summary = evidence.analyze({
      { kind = "on_key", key = "<C-W>", typed = "<C-W>", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "v", typed = "v", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "<C-W>", typed = "<C-W>", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "l", typed = "l", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
    }, {})

    assert.equal(summary.confidence, "high")
    assert.equal(#summary.operations, 2)
    assert.equal(summary.operations[1].kind, "window_op")
    assert.equal(summary.operations[1].key, "v")
    assert.equal(summary.operations[2].kind, "window_op")
    assert.equal(summary.operations[2].key, "l")
  end)

  it("resolves two-key find targets before register, mark, fold, replace, or paste prefixes", function()
    local summary = evidence.analyze({
      { kind = "on_key", key = "f", typed = "f", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = '"', typed = '"', typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "t", typed = "t", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "m", typed = "m", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "f", typed = "f", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "z", typed = "z", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "F", typed = "F", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "r", typed = "r", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "T", typed = "T", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "p", typed = "p", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "f", typed = "f", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "'", typed = "'", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
    }, {})

    assert.equal(summary.confidence, "high")
    assert.equal(#summary.operations, 6)
    assert.equal(summary.operations[1].kind, "motion")
    assert.equal(summary.operations[1].key, 'f"')
    assert.equal(summary.operations[2].kind, "motion")
    assert.equal(summary.operations[2].key, "tm")
    assert.equal(summary.operations[3].kind, "motion")
    assert.equal(summary.operations[3].key, "fz")
    assert.equal(summary.operations[4].kind, "motion")
    assert.equal(summary.operations[4].key, "Fr")
    assert.equal(summary.operations[5].kind, "motion")
    assert.equal(summary.operations[5].key, "Tp")
    assert.equal(summary.operations[6].kind, "motion")
    assert.equal(summary.operations[6].key, "f'")
  end)

  it("attributes redo, change-list motions g;/g,, and visual block insert I", function()
    local redo_summary = evidence.analyze({
      { kind = "undo_change", from_seq = 0, to_seq = 1, from_seq_last = 0, to_seq_last = 1 },
      { kind = "undo_change", from_seq = 1, to_seq = 0, from_seq_last = 1, to_seq_last = 1 },
      { kind = "undo_change", from_seq = 0, to_seq = 1, from_seq_last = 1, to_seq_last = 1 },
    }, {})
    assert.equal(#redo_summary.operations, 2)
    assert.equal(redo_summary.operations[1].kind, "undo")
    assert.equal(redo_summary.operations[2].kind, "redo")

    local change_summary = evidence.analyze({
      { kind = "on_key", key = "g", typed = "g", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = ";", typed = ";", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "g", typed = "g", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = ",", typed = ",", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
    }, {})
    assert.equal(#change_summary.operations, 2)
    assert.equal(change_summary.operations[1].kind, "motion")
    assert.equal(change_summary.operations[1].key, "g;")
    assert.equal(change_summary.operations[2].kind, "motion")
    assert.equal(change_summary.operations[2].key, "g,")

    local vblock_summary = evidence.analyze({
      { kind = "on_key", key = "<C-V>", typed = "<C-V>", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "n", to = "\22", operator = "", in_exercise_buf = true },
      { kind = "on_key", key = "j", typed = "j", typed_empty = false, mode = "\22", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "I", typed = "I", typed_empty = false, mode = "\22", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "\22", to = "i", operator = "", in_exercise_buf = true },
      { kind = "on_key", key = "#", typed = "#", typed_empty = false, mode = "i", exec = "", in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 2, start_row = 0, start_col = 0, old_end_row = 0, old_end_col = 0, new_end_row = 0, new_end_col = 1 },
      { kind = "on_key", key = "<Esc>", typed = "<Esc>", typed_empty = false, mode = "i", exec = "", in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 3, start_row = 1, start_col = 0, old_end_row = 0, old_end_col = 0, new_end_row = 0, new_end_col = 1 },
      { kind = "mode_changed", from = "i", to = "n", operator = "", in_exercise_buf = true },
    }, {})
    assert.equal(vblock_summary.confidence, "high")
    assert.equal(vblock_summary.stats.external_mutations, 0)
    assert.equal(#vblock_summary.operations, 1)
    assert.equal(vblock_summary.operations[1].kind, "visual_operator")
    assert.equal(vblock_summary.operations[1].operator, "I")
    assert.equal(vblock_summary.operations[1].visual_mode, "\22")

    local vblock_change = evidence.analyze({
      { kind = "on_key", key = "<C-V>", typed = "<C-V>", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "n", to = "\22", operator = "", in_exercise_buf = true },
      { kind = "on_key", key = "2", typed = "2", typed_empty = false, mode = "\22", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "j", typed = "j", typed_empty = false, mode = "\22", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "c", typed = "c", typed_empty = false, mode = "\22", exec = "", in_exercise_buf = true },
      { kind = "text_yank", operator = "c", regname = "", regtype = "\22", visual = true, in_exercise_buf = true },
      { kind = "mode_changed", from = "\22", to = "i", operator = "c", in_exercise_buf = true },
      { kind = "mode_changed", from = "i", to = "ic", operator = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "ic", to = "i", operator = "", in_exercise_buf = true },
      { kind = "on_key", key = "<Esc>", typed = "<Esc>", typed_empty = false, mode = "i", exec = "", in_exercise_buf = true },
      { kind = "buffer_bytes", tick = 2, start_row = 1, start_col = 0, old_end_row = 0, old_end_col = 1, new_end_row = 0, new_end_col = 1 },
      { kind = "buffer_bytes", tick = 3, start_row = 2, start_col = 0, old_end_row = 0, old_end_col = 1, new_end_row = 0, new_end_col = 1 },
      { kind = "mode_changed", from = "i", to = "n", operator = "", in_exercise_buf = true },
    }, {})
    assert.equal(vblock_change.confidence, "high")
    assert.equal(vblock_change.stats.external_mutations, 0)
    assert.equal(#vblock_change.operations, 1)
    assert.equal(vblock_change.operations[1].kind, "visual_operator")
    assert.equal(vblock_change.operations[1].operator, "c")

    local focus_reset = evidence.analyze({
      { kind = "on_key", key = "<C-V>", typed = "<C-V>", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "mode_changed", from = "n", to = "\22", operator = "", in_exercise_buf = true },
      { kind = "focus_change", in_exercise_buf = false },
      { kind = "buffer_bytes", tick = 9, start_row = 0, start_col = 0, old_end_row = 0, old_end_col = 1, new_end_row = 0, new_end_col = 0 },
      { kind = "buffer_bytes", tick = 10, start_row = 0, start_col = 0, old_end_row = 0, old_end_col = 1, new_end_row = 0, new_end_col = 0 },
    }, {})
    assert.equal(focus_reset.confidence, "low")
    assert.equal(focus_reset.stats.external_mutations, 1)
  end)

  it("attributes <C-^> and <C-6> alternate buffer motions canonically", function()
    local summary = evidence.analyze({
      { kind = "on_key", key = "<C-^>", typed = "<C-^>", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "<C-6>", typed = "<C-6>", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
    }, {})

    assert.equal(summary.confidence, "high")
    assert.equal(#summary.operations, 2)
    assert.equal(summary.operations[1].kind, "motion")
    assert.equal(summary.operations[1].key, "<C-^>")
    assert.equal(summary.operations[2].kind, "motion")
    assert.equal(summary.operations[2].key, "<C-^>")
  end)

  it("attributes gt and gT tab navigation motions", function()
    local summary = evidence.analyze({
      { kind = "on_key", key = "g", typed = "g", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "t", typed = "t", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "g", typed = "g", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
      { kind = "on_key", key = "T", typed = "T", typed_empty = false, mode = "n", exec = "", in_exercise_buf = true },
    }, {})

    assert.equal(summary.confidence, "high")
    assert.equal(#summary.operations, 2)
    assert.equal(summary.operations[1].kind, "motion")
    assert.equal(summary.operations[1].key, "gt")
    assert.equal(summary.operations[2].kind, "motion")
    assert.equal(summary.operations[2].key, "gT")
  end)
end)
