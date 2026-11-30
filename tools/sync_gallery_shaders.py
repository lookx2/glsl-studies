"""Build Godot canvas shaders from the repository's standalone studies and modules."""

import argparse
from collections import defaultdict
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]
TARGET = ROOT / "godot/shaders/gallery"
HOSTS = ROOT / "materials/examples"
GROUPS = [
    "materials",
    "fur",
    "fibres",
    "leaves",
    "interfaces",
    "mechanical",
    "construction",
    "textiles",
    "wear",
    "liquids",
    "ice",
    "plants",
    "animal",
    "minerals",
    "print",
    "optics",
    "deformation",
]
HEADER = "#version 300 es\nprecision highp float;\nprecision highp int;\n"
FIBRE_CAMERA = [
    ((0, 0.18, 2.55), (0, 0.12, 0), 35, 0.65),
    ((0.15, 0.10, 2.35), (0, 0, 0), 36, 0.40),
    ((0.25, 0.32, 2.45), (0, 0, 0), 36, 0.85),
    ((0.10, 0.42, 2.25), (0, 0, 0), 34, 0.50),
    ((0.20, 0.22, 2.45), (0.05, 0, 0), 35, 1.15),
    ((0.15, 0.25, 2.30), (0, 0, 0), 35, 0.35),
    ((0.30, 1.05, 3.45), (0.08, 0, 0), 35, 0.30),
    ((0.15, 0.25, 2.55), (0, 0.10, 0), 35, 0.45),
    ((0.22, 0.28, 2.40), (0.05, 0, 0), 35, 0.35),
    ((0, 1.05, 2.45), (0, -0.08, 0), 36, 0.90),
]


def studies():
    for group in GROUPS:
        for path in sorted((ROOT / group / "lib").glob("[0-9][0-9]_*.glsl")):
            if path.name.startswith("00_") or (
                group in ("mechanical", "leaves") and path.name.startswith("01_")
            ):
                continue
            yield group, path


def original(group, path):
    if group == "interfaces":
        parts = [
            path.parent / "00_common.glsl",
            path,
            ROOT / "interfaces/examples/transport.glsl",
            ROOT / "interfaces/examples/render.glsl",
        ]
    elif group == "materials":
        parts = [
            path.parent / "00_common.glsl",
            path.parent / "00_fibre.glsl",
            path,
            HOSTS / "specimen_common.glsl",
            HOSTS / (path.stem + ".glsl"),
            HOSTS / "studio.glsl",
        ]
    else:
        return path.read_text()
    return HEADER + "\n".join(p.read_text() for p in parts)


def split_args(s):
    parts, start, level = [], 0, 0
    for i, c in enumerate(s):
        if c in "([":
            level += 1
        elif c in ")]":
            level -= 1
        elif c == "," and level == 0:
            parts.append(s[start:i].strip())
            start = i + 1
    if s[start:].strip():
        parts.append(s[start:].strip())
    return parts


def top_level(code):
    start = 0
    depth = 0
    for i, c in enumerate(code):
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0 and not code[start:i].strip().startswith("struct "):
                yield code[start : i + 1].strip()
                start = i + 1
        elif c == ";" and depth == 0:
            yield code[start : i + 1].strip()
            start = i + 1


