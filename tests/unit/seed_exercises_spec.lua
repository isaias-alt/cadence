local runner = ...
local describe = runner.describe
local it = runner.it
local assert = runner.assert

local seed = require("cadence.exercises.seed")
local exercise = require("cadence.core.exercise")

describe("exercises.seed", function()
  it("provides valid declarative seed exercises without Neovim globals", function()
    local list = seed.list()
    assert.truthy(#list >= 3)
    for _, def in ipairs(list) do
      local ok, result = exercise.validate(def)
      assert.truthy(ok, "invalid seed exercise: " .. tostring(def.id))
      assert.equal(seed.get(def.id).id, result.id)
    end
  end)
end)
