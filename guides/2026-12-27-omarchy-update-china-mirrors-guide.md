# Omarchy 在国内怎么更新？检查镜像顺序、分流和下载失败

适用环境为 Omarchy 4.6.3-1、`stable` 频道、`x86_64`。以下命令在 Bash 中运行。

日常升级用 `omarchy update`。如果更新卡在下载，先看报错里的域名和文件名。**Omarchy 自有包和 Arch 系统包分别选源**，只检查一份镜像列表很容易漏掉另一组。代理客户端决定流量从哪里出去，pacman 决定先请求哪个服务器。

## 1. 先看当前生效的镜像

下面的检查不需要管理员权限，也不会刷新软件包数据库。

```bash
omarchy version
omarchy channel current
omarchy region
for repo in omarchy core extra multilib; do
  printf '\n[%s]\n' "$repo"
  pacman-conf -r "$repo" Server
done
```

这次实测的频道为 `stable`，区域为 `global`。两组仓库都配了国内备用源。

| 下载对象 | 第一选择 | 备用 | 查看位置 |
| --- | --- | --- | --- |
| Omarchy 自有包及 `omarchy.db` | `pkgs.omarchy.org` | `pkgs.omarchy.cn` | `/etc/pacman.conf` 的 `[omarchy]` 段 |
| `core`、`extra`、`multilib` | `stable-mirror.omarchy.org` | `stable-mirror.omarchy.cn` | 上述三个仓库共用的 `/etc/pacman.d/mirrorlist` |

[pacman-conf](https://man.archlinux.org/man/pacman-conf.8.en) 会展开 `Include` 和路径变量。看每组的第一行就知道谁排在前面。首选源慢但仍在传输时，备用源可能一直用不上。区域显示 `global` 也可以有国内镜像。

## 2. 分别测两个仓库的真实索引

先检查 `omarchy.db` 和 `core.db`。命令会逐个请求当前配置的源，只把结果打印到终端。若报错的是 `extra.db`，将第一行中的 `core` 改成 `extra`，注意索引较大。

```bash
for repo in omarchy core; do
  while read -r server; do
    printf '%s ' "$server"
    curl -q -fsSL --max-time 15 -o /dev/null -w '%{http_code} %{size_download} bytes %{time_total}s\n' "$server/$repo.db"
  done < <(pacman-conf -r "$repo" Server)
done
```

每行依次显示服务器、响应码、下载字节数和总耗时。重点看同一仓库的两个结果。返回 `200` 且下载量大于零是第一步，有些网络会返回登录网页，还要检查内容。

下面再测一次，跳过 curl 的显式代理，直接在内存中读取归档目录，统计软件包描述文件。

```bash
(
  set -o pipefail
  for repo in omarchy core; do
    while read -r server; do
      printf '%s ' "$server"
      if curl -q --noproxy '*' -fsSL --max-time 30 "$server/$repo.db" |
        bsdtar -tf - | grep -c '/desc$'; then
        echo '索引可读'
      else
        echo '检查连接或响应内容'
      fi
    done < <(pacman-conf -r "$repo" Server)
  done
)
```

2026-12-27 本机复测，四个请求均返回 `200`。第二轮两份 `omarchy.db` 各读出 465 条描述，两份 `core.db` 各读出 300 条。数量会随更新变化，条目数相同也不能证明两份索引完全一致。

## 3. 根据结果决定是否调整分流

| 现象 | 怎么判断 |
| --- | --- |
| 两组都可用 | 保留现状，直接走正常更新流程。单次测速只反映当时的网络。 |
| 只有 `omarchy.db` 失败 | 先排查 `pkgs.omarchy.*` 这组。改 Arch 的镜像列表对它无效。 |
| 只有 `core.db`、`extra.db` 或 `multilib.db` 失败 | 检查 `stable-mirror.omarchy.*` 这组，以及具体报错的索引或软件包。 |
| 一般请求失败，跳过显式代理后能读出索引 | 在代理客户端的连接记录里按上表四个完整域名过滤，检查实际出口、命中规则和重定向后的目标。第二轮超时放宽到 30 秒，比较前先统一超时再复测。 |
| 系统包成功，后面卡在 GitHub 或构建下载 | 检查失败步骤的实际下载域名。AUR（Arch User Repository，Arch 用户仓库）和 mise 工具下载可能使用各自的上游。 |

如果在代理客户端做分流，可以把两个 `.cn` 完整域名作为一组，两个 `.org` 完整域名作为另一组，分别核对哪条线路可用。`--noproxy '*'` 只让 curl 跳过显式代理，透明代理仍可能接管连接。终端和提权后的更新进程也可能使用不同的网络环境。此次没有确认代理客户端为这四个域名设置了专属规则。

## 4. 对照国内优先和全球优先

这里是本机启用的两段配置摘录。保留 [pacman 的变量](https://man.archlinux.org/man/pacman.conf.5.en) `$repo` 和 `$arch`，由它按仓库名与架构展开。不要用摘录覆盖整个配置文件。

`/etc/pacman.conf` 中的自有仓库

```ini
[omarchy]
Server = https://pkgs.omarchy.org/stable/$arch
Server = https://pkgs.omarchy.cn/stable/$arch
```

`/etc/pacman.d/mirrorlist` 中的系统包镜像

```ini
Server = https://stable-mirror.omarchy.org/$repo/os/$arch
Server = https://stable-mirror.omarchy.cn/$repo/os/$arch
```

国内优先时，两组各自把 `.cn` 放在第一行，`.org` 保留作备用。可以先用下面的只读命令查看本机随包提供的中国区首选源。仅适用于本文的架构和频道。

```bash
cat /usr/share/omarchy/default/regions/cn/pacman/{omarchy,mirrorlist}-stable.prepend
```

这台机器在独立配置中验证了国内优先的解析顺序，实际系统仍保持全球优先。若希望采用整套中国区配置，先了解 `omarchy region set cn` 的范围。这个版本会同时处理开发工具源、应用入口、仓库配置并启动更新。`omarchy region set global` 也会重新应用区域默认值，无法还原个人定制。两条切换命令均未在本次核验中执行。

**不要用 `omarchy refresh pacman` 测速。** 它会重新生成两份配置并发起软件包事务。如果之前有自定义源，先保留个人备份，刷新或切换频道后重新运行第 1 步。不要改动 `/usr/share/omarchy/` 下的模板。

## 5. 正式更新与复查

保存工作、接通电源，确认系统盘有足够空间后，在交互终端执行以下命令。

```bash
omarchy update
```

Omarchy 会尝试创建快照，协调系统包更新、迁移和启动检查。留意快照是否成功，以及末尾是否还有可选工具更新失败的提示。不要用单独的 `pacman -Syu` 或 `yay -Syu` 替代这套流程。

```bash
omarchy version
pacman -Q omarchy
grep -F 'upgraded omarchy (' /var/log/pacman.log | tail -n 3
```

本机软件包日志记录了 2026-12-26 从 `4.6.1-1` 升到 `4.6.3-1`。这条记录只确认版本变化，无法确定当时每个包从哪个站点下载。次日复核了配置和索引，未重复升级。

若更新中断，先在本机查看 `/tmp/omarchy-update.log`（如果仍存在），记下第一处失败的步骤、域名和错误码。不要公开完整日志、代理订阅或认证信息，也不要关闭签名校验。
