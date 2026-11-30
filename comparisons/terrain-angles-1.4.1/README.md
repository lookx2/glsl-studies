# Terrain from six camera angles

Open a study's **Six angles** sheet to see the original GLSL beside Godot Android preview 1.4.1 in landscape and portrait. The 480 × 854 links open lossless pairs at their rendered pixel size.

## Findings

Each terrain was checked in six poses, in both landscape and portrait, plus one larger portrait. Across those **390 frames**, the median mean RGB difference from the original was **1.10 / 255** in preview 1.4.1. A frame average can hide a local artifact, so the six-angle sheets also magnify the most different 32 × 32 landscape patch for each angle.

- **Terrain 13, lava field.** Turning 100° sideways from Close-up exposed rounded faces and misplaced highlights on the nearest lava blocks. Restoring their sharp faces reduced the larger portrait's mean difference from **15.58 to 1.04 / 255**. [Lava field close-up](13-breached-cinder-cone-and-lava-field-detail.webp)
- **Terrain 23, redwood ravine.** Some ferns appeared above the rock in the sideways close-up. Sampling the ground at each plant's actual position reduced the larger portrait's mean difference from **12.17 to 1.43 / 255**. [Redwood ravine close-up](23-summer-coastal-redwood-ravine-detail.webp)
- **Terrain 30, sea-ice ridge.** The broad streaks on the foreground ice face are visible in both renderers. Across its thirteen frames the mean difference ranged from **0.18 to 1.25 / 255**. [Sea-ice close-up](30-winter-sea-ice-pressure-ridge-detail.webp)
- **Terrain 10, periglacial tundra.** The largest remaining frame difference was **4.79 / 255**, in the 480 × 854 Gallery view turned 45° right and 12° down. [Tundra detail](10-periglacial-tundra-detail.webp)

The last column below gives the mean RGB difference from the original for each larger portrait, before and after the update.

