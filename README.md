# Planet Merge

A casual mobile drop-and-merge puzzle game built in **Godot 4.6**, inspired by Suika Game / Fruit Combiner — with a space and planetary theme.

## Gameplay

Drop planets into a container and merge matching ones to evolve them into larger celestial bodies. Stack strategically — if the pile reaches the danger line for too long, it's game over.

### Planet Tiers (smallest to largest)

| Tier | Planet | Dropped? | Special |
|------|--------|----------|---------|
| 1 | Asteroid | Yes | — |
| 2 | Meteorite | Yes | — |
| 3 | Moon | Yes | — |
| 4 | Mercury | Yes | — |
| 5 | Mars | Yes | Rarest drop (2%) |
| 6 | Earth | Merge only | — |
| 7 | Neptune | Merge only | — |
| 8 | Saturn | Merge only | Animated rings |
| 9 | Uranus | Merge only | — |
| 10 | Jupiter | Merge only | Cloud bands |
| 11 | Sun | Merge only | Radiant glow + 500pt bonus |

Two planets of the same tier touching will merge into the next tier. Tiers 6–11 can only be obtained through merging.

## Controls

| Input | Action |
|-------|--------|
| Mouse move / Touch | Aim drop position |
| Left click / Tap | Drop planet |
| Arrow keys | Move aim left/right |
| Space | Drop planet |

## Features

- 11 planet tiers with procedurally drawn organic blob shapes
- Animated faces reacting to falling, hitting, and merging
- Animated starfield with random comets and meteors
- Merge shockwave pushes nearby planets outward
- Particle burst on merge
- Evolution bar showing all 11 tiers
- Score tracking (tier² × 10 per merge) with high score persistence
- Game over detection with restart
- Portrait mode (480×854) optimised for mobile

## Project Structure

```
planet-merge/
  scenes/
    game.tscn             Main game scene
  scripts/
    game.gd               Game manager — drop logic, merging, UI, walls
    planet.gd             Planet physics, blob shape, animation, merging
    background.gd         Starfield + animated comets/meteors
  assets/
    planets/
      face_sheet.png      4×4 sprite sheet (idle, fall, hit, merge)
      face_cutout.gdshader  Custom shader for face rendering
  server/                 MCP server (TypeScript/Node.js)
    src/
      index.ts            Entry point — registers tools and resources
      tools/              Claude tools (script, scene, node, editor ops)
      resources/          Context resources (project state, scene info)
      utils/              Godot WebSocket connection manager
  addons/
    godot_mcp/            Godot editor plugin — WebSocket bridge to Claude
  docs/                   Architecture, command reference, setup guides
```

## Getting Started

### Run the Game

Open `project.godot` in Godot 4.6 and press **Play**.

### MCP Server (AI Integration)

The server enables Claude AI to read and modify the project in real time via the Model Context Protocol.

**Prerequisites:** Node.js 18+

```bash
cd server
npm install
npm run build
npm run start
```

Dev mode (auto-rebuild on changes):

```bash
cd server
npm run dev
```

The MCP server connects to the Godot editor addon over WebSocket on `localhost:9080`. Enable the **Godot MCP** plugin in the Godot editor first (`Project → Project Settings → Plugins`).

## Architecture

```
Claude AI  ←→  MCP Server (stdio)  ←→  WebSocket :9080  ←→  Godot MCP Addon  ←→  Godot Editor
```

The MCP server exposes tools for creating/editing scripts, scenes, and nodes. The Godot addon runs a WebSocket server inside the editor and executes commands against the live Godot API.

## Built With

- Godot Engine 4.6 (GDScript, RigidBody2D physics)
- TypeScript / Node.js (MCP server)
- [FastMCP](https://github.com/punkpeye/fastmcp) — MCP framework
- Developed with Claude AI via Godot MCP integration

## Physics Settings

| Setting | Value |
|---------|-------|
| Gravity | 1400 |
| Bounce | 0.08 |
| Friction | 0.9 |
| Linear Damp | 1.2 |
| Angular Damp | 4.0 |
| CCD Mode | Cast Shape |
