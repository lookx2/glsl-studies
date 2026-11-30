# Android 1.6.0 performance and visual comparisons

All 307 studies were rendered individually from the signed ARM64 preview and from version 1.5.1. The opening landscape and turned portrait views produced 614 frame pairs. **611 pairs matched pixel for pixel.** The three remaining pairs differ at 18 pixels in total. Across all pairs, the largest channel change was 1 on a 0–255 scale. The largest mean RGB change within any 16 × 16 region was 0.007 on that scale. The per-view results include elapsed time, changed-pixel counts and the location of each worst region. Timing in this catalog sweep includes contention from other validation work. [All 614 results](studies.csv)

## Rendering cost

The table gives median completed render times in milliseconds. Each pose used one warm-up draw followed by three timed draws with synchronous readback. After the catalog and terrain sweeps completed, ten studies were measured again with one renderer process pinned to one CPU, in baseline, candidate, candidate, baseline order. Each table entry combines the two camera poses and two runs for that build. Underwater shimmer advanced the animation by a fixed step before each draw. Nebula pair was also timed with only its emission layer visible. The raw repeats show the timing variation between runs. The cloud machine ran Godot 4.7.2 with OpenGL ES 3 and Mesa llvmpipe. Physical Android frame rates and power use were outside this measurement. [Individual repeat measurements](focused.csv)

| Study | 1.5.1 ms | 1.6.0 ms | Speedup |
| --- | ---: | ---: | ---: |
| Local scrape | 182.8 | 43.4 | 4.21× |
| Off-axis strobe | 131.0 | 31.0 | 4.23× |
| Nebula pair, combined | 357.8 | 381.5 | 0.94× |
| Nebula pair, emission | 373.0 | 48.8 | 7.65× |
| Merino sheep fleece | 766.5 | 672.9 | 1.14× |
| Musk ox skirt | 290.4 | 153.4 | 1.89× |
| Wild boar shoulder | 762.1 | 708.2 | 1.08× |
| Ridged butterfly wing scales | 1030.5 | 870.6 | 1.18× |
| Suction cup | 881.0 | 459.7 | 1.92× |
| Jointed insect antenna | 641.4 | 652.7 | 0.98× |
| Underwater shimmer, playing | 54.7 | 43.8 | 1.25× |

Local scrape uses fixed cutter frames. Off-axis strobe skips samples outside its light cone. The fur and animal shaders skip empty regions or reuse information from an existing surface hit. Underwater shimmer reuses its optical-depth field while the light pattern moves. Pausing a study lets the window stop drawing until it receives input or a terrain detail strip is ready. Closing the picker preserves a finished terrain frame.

## Terrain and close-up checks

All 30 terrains were compared with the original GLSL from six camera angles in both landscape and portrait. The interactive and settled terrain shaders now calculate the shared camera on the canvas vertices. Separate timings cover both camera poses for each of the 30 settled shaders. [Settled terrain draw measurements](terrain-draws.csv)

The 360 settled images also matched the earlier shipped Godot images pixel for pixel. Three additional 945 × 1,764 sea-ice images matched the previous build exactly. The worst 16 × 16 region in those three averaged 0.371 against the standalone GLSL. The phone-size comparison below shows the upright slab, the right-hand slab and the near shoreline. [All 363 terrain comparisons](terrain.csv) · [Earlier six-angle and phone-size references](../terrain-details-1.4.2/README.md)

![Original GLSL and Godot sea-ice close-up with matching slab silhouettes and near shoreline](sea-ice-close.webp)

The fur, animal, print and deformation collections received an additional 74 comparisons against standalone GLSL captures. Their largest 16 × 16 mean difference was 0.667 on the 0–255 scale. A trial that cached boar follicle geometry changed one grazing-view edge. The shipped shader evaluates that geometry procedurally. Nine additional frames covering three angles and three seed/density combinations matched the previous APK exactly. [Original gallery comparisons](gallery-original.csv)

The ARM64 preview uses Android version code 12 and the same signing certificate as 1.5.1. Its APK SHA-256 is `a0710fe9ffad184f4fc3d47a21955e1455eea4b1e7038985c00910449a47a741`.

## Reproducing the catalog comparison

Extract the Godot project assets from both APKs into separate project packs, preserving the paths below the APK's `assets/` directory. From the repository root, run the commands below with the two pack paths. The capture script accepts optional comma-separated study path filters, a render width, and a final `play` argument for fixed-step animation, `detail` to time settled terrain shaders, or `emission` to select the emission layer. The comparison checks every pixel and every overlapping 16 × 16 region.

```sh
godot --rendering-driver opengl3_es --disable-vsync --main-pack "$BASELINE_PACK" --script "$PWD/tests/godot/study_performance.gd" -- "$PWD/before"
godot --rendering-driver opengl3_es --disable-vsync --main-pack "$CANDIDATE_PACK" --script "$PWD/tests/godot/study_performance.gd" -- "$PWD/after"
python3 tests/gallery/compare_performance.py before after studies.csv
```
