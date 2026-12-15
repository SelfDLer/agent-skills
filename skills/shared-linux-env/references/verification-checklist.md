# 现场勘察与验收检查清单

## A. 部署前勘察命令

```bash
# 1. 系统与架构
uname -a
cat /etc/os-release | head -n 6
df -h / /home

# 2. 现有工具与加速器栈
for cmd in zsh git curl wget tar gcc g++ make python3 conda uv; do
  printf "%-10s: %s\n" "$cmd" "$(command -v "$cmd" 2>/dev/null || echo 'missing')"
done
command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi -L || true
command -v npu-smi >/dev/null 2>&1 && npu-smi info -l || true
ls -d /usr/local/Ascend* 2>/dev/null || true

# 3. 检查个人目录现状
ls -la "{{WORK_DIR}}" 2>/dev/null || echo "Directory does not exist yet"

# 4. 检查拟用反向转发端口是否已被监听（严禁 kill 他人进程）
ss -tlnp 2>/dev/null | grep -E ":(17890|27890|7890)\b" || netstat -tlnp 2>/dev/null | grep -E ":(17890|27890|7890)\b" || true
```

---

## B. 网络源测速记录要求

交付报告中的测速表必须包含以下字段：

| 工具/对象 | 源地址 | 链路（直连/代理） | 缓存状态（冷/热） | 指标类型（元数据下载 / 包下载 / 依赖求解） | 耗时/速率 | 结论 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |

> **关键防坑**：Conda 的 `repodata.json` 下载快慢 ≠ libmamba/conda 依赖求解快慢，必须分开记录。

---

## C. 交付前必检验收项

1. **Shell 与插件**：
   * 进入 `{{WORK_DIR}}/start-zsh` 后，`echo $HOME $ZDOTDIR $XDG_CONFIG_HOME $XDG_CACHE_HOME` 均指向 `{{WORK_DIR}}`。
   * `git`、`z`、`extract`、`web-search`、`zsh-autosuggestions`、`zsh-syntax-highlighting` 全部加载且无报错。
   * 提示符简洁，不显示冗长的环境绝对路径。
2. **父 Shell 与普通登录隔离**：
   * 在父 Shell 中记录 `env | sort` 关键项（`HOME`、`PATH`、`ZDOTDIR`、`HTTP_PROXY`、`CONDARC`），执行 `{{WORK_DIR}}/start-zsh -c 'echo inside:$HOME'` 或交互进入后 `exit`，对比确认父 Shell 变量**完全一致**。
   * 新开一条不使用 `start-zsh` 的普通 SSH 会话，确认 `echo $SHELL $HOME $ZDOTDIR` 与 `/root` 公共文件修改时间均未被改动。
3. **工具与缓存落点**：
   * `which conda`、`which uv` 指向个人目录内。
   * `conda info` 确认 `envs directories` 优先指向 `{{WORK_DIR}}/environments`，`package cache` 指向 `{{WORK_DIR}}/.cache/conda/pkgs`。
   * `pip config list`、`uv cache dir`、`git config --list --show-origin` 确认配置文件与缓存均落在 `{{WORK_DIR}}` 内。
4. **`work-net` 行为**：
   * `work-net status`、`work-net check`、`work-net test`、`work-net direct` 正常执行，输出简洁。
   * 代理不可用时执行 `work-net proxy`，返回非零退出码并给出清晰提示，不写入失效 `localhost` 代理。
   * `work-net test` 执行过程中按 `Ctrl+C`（或发送 `SIGINT`），确认 `{{WORK_DIR}}/.cache/work-net-test.*` 临时目录被自动清理。
5. **文档与风险提示**：
   * `{{WORK_DIR}}/README.md` 已生成且覆盖启动/退出、目录用途、常用命令、网络排查、环境创建与删除、配置文件位置、回滚方法。
   * 最终交付说明中明确指出：**共用 `root` 时，本方案提供配置隔离，不提供权限隔离**。
