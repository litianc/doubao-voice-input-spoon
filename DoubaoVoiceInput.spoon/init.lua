--- === DoubaoVoiceInput ===
---
--- Use right Option as a guarded Doubao voice-input key.

local eventtap = require("hs.eventtap")
local keycodes = require("hs.keycodes")
local timer = require("hs.timer")
local Core = dofile(hs.spoons.resourcePath("core.lua"))

local obj = {}
obj.__index = obj

obj.name = "DoubaoVoiceInput"
obj.version = "0.1.0"
obj.author = "xyli"
obj.license = "MIT"

--- DoubaoVoiceInput.doubaoSourceID
--- Variable
--- Hammerspoon source ID for Doubao input method.
obj.doubaoSourceID = "com.bytedance.inputmethod.doubaoime.pinyin"

--- DoubaoVoiceInput.rightOptionKeyCode
--- Variable
--- macOS virtual keycode for right Option.
obj.rightOptionKeyCode = 61

--- DoubaoVoiceInput.doublePressWindow
--- Variable
--- Seconds allowed between the first and second right Option press.
obj.doublePressWindow = 1.5

--- DoubaoVoiceInput.triggerDelay
--- Variable
--- Seconds to wait after switching to Doubao before triggering voice input.
obj.triggerDelay = 0.18

--- DoubaoVoiceInput.showAlerts
--- Variable
--- Whether status alerts should be shown.
obj.showAlerts = true

obj._core = nil
obj._tap = nil
obj._rightOptionDown = false
obj._consumeRightOptionUp = false
obj._suppressNext = false

function obj:init()
  self._core = Core.new({
    doubaoSourceID = self.doubaoSourceID,
    doublePressWindow = self.doublePressWindow,
  })
  return self
end

function obj:_now()
  return timer.secondsSinceEpoch()
end

function obj:_currentSourceID()
  return keycodes.currentSourceID()
end

function obj:_setSourceID(sourceID)
  return keycodes.currentSourceID(sourceID)
end

function obj:_alert(message)
  if self.showAlerts then
    hs.alert.show(message)
  end
end

function obj:_postRightOption()
  self._suppressNext = true
  eventtap.event.newKeyEvent(self.rightOptionKeyCode, true):post()
  eventtap.event.newKeyEvent(self.rightOptionKeyCode, false):post()
end

function obj:_switchAndTrigger(sourceID)
  local ok = self:_setSourceID(sourceID)
  if not ok then
    self:_alert("无法切换到豆包输入法")
    return
  end

  self:_alert("已切换到豆包，启动语音输入")
  timer.doAfter(self.triggerDelay, function()
    self:_postRightOption()
  end)
end

function obj:_handleRightOptionPress()
  if not self._core then self:init() end

  local result = self._core:handleRightOption(self:_currentSourceID(), self:_now())

  if result.action == "prompt" then
    self:_alert(result.message)
  elseif result.action == "switch-and-trigger" then
    self:_switchAndTrigger(result.targetSourceID)
  end

  return result.consume
end

function obj:_handleEvent(event)
  if event:getKeyCode() ~= self.rightOptionKeyCode then
    return false
  end

  if self._suppressNext then
    self._suppressNext = false
    return false
  end

  local flags = event:getFlags()
  local isDown = flags.alt == true
  if isDown and not self._rightOptionDown then
    self._rightOptionDown = true
    local consume = self:_handleRightOptionPress()
    self._consumeRightOptionUp = consume
    return consume
  end

  if not isDown then
    self._rightOptionDown = false
    if self._consumeRightOptionUp then
      self._consumeRightOptionUp = false
      return true
    end
  end

  return false
end

function obj:start()
  self:init()

  if not self._tap then
    self._tap = eventtap.new({ eventtap.event.types.flagsChanged }, function(event)
      return self:_handleEvent(event)
    end)
  end

  self._tap:start()
  self:_alert(self.name .. " enabled")
  return self
end

function obj:stop()
  if self._tap then
    self._tap:stop()
    self._tap = nil
  end

  if self._core then
    self._core:reset()
  end

  self._rightOptionDown = false
  self._consumeRightOptionUp = false
  self._suppressNext = false
  self:_alert(self.name .. " disabled")
  return self
end

return obj
