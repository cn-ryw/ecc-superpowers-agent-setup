# ECC + Superpowers Agent Setup

Windows helper for deploying [Everything Claude Code / ECC](https://github.com/affaan-m/everything-claude-code) and [Superpowers](https://github.com/obra/superpowers) for local agent workflows.

This project was built and verified for:

- **Codex CLI/App**: ECC global instructions, prompts, agent roles, MCP config additions, and native Superpowers skills.
- **Claude Code**: Superpowers and Everything Claude Code plugins.
- **VS Code Chat/Copilot**: instruction-file consumption only, via `AGENTS.md` and `.github/copilot-instructions.md`.

Important: VS Code Chat/Copilot does **not** natively load Claude Code plugins or Codex skills. This setup only gives VS Code agents readable instruction files.

## English

### What Gets Installed

The PowerShell script:

- backs up relevant user config before making changes;
- clones or updates Superpowers at `~/.codex/superpowers`;
- exposes Superpowers skills through `~/.agents/skills/superpowers` as a compatibility entry;
- clones or updates Everything Claude Code into this repository's ignored `vendor/` folder;
- installs Claude Code plugins:
  - `superpowers@claude-plugins-official`
  - `everything-claude-code@everything-claude-code`
- copies selected ECC rule packs for Claude Code:
  - `common`
  - `typescript`
  - `python`
- runs ECC's official Codex sync with Git Bash;
- appends a local managed marker to `~/.codex/AGENTS.md`;
- enables VS Code instruction-file settings without installing Copilot extensions.

### Usage

Run from PowerShell:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\scripts\install-agent-superpowers.ps1
```

For a no-network pass that only exercises local logic:

```powershell
.\scripts\install-agent-superpowers.ps1 -SkipNetwork
```

### Verification

Open a fresh Codex session after installation and ask:

```text
Run a read-only self-check. Do not modify any files.

1. Summarize the visible agent instruction sources, including repository AGENTS.md and global ~/.codex/AGENTS.md.
2. Check whether ~/.codex/AGENTS.md contains "BEGIN ECC" and "Local Agent Superpowers".
3. Count ecc-*.md files under ~/.codex/prompts.
4. List Codex agent role files under ~/.codex/agents.
5. List available Superpowers skills from ~/.codex/superpowers/skills and say whether you can use one natively.

Use PASS / WARN / FAIL.
```

Expected local result:

- ECC global instructions are visible in `~/.codex/AGENTS.md`.
- ECC prompts count is around `76`.
- Codex agent roles include `explorer`, `reviewer`, and `docs-researcher`.
- Superpowers skills are discoverable from `~/.codex/superpowers/skills`.

### Capability Boundaries

- Codex can read ECC global instructions and use generated ECC prompts/agent roles.
- Codex can natively discover Superpowers skills from `~/.codex/superpowers/skills`.
- Claude Code uses its own plugin system for ECC and Superpowers.
- VS Code Chat/Copilot reads instructions only; it does not execute ECC or Superpowers as native plugins.

### Rollback

Restore files from the latest `backups/agent-superpowers-*` directory created by the script.

Useful manual cleanup paths:

- `~/.codex/superpowers`
- `~/.agents/skills/superpowers`
- `~/.claude/rules/ecc`
- `~/.codex/prompts/ecc-*.md`
- `~/.codex/agents`

Claude Code plugins can be removed with:

```powershell
claude plugin uninstall superpowers@claude-plugins-official
claude plugin uninstall everything-claude-code@everything-claude-code
```

## 中文

### 项目用途

这个项目用于在 Windows 本机部署 **Everything Claude Code / ECC** 和 **Superpowers**，让它们服务于本地 AI 编程工作流：

- **Codex CLI/App**：接入 ECC 全局指令、prompts、agent roles、MCP 配置，并原生发现 Superpowers skills。
- **Claude Code**：通过 Claude Code 插件系统安装 ECC 和 Superpowers。
- **VS Code Chat/Copilot**：只通过 `AGENTS.md` 和 `.github/copilot-instructions.md` 读取软指令。

注意：VS Code Chat/Copilot 不能原生加载 Claude Code 插件或 Codex skills。本项目不会声称它能直接执行 ECC 或 Superpowers 插件能力。

### 安装内容

PowerShell 脚本会：

- 先备份相关用户配置；
- 克隆或更新 Superpowers 到 `~/.codex/superpowers`；
- 通过 `~/.agents/skills/superpowers` 提供兼容入口；
- 克隆或更新 Everything Claude Code 到本仓库被忽略的 `vendor/` 目录；
- 安装 Claude Code 插件：
  - `superpowers@claude-plugins-official`
  - `everything-claude-code@everything-claude-code`
- 复制 ECC 精简规则包到 Claude Code：
  - `common`
  - `typescript`
  - `python`
- 使用 Git Bash 运行 ECC 官方 Codex 同步脚本；
- 在 `~/.codex/AGENTS.md` 中追加本地托管标记；
- 启用 VS Code instruction-file 设置，但不安装或重装 Copilot 扩展。

### 使用方法

在 PowerShell 中运行：

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\scripts\install-agent-superpowers.ps1
```

如果只想做不联网的本地逻辑检查：

```powershell
.\scripts\install-agent-superpowers.ps1 -SkipNetwork
```

### 验证方法

安装后新开一个 Codex 会话，发送：

```text
请做只读自检，不要修改任何文件：

1. 检查并概括当前能看到的 agent instructions 来源，包括仓库 AGENTS.md 和全局 ~/.codex/AGENTS.md。
2. 检查 ~/.codex/AGENTS.md 是否包含 "BEGIN ECC" 和 "Local Agent Superpowers"。
3. 检查 ~/.codex/prompts 下 ecc-*.md 的数量。
4. 检查 ~/.codex/agents 下有哪些 Codex agent role 文件。
5. 列出当前可用 skills 中来自 ~/.codex/superpowers/skills 的 Superpowers skills，并说明你能否原生使用其中一个。

请用 PASS / WARN / FAIL 输出。
```

期望结果：

- `~/.codex/AGENTS.md` 中能看到 ECC 全局指令。
- `~/.codex/prompts` 下约有 `76` 个 ECC prompt。
- `~/.codex/agents` 下有 `explorer`、`reviewer`、`docs-researcher`。
- Superpowers skills 可从 `~/.codex/superpowers/skills` 被 Codex 发现。

### 能力边界

- Codex 可以读取 ECC 全局指令，并使用生成的 ECC prompts 与 agent roles。
- Codex 可以从 `~/.codex/superpowers/skills` 原生发现 Superpowers skills。
- Claude Code 通过自己的插件系统使用 ECC 和 Superpowers。
- VS Code Chat/Copilot 只读取指令文件，不会把 ECC 或 Superpowers 当作原生插件执行。

### GitHub 打包说明

本仓库刻意排除：

- `vendor/`：安装时从上游重新克隆；
- `backups/`：可能包含本机私有配置；
- `node_modules/`、日志、缓存和临时文件。

### 回滚

从脚本生成的最新 `backups/agent-superpowers-*` 目录恢复配置即可。

可手动清理的路径：

- `~/.codex/superpowers`
- `~/.agents/skills/superpowers`
- `~/.claude/rules/ecc`
- `~/.codex/prompts/ecc-*.md`
- `~/.codex/agents`

Claude Code 插件可用以下命令移除：

```powershell
claude plugin uninstall superpowers@claude-plugins-official
claude plugin uninstall everything-claude-code@everything-claude-code
```
