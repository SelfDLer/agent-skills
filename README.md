# agent-skills

个人提效用 AI Agent Skills 仓库，沉淀可复用的工程 Runbook、自动化脚本与配置模板。

仓库采用标准 `skills/<name>/SKILL.md` 结构并附带 `plugin.json`，既可作为完整 **Antigravity Plugin** 一键挂载，也可将 `skills/` 目录复用到 Claude Code、Cursor、Codex 等支持 `SKILL.md` 规范的客户端。

---

## 目录结构

```text
agent-skills/
├── plugin.json                  # Antigravity Plugin 清单（支持整体启停）
├── install.ps1                  # Windows 一键挂载/卸载脚本（使用 Junction，无需管理员权限）
├── install.sh                   # macOS / Linux 一键软链/卸载脚本
├── templates/
│   └── skill-template/          # 新建 Skill 模板（放在 skills/ 之外，避免被加载器误扫描）
│       └── SKILL.md
├── rules/
│   └── AGENTS.md                # 全局常驻规则（随 Plugin 启用后每轮对话自动生效）
└── skills/                      # 正式生效的个人 Skills
    └── shared-linux-env/        # 在共用 root 的共享 Linux 服务器搭建配置隔离的个人开发环境
        ├── SKILL.md
        ├── resources/           # start-zsh / work-net / README 模板
        └── references/          # 验收与隔离检查清单
```

---

## 技能索引

| Skill | 适用场景 | 路径 |
| :--- | :--- | :--- |
| `shared-linux-env` | 在多人共用 `root` 的共享 Linux 服务器（含 GPU/NPU 环境）搭建配置隔离的个人开发环境（独立 Zsh/OMZ、Conda、uv、目录规范、`work-net` 网络管理与完整验收文档） | [skills/shared-linux-env/SKILL.md](./skills/shared-linux-env/SKILL.md) |

---

## 快速挂载（改完即生效）

使用符号链接 / 目录联接将仓库挂载到本机配置目录，日常只需 `git pull` / `git push` 即可多端同步。

### Windows (PowerShell)

```powershell
# 1. 默认：作为 Antigravity Plugin 挂载到 ~/.gemini/config/plugins/selfdler-agent-skills
.\install.ps1

# 2. 按需单独挂载 skills/* 到其他客户端（支持 agy-skills, claude, cursor, codex）
.\install.ps1 -Target claude
.\install.ps1 -Target cursor

# 卸载挂载（仅删除软链/联接，不影响仓库文件）
.\install.ps1 -Uninstall
```

### macOS / Linux

```bash
chmod +x install.sh

# 1. 默认：作为 Antigravity Plugin 挂载
./install.sh

# 2. 按需单独挂载 skills/* 到其他客户端（agy-plugin | agy-skills | claude | cursor | codex）
./install.sh --target claude

# 卸载挂载
./install.sh --uninstall
```

---

## 如何新增一个 Skill

1. 复制模板目录到 `skills/<your-skill-name>/`（全小写短横线命名）：
   ```powershell
   Copy-Item -Recurse .\templates\skill-template .\skills\my-new-skill
   ```
2. 编辑 `SKILL.md`：
   * `name` 与目录名保持一致。
   * `description` 写清楚 **做什么 + 什么时候触发**（Agent 依据它决定是否激活）。
   * 保持主文件精简：长文档放 `references/`，可复用模板放 `resources/`，可执行脚本放 `scripts/`。
3. 更新本 `README.md` 的技能索引表，提交并推送。

> **安全提醒**：绝不将私钥、Token、内网密码或个人敏感配置提交到仓库。需要凭据时，在 Skill 中引导读取环境变量或本机已登录 CLI。

---

## 常驻规则 (`rules/AGENTS.md`)

跨任务始终需要遵守的硬性约束统一维护在 [rules/AGENTS.md](./rules/AGENTS.md)（纯 Markdown，无 frontmatter）。当仓库以 Antigravity Plugin 形式启用时，该文件会在每轮对话自动生效。
