# VOLTBEAT ⚡

A 4-key pixel-art rhythm game with procedurally synthesized chiptune.

**Play**: https://arlong6.github.io/voltbeat/
**Portal**: https://arlong6.github.io/lightning-game-zone/

## Controls

| Key | Lane |
|---|---|
| D | Lane 1 |
| F | Lane 2 |
| J | Lane 3 |
| K | Lane 4 |
| ESC | Pause / back |

## Build

Requires Godot 4.6.

```bash
cd src
godot --headless --export-release "Web" ../dist/index.html
```

Tests:

```bash
cd src
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit
```

## Stack

- Godot 4.6 + GDScript
- 384×216 pixel-art viewport (3x scale at 1152×648)
- gl_compatibility renderer (Web-compatible)
- jf-openhuninn font for CJK glyph coverage
- Procedural audio (square wave + envelope), no .ogg / .wav dependencies