| Terrain | Landscape and portrait | 480 × 854 portrait | Mean RGB difference, 1.4.0 → 1.4.1 |
| --- | --- | --- | ---: |
| 01 · Glaciated alpine valley | [Six angles](01-glaciated-alpine-valley.jpg) | [Gallery  ·  yaw -55°  ·  pitch +5°](01-glaciated-alpine-valley-detail.webp) | 3.96 → 3.96 |
| 02 · Wind-shaped dune sea | [Six angles](02-wind-shaped-dune-sea.jpg) | [Gallery  ·  yaw +45°  ·  pitch -12°](02-wind-shaped-dune-sea-detail.webp) | 2.31 → 2.31 |
| 03 · Layered sandstone canyon | [Six angles](03-layered-sandstone-canyon.jpg) | [Close-up  ·  yaw +100°  ·  pitch -16°](03-layered-sandstone-canyon-detail.webp) | 7.14 → 1.22 |
| 04 · Clay badlands | [Six angles](04-clay-badlands.jpg) | [Gallery  ·  yaw +45°  ·  pitch -12°](04-clay-badlands-detail.webp) | 4.75 → 2.18 |
| 05 · Volcanic basalt coast | [Six angles](05-volcanic-basalt-coast.jpg) | [Reverse](05-volcanic-basalt-coast-detail.webp) | 2.94 → 2.94 |
| 06 · Tropical tower karst | [Six angles](06-tropical-tower-karst.jpg) | [Close-up  ·  yaw +100°  ·  pitch -16°](06-tropical-tower-karst-detail.webp) | 3.29 → 0.75 |
| 07 · Braided glacial outwash | [Six angles](07-braided-glacial-outwash.jpg) | [Close-up  ·  yaw +100°  ·  pitch -16°](07-braided-glacial-outwash-detail.webp) | 5.30 → 1.63 |
| 08 · Tidal salt marsh | [Six angles](08-tidal-salt-marsh.jpg) | [Close-up  ·  yaw +100°  ·  pitch -16°](08-tidal-salt-marsh-detail.webp) | 13.69 → 3.92 |
| 09 · Deglaciated granite slab and tarn | [Six angles](09-deglaciated-granite-slab-and-tarn.jpg) | [Close-up](09-deglaciated-granite-slab-and-tarn-detail.webp) | 8.73 → 1.54 |
| 10 · Periglacial tundra | [Six angles](10-periglacial-tundra.jpg) | [Gallery  ·  yaw +45°  ·  pitch -12°](10-periglacial-tundra-detail.webp) | 4.79 → 4.79 |
| 11 · Meteorite impact crater | [Six angles](11-meteorite-impact-crater.jpg) | [Gallery  ·  yaw -55°  ·  pitch +5°](11-meteorite-impact-crater-detail.webp) | 3.95 → 3.95 |
| 12 · Folded sedimentary hogbacks | [Six angles](12-folded-sedimentary-hogbacks.jpg) | [Close-up  ·  yaw +100°  ·  pitch -16°](12-folded-sedimentary-hogbacks-detail.webp) | 8.51 → 0.94 |
| 13 · Breached cinder cone and lava field | [Six angles](13-breached-cinder-cone-and-lava-field.jpg) | [Close-up  ·  yaw +100°  ·  pitch -16°](13-breached-cinder-cone-and-lava-field-detail.webp) | 15.58 → 1.04 |
| 14 · Tropical coral atoll | [Six angles](14-tropical-coral-atoll.jpg) | [Close-up  ·  yaw +100°  ·  pitch -16°](14-tropical-coral-atoll-detail.webp) | 3.16 → 3.16 |
| 15 · Evaporite salar | [Six angles](15-evaporite-salar.jpg) | [Gallery  ·  yaw +45°  ·  pitch -12°](15-evaporite-salar-detail.webp) | 3.44 → 3.44 |
| 16 · Wind-eroded yardangs | [Six angles](16-wind-eroded-yardangs.jpg) | [Gallery  ·  yaw -55°  ·  pitch +5°](16-wind-eroded-yardangs-detail.webp) | 5.47 → 1.94 |
| 17 · Geothermal sinter terraces | [Six angles](17-geothermal-sinter-terraces.jpg) | [Reverse](17-geothermal-sinter-terraces-detail.webp) | 0.37 → 0.37 |
| 18 · Submarine hydrothermal vents | [Six angles](18-submarine-hydrothermal-vents.jpg) | [Close-up](18-submarine-hydrothermal-vents-detail.webp) | 5.33 → 0.62 |
| 19 · Faulted rift escarpment | [Six angles](19-faulted-rift-escarpment.jpg) | [Close-up  ·  yaw +100°  ·  pitch -16°](19-faulted-rift-escarpment-detail.webp) | 5.31 → 0.81 |
| 20 · Rock-avalanche runout | [Six angles](20-rock-avalanche-runout.jpg) | [Close-up  ·  yaw +100°  ·  pitch -16°](20-rock-avalanche-runout-detail.webp) | 4.33 → 4.33 |
| 21 · Spring chalk downs | [Six angles](21-spring-chalk-downs.jpg) | [Close-up  ·  yaw +100°  ·  pitch -16°](21-spring-chalk-downs-detail.webp) | 9.77 → 3.16 |
| 22 · Spring prairie potholes | [Six angles](22-spring-prairie-potholes.jpg) | [Close-up  ·  yaw +100°  ·  pitch -16°](22-spring-prairie-potholes-detail.webp) | 3.63 → 3.63 |
| 23 · Summer coastal redwood ravine | [Six angles](23-summer-coastal-redwood-ravine.jpg) | [Close-up  ·  yaw +100°  ·  pitch -16°](23-summer-coastal-redwood-ravine-detail.webp) | 12.17 → 1.43 |
| 24 · Summer tepui cloud forest | [Six angles](24-summer-tepui-cloud-forest.jpg) | [Gallery  ·  yaw +45°  ·  pitch -12°](24-summer-tepui-cloud-forest-detail.webp) | 4.69 → 4.69 |
| 25 · Summer lateritic savanna | [Six angles](25-summer-lateritic-savanna.jpg) | [Close-up  ·  yaw +100°  ·  pitch -16°](25-summer-lateritic-savanna-detail.webp) | 2.27 → 2.27 |
| 26 · Autumn drumlin country | [Six angles](26-autumn-drumlin-country.jpg) | [Close-up](26-autumn-drumlin-country-detail.webp) | 1.24 → 1.24 |
| 27 · Autumn birch and peat upland | [Six angles](27-autumn-birch-and-peat-upland.jpg) | [Gallery  ·  yaw +45°  ·  pitch -12°](27-autumn-birch-and-peat-upland-detail.webp) | 7.33 → 3.69 |
| 28 · Winter corniced ridge | [Six angles](28-winter-corniced-ridge.jpg) | [Gallery  ·  yaw +45°  ·  pitch -12°](28-winter-corniced-ridge-detail.webp) | 3.42 → 3.42 |
| 29 · Winter spruce basin and frozen lake | [Six angles](29-winter-spruce-basin-and-frozen-lake.jpg) | [Gallery  ·  yaw -55°  ·  pitch +5°](29-winter-spruce-basin-and-frozen-lake-detail.webp) | 3.40 → 3.40 |
| 30 · Winter sea-ice pressure ridge | [Six angles](30-winter-sea-ice-pressure-ridge.jpg) | [Close-up](30-winter-sea-ice-pressure-ridge-detail.webp) | 1.25 → 1.25 |

## How the views were matched

- Each study ran at its original lighting and initial time. The six views were Gallery, Close-up, Reverse, Gallery at +45° yaw and −12° pitch, Gallery at −55° yaw and +5° pitch, and Close-up at +100° yaw and −16° pitch. Angles are relative to the selected camera. Positive pitch looks upward.
- The reference rendered each repository GLSL ES 3.00 fragment shader directly. For the three drag poses, a separate camera query read the source preset’s eye and target after its terrain-height correction. The unmodified reference shader then received the rotated target through its own camera uniforms.
- Each packaged viewer selected the preset and applied the drag through its normal camera controls. Each orientation was rendered at its own framebuffer size. The larger portrait pose was selected separately for each terrain using the largest mean difference among the five non-Gallery portrait poses in 1.4.0, before checking the update.
- Measurements use the lossless RGB frames. The first number is mean absolute channel error on a 0–255 scale. The CSV includes both versions, each frame’s 95th-percentile channel error and the location and mean error of its most different 32 × 32 patch. [All 390 measurements](measurements.csv)
- Both renderers used Mesa OpenGL ES on Linux. Godot 4.7.2 loaded the project files extracted from each signed ARM64 APK. These measurements cover visual fidelity. Phone GPU performance requires a device test.

## Cost of the added detail

During a slow sideways turn at 320 × 180, the median time to render and read back a frame on the software renderer increased from 20 to 36 ms for Terrain 08, from 13 to 32 ms for Terrain 13, and from 100 to 127 ms for Terrain 23. Each measurement used four frames after a warm-up frame. These timings include CPU readback. Actual Android frame times depend on the phone and selected resolution.