def camera(source, group, number):
    """Rotate actual camera positions where available; planar studies rotate in their sample plane."""
    # Orthographic macro cameras derive every ray from one shared view direction.
    view_pattern = r"(vec3\s+(\w+)\s*=\s*normalize\()([^;]+?)(\)\s*[,;]\s*(?:vec3\s+)?(?:right|rt)\s*=\s*normalize\(cross\(vec3\(0,([01]),([01])\),\2\)\))"

    def turn_axis(match):
        prefix, _, eye, basis, _, up_z = match.groups()
        rotated = (
            f"galleryEyeZ({eye})" if up_z == "1" else f"galleryEye({eye},vec3(0.))"
        )
        return prefix + rotated + basis

    source, count = re.subn(view_pattern, turn_axis, source, count=1)
    if count:
        return source, False
    perspective = r"(vec3 ray=cameraRay\(uv,eye,(vec3\([^()]+\)),)"
    source, count = re.subn(
        perspective, r"eye = galleryEye(eye, \2); \1", source, count=1
    )
    if count:
        return source, False
    # Open-water and ground-level studies are viewed from a fixed observer.
    if (group == "ice" and number in (6, 7, 8)) or (
        group == "liquids" and number in (12, 13, 15)
    ):
        direction = r"(vec3 (rd|ray)\s*=\s*normalize\([^;]+?\);)"
        up_z = group == "ice" or number == 15

        def turn_ray(match):
            ray = match[2]
            value = f"galleryLook({ray}.xzy).xzy" if up_z else f"galleryLook({ray})"
            return match[1] + f" {ray} = {value};"

        source, count = re.subn(direction, turn_ray, source, count=1)
        assert count == 1
        return source, False
    if group in (
        "fibres",
        "leaves",
        "fur",
        "optics",
        "construction",
        "deformation",
        "interfaces",
        "materials",
        "mechanical",
    ):
        if group == "interfaces":
            ray = "vec3 d = normalize(uv.x * right + uv.y * cross(right, f) + cameraSetup.y * f);"
            assert ray in source
            return (
                source.replace(
                    ray,
                    ray + """
    if (uOrbit != vec2(0.)) {
        eye = galleryEye(eye, vec3(0.,cameraSetup.x,0.));
        f = normalize(vec3(0.,cameraSetup.x,0.)-eye);
        right = normalize(cross(f,vec3(0,1,0)));
        d = normalize(uv.x*right + uv.y*cross(right,f) + cameraSetup.y*f);
    }""",
                ),
                False,
            )
        if group == "optics" and number <= 4:
            # These four use Z-up and pass eye by value to cameraRay.
            ray = r"(vec3 rd=cameraRay\(\w+,eye,(vec3\([^()]+\)),)"
            source, count = re.subn(
                ray, r"eye = \2 + galleryEyeZ(eye - \2); \1", source
            )
            assert count == 1
            return source, False
        transforms = [
            (
                r"(View camera\s*=\s*view\(\);)",
                r"\1 camera.eye = galleryEye(camera.eye, camera.at);",
            ),
            (
                r"(vec3\s+(?:fw|fwd|cw|ww|forward)\s*=\s*normalize\(\s*(uCamTarget|camTar|camTgt|ta|target|aim)\s*-\s*(ro|eye|camPos)\s*\))",
                r"\3 = galleryEye(\3, \2); \1",
            ),
            (
                r"vec3 eye=normalize\(CAMERA\)",
                r"vec3 eye=normalize(galleryEyeZ(CAMERA))",
            ),
            (
                r"vec3 eye=normalize\((vec3\([^()]+\))\),right=normalize\(cross\(vec3\(0,1,0\),eye\)\)",
                r"vec3 eye=normalize(galleryEye(\1,vec3(0))),right=normalize(cross(vec3(0,1,0),eye))",
            ),
        ]
        for pattern, replacement in transforms:
            source, count = re.subn(pattern, replacement, source, count=1)
            if count:
                return source, False
    return source, True


def matrix_constructors(code):
    pattern = re.compile(r"\bmat([234])\(")
    pos = 0
    while m := pattern.search(code, pos):
        i = m.end()
        depth = 1
        while depth:
            depth += (code[i] == "(") - (code[i] == ")")
            i += 1
        args = split_args(code[m.end() : i - 1])
        n = int(m[1])
        if len(args) == n * n:
            cols = [f"vec{n}({', '.join(args[k:k+n])})" for k in range(0, len(args), n)]
            val = f"mat{n}({', '.join(cols)})"
            code = code[: m.start()] + val + code[i:]
            pos = m.start() + len(val)
        else:
            pos = m.end()
    return code


