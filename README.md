# Code Projects — KDE Plasma Widget

A KDE Plasma 6 panel widget to quickly open your code projects in any editor, with Docker Compose integration and a the Gu7i-Selva look.

![KDE Plasma 6](https://img.shields.io/badge/KDE_Plasma-6-blue?logo=kde)
![QML](https://img.shields.io/badge/QML-Qt_6-green?logo=qt)
![License](https://img.shields.io/badge/license-MIT-lightgrey)

## Design

Gu7i-Selva "telemetry" look, shared with kde-notifications, kde-controlcenter and kde-archmenu: charcoal ground, bone text, square outlined cells, line icons, Barlow Condensed for names and JetBrains Mono for data. The popup frame and its orange corner brackets come from the Plasma theme.

1. **Orange (`#ff4f00`) is action or selection**: add, start, the active mode.
2. **Green (`#35d07f`) means "this is running"** and nothing else: the card's left rail, its status and the per-service square.
3. **Red outline is destructive**: stop, remove.

The colors live in the `pal` object of `contents/ui/main.qml`. Light mode swaps the grounds and keeps the same roles.

## Features

- Add any folder as a project with **Añadir** (native KDE folder picker)
- **Per-project editor selector** — toggle with **Editor**; opens a dropdown per card
- **Editor management** — configure the global editor list from widget settings (right-click → Configure)
- **Search/filter** — toggle **Buscar**; filters by project name, Escape to clear
- **Drag to reorder** — toggle **Mover**; grab the handle on the left side of the card header
- **Delete mode** — toggle **Quitar**; reveals the remove button per card
- Project list and editor selections persist across reboots (stored in Plasma configuration)
- Tooltips in Spanish on all buttons (requires hover)
- **Docker Compose support** — if a project contains a compose file (`docker-compose*.yml/yaml`, `compose*.yml/yaml`):
  - **Abrir / Pull / Iniciar** — on the right side of each card
  - **Iniciar** — runs `docker compose up -d`; service panel expands with live startup status
  - **Detener** — runs `docker compose down` across *all* profiles, regardless of which one is selected, so no profile-gated service (e.g. `ngrok`) is left running orphaned; also available during startup to cancel
  - **Pull** — runs `docker compose pull` to update images (opens Konsole)
  - **Chevron** — expand/collapse the service panel while Docker is running
  - **File selector** — when multiple compose files exist, the FILE row opens a dropdown to pick the active one
  - **Profile selector** — when the compose file declares `profiles:` (e.g. a service gated behind `--profile fintoc`), a PROFILE dropdown appears next to FILE; picking one adds `--profile <name>` to every compose command (`up`, `ps`, `pull`, etc.) so those services become visible and launchable. Defaults to none, matching plain `docker compose` behavior
  - Spinner (`BusyIndicator`) while `docker compose down` is in progress
- **Live startup status** — while services start, each shows a pulsing status square; transitions to solid green (running) or red (exited/dead); polls every 1s during startup, every 3s otherwise; 60s safety timeout
- **Service panel** (shown per project when Docker is running):
  - Status square per service — pulsing gray (starting) / solid green (running) / red (exited)
  - Port badge outlined when exposed
  - **LOG** — `docker compose logs -f <service>` in Konsole
  - **↺** — `docker compose restart <service>`
  - **SH** — `docker compose exec <service> sh` in Konsole (running only)
  - **BLD** — `docker compose build <service>` in Konsole
  - **🌐** — opens `http://localhost:<port>` in the browser (running + port exposed only)
  - All service buttons hidden while the service is still starting

## Preview

```
┌──────────────────────────────────────────────────┐
│ DEV PROJECTS // 7                     [+ AÑADIR] │
│ [ BUSCAR ] [ MOVER ] [ EDITOR ] [ QUITAR ]       │
├──────────────────────────────────────────────────┤
│ │ my-app                             □ APAGADO │ │
│ │ ~/Code/my-app                        [ABRIR] │ │
│ │ compose.yml                 [PULL] [INICIAR] │ │
│                                                  │
│ ┃ backend                         ■ ACTIVO [^] │ │
│ ┃ ~/Code/backend                       [ABRIR] │ │
│ ┃ 2 SVC · :3000 :5432                          │ │
│ ┃ compose.yml                 [PULL] [DETENER] │ │
│ ┃ // SERVICIOS 2                               │ │
│ ┃ ■ api    :3000   log restart shell build web │ │
├──────────────────────────────────────────────────┤
│ ■ 1 PROYECTO CORRIENDO                           │
└──────────────────────────────────────────────────┘
```

## Requirements

- KDE Plasma 6
- `plasma5support` — for Docker Compose buttons (`sudo pacman -S plasma5support`)
- `konsole` — for logs and terminal (`sudo pacman -S konsole`)
- `docker` with Compose v2 (`docker compose` subcommand)
- At least one editor with its CLI available in `$PATH` (VS Code `code`, Kate `kate`, etc.)

## Installation

```bash
git clone https://github.com/Gu7i/kde-code-projects.git
cd kde-code-projects
./install.sh
```

The script installs all dependencies, copies the widget to `~/.local/share/plasma/plasmoids/` and restarts Plasma automatically.

### Add to panel

1. Right-click on the panel → **Add Widgets**
2. Search for **Code Projects**
3. Drag it to the panel or double-click

## Project structure

```
kde-code-projects/
├── install.sh             # Installation script
├── metadata.json          # Plasma plugin metadata
└── contents/
    ├── config/
    │   ├── config.qml     # Configuration pages definition
    │   └── main.xml       # Configuration schema
    └── ui/
        ├── main.qml       # Widget UI
        └── configEditors.qml  # Editors management settings page
```

## License

MIT
