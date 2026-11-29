# HanuCars

**Play it: https://alcariss.github.io/HanuCars/**

A small Re-Volt-inspired racing game starring LEGO Duplo toy cars. Seven hand-modelled cars, one or two
players on a split screen, computer opponents, weapons (turbo, shield, rocket, bomb), jumps, a shortcut and
rolling balls. Explosions shoot bricks off the cars and they stay on the track as obstacles.
Built with Godot 4 (GDScript); runs natively and in the browser (WebGL 2).

> Unofficial fan project. Not affiliated with, endorsed by or sponsored by LEGO or Acclaim.

## Controls
| | Player 1 | Player 2 |
|---|---|---|
| throttle / brake | W / S | ↑ / ↓ (gamepad: triggers) |
| steer | A / D | ← / → (gamepad: left stick) |
| handbrake (drift) | Space | Right Ctrl (gamepad: X) |
| weapon | E | / (gamepad: A) |
| reset onto the road | R | Enter (gamepad: Y) |

Pick a weapon box (the icon shows what is inside) to get a weapon. Menu: W / S switches 1 or 2 players, A / D or ← / → choose the car, Space / Enter starts.

## Run, test, build
```
tools/install_godot.sh              # once: downloads Godot 4.7 to ~/.local/opt/godot (no sudo)
~/.local/opt/godot/godot --path .   # play natively
tools/test.sh [file-filter]         # headless test suite
tools/build_site.sh                 # web export + intro page into build/site (needs Godot web export templates)
```

## Layout
- `scripts/`, `scenes/`, `assets/cars/` — the game. Cars are procedurally modelled glTF files split into bricks.
- `web/intro/` — the Three.js title screen (PLAY opens the game with the chosen car).
- `tests/` — headless physics and rules tests (`tools/test.sh`).
- `docs/`, `.scratch/` — design notes, plan and the spec/tickets of the "feel and fun" iteration.

## Known imperfections
The car4 model is a smooth, higher-polygon body; car7 and car8 have no face print; driving feel and frame rate
are tuned by playtesting rather than measured.
