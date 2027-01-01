# HAIRLINE

Godot 4.5, portrait, Compatibility renderer. Open this folder in Godot and press Play.
Scripts are added one at a time; the scene always runs with what exists so far.

Android export: enable the `VIBRATE` permission or haptics stay silent.

## Node tree (`[x]` = built)

```
Main (Node)                          main.gd        bench <-> downtime, no menu
├─ Bench (Node3D) [x scene]          bench.gd       order, chalk count, hand-over
│  ├─ WorldEnvironment [x]
│  ├─ Camera3D [x]
│  ├─ Table (MeshInstance3D) [x]
│  ├─ Lamp (Node3D) [x static]       lamp.gd        drag, sway, raking light
│  │  └─ SpotLight3D [x]
│  ├─ MusicBox (Node3D) [x]          music_box.gd   faults, heat, scars, tune
│  ├─ Chalk (Node3D)                 chalk.gd       Mark: rings drawn on the item
│  ├─ ToolRoll (Node3D)              tool_roll.gd   pick up / put down, routes touch
│  │  ├─ Striker
│  │  ├─ FrostCloth
│  │  ├─ Driver
│  │  ├─ Pick
│  │  └─ SeamIron
│  ├─ ReturnHatch (Node3D)           return_hatch.gd  push the item through = Return
│  └─ Nudger (Node)                  nudger.gd      physical hints when stalled
└─ Downtime (Node)                   downtime.gd    refuses a beat missing any of:
   ├─ Noodles                                       overheard + request + plot shift
   ├─ Bunk
   └─ Wash

Autoload: Ship (ship.gd)             saved results, heard clues, ending
```

Endings come from the returned items' `connected` flags: nearly all = connected
ship, nearly none = silent, mixed = selective.
