"""Generate the Godot still-frame shaders from the standalone terrain originals."""

import argparse
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TARGET = ROOT / "godot/shaders/terrain/original"
TILE_HEADER = """shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Generated from terrain/lib by tools/sync_terrain_shaders.py.
#include "res://shaders/terrain/original_view.gdshaderinc"
"""


def split_uniforms(match):
    kind, names = match.groups()
    return "\n".join(f"uniform {kind} {name.strip()};" for name in names.split(","))


def matrix_columns(match):
    size = int(match[1])
    values = match[2].split(", ")
    cols = [f"vec{size}({', '.join(values[i:i + size])})" for i in range(0, len(values), size)]
    return f"mat{size}({', '.join(cols)})"


def adapt(source):
    code = source.replace("#version 300 es\n", TILE_HEADER)
    code = re.sub(r"^precision highp (float|int);\n", "", code, flags=re.M)
    code = re.sub(r"uniform (\w+) (\w+(?:, \w+)+);", split_uniforms, code)
    code = code.replace("out vec4 fragColor;", "")
    code = code.replace("void main()", "void fragment()").replace("fragColor =", "COLOR =")
    code = code.replace("gl_FragCoord.xy", "vec2(FRAGCOORD.x, uResolution.y - FRAGCOORD.y)")
    code = code.replace("normalize(look - eye)", "originalView(eye, look)")
    code = re.sub(r"mat([23])\(([-.0-9, ]+)\)", matrix_columns, code)
    code = code.replace("mat2(cos(ang), sin(ang), -sin(ang), cos(ang))",
                        "mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang)))")
    code = re.sub(r"vec2\(([ik]), j\)", r"vec2(float(\1), float(j))", code)
    # Every pixel in a strip uses the same camera, including the procedural
    # height at the eye and target. Keep the original ray math per pixel.
    begin = code.index("void fragment() {")
    ray = code.index("  vec2 uv = ", begin)
    camera = code[begin:ray].replace("void fragment()", "void vertex()")
    return (code[:begin] + camera +
            "  cameraEye = eye;\n  cameraForward = f;\n"
            "  cameraRight = right;\n  cameraUp = up;\n}\n\n"
            "void fragment() {\n  vec3 eye = cameraEye, f = cameraForward, "
            "right = cameraRight, up = cameraUp;\n" + code[ray:])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Report stale shaders without writing")
    args = parser.parse_args()
    if not args.check:
        TARGET.mkdir(parents=True, exist_ok=True)
    for path in sorted((ROOT / "terrain/lib").glob("[0-9][0-9]_*.glsl")):
        target = TARGET / (path.stem + ".gdshader")
        code = adapt(path.read_text())
        if args.check:
            if not target.is_file() or target.read_text() != code:
                raise SystemExit(f"Run {Path(__file__).name} to update {target.name}")
        else:
            target.write_text(code)


if __name__ == "__main__":
    main()
