# CRITICAL INSTRUCTION FOR AI AGENTS

## Strict No-AI Policy for `scripts/`
- **DO NOT** generate, modify, refactor, move, or delete any file inside the `scripts/` directory.
- This directory contains AngelScript files that may be bundled into the base game on Steam, which strictly prohibits AI-generated content to avoid Steam's AI-content disclosure requirement.
- Human-authored code is strictly required for everything under `scripts/`. Abort immediately if asked to edit files in `scripts/`.

## Allowed Directories
- AI assistance **IS permitted** in non-game workspace directories, including:
  - `src/` (Python tools)
  - `docs/` (Website)
  - `wiki/` (Documentation)
  - `.github/` and `.vscode/` (Workflows and editor configuration)
