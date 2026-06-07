local spoonDir = "./DoubaoVoiceInput.spoon"

package.path = spoonDir .. "/?.lua;" .. package.path

local function assertEqual(actual, expected, label)
  if actual ~= expected then
    error(string.format("%s: expected %s, got %s", label, tostring(expected), tostring(actual)), 2)
  end
end

local function assertTruthy(actual, label)
  if not actual then
    error(label .. ": expected truthy value", 2)
  end
end

package.preload["hs.eventtap"] = function()
  return {
    event = {
      types = { flagsChanged = 12 },
      newKeyEvent = function()
        return { post = function() end }
      end,
    },
    new = function()
      return { start = function() end, stop = function() end }
    end,
  }
end

package.preload["hs.keycodes"] = function()
  return {
    currentSourceID = function()
      return "com.apple.keylayout.ABC"
    end,
  }
end

package.preload["hs.timer"] = function()
  return {
    doAfter = function(_, callback) callback() end,
    secondsSinceEpoch = function() return 100.0 end,
  }
end

hs = {
  alert = { show = function() end },
  spoons = {
    resourcePath = function(name)
      return spoonDir .. "/" .. name
    end,
  },
}

local tests = {}

function tests.start_uses_latest_config_values()
  local spoon = dofile(spoonDir .. "/init.lua")
  spoon:init()
  spoon.doubaoSourceID = "example.doubao"
  spoon.doublePressWindow = 0.8
  spoon.showAlerts = false

  spoon:start()
  local result = spoon._core:handleRightOption("example.doubao", 100.0)

  assertEqual(result.action, "pass-through", "action")
  assertEqual(result.consume, false, "consume")
  assertTruthy(spoon._tap, "event tap")
end

function tests.start_uses_latest_double_press_window()
  local spoon = dofile(spoonDir .. "/init.lua")
  spoon:init()
  spoon.doublePressWindow = 0.8
  spoon.showAlerts = false

  spoon:start()
  spoon._core:handleRightOption("com.apple.keylayout.ABC", 100.0)
  local result = spoon._core:handleRightOption("com.apple.keylayout.ABC", 100.9)

  assertEqual(result.action, "prompt", "action")
end

function tests.consumes_matching_key_up_after_consumed_key_down()
  local spoon = dofile(spoonDir .. "/init.lua")
  spoon.showAlerts = false
  spoon:start()

  local down = {
    getKeyCode = function() return spoon.rightOptionKeyCode end,
    getFlags = function() return { alt = true } end,
  }
  local up = {
    getKeyCode = function() return spoon.rightOptionKeyCode end,
    getFlags = function() return {} end,
  }

  assertEqual(spoon:_handleEvent(down), true, "down consumed")
  assertEqual(spoon:_handleEvent(up), true, "up consumed")
end

function tests.allows_matching_key_up_after_passed_through_key_down()
  local spoon = dofile(spoonDir .. "/init.lua")
  spoon.showAlerts = false
  spoon:start()

  function spoon:_currentSourceID()
    return self.doubaoSourceID
  end

  local down = {
    getKeyCode = function() return spoon.rightOptionKeyCode end,
    getFlags = function() return { alt = true } end,
  }
  local up = {
    getKeyCode = function() return spoon.rightOptionKeyCode end,
    getFlags = function() return {} end,
  }

  assertEqual(spoon:_handleEvent(down), false, "down passed through")
  assertEqual(spoon:_handleEvent(up), false, "up passed through")
end

local count = 0
for name, test in pairs(tests) do
  test()
  count = count + 1
  print("ok - " .. name)
end

print(string.format("%d tests passed", count))
