# Terrain detail comparison · Android preview 1.4.2

The 1.4.1 close-up of Terrain 30 had a scalloped foreground snowline and chipped-looking slab edges. These are visible geometry errors even though the mean difference over the frame was only 1.25 / 255. The viewer now traces the nearby ice during interaction. Once the camera stops, all 30 terrains render the original study in small strips and display the complete frame together. Animated playback and dragging use the interactive renderer.

## Terrain 30 · marked edges

The foreground boundary was displaced by up to **7 pixels** in 1.4.1. The largest displacement was **1 pixel** during interaction and **0 pixels** after the new view settled. In the settled view **480 of 480 columns** matched the source boundary exactly. [Inspect all three enlarged regions](30-marked-edges.png) · [See the full portrait](30-winter-sea-ice-pressure-ridge-portrait.webp) · [Boundary coordinate for every column](30-shoreline.csv)

| Marked region | Preview 1.4.1 | 1.4.2 interactive | 1.4.2 settled |
| --- | ---: | ---: | ---: |
| Upright slab tip | 4.86 | 0.47 | 0.08 |
| Small right-hand slab | 11.60 | 0.57 | 0.06 |
| Near snow / water boundary | 10.72 | 0.10 | 0.07 |

Values are mean absolute RGB differences from the original, on a scale of 0–255. The shoreline measurement finds the first snow pixel below row 795 in each column of the 480 × 854 Close-up portrait, using an average RGB brightness above 100.

The more accurate ice intersection costs GPU work during a drag. At 320 × 180 on the software renderer, the median render-and-readback time for the sideways Close-up was 16–17 ms in 1.4.1 and 38–47 ms in 1.4.2 over two runs. Phone frame times can differ.

## Phone-size sea-ice check

Three additional views used a 945 × 1764 render target, matching the preview area in the earlier phone screenshot. Each link opens a lossless side-by-side pair. These frames also used software OpenGL ES. In the Close-up frame the boundary agreed exactly in **945 of 945 columns**, with a maximum displacement of **0 pixels**. [Per-column measurements](30-native-shoreline.csv)

| Pose | Frame mean | Worst 16 × 16 mean | Patch position (x, y) |
| --- | ---: | ---: | --- |
| [Gallery](30-native-gallery.webp) | 0.077 | 0.37 | (295, 151) |
| [Close-up](30-native-close.webp) | 0.068 | 0.35 | (393, 252) |
| [Close-up, 100° right and 16° down](30-native-close-side.webp) | 0.078 | 0.26 | (39, 64) |

## Local differences across all 30 terrains

Every pixel was included in an overlapping 16 × 16 and 32 × 32 window scan for all 390 matched views. In 1.4.1 the largest 16 × 16 mean difference was **88.38 / 255** in 04 · Clay badlands, Gallery, 45° right / 12° down at 480 × 854. That same patch in the settled 1.4.2 frame measured **0.09**. The largest remaining 16 × 16 difference anywhere was **4.52** in 29 · Winter spruce basin and frozen lake, Gallery, 55° left / 5° up at 480 × 854. [Largest remaining local differences](remaining-patches.png)

The crop sheets show the most different patch from 1.4.1 in every pose, with the original, previous export, and settled new export at identical coordinates. The last column below also searches the entire new image for its own worst patch. The portraits are lossless pairs at the rendered size.

