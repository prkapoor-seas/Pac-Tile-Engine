# Pac-Tile Engine

**A data-driven 2D game engine built in D and SDL3, demonstrated through a classic maze-game project.**

*Building Game Engines · Fall 2025 · Collaborative final project*

[Project website & screenshots](https://gameenginesfinalproject.netlify.app/) · [Video demonstration](https://youtu.be/li-Ob4iX_2Q) · [Engine documentation](https://gameenginesfinalproject.netlify.app/enginedocument/html/)

## Overview

Pac-Tile Engine explores how reusable engine systems, scene tooling, and gameplay logic can be separated in a tile-based game. The final project demonstrates the engine through Pac-Man gameplay, with a scene editor that supports level creation and a component-based runtime that organizes game entities.

This showcase describes the final deliverable on the team's latest main branch (December 2025), rather than the earlier beta.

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

The [public project website](https://gameenginesfinalproject.netlify.app/) includes gameplay screenshots, a video walkthrough, engine architecture materials, documentation, and the team's published downloadable build. The final source project targets Windows and is built with DUB.

## Project context

This was a collaborative university game-engine project. This public repository is a portfolio and documentation showcase, not a distribution of the private team source repository. It highlights the team's engineering work without presenting the project as a solo implementation.