def adapt(source, group, path):
    number = int(path.name[:2])
    # ESSL fragment integers default to mediump. A higher precision changes
    # integer-to-float conversions inside the strand, quill and ice hashes.
    medium_int = not re.search(r"precision\s+highp\s+int\s*;", source)
    if group == "materials" and number == 8:
        # The specimen uses the same magnet parameters for every fragment.
        start = source.index("float ferrofluid_tA[")
        end = source.index("float ferrofluid_profile(", start)
        source = (
            source[:start]
            + (ROOT / "tools/ferrofluid_table.glsl").read_text()
            + source[end:]
        )
        source = source.replace("ferrofluid_prepare(s);", "")
    if group == "materials" and number == 13:
        start = source.index("CoralForkBr coralFork_cB[28];")
        end = source.index("struct CoralForkHit", start)
        source = (
            source[:start]
            + (ROOT / "tools/coral_table.glsl").read_text()
            + source[end:]
        )
        source = source.replace(
            "if (!coralFork_cacheHit(growth, s)) coralFork_build(growth, s);", ""
        )
        source = re.sub(r"coralFork_cB\[([^\]]+)\]", r"specimenBranch(\1)", source)
    source = re.sub(r"^\s*#version[^\n]*", "", source, flags=re.M)
    source = subprocess.run(
        ["cpp", "-P", "-undef", "-nostdinc", "-DGL_ES=1", "-"],
        input=source,
        capture_output=True,
        text=True,
        check=True,
    ).stdout
    source, planar = camera(source, group, number)
    source = re.sub(r"\bprecision\s+\w+\s+\w+\s*;", "", source)
    source = source.replace("gl_FragCoord", "galleryPixel").replace(
        "dFdy(", "galleryDy("
    )
    source = re.sub(r"\b(PI|TAU|E)\b", r"local_\1", source)
    source = matrix_constructors(source)
    source = re.sub(
        r"\bvec([23])\(\s*([ijkxyz]|-?\d+)\s*,\s*([ijkxyz]|-?\d+)(?:\s*,\s*([ijkxyz]))?\s*\)",
        lambda m: "vec"
        + m[1]
        + "("
        + ", ".join("float(" + v + ")" for v in m.groups()[1:] if v)
        + ")",
        source,
    )
    source = source.replace("vec2(ix,iy)", "vec2(float(ix),float(iy))").replace(
        "vec2(s,j)", "vec2(float(s),float(j))"
    )
    source = source.replace("vec2(j & 1, j >> 1)", "vec2(float(j & 1), float(j >> 1))")
    source = source.replace("-rot(.31)*gradient", "-(rot(.31)*gradient)")
    source = source.replace(
        "float radius,float halfWidth,float bevel)",
        "float diskRadius,float halfWidth,float bevel)",
    ).replace("length(p.xy)-(radius-bevel)", "length(p.xy)-(diskRadius-bevel)")
    decls = []
    mutable = {}
    funcs = defaultdict(list)
    out_name = None
    for chunk in top_level(source):
        m = re.match(r"(?:\w+\s+)+(\w+)\s*\(([^{};]*)\)\s*\{", chunk, re.S)
        if m:
            funcs[m[1]].append((chunk[: m.start(2)], m[2], chunk[m.end(2) :]))
        elif m := re.fullmatch(
            r"(?:layout\([^)]*\)\s*)?out\s+(?:(?:lowp|mediump|highp)\s+)?vec4\s+(\w+)\s*;",
            chunk,
        ):
            out_name = m[1]
        elif chunk.startswith(("struct ", "const ", "uniform ")):
            if chunk.startswith("uniform "):
                kind, names = re.fullmatch(
                    r"uniform\s+((?:(?:highp|mediump|lowp)\s+)?\w+)\s+(.+);",
                    chunk,
                    re.S,
                ).groups()
                for n in split_args(names):
                    decls.append("uniform " + kind + " " + n + ";")
            else:
                decls.append(chunk)
        elif re.match(r"\w+\s+\w+\s*\(", chunk):
            continue  # GLSL forward declaration; emit its definition before use.
        elif m := re.match(r"(\w+)\s+(.+);$", chunk, re.S):
            for field in split_args(m[2]):
                key, _, value = field.partition("=")
                mutable[re.match(r"\w+", key.strip())[0]] = (
                    m[1],
                    key.strip(),
                    value.strip(),
                )
        elif chunk:
            raise ValueError(chunk)
    if not out_name:
        raise ValueError(f"No fragment output in {path}")
    mutable["galleryPixel"] = ("vec4", "galleryPixel", "")
    mutable[out_name] = ("vec4", out_name, "")
    # GLSL's writable file-scope values belong to one fragment invocation. Pass
    # their state explicitly through exactly the functions that depend on it.
    global_names = re.compile(
        r"(?<![.\w])(" + "|".join(map(re.escape, mutable)) + r")\b"
    )
    calls = re.compile(r"\b(" + "|".join(map(re.escape, funcs)) + r")\s*\(")
    deps = {}
    needs = set()
    for name, overloads in funcs.items():
        bodies = "\n".join(body for _, _, body in overloads)
        deps[name] = set(calls.findall(bodies)) - {name}
        if global_names.search(bodies):
            needs.add(name)
    for _ in range(len(funcs)):
        more = {k for k, v in deps.items() if v & needs} - needs
        if not more:
            break
        needs.update(more)
    source_order = {name: i for i, name in enumerate(funcs)}
    ordered = []
    seen = set()

    def emit(name):
        if name in seen:
            return
        seen.add(name)
        for callee in sorted(deps[name], key=source_order.get):
            emit(callee)
        ordered.append(name)

    emit("main")
    used = " ".join(body for name in ordered for _, _, body in funcs[name])
    defaults = {}
    if group == "fibres":
        eye, aim, fov, internal = FIBRE_CAMERA[number - 1]
        defaults = {
            "uLightMask": "7",
            "uInternalLight": str(internal),
            "uCamFov": str(float(fov)),
            "uCamPos": "vec3" + str(eye),
            "uCamTarget": "vec3" + str(aim),
        }
    if group == "fur":
        defaults["uBgColor"] = "vec3(-1.0)"
        if number == 5:
            defaults.update(uCamPos="vec3(.55,.45,2.55)", uCamFov="36.0")
    filtered = []
    for declaration in decls:
        if declaration.startswith("uniform "):
            name = declaration[:-1].split()[-1]
            if name != "uResolution" and not re.search(r"\b" + name + r"\b", used):
                continue
            if name in defaults:
                declaration = declaration[:-1] + " = " + defaults[name] + ";"
            if name == "uReceiver":
                declaration = declaration[:-1] + " : filter_linear, repeat_disable;"
        filtered.append(declaration)
    decls = filtered
    fields = "\n".join(
        "    " + kind + " " + key + ";" for kind, key, _ in mutable.values()
    )
    result = [
        "shader_type canvas_item;",
        "render_mode unshaded, blend_disabled;",
        f"// Source: {group}/lib/{path.name}. See THIRD_PARTY_NOTICES.txt.",
        '#include "res://shaders/gallery_view.gdshaderinc"',
        *decls,
        "struct GalleryState {\n" + fields + "\n};",
    ]
    for name in ordered:
        for prefix, params, body in funcs[name]:
            if name == "main":
                prefix = "void galleryMain("
            if name in needs:
                params = "inout GalleryState invocation" + (
                    ", " + params if params.strip() else ""
                )
            body = global_names.sub(r"invocation.\1", body)
            body = calls.sub(
                lambda m: (
                    m[0]
                    + (
                        "invocation"
                        if body[m.end() :].lstrip().startswith(")")
                        else "invocation, "
                    )
                    if m[1] in needs
                    else m[0]
                ),
                body,
            )
            result.append(prefix + params + body)
    entry = ["void fragment() {", "    GalleryState invocation;"]
    for key, (_, _, value) in mutable.items():
        if value:
            entry.append(f"    invocation.{key} = {value};")
    expr = "vec2(FRAGCOORD.x, uResolution.y - FRAGCOORD.y)"
    if planar:
        expr = f"galleryPlane({expr}, uResolution)"
    entry += [
        "    invocation.galleryPixel = vec4(" + expr + ", 0., 1.);",
        "    galleryMain(invocation);",
        f"    COLOR = invocation.{out_name};",
        "}",
    ]
    shader = "\n\n".join(result) + "\n\n" + "\n".join(entry) + "\n"
    if medium_int:
        shader = re.sub(
            r"(?<!highp )(?<!mediump )(?<!lowp )\b(u?int|[iu]vec[234])(?=\s+\w)",
            r"mediump \1",
            shader,
        )
    return shader


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("groups", nargs="*")
    args = parser.parse_args()
    for group, path in studies():
        if args.groups and group not in args.groups:
            continue
        dest = TARGET / group / (path.stem + ".gdshader")
        code = adapt(original(group, path), group, path)
        if args.check:
            if not dest.is_file() or dest.read_text() != code:
                raise SystemExit(f"Stale shader: {dest}")
        else:
            dest.parent.mkdir(exist_ok=True, parents=True)
            dest.write_text(code)


if __name__ == "__main__":
    main()