| Terrain | Previous problem areas | 480 × 854 | Largest old patch, before → after | Largest remaining patch |
| --- | --- | --- | ---: | ---: |
| 01 · Glaciated alpine valley | [13 crops](01-glaciated-alpine-valley.png) | [Portrait](01-glaciated-alpine-valley-portrait.webp) | 31.5 → 0.08 | 0.19 |
| 02 · Wind-shaped dune sea | [13 crops](02-wind-shaped-dune-sea.png) | [Portrait](02-wind-shaped-dune-sea-portrait.webp) | 46.8 → 0.05 | 0.29 |
| 03 · Layered sandstone canyon | [13 crops](03-layered-sandstone-canyon.png) | [Portrait](03-layered-sandstone-canyon-portrait.webp) | 22.7 → 0.11 | 0.39 |
| 04 · Clay badlands | [13 crops](04-clay-badlands.png) | [Portrait](04-clay-badlands-portrait.webp) | 88.4 → 0.09 | 0.21 |
| 05 · Volcanic basalt coast | [13 crops](05-volcanic-basalt-coast.png) | [Portrait](05-volcanic-basalt-coast-portrait.webp) | 63.0 → 0.28 | 0.51 |
| 06 · Tropical tower karst | [13 crops](06-tropical-tower-karst.png) | [Portrait](06-tropical-tower-karst-portrait.webp) | 23.3 → 0.10 | 0.90 |
| 07 · Braided glacial outwash | [13 crops](07-braided-glacial-outwash.png) | [Portrait](07-braided-glacial-outwash-portrait.webp) | 8.6 → 0.07 | 0.17 |
| 08 · Tidal salt marsh | [13 crops](08-tidal-salt-marsh.png) | [Portrait](08-tidal-salt-marsh-portrait.webp) | 31.4 → 0.07 | 0.23 |
| 09 · Deglaciated granite slab and tarn | [13 crops](09-deglaciated-granite-slab-and-tarn.png) | [Portrait](09-deglaciated-granite-slab-and-tarn-portrait.webp) | 24.0 → 0.07 | 0.17 |
| 10 · Periglacial tundra | [13 crops](10-periglacial-tundra.png) | [Portrait](10-periglacial-tundra-portrait.webp) | 30.3 → 0.05 | 0.47 |
| 11 · Meteorite impact crater | [13 crops](11-meteorite-impact-crater.png) | [Portrait](11-meteorite-impact-crater-portrait.webp) | 16.4 → 0.08 | 0.18 |
| 12 · Folded sedimentary hogbacks | [13 crops](12-folded-sedimentary-hogbacks.png) | [Portrait](12-folded-sedimentary-hogbacks-portrait.webp) | 16.2 → 0.06 | 0.19 |
| 13 · Breached cinder cone and lava field | [13 crops](13-breached-cinder-cone-and-lava-field.png) | [Portrait](13-breached-cinder-cone-and-lava-field-portrait.webp) | 32.1 → 0.58 | 1.34 |
| 14 · Tropical coral atoll | [13 crops](14-tropical-coral-atoll.png) | [Portrait](14-tropical-coral-atoll-portrait.webp) | 28.6 → 0.09 | 0.23 |
| 15 · Evaporite salar | [13 crops](15-evaporite-salar.png) | [Portrait](15-evaporite-salar-portrait.webp) | 68.0 → 0.07 | 0.40 |
| 16 · Wind-eroded yardangs | [13 crops](16-wind-eroded-yardangs.png) | [Portrait](16-wind-eroded-yardangs-portrait.webp) | 38.9 → 0.09 | 0.27 |
| 17 · Geothermal sinter terraces | [13 crops](17-geothermal-sinter-terraces.png) | [Portrait](17-geothermal-sinter-terraces-portrait.webp) | 12.2 → 0.10 | 0.33 |
| 18 · Submarine hydrothermal vents | [13 crops](18-submarine-hydrothermal-vents.png) | [Portrait](18-submarine-hydrothermal-vents-portrait.webp) | 20.1 → 0.05 | 0.67 |
| 19 · Faulted rift escarpment | [13 crops](19-faulted-rift-escarpment.png) | [Portrait](19-faulted-rift-escarpment-portrait.webp) | 14.3 → 0.09 | 0.18 |
| 20 · Rock-avalanche runout | [13 crops](20-rock-avalanche-runout.png) | [Portrait](20-rock-avalanche-runout-portrait.webp) | 25.8 → 0.04 | 0.16 |
| 21 · Spring chalk downs | [13 crops](21-spring-chalk-downs.png) | [Portrait](21-spring-chalk-downs-portrait.webp) | 27.2 → 0.06 | 0.23 |
| 22 · Spring prairie potholes | [13 crops](22-spring-prairie-potholes.png) | [Portrait](22-spring-prairie-potholes-portrait.webp) | 19.6 → 0.09 | 0.18 |
| 23 · Summer coastal redwood ravine | [13 crops](23-summer-coastal-redwood-ravine.png) | [Portrait](23-summer-coastal-redwood-ravine-portrait.webp) | 31.5 → 0.10 | 1.21 |
| 24 · Summer tepui cloud forest | [13 crops](24-summer-tepui-cloud-forest.png) | [Portrait](24-summer-tepui-cloud-forest-portrait.webp) | 21.3 → 0.03 | 2.18 |
| 25 · Summer lateritic savanna | [13 crops](25-summer-lateritic-savanna.png) | [Portrait](25-summer-lateritic-savanna-portrait.webp) | 59.8 → 0.10 | 3.00 |
| 26 · Autumn drumlin country | [13 crops](26-autumn-drumlin-country.png) | [Portrait](26-autumn-drumlin-country-portrait.webp) | 19.8 → 0.09 | 1.78 |
| 27 · Autumn birch and peat upland | [13 crops](27-autumn-birch-and-peat-upland.png) | [Portrait](27-autumn-birch-and-peat-upland-portrait.webp) | 38.2 → 0.32 | 3.09 |
| 28 · Winter corniced ridge | [13 crops](28-winter-corniced-ridge.png) | [Portrait](28-winter-corniced-ridge-portrait.webp) | 42.2 → 0.10 | 0.48 |
| 29 · Winter spruce basin and frozen lake | [13 crops](29-winter-spruce-basin-and-frozen-lake.png) | [Portrait](29-winter-spruce-basin-and-frozen-lake-portrait.webp) | 26.0 → 0.97 | 4.52 |
| 30 · Winter sea-ice pressure ridge | [13 crops](30-winter-sea-ice-pressure-ridge.png) | [Portrait](30-winter-sea-ice-pressure-ridge-portrait.webp) | 43.4 → 0.07 | 0.18 |

## How to read the results

- Each terrain has six views at 320 × 180 and 180 × 320, plus one at 480 × 854. The poses, initial time, light, cameras, and original GLSL captures are the same as in the [six-angle comparison](../terrain-angles-1.4.1/README.md). The larger portrait pose was chosen before either update.
- The original ran in an OpenGL ES context. Godot 4.7.2 loaded each viewer from its signed Android APK and rendered through the normal camera controls on Mesa software OpenGL ES. The new static comparisons were captured from the texture actually displayed after refinement. The interactive sea-ice crop used the immediate preview. Physical Android GPU performance and driver behavior require device testing.
- Measurements use the original lossless RGB frames before making any crop sheets. The CSV records the whole-frame mean, both sizes of worst patch, the location of the old and new worst 16 × 16 patch, and the new error at the old location. [All measurements](measurements.csv)
