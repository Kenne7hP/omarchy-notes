# Omarchy Notes

Personal configuration notes, troubleshooting playbooks, and tested guides for [Omarchy Linux](https://omarchy.org/) (Arch Linux + Hyprland).

## Guides

| Date | Topic | Summary |
| --- | --- | --- |
| 2026-12-27 | [Omarchy 在国内更新系统](guides/2026-12-27-omarchy-update-china-mirrors-guide.md) | 区分自有仓库和系统包镜像，核对国内备用源、代理分流与实际索引下载 |
| 2026-12-07 | [fcitx5 Pinyin: Default English + Tap Shift to Toggle](guides/2026-12-07-fcitx5-pinyin-shift-toggle-guide.md) | 默认英文输入，单按左/右 `Shift` 直接切换拼音（无需先按 `Super+I`），含原理与 D-Bus 热重载验证 |

## Conventions

- All configs stay inside `~/.config/` (never edit `/usr/share/omarchy/`).
- Every guide is verified on a live Omarchy desktop before publishing.
