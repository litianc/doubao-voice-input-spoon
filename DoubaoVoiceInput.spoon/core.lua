local Core = {}
Core.__index = Core

local DEFAULT_DOUBLE_PRESS_WINDOW = 1.5

function Core.new(options)
  options = options or {}

  return setmetatable({
    doubaoSourceID = options.doubaoSourceID,
    doublePressWindow = options.doublePressWindow or DEFAULT_DOUBLE_PRESS_WINDOW,
    pendingSince = nil,
  }, Core)
end

function Core:reset()
  self.pendingSince = nil
end

function Core:handleRightOption(currentSourceID, now)
  if currentSourceID == self.doubaoSourceID then
    self:reset()
    return {
      action = "pass-through",
      consume = false,
    }
  end

  if self.pendingSince and (now - self.pendingSince) <= self.doublePressWindow then
    self:reset()
    return {
      action = "switch-and-trigger",
      consume = true,
      targetSourceID = self.doubaoSourceID,
    }
  end

  self.pendingSince = now
  return {
    action = "prompt",
    consume = true,
    message = "再按一次右 Option 切换到豆包语音输入",
  }
end

return Core
