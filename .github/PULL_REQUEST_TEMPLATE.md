## Summary

- What changed and why:

## Verification

- [ ] `nvim -l tests/run_unit.lua` (`_G.vim == nil`)
- [ ] `nvim --headless --clean -u NONE -l tests/run_integration.lua`
- [ ] `./bin/cadence validate exercises/core/*.lua`
- [ ] `sh -n bin/cadence` (if CLI script changed)
- [ ] Checked for disallowed Lua comments (`AGENTS.md` §6)
- [ ] Updated `README.md` / `doc/cadence.txt` when behavior or UX changed
