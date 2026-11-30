"""Compare native reference frames with Godot captures and write full-resolution review sheets."""

import argparse
import csv
from pathlib import Path
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from sync_gallery_shaders import studies


def measure(reference, rendered):
    a = np.asarray(reference, dtype=np.int16)
    b = np.asarray(rendered, dtype=np.int16)
    if a.shape != b.shape or b.std((0, 1)).mean() < 2:
        raise ValueError("Mismatched dimensions or blank render")
    error = np.abs(a - b).mean(axis=2)
    sums = np.pad(error, ((1, 0), (1, 0))).cumsum(0).cumsum(1)
    windows = (
        sums[16:, 16:] + sums[:-16, :-16] - sums[16:, :-16] - sums[:-16, 16:]
    ) / 256
    y, x = np.unravel_index(windows.argmax(), windows.shape)
    return float(error.mean()), float(windows[y, x]), int(x), int(y)


def study_row(args, group, path, writer, results, font):
    number = path.name[:2]
    row = Image.new("RGB", (1148, 311), "#182028")
    draw = ImageDraw.Draw(row)
    draw.text((8, 6), path.stem.replace("_", " "), font=font, fill="white")
    for x, text in [
        (8, "Published gallery"),
        (164, "Original GLSL"),
        (424, "APK resources"),
        (684, "Original / turned"),
        (832, "APK / turned"),
        (982, "Worst 16 × 16"),
    ]:
        draw.text((x, 34), text, font=font)
    published = Image.open(ROOT / "previews" / group / (path.stem + ".jpg")).convert(
        "RGB"
    )
    published.thumbnail((152, 192), Image.Resampling.LANCZOS)
    row.paste(published, (8, 55))
    for i, pose in enumerate(["gallery", "turned"]):
        name = f"{group}-{number}-{pose}.png"
        a = Image.open(args.original / name).convert("RGB")
        b = Image.open(args.rendered / name).convert("RGB")
        mean, local, x, y = measure(a, b)
        results.append((mean, local, name))
        writer.writerow(
            [
                group,
                path.stem,
                pose,
                a.width,
                a.height,
                f"{mean:.5f}",
                f"{local:.5f}",
                x,
                y,
            ]
        )
        for col, img in enumerate((a, b)):
            row.paste(img, ((164, 424, 684, 832)[2 * i + col], 55))
            crop = img.crop((x, y, x + 16, y + 16)).resize(
                (75, 75), Image.Resampling.NEAREST
            )
            row.paste(crop, (982 + col * 79, 82 + i * 118))
        draw.text((982, 58 + i * 118), f"{pose}   {local:.2f}", font=font)
        draw.text((982, 157 + i * 118), "GLSL         APK", font=font)
    return row


