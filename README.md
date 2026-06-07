# DoubaoVoiceInput Spoon

一个给 macOS 豆包输入法语音输入准备的 Hammerspoon Spoon：把右 Option 变成更可靠的「豆包语音输入守门键」。

## 需求痛点

豆包输入法可以把右 Option 设置为语音输入快捷键。这个设计本身很顺手：右 Option 很少被日常快捷键占用，按一下就能开始说话，比先切输入法、再点按钮轻很多。

麻烦在于，macOS 的输入法状态经常会变化。比如你刚才在某个应用里切到了 ABC、系统拼音或其他输入法，再按右 Option 时，豆包并不是当前输入法，语音输入就不会按预期启动。最后你会被迫停下来确认输入法、切回豆包、再重新按快捷键。

这个 Spoon 解决的是这个小但高频的打断：让右 Option 先判断当前是不是豆包输入法，再决定是直接放行，还是提示你快速切回豆包并启动语音输入。

## 适合的使用场景

- 你主要使用豆包输入法做语音输入，但偶尔会切到 ABC、系统拼音或其他输入法。
- 你希望右 Option 这个键专门服务于语音输入，不承担其他重要快捷键职责。
- 你经常在写作、聊天、笔记、搜索、AI 对话工具中混用键盘输入和语音输入。
- 你不想每次语音输入前都先看菜单栏输入法图标。

## 交互方式

安装后，右 Option 的行为会变成这样：

1. 当前已经是豆包输入法时，右 Option 会直接放行，豆包按自己的原生逻辑进入语音输入。
2. 当前不是豆包输入法时，第一次按右 Option 会被 Spoon 拦截，并提示「再按一次右 Option 切换到豆包语音输入」。
3. 在默认 `1.5` 秒内再次按右 Option，Spoon 会自动切换到豆包输入法，并补发一次右 Option 来启动语音输入。
4. 如果第二次按得太晚，就重新进入第一次提示流程。

这个设计故意保留了一次确认动作：它不会在任何输入法状态下都立刻抢占右 Option，而是在「当前不是豆包」时用双击确认避免误触。

## 安装前提

你需要先安装并启用：

- macOS
- [Hammerspoon](https://www.hammerspoon.org/)
- 豆包输入法
- Hammerspoon 的「辅助功能」权限

如果你已经能正常使用 Hammerspoon，并且豆包输入法已经安装，这个 Spoon 不需要额外依赖。

## 安装

把 `DoubaoVoiceInput.spoon` 放到 Hammerspoon 的 Spoons 目录：

```bash
mkdir -p ~/.hammerspoon/Spoons
cp -R DoubaoVoiceInput.spoon ~/.hammerspoon/Spoons/
```

然后在 `~/.hammerspoon/init.lua` 中加入：

```lua
hs.loadSpoon("DoubaoVoiceInput")
spoon.DoubaoVoiceInput:start()
```

如果你想显式写出默认配置，可以使用：

```lua
hs.loadSpoon("DoubaoVoiceInput")
spoon.DoubaoVoiceInput.doubaoSourceID = "com.bytedance.inputmethod.doubaoime.pinyin"
spoon.DoubaoVoiceInput.doublePressWindow = 1.5
spoon.DoubaoVoiceInput.triggerDelay = 0.18
spoon.DoubaoVoiceInput:start()
```

保存后重载 Hammerspoon：

```bash
hs -c 'hs.reload()'
```

也可以点击 Hammerspoon 菜单栏图标，选择 `Reload Config`。

## 配置项

| 配置 | 默认值 | 说明 |
| --- | --- | --- |
| `doubaoSourceID` | `com.bytedance.inputmethod.doubaoime.pinyin` | 豆包输入法的 macOS 输入源 ID |
| `rightOptionKeyCode` | `61` | 右 Option 的 macOS virtual keycode |
| `doublePressWindow` | `1.5` | 第一次提示后，允许第二次确认的秒数 |
| `triggerDelay` | `0.18` | 切换到豆包后，等待多久再补发右 Option |
| `showAlerts` | `true` | 是否显示 Hammerspoon 提示 |

如果你觉得双击确认太慢，可以把 `doublePressWindow` 调小，比如：

```lua
spoon.DoubaoVoiceInput.doublePressWindow = 1.0
```

如果切换到豆包后没有稳定进入语音输入，可以略微调大 `triggerDelay`：

```lua
spoon.DoubaoVoiceInput.triggerDelay = 0.25
```

## 确认豆包输入源 ID

不同版本的输入法可能会改变输入源 ID。你可以用 Hammerspoon CLI 查看当前系统里的输入法：

```bash
hs -c 'return hs.inspect(hs.keycodes.methods(true))'
```

如果输出中豆包对应的 ID 不是 `com.bytedance.inputmethod.doubaoime.pinyin`，把 `doubaoSourceID` 改成你的实际值。

## 项目结构

```text
.
├── DoubaoVoiceInput.spoon
│   ├── core.lua      # 与 Hammerspoon 解耦的状态机逻辑
│   └── init.lua      # Spoon 入口，负责事件监听、切换输入法和补发右 Option
├── tests
│   ├── core_spec.lua # 核心逻辑测试
│   └── spoon_spec.lua
└── README.md
```

## 本地验证

这个项目使用 Hammerspoon 仓库中 vendored Lua 运行测试。你也可以换成自己的 Lua 5.4。

```bash
/path/to/lua tests/core_spec.lua
/path/to/lua tests/spoon_spec.lua
/path/to/luac -p DoubaoVoiceInput.spoon/core.lua DoubaoVoiceInput.spoon/init.lua tests/core_spec.lua tests/spoon_spec.lua
```

在作者本机开发时，验证命令为：

```bash
/Users/xyli/Documents/Code/hammerspoon/LuaSkin/lua-5.4.7/src/lua tests/core_spec.lua
/Users/xyli/Documents/Code/hammerspoon/LuaSkin/lua-5.4.7/src/lua tests/spoon_spec.lua
/Users/xyli/Documents/Code/hammerspoon/LuaSkin/lua-5.4.7/src/luac -p DoubaoVoiceInput.spoon/core.lua DoubaoVoiceInput.spoon/init.lua tests/core_spec.lua tests/spoon_spec.lua
```

## 排障

如果按右 Option 没有任何反应：

- 确认 Hammerspoon 已经启动。
- 确认 Hammerspoon 已获得「系统设置 > 隐私与安全性 > 辅助功能」权限。
- 确认 `~/.hammerspoon/init.lua` 已加载 `DoubaoVoiceInput` 并调用 `:start()`。
- 确认豆包输入法的语音输入快捷键确实设置为右 Option。

如果能切到豆包但没有进入语音输入：

- 把 `triggerDelay` 从 `0.18` 调大到 `0.25` 或 `0.3`。
- 确认豆包输入法本身在当前应用中可以正常用右 Option 启动语音输入。

如果提示总是出现，说明 Spoon 没有识别到当前输入法是豆包：

- 用 `hs.keycodes.methods(true)` 查豆包真实 source ID。
- 更新 `spoon.DoubaoVoiceInput.doubaoSourceID`。

## 版本

当前 Spoon 版本：`0.1.0`

## License

MIT
