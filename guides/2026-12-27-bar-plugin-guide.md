# 02 · 从零写一个 Omarchy 顶栏插件

[上一篇 · 顶栏布局](2026-12-27-bar-layout-guide.md) · [系列目录](../README.md) · [下一篇 · 本地模型面板](2026-12-27-local-model-panel-guide.md)

先做一个只有两种状态的消息按钮。左键切换，右键清零。这样可以先验证点击、配色和占位，再接入数据源。示例只使用内存中的模拟消息，退出后清零，不会联网、读取账号或发通知。

| 初始状态 | 有一条模拟消息 |
| --- | --- |
| ![灰色 Demo 0](reset-idle.png) | ![高亮 Demo 1](reset-news.png) |

上图来自 Omarchy 4.6.3-1 的独立插件预览。英文环境显示 Demo，中文对应“演示”。

## 一、先在仓库里跑起来

下载本仓库，进入仓库根目录。教学插件在 [examples/demo.reset](../examples/demo.reset/)，预览不需要改动现有顶栏。

```bash
omarchy plugin validate ./examples/demo.reset
omarchy agent look plugin ./examples/demo.reset
omarchy agent look plugin ./examples/demo.reset --set hasNews=true
```

第一条成功时可以没有输出。后两条各打印一张临时图片的路径和组件尺寸。打开图片，确认数字与颜色同时变化。本机两次测得的尺寸都是 75 × 26，换字体、语言或缩放后尺寸可能不同。

## 二、跟着一次点击读源码

1. [manifest.json](../examples/demo.reset/manifest.json) 用 `kinds` 声明 `bar-widget`，用 `entryPoints.barWidget` 指向 `Widget.qml`。文件夹名、清单的 `id` 和组件的 `moduleName` 都是 `demo.reset`。新插件请换成自己的前缀，`omarchy.*` 留给内置插件。
2. [Widget.qml](../examples/demo.reset/Widget.qml) 使用 QML（Qt Modeling Language，Qt 建模语言）。外层 `BarWidget` 接收顶栏上下文，内层 `WidgetButton` 继承主题。把按钮的隐式宽高交给外层，顶栏才知道要给它留多少空间。
3. 点击后只修改 `hasNews`。高亮和标签都绑定到它，避免清零以后还有红色提醒。标签和提示来自[英文](../examples/demo.reset/i18n/en.json)和[中文](../examples/demo.reset/i18n/zh.json)词条。

```qml
onPressed: function(mouseButton) {
  if (mouseButton === Qt.LeftButton) root.hasNews = !root.hasNews
  if (mouseButton === Qt.RightButton) root.hasNews = false
}
```

一个很实用的练习是先改两份语言文件里的 `news`，重新预览，看看长标题会挤掉多少空间。改动只在仓库副本里做就能看到效果。

## 三、可选安装和退出

Omarchy 的插件直接运行在桌面进程中。先读完代码再安装。以下命令会写入用户插件目录并启用这个示例。本次验证只做了隔离预览与事件测试。

```bash
(
  set -eu
  src=./examples/demo.reset
  dest="$HOME/.config/omarchy/plugins/demo.reset"
  omarchy plugin validate "$src"
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    echo "已有同名目录或链接，停止安装"
    exit 1
  fi
  mkdir -p "$HOME/.config/omarchy/plugins"
  cp -R -- "$src" "$dest"
  omarchy plugin validate "$dest"
  omarchy-shell shell rescanPlugins
  omarchy plugin enable demo.reset --section right
)
```

安装后按下面顺序点击。停止使用时执行 `omarchy plugin disable demo.reset`，文件会保留。仓库副本和安装副本相互独立，后续修改要看清文件位置。

| 按键 | 左 | 中 | 左 | 左 | 右 | 右 |
| --- | --- | --- | --- | --- | --- | --- |
| 预期读数 | 1 | 1 | 0 | 1 | 0 | 0 |
| 高亮 | 开 | 开 | 关 | 开 | 关 | 关 |

本机在隔离的 Quickshell 窗口里向按钮依次发送这六个按键事件，检查标签、高亮和内部状态。没有接管真实桌面的鼠标。若校验通过却看不到按钮，先确认入口大小和预览是否报错，再检查启用状态。校验器还会拒绝符号链接，示例使用普通目录。

## 四、把演示扩展成 Reset Watch

实际使用的 Reset Watch 跟踪 NextReset 上的 Codex 与 Antigravity 公开消息。铃铛表示有消息可查，个人账号还剩多少额度需要另行核实。下面是从这个两态示例走到实际插件时最值得保留的设计。

| 问题 | 已安装版的做法 |
| --- | --- |
| 顶栏太挤 | 只留一个铃铛，面板里放刷新、暂停和原文入口。 |
| 用户连点刷新 | 采集进程运行时跳过重复调用。默认每 30 分钟轮询，手动刷新距离上次尝试不足 5 分钟可能只读缓存。 |
| 旧消息一启动就弹出 | 首次成功只建立基线。按事件编号匹配旧记录，再比较内容。同一事件的修订或撤回仍可提醒。 |
| 有一个来源离线 | 分来源保留最后一次有效快照，标记失败，拒绝更旧的快照。每个来源面板只显示最新一条。 |
| 消息含糊 | 分开显示类型和进展。“重置卡”是类型，“可能”“已确认”“已撤回”是进展。 |
| 消息带标记或链接 | 正文用 `Text.PlainText`，通知用固定词条。跳转前限定来源和链接格式，不把网络内容拼进命令。 |

**最容易漏掉的测试**是同一条消息先出现、再重复、最后被撤回。假设第一次收到编号 7 的“可能重置”，第二次内容相同，第三次变成“已撤回”。正确结果是前两次安静，第三次提醒撤回。若只保存“读过编号 7”，最后这条更正就会丢失。

这一节描述本机已安装版的实现。四组离线测试覆盖重复、变更、失联回退和不可信文本。仓库提供的是离线教学按钮，未打包线上采集器，也没有用真实重置事件验收系统通知。
