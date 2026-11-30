"""Render the gallery's original shaders through EGL. Run from the repository root."""

import argparse
import sys
from egl import C, gl, ptr, i, u, f, np, Image, shader, program
from pathlib import Path

sys.path.insert(0, str(Path.cwd() / "tools"))
from sync_gallery_shaders import original, studies, camera, HEADER, FIBRE_CAMERA

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("output", type=Path)
parser.add_argument("groups", nargs="*")
parser.add_argument(
    "--phone", action="store_true", help="Capture the three portrait detail checks"
)
args = parser.parse_args()
d = args.output
(d / "receivers").mkdir(parents=True, exist_ok=True)
(d / "original").mkdir(parents=True, exist_ok=True)


def loc(pr, name):
    return gl("GetUniformLocation", i, u, C.c_char_p)(pr, name.encode())


def vec(pr, name, *values):
    gl("Uniform" + str(len(values)) + "f", None, i, *([f] * len(values)))(
        loc(pr, name), *values
    )


def integer(pr, name, k):
    gl("Uniform1i", None, i, i)(loc(pr, name), k)


def uniform_defaults(pr, group, num, alt):
    if group == "fibres":
        eye, aim, fov, internal = FIBRE_CAMERA[num - 1]
        vec(pr, "uCamPos", *eye)
        vec(pr, "uCamTarget", *aim)
        vec(pr, "uCamFov", fov)
        integer(pr, "uLightMask", 7)
        vec(pr, "uInternalLight", internal if not alt else 0.0)
        integer(pr, "uLightPreset", 2 if alt else 0)
    if group == "fur":
        vec(pr, "uBgColor", -1, -1, -1)
        if num == 5:
            vec(pr, "uCamPos", 0.55, 0.45, 2.55)
            vec(pr, "uCamFov", 36.0)
    if alt:
        for name in ["uOpen", "uDilation", "uPressure"]:
            vec(pr, name, 1.0)
        if group not in ("interfaces", "fibres", "leaves", "fur"):
            vec(pr, "uTime", 1.4)


def receiver(path):
    src = HEADER + "\n".join(
        p.read_text()
        for p in [
            path.parent / "00_common.glsl",
            path,
            Path("interfaces/examples/transport.glsl"),
            Path("interfaces/examples/receiver.vert.glsl"),
        ]
    )
    vert = shader(src, 0x8B31)
    pr = program(
        HEADER + Path("interfaces/examples/receiver.frag.glsl").read_text(), vert
    )
    tex = u()
    fb = u()
    gl("GenTextures", None, i, ptr)(1, C.byref(tex))
    gl("BindTexture", None, u, u)(0xDE1, tex)
    gl("TexImage2D", None, u, i, i, i, i, i, u, u, ptr)(
        0xDE1, 0, 0x881A, 256, 256, 0, 0x1908, 0x140B, None
    )
    for key, val in [
        (0x2801, 0x2601),
        (0x2800, 0x2601),
        (0x2802, 0x812F),
        (0x2803, 0x812F),
    ]:
        gl("TexParameteri", None, u, u, i)(0xDE1, key, val)
    gl("GenFramebuffers", None, i, ptr)(1, C.byref(fb))
    gl("BindFramebuffer", None, u, u)(0x8D40, fb)
    gl("FramebufferTexture2D", None, u, u, u, u, i)(0x8D40, 0x8CE0, 0xDE1, tex, 0)
    assert gl("CheckFramebufferStatus", u, u)(0x8D40) == 0x8CD5
    gl("ClearColor", None, f, f, f, f)(0, 0, 0, 0)
    gl("Clear", None, u)(0x4000)
    gl("UseProgram", None, u)(pr)
    integer(pr, "uGrid", 384)
    vec(pr, "uMapSize", 256)
    gl("Viewport", None, i, i, i, i)(0, 0, 256, 256)
    gl("Enable", None, u)(0xBE2)
    gl("BlendFunc", None, u, u)(1, 1)
    gl("DrawArrays", None, u, i, i)(0, 0, 384 * 384)
    pixels = np.empty((256, 256, 4), np.float32)
    gl("ReadPixels", None, i, i, i, i, u, u, ptr)(
        0, 0, 256, 256, 0x1908, 0x1406, pixels.ctypes.data
    )
    assert gl("GetError", u)() == 0 and pixels[:, :, :3].max() > 0.5
    pixels[:, :, :3].astype("<f2").tofile(d / "receivers" / f"{path.stem}.bin")
    gl("Disable", None, u)(0xBE2)
    gl("BindFramebuffer", None, u, u)(0x8D40, 0)
    gl("DeleteFramebuffers", None, i, ptr)(1, C.byref(fb))
    gl("DeleteProgram", None, u)(pr)
    gl("DeleteShader", None, u)(vert)
    return tex


def study(group, path):
    src = original(group, path)
    tex = receiver(path) if group == "interfaces" else None
    poses = (
        [("phone", 540, 960)]
        if args.phone
        else [("gallery", 256, 192), ("turned", 144, 256)]
    )
    for pose, w, h in poses:
        s = src
        if pose == "turned":
            # The original GLSL receives the same user camera, keeping its math and fragment coordinates in GL conventions.
            s, plane = camera(s, group, int(path.name[:2]))
            helpers = (
                Path("godot/shaders/gallery_view.gdshaderinc")
                .read_text()
                .split("// Canvas")[0]
            )
            if plane:
                s = s.replace(
                    "gl_FragCoord.xy", "galleryPlane(gl_FragCoord.xy,uResolution)"
                )
            s = s.replace(
                "#version 300 es", "#version 300 es\nprecision highp float;\n" + helpers
            )
        pr = program(s)
        gl("UseProgram", None, u)(pr)
        vec(pr, "uResolution", w, h)
        uniform_defaults(pr, group, int(path.name[:2]), pose == "turned")
        if pose == "turned":
            vec(pr, "uOrbit", 0.42, -0.17)
        if tex:
            integer(pr, "uHasReceiver", 1)
            integer(pr, "uReceiver", 0)
            gl("BindTexture", None, u, u)(0xDE1, tex)
        gl("Viewport", None, i, i, i, i)(0, 0, w, h)
        gl("Disable", None, u)(0xBD0)
        gl("DrawArrays", None, u, i, i)(4, 0, 3)
        img = np.empty((h, w, 4), np.uint8)
        gl("ReadPixels", None, i, i, i, i, u, u, ptr)(
            0, 0, w, h, 0x1908, 0x1401, img.ctypes.data
        )
        assert gl("GetError", u)() == 0
        Image.fromarray(img[::-1, :, :3]).save(
            d / "original" / f"{group}-{path.stem[:2]}-{pose}.png"
        )
        gl("DeleteProgram", None, u)(pr)
    if tex:
        gl("DeleteTextures", None, i, ptr)(1, C.byref(tex))


for group, path in studies():
    if args.phone and (group, path.name[:2]) not in {
        ("fibres", "02"),
        ("interfaces", "04"),
        ("optics", "01"),
    }:
        continue
    if args.groups and group not in args.groups:
        continue
    study(group, path)
    print(group, path.stem, flush=True)
