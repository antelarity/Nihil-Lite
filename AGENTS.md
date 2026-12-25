# AGENTS.md

Top-level instructions for AI agents working in this repository.

## Overview

Nihil-Rime is a fork of Nihil-Shell used only by the personal NixOS configuration Rime. Rime imports these modules directly through its `nihil` flake input. This repository is not standalone. Flakes evaluate Git-tracked files only; stage new files with `git add -N <path>` before building.

## Architecture & Hermeticity

- `modules/` - NixOS modules imported by Rime from `features/desktop/nihil/runtime.nix`. Keep imported paths stable or update Rime in the same change.
- `home/` - Home Manager modules and Quickshell shell files imported by Rime. Keep imported paths stable or update Rime in the same change.
- `theme/` - design tokens, translations, fonts, wallpapers, and asciispace scene definitions and rendering.
- `pkgs/` - fork-local derivations such as asciispace.
- `greeter/`, `sounds/`, `wallpapers/` - runtime assets used by the imported modules.
- **Rime owns configuration:** host options, user options, and aspect wiring belong in Rime. Do not add host-specific or user-specific values here.
- **One-way dependency:** Rime depends on this fork. This repository must never import or reference files in Rime.
- **No glass:** the glass feature is removed on purpose. Do not restore glass QML, shaders, backdrop services, or glass configuration paths.
- **Minimal surface:** add only files and features used by Rime. Remove dead modules, docs, installers, templates, examples, and tests instead of keeping them in sync.
- **Secrets:** never commit passwords, tokens, or SSH keys.

## Tooling & Context Conservation

- Prefix noisy shell commands with `rtk` (for example, `rtk git status`) to compress output.
- Offload large output processing to local `qwen "<prompt>"` via stdin (for example, `nix flake show | qwen "summarize outputs"`). Use this instead of reading raw logs, diffs, or command output directly into context; it is free and saves context budget.
- Use `ast-grep` for structural code queries; use `rg` for literal strings, comments, and non-code files.
- Use web search only when local inspection requires more context.

## Style & Formatting

- **ASCII only:** Use only standard ASCII characters in code and responses unless non-ASCII characters are strictly required (such as locale strings or user names).
- **Comments:** Write comments in all lowercase (`# non-obvious constraint`). Comment only non-obvious constraints or temporary workarounds, never what code does.
- **Prose:** Aim for ASD-STE100 style: active voice, one idea per sentence, no hedging. Keep responses concise and direct.

## Verification

- Fork changes affect Rime. Commit and push this repository, update the `nihil` input in Rime's `flake.lock`, then run `rtk colmena build --on rime` from `/home/antelarity/Rime` before reporting success.
