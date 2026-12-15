---
name: shared-linux-env
description: >-
  在多人共用 root 的共享 Linux 服务器（含 GPU/NPU 环境）上搭建配置隔离的个人开发环境，
  包含独立 Zsh/Oh My Zsh、Conda、uv、隔离目录结构、work-net 网络管理、完整验收与 README 文档。
  当用户要求在共享 Linux 服务器初始化个人环境、避免多人共用 root 配置污染、
  或配置隔离的远程 Shell/Python/代理环境时使用。
---

# Shared Linux Isolated Dev Environment

在多人共用 `root` 的共享 Linux 服务器上，通过专用入口脚本建立**配置隔离**（非权限隔离）的个人开发环境，使 Shell、Python/Conda/uv、Git、缓存和网络配置全部落在个人工作目录内，不影响公共环境和其他用户。

> **执行原则**：不要仅输出方案。先探测服务器架构、操作系统、现有工具与网络状况，再按实测结果直接完成安装、配置、验证与交付文档；仅在遇到真正缺失的关键信息时询问用户。

---

## Step 0: 收集必要参数

先从用户消息或本机 SSH 配置提取参数，缺失项才向用户确认：

* **SSH 别名 / 连接目标**（必填）：如 `<server-alias>`
* **登录用户**（默认 `root`）
* **个人工作目录**（必填）：通常为 `/home/<个人标识>`
* **本机系统与终端**（按实际识别，如 Windows PowerShell / macOS / Linux）
* **本机 HTTP 代理端口**（可选，如 `7890`；若用户无代理，跳过所有代理与反向转发配置）

---

## 硬性红线（全流程必须遵守）

1. **目录内闭环**：所有新增文件和配置尽量保存在个人工作目录内。
2. **零公共污染**：严禁修改 `/root` 下的公共 Shell 配置（`.bashrc`、`.profile`、`.zshrc` 等），严禁修改系统默认 Shell（`chsh`），严禁覆盖系统 Python、Conda、Git、CANN 或 GPU/NPU 驱动。
3. **零进程干扰**：严禁停止、重启或修改其他人的容器、服务、端口监听进程或后台任务。
4. **先查后动、先备后改**：已有目录和个人配置必须保留；修改任何已有文件前先做备份（避免留下重复冗余备份）。
5. **目录外变更先说明**：若因系统限制必须在个人目录外安装或修改内容（例如系统包管理器补齐基础依赖），必须先说明原因与具体影响。
6. **凭据隔离**：绝不将其他用户或 `/root` 下的 SSH 私钥、Git 凭据、API Token 复制进个人环境。

---

## Step 1: 现场勘察

先连接服务器探测以下状态（具体命令参考 [verification-checklist.md](./references/verification-checklist.md)）：

1. 架构与系统：`uname -m`、`/etc/os-release`、磁盘空间（`df -h`）。
2. 现有工具：系统是否已有 `zsh`、`git`、`curl`、`tar`、`gcc`、`conda`、`python3`、GPU/NPU（`nvidia-smi` / `npu-smi` / CANN）路径。
3. 个人目录现状：检查 `<个人工作目录>` 是否已存在文件，记录需保留项。
4. 端口与网络：检查直连连通性；如启用本机代理，检查拟使用的远程反向转发端口是否被占用（发现占用时换端口，**严禁杀进程**）。

---

## Step 2: 目录规范与基础工具

1. 在 `<个人工作目录>` 下建立规范目录（已有目录直接复用，不留用途不明的 `reports/`、临时脚本或重复备份）：
   ```text
   <个人工作目录>/
   ├── projects/       # 项目代码
   ├── environments/   # 项目环境（Conda envs / uv venvs）
   ├── src/
   │   ├── weights/    # 模型权重
   │   └── datasets/   # 数据集
   ├── .local/         # 个人工具（bin、conda、zsh、omz 等）
   ├── .config/        # 个人配置（zsh、git、pip、uv、work-net）
   └── .cache/         # 个人缓存（pip、uv、conda pkgs、hf 等）
   ```
2. **独立 Conda 与 uv**：
   * 在个人目录内安装独立的 Miniforge/Miniconda（如 `.local/miniforge3`）与 `uv`（如 `.local/bin/uv`）。
   * Conda 的 `envs_dirs` 指向 `<个人工作目录>/environments`，`pkgs_dirs` 指向 `<个人工作目录>/.cache/conda/pkgs`，`.condarc` 放个人配置内，禁止自动修改 `/root/.bashrc`。
   * 不默认安装大型编译器套件，优先复用已检测到的系统编译工具。
   * 明确不同项目与 Python 版本使用独立命名环境，不向系统 Python 安装包。

---

