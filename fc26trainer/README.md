# FC26 Trainer

A native Windows app (built with Godot 4.7) for practising EA SPORTS FC 26 controls on a Switch 2 Pro Controller, away from the game. It never reads or changes FC 26, its memory or its save files, and never asks for a Steam or EA password.

## Why it runs through Steam

On Windows the Switch 2 Pro Controller (USB ID 057e:2069) sends nothing to an app until Steam wakes it up, so FC26 Trainer has to be started from the Steam library as a non Steam game. If you open it from the desktop shortcut it finds itself in Steam's `shortcuts.vdf` (read only) and asks Steam to start it.

## What is in it

* Controller setup: a picture of the controller lights up as you press; one time button setup with redo.
* Learn the buttons: attacking and defending diagrams, learn mode, and a quiz that speeds up and repeats the buttons you get wrong.
* Reaction speed test: easy, medium, hard and match situations, with early and wrong presses counted separately and a chart by day.
* Training ground: passing, through balls, shooting, shot types, crossing and finishing, defending.
* Penalties: practice at a target (aim, power, timing ring) and shootouts where you also go in goal.
* Matches: 3, 5 or 7 a side, any two nations, broadcast, top down or first person camera, practice mode with pause, slow motion and hints, and stats at full time.
* Tournaments: World, European, Americas, African and Asian Nations Cups, plus custom 8 or 16 nation cups. Play or simulate each of your matches; the rest are simulated from ranking points.

Nations and kit colours are real. Squads are invented (no real players, crests or EA artwork). Team strength uses the FIFA/Coca-Cola Men's World Ranking points of 7 October 2026.

## Building

```
godot --headless --import
godot --headless --fixed-fps 60 res://tests/test.tscn     # 72 automated checks with a simulated controller
godot --headless --export-release "Windows Desktop" "build/FC26 Trainer.exe"
cd installer && makensis fc26trainer.nsi                    # build/FC26TrainerSetup.exe
```

Settings and stats are saved in `%APPDATA%\FC26Trainer` on the laptop only.
