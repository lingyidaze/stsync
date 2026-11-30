# STSync

STSync 是给 SillyTavern、Luker 和 TauriTavern 用的云端同步工具。它可以把酒馆数据上传到你的服务器，或从服务器下载到其他设备，让手机和电脑共用同一份数据。

> 本项目为第三方项目，与 SillyTavern、Luker、TauriTavern、TT-Sync 的官方团队无隶属关系。

## 特性

- **多酒馆互通**：支持 SillyTavern、Luker 和 TauriTavern 连接同一台服务器、共用同一份数据。
- **全量数据同步**：角色卡、聊天记录、群组、用户角色、世界书、预设、快速回复、外观、扩展、向量库、设置与密钥、Luker 专属数据（卡片应用、技能）都能同步。
- **省流量、能续传**：只传输有改动的部分；中途断网重来时，已传完的数据自动跳过，还会自动压缩。
- **两种同步模式**：「增量」只添新改旧、不删文件，自带防误覆盖保护；「镜像」让两边完全一致。
- **配对简单又安全**：填入服务器地址和 API Key（连接口令）就能配对；常用设备连好后可一键锁死新设备接入。

## 快速开始

跟着下面 4 步走，大约 10 分钟就能用上。

### 第 1 步：准备一台服务器

1. 买一台最便宜的云服务器（系统选 **Debian** 或 **Ubuntu**），记下 **公网 IP** 和 **root 密码**。
2. 在电脑终端运行 `ssh root@你的IP`（或用 FinalShell、Termius 等软件）登录服务器。

### 第 2 步：在服务器上安装 STSync

