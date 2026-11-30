# Android gallery comparison

The Android viewer contains 307 studies. These sheets cover the 207 additions in version 1.5.0-preview, with 414 matched frame pairs. Each row includes the repository gallery thumbnail, full-size independent GLSL and Godot renders, and an enlarged pair of detail crops for each view.

The first view is the opening frame at 256 × 192. The second is 144 × 256 with a drag of 0.42 radians horizontally and −0.17 vertically. Studies with an alternate opening, dilation or pressure control use the second setting. Fibres use grazing light. Time-driven studies outside fur, leaves and fibres use 1.4 seconds where playback is supported. Swipe rotation or tilt is applied to the sampling plane in flat surface studies.

The reference runs the original source directly in an OpenGL ES 3 context. The interface reference runs the original additive light pass. The 19 material modules supply geometry and shading functions. Their reference and Android renders use the same new specimen scenes in [materials/examples](../../materials/examples). The original thumbnail in the first column shows how the published staging differs.

Godot 4.7.2 rendered project resources extracted from the signed ARM64 APK using its OpenGL ES compatibility renderer on Mesa llvmpipe. Physical Android GPUs and handset frame rates were outside this run.

| Measurement | Result on the 0–255 RGB scale |
| --- | ---: |
| Median whole-frame mean absolute error | 0.069 |
| Largest whole-frame mean absolute error | 0.163 (optics-01-gallery.png) |
| Largest local mean absolute error | 2.107 (optics-01-gallery.png) |

The final columns enlarge the 16 × 16 region with the largest average RGB difference in each frame. The comparison uses every possible 16 × 16 window. Its coordinates and full-frame measurements are in [measurements.csv](measurements.csv). Open a sheet at full size to inspect individual pixels.

| Collection | Added | Sheets by study number |
| --- | ---: | --- |
| Materials | 19 | [01–05](materials-01-05.webp) · [06–09](materials-06-09.webp) · [10–13](materials-10-13.webp) · [14–17](materials-14-17.webp) · [18–20](materials-18-20.webp) |
| Fur | 10 | [01–04](fur-01-04.webp) · [05–08](fur-05-08.webp) · [09–10](fur-09-10.webp) |
| Fibres | 10 | [01–04](fibres-01-04.webp) · [05–08](fibres-05-08.webp) · [09–10](fibres-09-10.webp) |
| Leaves | 9 | [02–05](leaves-02-05.webp) · [06–09](leaves-06-09.webp) · [10–10](leaves-10-10.webp) |
| Interfaces | 10 | [01–04](interfaces-01-04.webp) · [05–08](interfaces-05-08.webp) · [09–10](interfaces-09-10.webp) |
| Mechanical | 10 | [02–05](mechanical-02-05.webp) · [06–09](mechanical-06-09.webp) · [10–11](mechanical-10-11.webp) |
| Construction | 15 | [01–04](construction-01-04.webp) · [05–08](construction-05-08.webp) · [09–12](construction-09-12.webp) · [13–15](construction-13-15.webp) |
| Textiles | 15 | [01–04](textiles-01-04.webp) · [05–08](textiles-05-08.webp) · [09–12](textiles-09-12.webp) · [13–15](textiles-13-15.webp) |
| Wear | 16 | [01–04](wear-01-04.webp) · [05–08](wear-05-08.webp) · [09–12](wear-09-12.webp) · [13–16](wear-13-16.webp) |
| Liquids | 15 | [01–04](liquids-01-04.webp) · [05–08](liquids-05-08.webp) · [09–12](liquids-09-12.webp) · [13–15](liquids-13-15.webp) |
| Ice | 11 | [01–04](ice-01-04.webp) · [05–08](ice-05-08.webp) · [09–11](ice-09-11.webp) |
| Plants | 15 | [01–04](plants-01-04.webp) · [05–08](plants-05-08.webp) · [09–12](plants-09-12.webp) · [13–15](plants-13-15.webp) |
| Animal | 13 | [01–04](animal-01-04.webp) · [05–08](animal-05-08.webp) · [09–12](animal-09-12.webp) · [13–13](animal-13-13.webp) |
| Minerals | 14 | [01–04](minerals-01-04.webp) · [05–08](minerals-05-08.webp) · [09–12](minerals-09-12.webp) · [13–14](minerals-13-14.webp) |
| Print | 11 | [01–04](print-01-04.webp) · [05–08](print-05-08.webp) · [09–11](print-09-11.webp) |
| Optics | 11 | [01–04](optics-01-04.webp) · [05–08](optics-05-08.webp) · [09–11](optics-09-11.webp) |
| Deformation | 3 | [01–03](deformation-01-03.webp) |



## Larger portrait checks

These additional 540 × 960 opening frames exercise fine strands, refractive edges and lens grooves.

| Study | Mean RGB error | Worst 16 × 16 | Crop origin |
| --- | ---: | ---: | --- |
| [fibres-02-phone](fibres-02-phone.webp) | 0.080 | 0.458 | (505, 543) |
| [interfaces-04-phone](interfaces-04-phone.webp) | 0.065 | 0.164 | (510, 944) |
| [optics-01-phone](optics-01-phone.webp) | 0.132 | 2.380 | (207, 354) |

## Reproduce

From the repository root, with Python, NumPy, Pillow, Mesa EGL and a Godot 4.7.2 GLES display, run the following commands. For an Android export, extract the contents of the APK's `assets/` directory into a ZIP with that prefix removed, then substitute `--main-pack /path/to/pack.zip` for `--path godot` in the second command.

```sh
python3 tests/gallery/original.py /tmp/gallery-check
godot --path godot --rendering-driver opengl3_es --script ../tests/godot/gallery_render.gd -- /tmp/gallery-check/mobile
python3 tests/gallery/compare.py /tmp/gallery-check/original /tmp/gallery-check/mobile /tmp/gallery-check/report
```

To include the three larger frames, repeat each capture command with `--phone` appended before running the comparison.
