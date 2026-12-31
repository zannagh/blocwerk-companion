# hold-model

Computes a hold scan that was shared from the app (*Tools > Scan a hold*, "Share the whole scan") on a Mac, with Apple's Object Capture at several detail levels. It uses the app's own code from `BlocwerkCompanion/HoldScan/Core`, so the box, the wall plane and the cut are the same as on the iPhone.

```sh
tools/hold-model/build.sh
build/tools/hold-model ~/Downloads/Hold-1-wallGuide.zip                      # reduced, medium, full
build/tools/hold-model ~/Downloads/Hold-1-wallGuide.zip --levels medium --out /tmp/hold
```

The results go next to the export, into `<name>.models`, or into `--out`: for each level `hold-<level>.usdz` (the hold alone), `uncut-<level>.usdz` (with the wall round it), `hold-<level>.glb` (for the website), and the times and sizes in `results.txt` and `results.json`. `reduced` is the only level an iPhone has. For a plain hold without marks try `--sensitivity high`: it finds more, but takes longer. It needs an Apple silicon Mac and installs nothing.

## Try it without an iPhone

```sh
build/tools/make-synthetic-hold /tmp/made-up                      # pictures of a made-up wall with three holds
build/tools/hold-model /tmp/made-up --levels reduced --out /tmp/made-up-models
build/tools/make-synthetic-hold --check /tmp/made-up-models/hold-reduced.usdz
```

The check says how far the computed shape is from the made-up hold. The pictures are clean and sharp, so the numbers show that the computation and the cut are right, not what a real scan reaches.