1. 复制下面的命令到服务器终端回车运行（也可以用 Docker 部署，见[进阶安装](#docker-部署)）：

   ```sh
   curl -fsSL https://raw.githubusercontent.com/lingyidaze/stsync/main/install.sh | sudo sh
   ```

   > **国内服务器连不上 GitHub？** 改用下面这条命令，更多方式见[国内网络与离线安装](#国内网络与离线安装)：
   > ```sh
   > curl -fsSL https://cdn.jsdelivr.net/gh/lingyidaze/stsync@main/install.sh | sudo sh
   > ```

2. 安装完成后，屏幕会显示**服务器地址**（如 `https://1.2.3.4:8443`）、**API Key**（连接口令，以 `sts1.` 开头）以及升级和卸载命令。先把地址和 API Key 复制保存好，忘了可以随时运行 `stsync key` 查看。
3. 去云服务器网页控制台的「**安全组 / 防火墙**」里放行 **TCP 8443** 端口，否则酒馆连不上。

### 第 3 步：在酒馆里安装插件

- **手机（Termux）或 Linux / macOS 上的 SillyTavern / Luker**：
  1. 在终端运行下面命令，会自动找到酒馆并装好扩展与服务端插件：
     ```sh
     curl -fsSL https://raw.githubusercontent.com/lingyidaze/stsync/main/st-install.sh | sh
     ```
     *提示没有 `curl` 时先运行 `pkg install curl git nodejs`；Termux 连不上 GitHub 见[国内网络与离线安装](#国内网络与离线安装)。*
  2. 重启酒馆（例如在 Termux 按 `Ctrl+C` 停止后，运行 `cd ~/SillyTavern && ./start.sh`）。

- **Windows 电脑上的 SillyTavern / Luker**：
  1. 打开酒馆 → 顶部「扩展」（积木图标）→「安装扩展」，填入 `https://github.com/lingyidaze/stsync` 安装。
  2. 在酒馆根目录打开命令行（地址栏输入 `cmd` 回车），运行下面命令安装服务端插件（只需装一次，以后随扩展自动更新）：
     ```sh
     node data/default-user/extensions/stsync/st-plugin/install.mjs
     ```
  3. 重启酒馆。

- **TauriTavern**：直接在扩展页填入 `https://github.com/lingyidaze/stsync` 安装，不需要装服务端插件。

### 第 4 步：连接并同步

1. 打开酒馆扩展页的「**STSync**」，确认顶部「后端检测」显示绿色正常（异常时照卡片里的命令修复）。
2. 填入第 2 步保存的**服务器地址**和 **API Key**，点「连接」。
3. 点「**上传到云端**」把本机数据传上去，或点「**从云端下载**」把云端数据拉下来。
4. 所有常用设备都连好后，建议在服务器运行 `stsync lock` 关闭新设备接入，别人就算拿到 Key 也连不进来。

## 日常使用

### 面板说明

- **后端检测**：显示服务端插件（或 TauriTavern 内置同步组件）是否正常；异常时会直接给出带复制按钮的修复命令。若使用其他未验证过的酒馆分支，会提示「未识别的酒馆」，建议先备份数据并用增量模式试用。
- **连接卡片**：显示服务器地址和上次同步时间，点小眼睛图标可打码隐藏地址，也可随时修改地址或断开连接。
- **云端数据**：展开可查看云端总数据量、Luker 专属和 TauriTavern 专属数据大小（仅在 SillyTavern / Luker 端显示）。
- **同步进度**：显示当前步骤、速度、剩余时间和跳过无需传输的数据量；同步时刷新网页会自动接上进度，网络短暂波动会自动重试。

### 增量与镜像模式

- **增量模式（日常推荐）**：只添加新文件、更新改过的文件，不会删除任何东西。自带**冲突保护**：对方较新或两边都改过的文件会自动跳过，防止旧数据覆盖新数据（结果卡片会列出跳过的文件，也可点强制按钮覆盖）。
- **镜像模式**：让目标端和源端完全一致，多出来的文件会被删掉（上传删云端多余文件，下载删本机多余文件）。只在你想彻底清理多余旧文件时使用。
- **自动备份与默认排除**：下载时本机被覆盖或删除的文件会先备份到 `data/_stsync/<用户>/trash`（保留 7 天）；服务器端也有 7 天回收站。酒馆自带的 `backups` 自动备份目录、`.git`、`node_modules` 和 STSync 扩展自身默认不同步、不互删。

### 多设备同步推荐流程

1. **首次汇总**：在各设备上依次用「**增量**」模式点一次「上传」把数据合并到云端，再各点一次「下载」。
2. **日常换设备**：拿起设备先点「**下载**」，用完换设备前点「**上传**」。

## 常见问题

| 现象 | 解决办法 |
|---|---|
| 连接超时、连不上 | 检查云服务器控制台的「安全组 / 防火墙」是否放行了 TCP 8443 端口 |
| 提示「API Key 无效」或「已关闭新设备接入」 | 在服务器运行 `stsync unlock 30`，30 分钟内重新连接 |
| 提示「本机时间与服务器相差超过 2 分钟」 | 把设备系统时间设为自动同步 |
| 提示「未检测到服务端插件」或「版本过旧」 | 复制面板「后端检测」卡片里的修复命令运行，重启酒馆后点「重新检测」 |
| 忘了服务器地址或 API Key | 在服务器运行 `stsync key`（Docker 运行 `docker exec stsync stsync key`） |
| 一行命令找不到 Luker 或其他酒馆目录 | 把酒馆路径写在命令最后：`... \| sh -s -- ~/Luker` |
| 提示「已跳过 N 个文件」 | 对方文件较新或两边都改过；一般先下载再上传，或点结果卡片里的强制覆盖按钮 |
| 提示「设备 ID 已被另一台设备使用」 | 多见于直接复制了其他设备的数据目录；在服务器运行 `stsync revoke` 移除旧设备后重连 |
| 国内服务器或手机 Termux 连不上 GitHub | 改用国内镜像命令或离线安装包，见[国内网络与离线安装](#国内网络与离线安装) |

## 升级与卸载

### 升级

- **服务端**：在服务器重新运行安装命令即可，已完成步骤会自动跳过，数据、端口和 API Key 全部保留：
  ```sh
  curl -fsSL https://raw.githubusercontent.com/lingyidaze/stsync/main/install.sh | sudo sh
  ```
- **酒馆端**：在扩展页更新 STSync 即可（SillyTavern / Luker 更新后重启酒馆，服务端插件会自动同步更新）。

### 卸载

- **服务端**：运行 `stsync uninstall`（或 `curl -fsSL https://raw.githubusercontent.com/lingyidaze/stsync/main/uninstall.sh | sudo sh`）。会删除服务、程序和 `/srv/stsync` 下的全部云端数据（共用数据模式下不会动酒馆目录），需保留数据请先备份 `/srv/stsync/workspace`。
- **SillyTavern / Luker 端**：Termux / Linux / macOS 运行 `curl -fsSL https://raw.githubusercontent.com/lingyidaze/stsync/main/st-uninstall.sh | sh`；Windows 关闭酒馆后手动删除 `plugins/stsync`、`data/default-user/extensions/stsync`、`data/_stsync` 三个文件夹。角色卡和聊天记录不受影响。
- **TauriTavern 端**：在扩展页删除 STSync 即可。

## 与服务器上的酒馆共用数据（如 Luker）

如果服务器上本身运行着 SillyTavern 或 Luker，可以让 STSync 直接读写它的数据目录（服务器上的酒馆无需装插件，其他设备上传后刷新网页即可看到）：

```sh
curl -fsSL https://raw.githubusercontent.com/lingyidaze/stsync/main/install.sh | sudo sh -s -- --workspace /luker
```

- 把 `/luker` 换成酒馆实际目录；已装过的服务器直接运行即可切换，建议切换前先备份酒馆的 `data` 目录。
- 服务会自动以该酒馆 `data` 目录的属主身份运行，只读写数据和扩展目录，不改动酒馆代码；卸载 STSync 时酒馆数据完好保留。
- 服务器上的酒馆正在使用时，尽量不要同时从其他设备上传。

## 服务器管理

在服务器以 `root` 运行 `stsync` 可打开交互式管理菜单，也可以直接运行子命令：

| 命令 | 说明 |
|---|---|
| `stsync` / `stsync status` | 打开交互管理面板 / 查看运行状态、端口、设备数与云端数据大小 |
| `stsync key` / `stsync rotate` | 查看服务器地址与 API Key / 更换 API Key（已连设备不受影响） |
| `stsync devices` / `stsync revoke <设备>` | 查看已接入设备 / 断开指定设备 |
| `stsync lock` / `stsync unlock [分钟]` | 关闭或开启新设备接入（可设分钟数到期自动关闭） |
| `stsync port <端口>` / `stsync host <地址>` | 修改对外端口或地址（改后需在酒馆面板点「修改」填入新地址） |
| `stsync restart` / `stsync logs [行数]` | 重启服务 / 查看最近日志 |
| `stsync trash [批次]` | 查看 7 天回收站并按提示恢复被覆盖或删除的旧文件 |
| `stsync firewall` / `stsync uninstall` | 重新应用防火墙规则 / 卸载 STSync |

主要路径：程序位于 `/opt/stsync`，云端数据位于 `/srv/stsync/workspace`，配置与证书位于 `/srv/stsync`，回收站位于 `/srv/stsync/state/trash`。

## 进阶安装

### 国内网络与离线安装

- **国内服务器一键安装**：
  ```sh
  curl -fsSL https://cdn.jsdelivr.net/gh/lingyidaze/stsync@main/install.sh | sudo sh
  ```
  脚本会自动切换国内源（Node.js 走 npmmirror、`tt-sync` 走加速代理、STSync 代码走 jsDelivr）并校验所有文件。也可加 `--gh-proxy https://ghfast.top/` 指定加速代理，或先设置代理（如 `export https_proxy=http://127.0.0.1:7890`）再用 `sudo -E sh` 运行。
- **服务器离线安装包**：从 GitHub Releases 的「离线安装包（最新）」下载 `stsync-main-linux-x64.tar.gz` 或 `linux-arm64.tar.gz`（约 35 MB，含全部依赖；不确定架构在服务器运行 `uname -m`，`x86_64` 选 x64，`aarch64` 选 arm64）。上传到服务器后用 `tar -xzf` 解压，进入目录运行 `sudo sh install.sh`。
- **手机 Termux 连不上 GitHub**（面板「后端检测」卡片里也有这条命令）：
  ```sh
  curl -fsSL https://cdn.jsdelivr.net/gh/lingyidaze/stsync@main/st-install.sh | STSYNC_GH_PROXY=https://ghfast.top/ sh
  ```

### Docker 部署

1. 启动容器（需在宿主机防火墙/安全组放行对应端口；也可用仓库里的 `docker/docker-compose.yml`，填好 `STSYNC_HOST` 后运行 `docker compose up -d`）：
   ```sh
   docker run -d --name stsync --restart unless-stopped -p 8443:8443 -e STSYNC_HOST=服务器公网IP -v /srv/stsync:/data ghcr.io/lingyidaze/stsync:latest
   ```
2. **日常管理**：查看地址和 API Key 运行 `docker exec stsync stsync key`；打开管理面板运行 `docker exec -it stsync stsync`；看日志运行 `docker logs stsync`。容器里的管理命令大多和常规安装一样（改端口、看日志、卸载会提示改用对应的 docker 做法；限时开放新设备接入在容器重启后会自动关闭）。
3. **可选配置**：改对外端口需改端口映射并同步设置 `STSYNC_PORT`（如 `-p 9443:8443 -e STSYNC_PORT=9443`）后重建容器；与服务器上的 Luker 等酒馆共用数据加 `-v /luker:/workspace -e STSYNC_WORKSPACE=/workspace`（容器会自动以该酒馆数据目录的属主身份运行）；不需要 TauriTavern 兼容时加 `-e STSYNC_TAURITAVERN=0`。
4. **升级**：运行 `docker pull ghcr.io/lingyidaze/stsync:latest` 后删除并重新创建容器，`/srv/stsync` 里的数据、证书和 API Key 都会保留。
5. **国内拉镜像慢**：从加速代理下载离线镜像包再导入（arm64 服务器把文件名换成 `linux-arm64`）：
   ```sh
   curl -fL -o stsync-docker.tar.gz https://ghfast.top/https://github.com/lingyidaze/stsync/releases/download/offline/stsync-docker-linux-x64.tar.gz
   docker load < stsync-docker.tar.gz
   ```

### 安装脚本参数与环境要求

服务端 `install.sh` 可在 `sudo sh -s --` 后追加参数：`--port <端口>`（默认 8443）、`--host <IP或域名>`、`--workspace <酒馆目录>`、`--no-tauritavern`（不装 TauriTavern 兼容组件）、`--gh-proxy <加速地址>`。SillyTavern 服务端插件需 Node 18 以上环境，其他酒馆分支可在安装命令末尾指定路径（如 `... | sh -s -- ~/MyTavern`）。

## 安全

- **传输加密与防伪造**：全程 TLS 1.3 加密，API Key 内含服务器证书指纹，连接时先校验服务器证书指纹，防止中间人拦截。
- **设备密钥签名与接入控制**：设备首次配对后使用独立密钥签名登录，前端不保存 API Key；可随时用 `stsync lock` 锁死新设备接入、`stsync rotate` 更换 Key、`stsync revoke` 断开可疑设备。
- **限速与权限隔离**：启用 ufw 时自动按 IP 限制连接频率；服务以低权限独立用户运行在系统沙箱中，仅能读写工作区。云端文件在服务器磁盘上以明文存放。

## 工作原理

- **数据分块传输**：文件按内容切分为小数据块并记录指纹，上传和下载时只传输有变化的部分，支持断点续传与传输压缩。
- **统一目录与设置互通**：云端工作区与 SillyTavern 目录结构一致；SillyTavern / Luker 与 TauriTavern 的设置格式差异会在同步时自动转换合并。
- **双协议兼容**：SillyTavern 与 Luker 通过 STSync 插件直接同步；TauriTavern 的同步请求由服务器转发给同机运行的官方 `tt-sync` 程序，共用同一份数据目录与 API Key。

## 致谢与出处

- **[TauriTavern](https://github.com/Darkatse/TauriTavern)**（作者 Darkatse，AGPL-3.0 许可证）：TauriTavern 端调用其内置同步接口；`st-plugin/lib/settings-sections.mjs` 中的设置分区规则移植自其源码。
- **[TT-Sync](https://github.com/Darkatse/TT-Sync)**（作者 C.J. Wu，MIT 许可证）：TauriTavern 兼容组件，由安装脚本从官方发行页下载并校验 SHA256 后原样运行；本仓库不包含 TT-Sync 的代码。
- **[SillyTavern](https://github.com/SillyTavern/SillyTavern)**（AGPL-3.0 许可证）：STSync 的宿主平台，前端扩展与服务端插件基于其扩展与插件接口开发。
- **[Luker](https://github.com/funnycups/Luker)**（AGPL-3.0 许可证）：SillyTavern 的分支，STSync 的适配对象之一；本仓库不包含 Luker 的代码。

STSync 为第三方项目，与上述项目的官方团队无隶属关系，所列名称仅用于说明适配与兼容对象。各上游项目的版权声明与完整许可文本见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## 许可证

STSync 以 [GNU Affero General Public License v3.0](LICENSE)（AGPL-3.0）发布。

Copyright (C) 2026 lingyidaze
