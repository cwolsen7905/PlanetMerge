# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

**Planet Merge** — a Suika-style drop-and-merge puzzle game built in **Godot 4.6** (GL Compatibility renderer, GDScript). Portrait, mobile-first (480×854). Drop planets; two of the same tier that touch merge into the next tier, evolving from Asteroid (tier 1) up to the Sun (tier 11). Tiers 6–11 are merge-only.

## Run / export

- **Run:** open `project.godot` in the Godot 4.6 editor and play the main scene (`scenes/game.tscn`), or `godot --path . scenes/game.tscn`.
- **Export:** presets in `export_presets.cfg` (git-ignored — local to each machine). Target is Android portrait.

## Architecture

Three GDScript files carry the whole game (`scripts/`):

- **`game.gd`** — game manager: the drop loop, spawn/aim logic, merge resolution, walls/container, score, high-score persistence, and game-over detection (pile crossing the danger line for too long). Start here for gameplay rules and UI.
- **`planet.gd`** — a single planet: physics body, procedurally drawn organic "blob" shape, animated face (idle/fall/hit/merge from a 4×4 sprite sheet at `assets/planets/face_sheet.png`), and the merge behavior including the shockwave that pushes neighbors outward.
- **`background.gd`** — animated starfield with random comets and meteors.

### Key rules encoded in the tiers
- 11 tiers, Asteroid → Sun. Only tiers 1–5 can be dropped (Mars is a rare 2% drop); 6–11 come only from merging.
- Score per merge is `tier² × 10`; reaching the Sun grants a 500-point bonus.
- Gravity is `1400` (`project.godot [physics]`).

## Conventions

- GDScript: `snake_case` for vars/methods, `PascalCase` for classes, type hints where practical, signals for inter-node communication.
- The game is drawn procedurally (blobs, faces, effects) rather than from prebuilt art — visual tweaks usually live in `_draw()`/animation code inside `planet.gd`, not in assets.

## Not part of the game

The `addons/godot_mcp/`, `server/`, and `docs/` trees are a per-developer Godot MCP editor tool (an AI-to-editor bridge) and are git-ignored. They are not needed to build, run, or ship the game — ignore them for gameplay work.
