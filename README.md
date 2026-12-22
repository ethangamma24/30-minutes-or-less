# 30 Minutes or Less

A chaotic 3D pizza making and delivery roguelike, built in Godot.

This is the first version: one delivery, start to finish. An order comes in and
the clock starts. Build the pizza by hand, bake it, then drive it across town in
an open box. You are scored on what arrives, not on what left the kitchen.
Shifts, upgrades and strikes come later.

## Run it

Needs [Godot 4.7](https://godotengine.org/download) or newer 4.x. Open the folder
in the editor and press F5, or:

```sh
godot --headless --import --path .   # first time only
godot --path .
godot --path . -- --order=4821       # start with a particular order
```

An order number always gives the same order and address.

## Controls

| Kitchen | |
| --- | --- |
| Move, look | WASD, mouse |
| Grab from a bin, drop what you hold | Left mouse; hold for more |
| Drop everything | Right mouse |
| Lift the pizza, use the oven, box or trash | E |

| Driving | Keyboard | Gamepad |
| --- | --- | --- |
| Steer | A / D or arrows | Left stick |
| Accelerate, brake and reverse | W / S or arrows | Right / left trigger |
| Handbrake | Space | A |

Esc or Start pauses, with restart and quit. Pull up slowly inside the yellow ring
to deliver.

## Tune it

Open `config/tuning.tres` in the Godot inspector. Clock speed, order sizes,
carrying, bake times, car handling, how easily toppings slide, and every score
weight are there. No code changes needed.

## Check it

```sh
scripts/check.sh
```

Imports the project, runs the unit tests, and plays a whole delivery without a
display. To save a screenshot of each stage in a small window instead:

```sh
godot --path . --resolution 960x540 --script tests/smoke.gd -- --shots=/absolute/folder
```

## Layout

- `src/core`: orders, pizza, baking, sliding cargo and scoring, with no scenes
- `src/kitchen`, `src/drive`, `src/ui`, `src/art`: the game built on top
- `tests`: unit tests, and the automatic player behind the smoke run

All art is built from code in this repository. There are no third-party assets.