def phone_results(args, font):
    paths = sorted(args.original.glob("*-phone.png"))
    if not paths:
        return ""
    rows = []
    for path in paths:
        original = Image.open(path).convert("RGB")
        packed = Image.open(args.rendered / path.name).convert("RGB")
        mean, local, x, y = measure(original, packed)
        sheet = Image.new("RGB", (1276, 998), "#182028")
        draw = ImageDraw.Draw(sheet)
        for i, image in enumerate((original, packed)):
            sheet.paste(image, (i * 544, 33))
            draw.text(
                (i * 544 + 4, 8), ("Original GLSL", "APK resources")[i], font=font
            )
            crop = image.crop((x, y, x + 16, y + 16)).resize(
                (176, 176), Image.Resampling.NEAREST
            )
            sheet.paste(crop, (1092, 33 + i * 204))
            draw.text((1092, 9 + i * 204), ("GLSL detail", "APK detail")[i], font=font)
        name = path.stem + ".webp"
        sheet.save(args.output / name, lossless=True, method=2)
        rows.append(
            f"| [{path.stem}]({name}) | {mean:.3f} | {local:.3f} | ({x}, {y}) |"
        )
        if mean > 1 or local > 8:
            raise SystemExit(f"Portrait detail regression in {path.name}")
    return (
        "\n\n## Larger portrait checks\n\nThese additional 540 × 960 opening frames exercise fine strands, refractive edges and lens grooves.\n\n| Study | Mean RGB error | Worst 16 × 16 | Crop origin |\n| --- | ---: | ---: | --- |\n"
        + "\n".join(rows)
        + "\n"
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ["original", "rendered", "output"]:
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    args.output.mkdir(exist_ok=True, parents=True)
    groups = {}
    for group, path in studies():
        groups.setdefault(group, []).append(path)
    font = ImageFont.load_default(size=14)
    links = []
    results = []
    with (args.output / "measurements.csv").open("w", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(
            [
                "collection",
                "study",
                "view",
                "width",
                "height",
                "mean_rgb_error",
                "worst_16px_mean",
                "x",
                "y",
            ]
        )
        for group, paths in groups.items():
            pages = []
            for i in range(0, len(paths), 4):
                batch = paths[i : i + 4]
                sheet = Image.new("RGB", (1148, len(batch) * 315), "#50606a")
                for n, path in enumerate(batch):
                    sheet.paste(
                        study_row(args, group, path, writer, results, font),
                        (0, n * 315),
                    )
                first, last = batch[0].name[:2], batch[-1].name[:2]
                name = f"{group}-{first}-{last}.webp"
                sheet.save(args.output / name, lossless=True, method=2)
                pages.append(f"[{first}–{last}]({name})")
            links.append(
                f"| {group.capitalize()} | {len(paths)} | {' · '.join(pages)} |"
            )
    per_frame = np.array([r[0] for r in results])
    worst_mean = max(results)
    worst_local = max(results, key=lambda r: r[1])
    report = (
        f"""# Android gallery comparison

The Android viewer contains 307 studies. These sheets cover the 207 additions in version 1.5.0-preview, with {len(results)} matched frame pairs. Each row includes the repository gallery thumbnail, full-size independent GLSL and Godot renders, and an enlarged pair of detail crops for each view.

The first view is the opening frame at 256 × 192. The second is 144 × 256 with a drag of 0.42 radians horizontally and −0.17 vertically. Studies with an alternate opening, dilation or pressure control use the second setting. Fibres use grazing light. Time-driven studies outside fur, leaves and fibres use 1.4 seconds where playback is supported. Swipe rotation or tilt is applied to the sampling plane in flat surface studies.

The reference runs the original source directly in an OpenGL ES 3 context. The interface reference runs the original additive light pass. The 19 material modules supply geometry and shading functions. Their reference and Android renders use the same new specimen scenes in [materials/examples](../../materials/examples). The original thumbnail in the first column shows how the published staging differs.

Godot 4.7.2 rendered project resources extracted from the signed ARM64 APK using its OpenGL ES compatibility renderer on Mesa llvmpipe. Physical Android GPUs and handset frame rates were outside this run.

| Measurement | Result on the 0–255 RGB scale |
| --- | ---: |
| Median whole-frame mean absolute error | {np.median(per_frame):.3f} |
| Largest whole-frame mean absolute error | {worst_mean[0]:.3f} ({worst_mean[2]}) |
| Largest local mean absolute error | {worst_local[1]:.3f} ({worst_local[2]}) |

The final columns enlarge the 16 × 16 region with the largest average RGB difference in each frame. The comparison uses every possible 16 × 16 window. Its coordinates and full-frame measurements are in [measurements.csv](measurements.csv). Open a sheet at full size to inspect individual pixels.

| Collection | Added | Sheets by study number |
| --- | ---: | --- |
"""
        + "\n".join(links)
        + """

## Reproduce

From the repository root, with Python, NumPy, Pillow, Mesa EGL and a Godot 4.7.2 GLES display, run the following commands. For an Android export, extract the contents of the APK's `assets/` directory into a ZIP with that prefix removed, then substitute `--main-pack /path/to/pack.zip` for `--path godot` in the second command.

```sh
python3 tests/gallery/original.py /tmp/gallery-check
godot --path godot --rendering-driver opengl3_es --script ../tests/godot/gallery_render.gd -- /tmp/gallery-check/mobile
python3 tests/gallery/compare.py /tmp/gallery-check/original /tmp/gallery-check/mobile /tmp/gallery-check/report
```
"""
    )
    report = report.replace(
        "## Reproduce", phone_results(args, font) + "\n## Reproduce"
    )
    report += "\nTo include the three larger frames, repeat each capture command with `--phone` appended before running the comparison.\n"
    (args.output / "README.md").write_text(report)
    print(len(results), "frames", worst_mean, worst_local)
    if len(results) != 414 or worst_mean[0] > 1 or worst_local[1] > 8:
        raise SystemExit("Render comparison exceeded the gallery regression tolerances")


if __name__ == "__main__":
    main()
