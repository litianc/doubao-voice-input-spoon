package.path = "./DoubaoVoiceInput.spoon/?.lua;" .. package.path

local Core = require("core")

local function assertEqual(actual, expected, label)
  if actual ~= expected then
    error(string.format("%s: expected %s, got %s", label, tostring(expected), tostring(actual)), 2)
  end
end

local function assertAction(result, action)
  assertEqual(result.action, action, "action")
end

local DOUBAO = "com.bytedance.inputmethod.doubaoime.pinyin"
local ABC = "com.apple.keylayout.ABC"

local tests = {}

function tests.passes_right_option_through_when_doubao_is_active()
  local core = Core.new({ doubaoSourceID = DOUBAO, doublePressWindow = 1.5 })

  local result = core:handleRightOption(DOUBAO, 10.0)

  assertAction(result, "pass-through")
  assertEqual(result.consume, false, "consume")
end

function tests.prompts_and_consumes_first_right_option_outside_doubao()
  local core = Core.new({ doubaoSourceID = DOUBAO, doublePressWindow = 1.5 })

  local result = core:handleRightOption(ABC, 10.0)

  assertAction(result, "prompt")
  assertEqual(result.consume, true, "consume")
  assertEqual(result.message, "再按一次右 Option 切换到豆包语音输入", "message")
end

function tests.second_press_within_window_switches_and_triggers_voice()
  local core = Core.new({ doubaoSourceID = DOUBAO, doublePressWindow = 1.5 })
  core:handleRightOption(ABC, 10.0)

  local result = core:handleRightOption(ABC, 10.8)

  assertAction(result, "switch-and-trigger")
  assertEqual(result.consume, true, "consume")
  assertEqual(result.targetSourceID, DOUBAO, "targetSourceID")
end

function tests.second_press_after_window_prompts_again()
  local core = Core.new({ doubaoSourceID = DOUBAO, doublePressWindow = 1.5 })
  core:handleRightOption(ABC, 10.0)

  local result = core:handleRightOption(ABC, 11.6)

  assertAction(result, "prompt")
  assertEqual(result.consume, true, "consume")
end

function tests.reset_clears_pending_prompt()
  local core = Core.new({ doubaoSourceID = DOUBAO, doublePressWindow = 1.5 })
  core:handleRightOption(ABC, 10.0)

  core:reset()
  local result = core:handleRightOption(ABC, 10.5)

  assertAction(result, "prompt")
end

local count = 0
for name, test in pairs(tests) do
  test()
  count = count + 1
  print("ok - " .. name)
end

print(string.format("%d tests passed", count))
