# Agent Instructions

This workspace is used to verify the local Everything Claude Code and Superpowers setup for Codex, Claude Code, and VS Code agents.

## Shared Workflow

- Check available skills or instructions before starting non-trivial work.
- Use Superpowers-style planning for ambiguous tasks: clarify intent, write a concrete plan, then implement.
- Prefer evidence over claims: inspect files, run relevant checks, and report what passed or could not be run.
- For code changes, keep edits scoped and reversible.

## ECC Practices

- Search first with fast tools such as `rg` before changing code.
- Treat security-sensitive changes cautiously: preserve secrets, avoid logging credentials, and call out risky assumptions.
- In review mode, lead with concrete findings and file/line references.
- For TypeScript and Python work, follow the local project tooling rather than introducing new frameworks.

## Local Verification

- Codex should read this file as repo-level `AGENTS.md`.
- VS Code Copilot should also see `.github/copilot-instructions.md`.
- Claude Code should prefer the installed Claude plugins and any project `CLAUDE.md` files when present.
