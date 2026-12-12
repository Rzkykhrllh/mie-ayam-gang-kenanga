# Agent guide

The playable build is the Godot project in `godot/` (Godot 4.7). The web files at the root are the visual reference only.

## Feedback loop

Use `godot/tools/kenanga.py` to run, drive and look at the Godot build. Run `godot/tools/kenanga.py help` for all commands.

```sh
K=godot/tools/kenanga.py
$K start                       # open the game window with the agent bridge
$K ui                          # visible buttons and labels, with tap coordinates
$K tap "Catat pesanan"         # tap by label, by "x,y", or @bowl (drop zone in Isian & Bumbu)
$K drag "Mi Keriting" "Saringan 1"
$K advance 11                  # move the shift clock 11 s forward
$K drag "Mi Keriting#1" "Mangkuk kosong"   # "#N" picks the Nth match
$K shot                        # PNG in godot/.agent/shots/; read it to see the frame
$K state                       # station, timers, tickets and bowls as JSON
$K eval "bowl_summary(shift.assigned)"     # Godot Expression on the kitchen node
$K stop
```

- `tap` and `drag` send real mouse events, so they test the same input path as a player.
- The clock is frozen by default. Use `advance` to control time. Use `clock live` to let the game run in real time.
- Each `start`, `reset` and `resize` begins a fresh shift with a temporary save. The player's save is not changed.
- Screenshot pixels match tap coordinates. Use `resize 1600x720` to check the wide phone layout.
- Label matching: an exact match first, then a case-insensitive substring. When labels repeat, add `#N`.
- If a command hangs or fails, read `$K log`.

## Checks

- `$K test` runs the headless tests in `godot/tests/`. Run it after each change to game code.
- `$K capture [DIR]` renders every station to PNGs with `godot/tools/capture_stations.gd`.
- `BUILD_PLAN.md` holds the checkpoints. Record the commit, window size and screenshots when you close one.

## Backlog

`BACKLOG.md` lists the current priorities with acceptance criteria. Before you start an item, write your name under it and set its status to Dikerjakan. Base each PR on `godot-prototype` and merge with a merge commit, not a squash.
