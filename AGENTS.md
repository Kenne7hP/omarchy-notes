# omarchy-notes AGENTS.md

本仓库用于公开沉淀 Omarchy Linux（Arch Linux + Hyprland）的配置笔记、排障记录与实操指南。

## 目录与命名约定

- `README.md`：仓库简介、使用方式与笔记索引表。
- `ROADMAP.md`：记录已发布笔记、进行中主题与最近验证状态。
- `guides/`：具体实操指南，命名采用 `YYYY-MM-DD-topic-guide.md`。

## 内容与隐私红线

- 本仓库为 **public（公开）** 仓库：所有路径一律使用 `~` 或占位符，禁止写入本机用户名、绝对 home 路径、IP（Internet Protocol，网际协议）地址、密钥、token 或任何私有信息。
- 每篇指南必须包含可复现的验证步骤，仅记录已在本机实测通过的配置。
- 修改 Omarchy 行为时只编辑 `~/.config/` 下用户配置，禁止建议修改 `/usr/share/omarchy/`。
