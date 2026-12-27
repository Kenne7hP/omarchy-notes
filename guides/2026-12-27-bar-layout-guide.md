# 01 · 怎样把五个时区和十二个快捷入口放进 Omarchy 顶栏

[系列目录](../README.md) · [下一篇 · 第一个顶栏插件](2026-12-27-bar-plugin-guide.md)

开会前我想知道伦敦几点，跑本地模型时我关心内存还剩多少。前者偶尔才查，后者需要随时瞄一眼。所以我把五个城市收在一个世界时钟按钮里，内存只留一个百分数，把屏幕正中留给本地时间。

![顶栏结构示意。时钟独占中央，邻近组件向两边排，语音输入在托盘内。](bar-layout.svg)

图中读数为示例。下面的布局和检查结果来自 Omarchy 4.6.3-1 的普通横向顶栏。

## 先看自己的顶栏

```bash
omarchy bar position
omarchy bar background
omarchy bar get omarchy.clock format
jq '.bar.layout | map_values(length)' ~/.config/omarchy/shell.json
```

这里前三行依次得到 `top`、`opaque`、`dddd HH:mm`。最后一条只统计每区条目，适合在分享配置之前检查布局。未单独设置时钟格式时，`get` 可能没有输出。如果没有用户文件，可以先查看 `omarchy bar --help`。

| 区域 | 个数 | 从左到右放什么 |
| --- | ---: | --- |
| `left` | 2 | 菜单、工作区 |
| `centerBegin` | 1 | 状态指示器 |
| `center` | 1 | 本地时钟 |
| `centerEnd` | 3 | 世界时钟、天气、更新 |
| `right` | 12 | 托盘、重置消息、键盘布局、本地模型、用量、蓝牙、网络、麦克风、音频、系统监控、功耗、电源 |
| `tray` | 1 | Superwhisper 语音输入，展开托盘可见 |

`tray` 里的条目由托盘按钮收纳。右区的十二项已经包括这个按钮。不同设备会按硬件状态显示或隐藏部分入口。

## 让时钟留在正中

普通横栏把整个 `center` 组居中。如果在时钟右边同组放一个宽 80 像素的天气组件，忽略间距，时钟中心就会向左偏 40 像素。把天气放进 `centerEnd`，它便从时钟右边缘开始排。左侧的 `centerBegin` 同理。系统识别到顶部屏幕缺口时有单独的避让布局。

在已有顶栏上，可以按下面的顺序复现。改动前请保留自己的 `~/.config/omarchy/shell.json` 副本。按需执行，每次移动后先看效果。这里用的是内置组件，无需安装我的私有插件。

```bash
omarchy bar set omarchy.clock format 'dddd HH:mm'
omarchy bar move omarchy.clock --section center --index 0
omarchy bar move omarchy.elsewhen --section centerEnd --index 0
omarchy bar move omarchy.weather --section centerEnd --index 1
omarchy bar move omarchy.system-update --section centerEnd --index 2
```

`move` 适用于已在栏上的组件。如缺少世界时钟，先用 `omarchy bar put omarchy.elsewhen --section centerEnd` 添加。若 `center` 里还有别的组件，仍需把它们移到相邻区。

## 五地时间只占一个位置

在用户文件的 `bar.layout.centerEnd` 数组中找到 `omarchy.elsewhen`，按下面的结构设置它的 `cities`。保留对象已有的其他设置，避免重复插入整个组件。保存后配置会热重载。

```json
{
  "id": "omarchy.elsewhen",
  "cities": [
    {"name": "Hongkong", "zone": "Hongkong"},
    {"name": "Los Angeles", "zone": "America/Los_Angeles"},
    {"name": "New York", "zone": "America/New_York"},
    {"name": "London", "zone": "Europe/London"},
    {"name": "Dubai", "zone": "Asia/Dubai"}
  ]
}
```

左键展开五地时间，右键或中键刷新。城市顺序按自己查看的频率来排。用时区名可以跟随当地夏令时变化。

## 验收与窄屏取舍

```bash
jq -e '.bar.layout | [.center[].id] == ["omarchy.clock"] and
  [.centerEnd[].id] == ["omarchy.elsewhen","omarchy.weather","omarchy.system-update"]' ~/.config/omarchy/shell.json
omarchy bar get omarchy.elsewhen cities | jq -e 'length == 5'
```

本机两项均返回 `true`。上面的写入命令供复现，本次只读核对已有布局。检查命令能确认配置，像素位置还要在自己的屏幕上看。建议把工作区开到常用的最大数量，再看天气和右区有没有挤在一起。

若空间紧张，我先把[本地模型](2026-12-27-local-model-panel-guide.md)切到图标模式，再把低频入口移到 `tray`。例如重置提醒原来有铃铛和刷新两个按钮，现在只留铃铛，刷新收进了面板。下一篇就从这个改动讲起。
