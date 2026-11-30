"""Compare complete performance captures with an immutable baseline pack."""

import argparse
import csv
from pathlib import Path

import numpy as np
from PIL import Image

from compare import measure


def timings(folder):
    with (folder / "frames.csv").open(newline="") as stream:
        rows = list(csv.DictReader(stream))
    indexed = {(r["shader"], r["pose"]): r["median_ms"] for r in rows}
    if len(rows) != len(indexed):
        raise ValueError(f"Duplicate capture in {folder}")
    return indexed


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("before", "after", "output"):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    before, after = timings(args.before), timings(args.after)
    if before.keys() != after.keys() or not before:
        raise SystemExit("Capture sets differ or are empty")
    failures = []
    with args.output.open("w", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["study", "pose", "width", "height", "baseline_ms", "candidate_ms",
                         "changed_pixels", "max_channel_delta", "mean_delta",
                         "worst_16x16", "crop_x", "crop_y"])
        for (path, pose), ms in before.items():
            study = path.removeprefix("res://shaders/").removesuffix(".gdshader")
            name = study.replace("/", "-") + "-" + pose + ".png"
            reference, current = (Image.open(folder / name).convert("RGB")
                                  for folder in (args.before, args.after))
            mean, local, x, y = measure(reference, current)
            delta = np.abs(np.asarray(reference, dtype=np.int16) - np.asarray(current))
            changed = np.any(delta, axis=2).sum()
            writer.writerow([study, pose, *current.size, ms, after[path, pose], changed,
                             delta.max(), f"{mean:.6f}", f"{local:.6f}", x, y])
            if mean > .1 or local > 2.:
                failures.append(f"{study} {pose}: {mean:.3f} frame, {local:.3f} local")
    if failures:
        raise SystemExit("\n".join(failures))
    print(f"Compared {len(before)} full frames")


if __name__ == "__main__":
    main()
