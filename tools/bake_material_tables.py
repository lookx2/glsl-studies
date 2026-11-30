"""Bake fixed specimen parameters with the original material modules on OpenGL ES 3."""

from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tests/gallery"))
import egl
from sync_gallery_shaders import HEADER


def evaluate_tables(module, setup, values, width):
    module = next((ROOT / "materials/lib").glob(module + "_*.glsl"))
    lookup = "\n".join(
        f"case {row}: v = {value}; break;" for row, value in enumerate(values)
    )
    source = (
        HEADER
        + (module.parent / "00_common.glsl").read_text()
        + module.read_text()
        + """
out vec4 color;
void main() {
    %s
    int x = int(gl_FragCoord.x);
    float v = 0.;
    switch (int(gl_FragCoord.y)) { %s }
    uint u = floatBitsToUint(v);
    color = vec4(u & 255u, (u>>8)&255u, (u>>16)&255u, u>>24)/255.;
}
""" % (setup, lookup)
    )
    program = egl.program(source)
    egl.gl("UseProgram", None, egl.u)(program)
    egl.gl("Disable", None, egl.u)(0x0BD0)
    egl.gl("Viewport", None, egl.i, egl.i, egl.i, egl.i)(0, 0, width, len(values))
    egl.gl("DrawArrays", None, egl.u, egl.i, egl.i)(4, 0, 3)
    pixels = egl.np.empty((len(values), width), dtype="<f4")
    egl.gl("ReadPixels", None, egl.i, egl.i, egl.i, egl.i, egl.u, egl.u, egl.ptr)(
        0, 0, width, len(values), 0x1908, 0x1401, pixels.ctypes.data
    )
    assert egl.gl("GetError", egl.u)() == 0 and egl.np.isfinite(pixels).all()
    egl.gl("DeleteProgram", None, egl.u)(program)
    return pixels


def numbers(values):
    return ", ".join(str(float(v)) for v in values)


def save(name, lines):
    header = "// Generated from the original specimen by tools/bake_material_tables.py."
    (ROOT / "tools" / name).write_text("\n".join([header] + lines) + "\n")


def ferrofluid():
    tables = ["tA", "tT", "tB", "tR", "tHr", "tHz"]
    vectors = ["bnd", "lev", "bnd2", "prof"]
    values = [f"ferrofluid_{name}[x]" for name in tables] + [
        f"ferrofluid_{name}[min(x,3)]" for name in vectors
    ]
    pixels = evaluate_tables("08", "ferrofluid_build(ferrofluidSpec());", values, 48)
    lines = []
    for row, name in enumerate(tables):
        lines.append(
            f"const float ferrofluid_{name}[48] = float[48]({numbers(pixels[row])});"
        )
    for row, name in enumerate(vectors, len(tables)):
        lines.append(
            f"const vec4 ferrofluid_{name} = vec4({numbers(pixels[row, :4])});"
        )
    save("ferrofluid_table.glsl", lines)


def coral():
    # Each slot holds the original branch parameters and its conservative bounding sphere.
    fields = [
        "o.xyz",
        "h.xy",
        "e0",
        "e1",
        "l1",
        "rc",
        "l2",
        "L",
        "rt",
        "id",
        "level",
        "k",
        "fs.xyz",
        "fa.xyz",
        "cs.xyzw",
    ]
    expressions = []
    arguments = []
    for field in fields:
        name, _, components = field.partition(".")
        row = len(expressions)
        for axis in components or [""]:
            value = f"coralFork_cB[x].{name}" + (f".{axis}" if axis else "")
            expressions.append(
                value if name == "L" else f"coralFork_cB[x].L > 0. ? {value} : 0."
            )
        indices = [
            f"coralData{i//4}[index].{'xyzw'[i%4]}"
            for i in range(row, len(expressions))
        ]
        arguments.append(
            f"vec{len(components)}({', '.join(indices)})" if components else indices[0]
        )
    while len(expressions) % 4:
        expressions.append("0.")
    for axis in "xyzw":
        expressions.append(f"coralFork_cB[x].L > 0. ? coralFork_cS[x].{axis} : 0.")
    pixels = evaluate_tables(
        "13", "coralFork_build(.92,coralForkSpec());", expressions, 28
    )
    lines = []
    for row in range(0, len(expressions), 4):
        name = "coralFork_cS" if row + 4 == len(expressions) else f"coralData{row//4}"
        data = ",\n    ".join(f"vec4({numbers(v)})" for v in pixels[row : row + 4].T)
        lines.append(f"const vec4 {name}[28] = vec4[28](\n    {data});")
    lines.append(
        "CoralForkBr specimenBranch(int index) { return CoralForkBr("
        + ", ".join(arguments)
        + "); }"
    )
    save("coral_table.glsl", lines)


if __name__ == "__main__":
    ferrofluid()
    coral()
