# Godot Android rendering comparison

The original GLSL and the Godot Android export use the same camera, framebuffer size and initial time. The volume studies use 1.4 seconds. The terrain studies use the Gallery camera with animation paused.

## Winter sea-ice pressure ridge

The previous preview showed a repeating pattern across the foreground ice edge. The updated renderer refines the camera-ray intersection and computes the surface slope from the original ice equation. Nearby steep faces also use the procedural surface for contact shadows.

![Winter sea-ice pressure ridge rendered by the original GLSL, previous Android preview and updated Android preview](sea-ice.png)

In the 400 × 58 pixel foreground strip, the mean absolute RGB difference from the original fell from **6.59** to **0.46** on an 8-bit scale. Fine striations also appear in the original.

## Gallery comparisons

| Collection | Gallery frame | Studies | Range of per-study mean RGB differences out of 255 |
| --- | --- | ---: | ---: |
| [Volume studies](volumes.jpg) | 160 × 120 | 40 | 0.01–1.18 |
| [Volume studies in portrait](volumes-portrait.jpg) | 216 × 162 crop | 40 | 0.01–1.18 |
| [Terrain in landscape](terrain-landscape.jpg) | 256 × 144 | 30 | 0.28–4.45 |
| [Terrain in portrait](terrain-portrait.jpg) | 288 × 540 | 30 | 0.32–3.90 |

The portrait volume viewer keeps the full width of the original 4∶3 composition. For that comparison, the center 216 × 162 pixels of each 216 × 404 Android frame are compared with the unmodified original shader at 216 × 162.

Each sheet pairs the original on the left with the Android export on the right. Differences are computed at the full test frame size before resizing the sheets. The CSV also lists the 95th-percentile absolute channel difference for each study. [Per-study measurements](measurements.csv)

The reference renderer ran the repository's GLSL ES shaders directly. Godot 4.7.2 rendered the project extracted from the signed APK. Both used Mesa software OpenGL ES on Linux. Phone GPU drivers and on-device frame rates were outside this comparison.
