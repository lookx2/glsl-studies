"""Minimal surfaceless OpenGL ES 3 context for shader reference renders and bakes."""

import ctypes as C
import os
import numpy as np
from PIL import Image

os.environ["EGL_PLATFORM"] = "surfaceless"
os.environ["LP_NUM_THREADS"] = "4"
E = C.CDLL("libEGL.so.1")
G = C.CDLL("libGL.so.1")
ptr = C.c_void_p
i = C.c_int
u = C.c_uint
f = C.c_float


def bind(lib, n, rest, *args):
    fun = getattr(lib, n)
    fun.restype = rest
    fun.argtypes = args
    return fun


def ints(*args):
    return (i * len(args))(*args)


dpy = bind(E, "eglGetDisplay", ptr, ptr)(None)
assert bind(E, "eglInitialize", u, ptr, ptr, ptr)(dpy, None, None)
assert bind(E, "eglBindAPI", u, u)(0x30A0)
cfg = ptr()
n = i()
assert (
    bind(E, "eglChooseConfig", u, ptr, ptr, ptr, i, ptr)(
        dpy,
        ints(0x3033, 1, 0x3040, 64, 0x3024, 8, 0x3023, 8, 0x3022, 8, 0x3021, 8, 0x3038),
        C.byref(cfg),
        1,
        C.byref(n),
    )
    and n.value
)

width = height = 1024
surface = bind(E, "eglCreatePbufferSurface", ptr, ptr, ptr, ptr)(
    dpy, cfg, ints(0x3057, width, 0x3056, height, 0x3038)
)
ctx = bind(E, "eglCreateContext", ptr, ptr, ptr, ptr, ptr)(
    dpy, cfg, None, ints(0x3098, 3, 0x3038)
)
assert bind(E, "eglMakeCurrent", u, ptr, ptr, ptr, ptr)(dpy, surface, surface, ctx)


def gl(name, rest, *args):
    return bind(G, "gl" + name, rest, *args)


def shader(src, kind):
    sh = gl("CreateShader", u, u)(kind)
    data = C.c_char_p(src.encode())
    gl("ShaderSource", None, u, i, ptr, ptr)(sh, 1, C.byref(data), None)
    gl("CompileShader", None, u)(sh)
    ok = i()
    gl("GetShaderiv", None, u, u, ptr)(sh, 0x8B81, C.byref(ok))
    if not ok.value:
        log = C.create_string_buffer(4096)
        gl("GetShaderInfoLog", None, u, i, ptr, ptr)(sh, 4096, None, log)
        raise ValueError(log.value)
    return sh


v = shader(
    "#version 300 es\nvoid main(){vec2 p=vec2((gl_VertexID<<1)&2,gl_VertexID&2);gl_Position=vec4(2.*p-1.,0,1);}",
    0x8B31,
)


def program(src, vertex=v):
    sh = shader(src, 0x8B30)
    pr = gl("CreateProgram", u)()
    for stage in [vertex, sh]:
        gl("AttachShader", None, u, u)(pr, stage)
    gl("LinkProgram", None, u)(pr)
    ok = i()
    gl("GetProgramiv", None, u, u, ptr)(pr, 0x8B82, C.byref(ok))
    if not ok.value:
        log = C.create_string_buffer(4096)
        gl("GetProgramInfoLog", None, u, i, ptr, ptr)(pr, 4096, None, log)
        raise RuntimeError(log.value)
    gl("DeleteShader", None, u)(sh)
    return pr
