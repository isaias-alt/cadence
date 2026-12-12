local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

describe("unit test runtime isolation", function()
  it("runs without exposing the Neovim vim global", function()
    assert.equal(_G.vim, nil)
  end)
end)
