# 03 · 把本地大模型放进 Omarchy 顶栏

[上一篇 · 第一个顶栏插件](2026-12-27-bar-plugin-guide.md) · [系列目录](../README.md)

模型刚切换完，服务显示 `active`，为什么还不能对话？我会先看服务进程是否在运行，再看推理端点是否就绪，最后检查当前加载的是哪个模型。把三者压成一盏绿灯，最容易在加载大模型的几十秒里误导人。

本文拆解 Omarchy 4.6.3-1 上的自用 Local LLM（Large Language Model，大语言模型）面板。下面的练习可以离线运行。完整面板依赖本机的模型注册表和用户服务，本仓库没有分发这些私有配置。

## 平时只看一个数字

我把默认显示设成系统内存使用率。需要排查并发时，再切到双百分比。左键开关面板，中键立即请求刷新，右键按下表顺序循环。切换显示只改变顶栏读数，不切换正在运行的模型。

| 模式 | 横栏示例 | 适合什么时候看 |
| --- | --- | --- |
| `ram` | `46%` | 日常查看系统内存 |
| `icon` | 仅图标 | 小屏或右区拥挤 |
| `percent` | `V 72% · R 46% [1/4]` | 读显存、系统内存和忙碌槽位 |
| `both` | 显存与系统内存各自的已用量和总量 | 估计换大模型前的资源余量 |

`V` 表示显存，`R` 表示系统内存。`[1/4]` 表示采样时四个推理槽位有一个忙，无法据此估计生成进度。显存不可读时只显示 `R`。加载中的横栏在后两种模式显示 `···`。竖栏会压缩排版，百分比模式分两行显示。

## 先做一个只读探针

第一步只需要 Linux 自带的内存计数。试着在终端里复现默认标签。它统计整台机器的占用，包括桌面和其他程序。

```bash
python3 - <<'PY'
from pathlib import Path

fields = {}
for line in Path("/proc/meminfo").read_text().splitlines():
    key, value = line.split(":", 1)
    fields[key] = int(value.split()[0])
total = fields["MemTotal"]
used = total - fields["MemAvailable"]
print(f"{used / total:.0%}")
PY
```

第二步再加推理状态。我的面板把工作分成四部分，这样即使没有启动模型，也能单独验证显示逻辑。

| 文件 | 职责 | 验证时观察什么 |
| --- | --- | --- |
| `collector.py` | 读取内存、显存、用户服务和本机推理端点，输出一份快照 | 区分采集失败、加载和空闲 |
| `Service.qml` | 调度后台进程，处理刷新和控制请求 | 收起时默认 5 秒一次，展开时 2 秒一次。采集未完成时把多次刷新合并为一次补查 |
| `Model.js` | 解析快照，按方向和模式生成短文本 | 缺少显存数据时隐藏该项。坏快照会被丢弃，旧读数可能留在屏幕上 |
| `Panel.qml` | 响应按键、显示详情、提交服务操作 | 刷新和切换模型分开，语音合成服务单列状态 |

## 按什么顺序判定状态

当前采集器先查 llama-server 的 `/health`。收到 200 后再查 `/v1/models` 和 `/slots`，分别读取首个模型标识和正在处理请求的槽位。只有主端点不可达时，才会尝试 Ollama。

| 观察到的条件 | 面板状态 | 怎样复核 |
| --- | --- | --- |
| 主端点返回 503 | `loading` | 当前实现把它解释为加载中。若持续不变，查看服务错误 |
| llama.cpp 有忙槽 | `inferring` | 等一次生成结束，检查忙槽是否回落 |
| 健康值为 `ok` 或 `idle` | `ready` | 检查后端和模型名称。Ollama 的空列表也可能满足条件 |
| 两端都不可达，服务启动中或重载中 | `loading` | 再等一次采样 |
| 服务失败且没有可用后端，或端点返回异常健康值 | `error` | 先看第一个失败步骤 |
| 两端不可达，服务也不在上述过渡或失败状态 | `stopped` | 即使进程为 `active` 也会落到这里，先核对监听端口 |

### 离线复现两个容易误判的场景

下面是简化的判定练习。输入为采集后的健康值、服务状态和主后端忙槽数，省略实际请求。把空模型列表与 `ready` 同时放进测试，提醒自己单独检查模型身份。

```bash
python3 - <<'PY'
def panel_state(unit, health, busy=0):
    if health is None:
        if unit in ("activating", "reloading"):
            return "loading"
        return "error" if unit == "failed" else "stopped"
    if health == "loading":
        return "loading"
    if busy:
        return "inferring"
    return "ready" if health in ("ok", "idle") else "error"

assert panel_state("active", None) == "stopped"
models = []
assert panel_state("active", "idle") == "ready" and not models
assert panel_state("active", "loading") == "loading"
assert panel_state("active", "ok", 1) == "inferring"
assert panel_state("active", "ok", 0) == "ready"
assert panel_state("failed", None) == "error"
print("6 checks passed")
PY
```

## 把切换做成可以核对的操作

先确认没有需要保留的生成任务，重启会中断正在进行的请求。实际面板对同一模型和不同模型分开处理。

1. **选择当前模型**。若服务已在运行，跳过重复操作。若已停止，只请求启动。
2. **选择其他模型**。先检查标识并调用本地选择工具。选择失败就保留错误，不进入重启步骤。
3. **选择成功后**。重启对应的用户服务，刷新一次，再延迟补查。面板的配置选中状态和推理端点返回值可能暂时不同。
4. **验收**。核对实际后端、模型标识和健康值。若要确认能生成，用一条无敏感内容的本地测试句检查输出，再观察忙槽回落。短请求可能落在两次采样之间。

本机验证使用模拟响应驱动实际采集器，复跑了 10 组状态输入和 8 项显示断言。上面的 6 条断言是便于读者复现的简化版。此次没有切换真实模型、重启服务或进行生成测速。