## Step 3: 个人 Shell（Zsh + Oh My Zsh）

1. 在个人目录内安装独立 `zsh`（若系统已提供可用 `zsh` 且符合约束，可说明原因后直接复用二进制，仅将配置和 OMZ 独立放在个人目录；否则优先独立安装至 `.local/`）及 Oh My Zsh（放在 `.local/oh-my-zsh`）。
2. 基于 [start-zsh.tmpl](./resources/start-zsh.tmpl) 生成 `<个人工作目录>/start-zsh` 并赋予可执行权限：
   * **仅在运行 `start-zsh` 后**，以子进程方式设置个人 `HOME`、`ZDOTDIR`、`XDG_CONFIG_HOME`、`XDG_DATA_HOME`、`XDG_CACHE_HOME` 并启动交互式 Zsh。
   * 退出个人 Shell 后，父 Shell 的环境变量必须完全保持原样（不要用 `exec` 替换父 Shell，以便验证隔离与安全退出）。
3. 在 `.config/zsh/` 下维护配置，**明确区分交互式与脚本调用**：
   * `.zshenv`：极简路径与非交互脚本所需的最小环境变量（不打印任何输出）。
   * `.zshrc`：交互式体验（Oh My Zsh、插件、简洁提示符、Conda 懒加载或轻量初始化、`work-net` Shell 包装函数）。
4. 安装并启用以下 6 个插件：
   * 内置：`git`、`z`、`extract`、`web-search`
   * 外部（装到 `$ZSH_CUSTOM/plugins/`）：`zsh-autosuggestions`、`zsh-syntax-highlighting`
5. 提示符简洁清晰，不显示冗长的绝对环境路径。

---

## Step 4: 网络实测与 `work-net` 统一管理

1. **实测选源（禁止盲猜）**：
   * 分别实测官方源与常用国内镜像（如清华、阿里、中科大等）对 `pip`、`uv`、`conda` 的连接与下载表现。
   * 测试报告必须明确区分**直连 vs 代理**，记录**测试对象、耗时、是否命中缓存**。
   * **严禁把 Conda `repodata.json` 元数据下载速度等同于依赖求解速度**，需分开记录。
2. **隔离生效范围**：
   * `git`、`pip`、`uv`、`conda` 的镜像和代理设置全部落在个人目录配置内（如 `.config/git/config`、`.config/pip/pip.conf`、`.config/uv/uv.toml`、`.config/conda/.condarc`）。
   * 仅使用官方源或镜像作为包索引；**严禁将临时 `localhost` 转发端口固化为包索引 URL**。
3. **本机代理与 SSH 反向转发（仅在有本机代理时）**：
   * 在本机 `~/.ssh/config`（或给出清晰的本机配置片段并按用户同意写入）为 `<SSH 别名>` 配置 `RemoteForward`，先确认远端端口无冲突。
   * 代理可用时启用；代理不可用时清晰报错/提示并回退或保持直连，避免包管理器反复超时重试失效的 `localhost` 地址。
   * 按实测结果，将国内镜像域名加入 `NO_PROXY` 绕过代理。
4. **部署 `work-net` 命令**：
   * 基于 [work-net.tmpl](./resources/work-net.tmpl) 部署到 `<个人工作目录>/.local/bin/work-net`，并在 `.zshrc` 中提供同名封装函数（使 `work-net direct` / `work-net proxy` 能立即更新当前交互式 Shell 的环境变量，同时支持脚本独立调用）。
   * 至少支持 5 个子命令：`status`、`check`、`test`、`direct`、`proxy`。
   * 输出简洁易读，且具备 `INT`/`TERM`/`EXIT` trap，`Ctrl+C` 中断后自动清理本次创建的临时文件。

---

## Step 5: 验收与文档交付

按照 [verification-checklist.md](./references/verification-checklist.md) 逐项实测并记录真实结果：

1. 验证 Zsh、6 个插件、Conda、uv、Git、各包源和代理/直连切换行为。
2. 验证退出 `start-zsh` 后父 Shell 环境变量原封不动。
3. 验证不使用 `start-zsh` 的普通 SSH 登录不会加载任何个人配置。
4. 检查实际生成的配置与缓存文件全部落在 `<个人工作目录>` 内。
5. 基于 [readme.tmpl](./resources/readme.tmpl) 在 `<个人工作目录>/README.md` 写入最终使用文档。
6. 向用户汇报交付结果，必须包含：
   * 实际完成的内容与目录清单
   * 各项实测数据（含网络直连/代理对比、耗时、缓存状态）
   * 必须保留的目录外依赖（若有）
   * **明确安全提示**：多人共用 `root` 时，本方案提供**配置隔离**，不提供**权限隔离**。
