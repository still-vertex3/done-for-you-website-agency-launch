# HAIRLINE

Godot 4.5, portrait, Compatibility renderer. Open this folder in Godot and press Play.
Scripts are added one at a time; the scene always runs with what exists so far.

Android export: enable the `VIBRATE` permission or haptics stay silent.

Phone playtest: `web/build.sh path/to/godot` makes a browser build in `build/web`
that runs on Android and iPhone. It needs Godot's Web export templates.

## Node tree (`[x]` = built)

```
Main (Node) [x]                      main.gd        scenes in order, fades, saved progress
├─ Bench (Node3D) [x scene]          bench.gd       order, chalk count, hand-over
│  ├─ WorldEnvironment [x]
│  ├─ Camera3D [x]
│  │  └─ Notes (Node3D) [x]          notes.gd       paper note: what to do next
│  ├─ Table (MeshInstance3D) [x]
│  ├─ Lamp (Node3D) [x]              lamp.gd        drag, sway, raking light
│  │  └─ SpotLight3D [x]
│  ├─ MusicBox (Node3D) [x]          music_box.gd   faults, heat, scars, tune
│  ├─ Chalk (Node3D) [x]             chalk.gd       Mark: rings drawn on the item
│  ├─ Driver (Node3D) [x]            driver.gd      one- or two-finger twist
│  ├─ Pick (Node3D) [x]              pick.gd        slow drag cleans, rushing scratches
│  ├─ SeamIron (Node3D) [x]          seam_iron.gd   steady drag fuses; crack, or the cut
│  ├─ Hand (Node) [x]                hand.gd        lifts the gear onto its post
│  ├─ FrostCloth (Node3D) [x]        frost_cloth.gd press and hold; frost melts first over a short
│  ├─ Striker                                       one script, same pattern
│  ├─ HandOff (Node3D) [x]           hand_off.gd    the owner collects it, and reacts
│  └─ Nudger (Node)                  nudger.gd      physical hints when stalled
└─ Downtime (Node)                   downtime.gd    refuses a beat missing any of:
   ├─ Noodles [x sketch]             noodles.gd       overheard + request + plot shift
   ├─ Bunk
   └─ Wash
```

Tools join the `hand_tools` group and have `put_down()`, so only one is held at once.
Touches are offered bottom of the tree first: keep Lamp last, MusicBox first.

Shared: `tones.gd` (all sound), `caption.gd` (speech and notes), `figure.gd` (people).

The game starts at `scenes/main.tscn`: music box, noodles, night lamp. It saves to
`user://story.cfg` as each scene ends. Add `#new` to the web link to start over.
Scenes opened by themselves never read or write the save.

`scenes/bench.tscn` runs alone with F6, or `#music-box` on the web link.
`scenes/noodles.tscn` runs alone: play it in Godot with F6, or add `#noodles` to the web link.
Taking the lamp there leads on to `scenes/night_lamp.tscn` (by itself: F6, or `#night-lamp`).
That scene is `bench.tscn` with the music box swapped for the night lamp (`night_lamp.gd`),
its own note (`night_notes.gd`), the frost cloth, and the cook as the owner.

Endings will come from the returned items' `connected` flags (saved as `returned`): nearly all = connected
ship, nearly none = silent, mixed = selective.
