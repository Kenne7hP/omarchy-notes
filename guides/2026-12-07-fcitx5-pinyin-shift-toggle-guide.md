# Omarchy Linux 配置 `fcitx5` 拼音：默认英文 + 单按 `Shift` 切换中英文

适用环境：Omarchy Linux（Arch Linux + Hyprland + `fcitx5`）

## 目标效果

- 系统默认中文输入法为 **Pinyin（拼音，`fcitx5-chinese-addons`）**。
- 打开任何新窗口或聊天输入框时，**默认输入英文**（`keyboard-us`）。
- 直接单按一下 **左 `Shift` 或右 `Shift`** 即可切换为拼音，再按一下切回英文——无需先按 `Super+I` 激活。
- 按住 `Shift` 输入大写字母（如 `Shift+A`）或组合快捷键（如 `Super+Shift+I`）不会误触发切换。

---

## 为什么默认配置下按 `Shift` 没反应？

执行 `omarchy setup input pinyin` 后，Omarchy 会在 `~/.config/fcitx5/` 下生成两份核心配置：

1. `~/.config/fcitx5/profile`：已经包含 `keyboard-us`（未激活 / 英文）和 `pinyin`（`DefaultIM=pinyin`）。
2. `~/.config/fcitx5/config`：已经设置 `ActiveByDefault=False`（新输入框默认英文）。

问题出在快捷键分区上——Omarchy 默认把 `Shift_L` 放在了 `[Hotkey/AltTriggerKeys]`，而不是 `[Hotkey/TriggerKeys]`：

```ini
[Hotkey/TriggerKeys]
0=Zenkaku_Hankaku
1=Hangul

[Hotkey/AltTriggerKeys]
0=Shift_L
```

在 `fcitx5` 中：

- **`AltTriggerKeys`（Temporarily Toggle Input Method，临时切换输入法）**：只在输入法**当前已激活**，或之前在当前输入上下文被该键关闭过时才生效。当 `ActiveByDefault=False`（初始为英文）时，单按 `Shift` 会直接被忽略，必须先用 `Super+I` 切进拼音后 `Shift` 才能工作。
- **`TriggerKeys`（Toggle Input Method，主切换键）**：无论当前是否激活都会生效，并且原生支持纯修饰键短按触发（`AllowModifierOnly=True`）。

---

## 配置步骤

### 1. 确认已启用 Pinyin

如果尚未安装拼音输入法，先运行 Omarchy 内置命令：

```bash
omarchy setup input pinyin
```

确认 `~/.config/fcitx5/profile` 中同时包含 `keyboard-us` 和 `pinyin`，且 `DefaultIM=pinyin`：

```ini
[Groups/0]
Name=Default
Default Layout=us
DefaultIM=pinyin

[Groups/0/Items/0]
Name=keyboard-us

[Groups/0/Items/1]
Name=pinyin

[GroupOrder]
0=Default
```

### 2. 备份并修改 `~/.config/fcitx5/config`

先备份原配置：

```bash
cp ~/.config/fcitx5/config ~/.config/fcitx5/config.bak
```

编辑 `~/.config/fcitx5/config`，将 `Shift_L` 和 `Shift_R` 移入 `[Hotkey/TriggerKeys]`，并清空 `[Hotkey/AltTriggerKeys]`：

```ini
# Omarchy binds Super+I. Leave Ctrl+Space to tmux/Herdr and other Super keys to the desktop.
# Tap Shift_L or Shift_R alone to toggle between English (keyboard-us) and Pinyin from any state.
[Hotkey/TriggerKeys]
0=Shift_L
1=Shift_R
2=Zenkaku_Hankaku
3=Hangul

[Hotkey/ActivateKeys]
0=Henkan

[Hotkey/DeactivateKeys]
0=Muhenkan

[Hotkey/AltTriggerKeys]

[Hotkey/EnumerateGroupForwardKeys]

[Hotkey/EnumerateGroupBackwardKeys]

[Behavior]
ActiveByDefault=False
```

> **注意**：保留空的 `[Hotkey/AltTriggerKeys]` 分区头不要删除。如果把整个分区删掉，`fcitx5` 会回退到内置默认值 `Shift_L`，造成重复绑定。

### 3. 通过 D-Bus 热重载 `fcitx5`（无需注销或重启）

```bash
busctl --user call org.fcitx.Fcitx5 /controller org.fcitx.Fcitx.Controller1 ReloadConfig
```

### 4. 验证实时生效状态

查看运行中 `fcitx5` 的实际输入法组与全局配置：

```bash
busctl --user call org.fcitx.Fcitx5 /controller org.fcitx.Fcitx.Controller1 InputMethodGroupInfo s Default
busctl --user call org.fcitx.Fcitx5 /controller org.fcitx.Fcitx.Controller1 GetConfig s fcitx://config/global
```

关键输出应包含：

- `InputMethodGroupInfo`：`"us" 2 "keyboard-us" "" "pinyin" ""`
- `TriggerKeys`：`"Shift_L"`, `"Shift_R"`, `"Zenkaku_Hankaku"`, `"Hangul"`
- `AltTriggerKeys`：`""`
- `ActiveByDefault`：`"False"`

---

## 常见问题与可选微调

- **打大写字母（`Shift+A`）或快捷键（`Super+Shift+I`）会误切中英文吗？**
  不会。`fcitx5` 仅在单按并松开 `Shift`、期间没有按下其他键、且按键时长在 `ModifierOnlyKeyTimeout`（默认 `250` ms）以内时才触发切换。另外 Omarchy 默认的 XKB 选项 `omarchy:shift_caps_compose` 只修改 `<CAPS>`，不影响 `Shift_L`/`Shift_R` 的 release 事件。
- **只想保留左 `Shift` 切换？**
  从 `[Hotkey/TriggerKeys]` 中删掉 `1=Shift_R`（并重新顺延后面编号），再执行一次 `ReloadConfig` 即可。
- **希望切换回已打开的聊天窗口时也自动恢复英文？**
  在 `[Behavior]` 下新增一行 `resetStateWhenFocusIn=All`（或按程序粒度设为 `Program`），然后重载配置。
- **`omarchy update` 会覆盖这份修改吗？**
  不会。Omarchy 的输入法配置脚本在检测到已有非默认 profile（如 `pinyin`）时会保留用户自定义的 `[Hotkey/*]` 分区，仅移除 `Control+space` 以避免与 `tmux` 冲突；Hyprland 侧的 `Super+I` 快捷键也会继续可用。
