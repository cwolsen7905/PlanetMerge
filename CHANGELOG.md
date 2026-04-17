# Changelog

All notable changes to Planet Merge will be documented here.

## [Unreleased]

## [0.1.0] - 2026-04-17

### Added
- Core drop-and-merge gameplay with 11 planet tiers (Asteroid → Sun)
- RigidBody2D physics with tuned bounce, friction, and damping
- Procedural organic blob shapes using sine wave deformation per tier
- Animated sprite faces (idle, falling, hit, merge) via 4×4 sprite sheet
- Merge shockwave pushes nearby planets outward
- Particle burst effect on merge
- Danger zone detection — game over if pile stays above line for 1.5 seconds
- Score tracking (tier² × 10 per merge) with +500 bonus on Sun creation
- High score persistence via `user://highscore.dat`
- Animated starfield background with comets and meteors
- Evolution bar showing all 11 tiers
- Game over screen with final score, high score, and restart button
- Portrait mode layout (480×854) optimised for mobile
- Keyboard (arrow keys + space) and mouse/touch input support
- Godot MCP addon — WebSocket bridge enabling Claude AI to modify the project in real time
- TypeScript/Node.js MCP server exposing tools for script, scene, node, and editor operations
- Project documentation (architecture, command reference, getting started, installation guide)
