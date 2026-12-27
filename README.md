# Omarchy Notes

Personal configuration notes, troubleshooting playbooks, and tested guides for [Omarchy Linux](https://omarchy.org/) (Arch Linux + Hyprland).

## Omarchy 顶栏实战

![顶栏布局，时钟独占中央，两侧放常用入口](guides/bar-layout.svg)

| 2026-12-27 · Omarchy 4.6.3-1 | 动手练习 |
| --- | --- |
| [01 · 顶栏布局与五地时间](guides/2026-12-27-bar-layout-guide.md) | 让时钟居中，把低频操作收进面板和托盘 |
| [02 · 从零写一个顶栏插件](guides/2026-12-27-bar-plugin-guide.md) | 运行[离线示例](examples/demo.reset/)，预览两个状态，检查六次点击 |
| [03 · 本地大模型控制面板](guides/2026-12-27-local-model-panel-guide.md) | 读取内存，区分服务、推理端点和模型状态，离线验证六种输入 |

## Guides

| Date | Topic | Summary |
| --- | --- | --- |
| 2026-12-27 | [Omarchy 在国内更新系统](guides/2026-12-27-omarchy-update-china-mirrors-guide.md) | 区分自有仓库和系统包镜像，核对国内备用源、代理分流与实际索引下载 |
| 2026-12-07 | [fcitx5 Pinyin: Default English + Tap Shift to Toggle](guides/2026-12-07-fcitx5-pinyin-shift-toggle-guide.md) | 默认英文输入，单按左/右 `Shift` 直接切换拼音（无需先按 `Super+I`），含原理与 D-Bus 热重载验证 |

## Conventions

- All configs stay inside `~/.config/` (never edit `/usr/share/omarchy/`).
- Every guide is verified on a live Omarchy desktop before publishing.
