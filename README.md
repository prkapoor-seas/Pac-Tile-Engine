# Pac-Tile Engine

**A data-driven 2D game engine built in D and SDL3, demonstrated through a classic maze-game project.**

*Building Game Engines · Fall 2025 · Collaborative final project*

[Project website & screenshots](https://gameenginesfinalproject.netlify.app/) · [Video demonstration](https://youtu.be/li-Ob4iX_2Q) · [Engine documentation](https://gameenginesfinalproject.netlify.app/enginedocument/html/)

## Overview

Pac-Tile Engine explores how reusable engine systems, scene tooling, and gameplay logic can be separated in a tile-based game. The final project demonstrates the engine through Pac-Man gameplay, with a scene editor that supports level creation and a component-based runtime that organizes game entities.

This repository includes the final deliverable from the team's latest main branch (December 2025), rather than the earlier beta: engine source, game assets, level data, and the original Windows build.

## Quick start (Windows)

### Clone and play

The original final-release Windows executable and required SDL DLLs are included alongside the game assets.

Open PowerShell and run:

```powershell
git clone https://github.com/prkapoor-seas/Pac-Tile-Engine.git
cd Pac-Tile-Engine/Engine
.\prog.exe
```

Run the game from the `Engine` directory so that it finds the bundled assets and level data. Select one of the default levels or use the custom tilemap editor. During gameplay, use the arrow keys to move.

### Build from source

Requirements: Windows, Git, a D compiler and DUB. Install a D toolchain from [dlang.org](https://dlang.org/download.html) and make sure `dub` is available on your PATH.

From the cloned repository:

```powershell
cd Engine
dub
```

DUB resolves the project's dependencies and builds and runs the game. The original `dub.json` and `dub.selections.json` are included, along with the SDL3 and SDL3_ttf runtime libraries. To build without launching the game, run `dub build`.

The packaged executable is the original final-deliverable build; it has not been rebuilt as part of this showcase. Windows is the original target platform; other platforms have not been verified.

## Repository structure

| Path | Contents |
| --- | --- |
| `Engine/source/` | Engine runtime, scene and resource managers, game objects, components, UI, and tilemap tools |
| `Engine/assets/` | Required images, fonts, and audio |
| `Engine/level_export_*.json` | Level layouts and prefab data |
| `Engine/pacman_animation.json` | Animation metadata |
| `Engine/dub.json` | DUB build configuration |
| `Engine/dub.selections.json` | Resolved dependency versions |
| `Engine/prog.exe` | Original Windows executable |
| `Engine/SDL3.dll`, `Engine/SDL3_ttf.dll` | Windows runtime libraries |

## Engineering highlights

| Subsystem | Design |
| --- | --- |
| Game runtime | Game loop and SDL3 integration for input, rendering, and application lifecycle. |
| Scene management | Scene trees and hierarchical transformations organize game objects. |
| Component architecture | Game objects use distinct components for transforms, sprite rendering, animation, cameras, collision, and scripts. |
| Level tooling | Tilemap editing and scene tooling support data-driven level creation, with JSON level exports and prefabs. |
| Resource management | Dedicated resource management separates asset handling from gameplay behavior. |
| Gameplay scripting | Script components and a registry help decouple behaviors from general engine functionality. |

## Architecture at a glance

```mermaid
flowchart TD
    A[Game application and loop] --> B[Scene management]
    A --> C[SDL3 integration]
    B --> D[Scene tree and game objects]
    D --> E[Components and scripts]
    F[Tilemap and scene tooling] --> B
    E --> G[Rendering, animation and collision]
```

*Conceptual overview of the engine; consult the published engine documentation for detailed interfaces and class relationships.*

## Technology stack

- **D** — engine and gameplay implementation
- **SDL3 / SDL3_ttf** — multimedia and text support
- **DUB** — project build and dependency management
- **JSON** — level and animation data
- **Git / GitHub** — collaborative development and version control

## See it in action

The [public project website](https://gameenginesfinalproject.netlify.app/) includes gameplay screenshots, a video walkthrough, engine architecture materials, documentation, and the team's published downloadable build. The final source project is also included in this repository and targets Windows.

## Project context

This was a collaborative university game-engine project. The final game and engine files are published here with permission, while the original team's repository, history, earlier coursework, and debug symbols are not included. The original build configuration labels the project proprietary; this repository does not add an open-source license or grant additional redistribution rights. The game is presented as an educational demonstration, and third-party names and assets remain the property of their respective owners.

