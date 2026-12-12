#!/usr/bin/env python3
"""Plastik Evolution – wallpaper.

Usage: make-artwork.py PACKAGE_ROOT
Draws: soft light-blue waves on a pale background with one warm orange ribbon,
like the Plastik Evolution mockup."""
import sys, os
import cairocffi as cairo

ROOT = sys.argv[1]
WALL = os.path.join(ROOT, "usr/share/wallpapers/merlin/plastik-evolution.png")


def rgb(h, a=1.0):
    h = h.lstrip("#")
    return (int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, a)


def wave(cr, w, h, pts, bottom=True):
    """closed band below (or above) a smooth curve through pts (fractions of w/h)"""
    p = [(x * w, y * h) for x, y in pts]
    cr.move_to(*p[0])
    for i in range(1, len(p)):
        x0, y0 = p[i - 1]
        x1, y1 = p[i]
        mx = (x0 + x1) / 2
        cr.curve_to(mx, y0, mx, y1, x1, y1)
    if bottom:
        cr.line_to(w, h); cr.line_to(0, h)
    else:
        cr.line_to(w, 0); cr.line_to(0, 0)
    cr.close_path()


def ribbon(cr, w, h, top, bot):
    """band between two curves"""
    t = [(x * w, y * h) for x, y in top]
    b = [(x * w, y * h) for x, y in reversed(bot)]
    cr.move_to(*t[0])
    for seq in (t, b):
        if seq is b:
            cr.line_to(*b[0])
        for i in range(1, len(seq)):
            x0, y0 = seq[i - 1]; x1, y1 = seq[i]
            mx = (x0 + x1) / 2
            cr.curve_to(mx, y0, mx, y1, x1, y1)
    cr.close_path()


def wallpaper(w, h, path):
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, w, h)
    cr = cairo.Context(s)
    g = cairo.LinearGradient(0, 0, w, h)
    g.add_color_stop_rgba(0, *rgb("#f4f8fc"))
    g.add_color_stop_rgba(0.55, *rgb("#e4edf7"))
    g.add_color_stop_rgba(1, *rgb("#cfdff0"))
    cr.set_source(g); cr.paint()

    # big soft blue swells from the lower left and the right
    g = cairo.LinearGradient(0, h * 0.45, 0, h)
    g.add_color_stop_rgba(0, *rgb("#b9d0ea", 0.85))
    g.add_color_stop_rgba(1, *rgb("#7ea6d4", 0.95))
    cr.set_source(g)
    wave(cr, w, h, [(0, 0.50), (0.22, 0.62), (0.48, 0.80), (0.75, 0.74), (1, 0.62)])
    cr.fill()

    g = cairo.LinearGradient(w * 0.55, 0, w, h)
    g.add_color_stop_rgba(0, *rgb("#a8c4e4", 0.0))
    g.add_color_stop_rgba(0.5, *rgb("#9dbde2", 0.75))
    g.add_color_stop_rgba(1, *rgb("#6b97cb", 0.9))
    cr.set_source(g)
    wave(cr, w, h, [(0.45, 1.0), (0.70, 0.55), (0.86, 0.36), (1.0, 0.30)])
    cr.fill()

    # the warm orange ribbon
    g = cairo.LinearGradient(0, 0, w, 0)
    g.add_color_stop_rgba(0, *rgb("#f2b06a", 0.0))
    g.add_color_stop_rgba(0.15, *rgb("#f0a24e", 0.9))
    g.add_color_stop_rgba(0.6, *rgb("#e08230", 0.95))
    g.add_color_stop_rgba(1, *rgb("#f4b679", 0.7))
    cr.set_source(g)
    ribbon(cr, w, h,
           [(0, 0.60), (0.25, 0.70), (0.52, 0.86), (0.78, 0.80), (1, 0.66)],
           [(0, 0.635), (0.25, 0.735), (0.52, 0.895), (0.78, 0.835), (1, 0.70)])
    cr.fill()

    # white glossy highlights over the swells
    for top, bot, a in (
        ([(0, 0.47), (0.24, 0.585), (0.5, 0.765), (0.76, 0.705), (1, 0.585)],
         [(0, 0.50), (0.24, 0.615), (0.5, 0.795), (0.76, 0.735), (1, 0.615)], 0.85),
        ([(0, 0.69), (0.26, 0.79), (0.52, 0.94), (0.8, 0.88), (1, 0.75)],
         [(0, 0.705), (0.26, 0.805), (0.52, 0.955), (0.8, 0.895), (1, 0.765)], 0.6),
    ):
        g = cairo.LinearGradient(0, 0, w, 0)
        g.add_color_stop_rgba(0, 1, 1, 1, 0)
        g.add_color_stop_rgba(0.3, 1, 1, 1, a)
        g.add_color_stop_rgba(0.8, 1, 1, 1, a * 0.7)
        g.add_color_stop_rgba(1, 1, 1, 1, 0.1)
        cr.set_source(g)
        ribbon(cr, w, h, top, bot)
        cr.fill()

    # a pale glow in the upper left
    g = cairo.RadialGradient(w * 0.2, h * 0.15, 0, w * 0.2, h * 0.15, w * 0.45)
    g.add_color_stop_rgba(0, 1, 1, 1, 0.55)
    g.add_color_stop_rgba(1, 1, 1, 1, 0)
    cr.set_source(g); cr.paint()

    os.makedirs(os.path.dirname(path), exist_ok=True)
    s.write_to_png(path)


def panel(path, h=36, w=64):
    """glossy light-blue bar, tiled horizontally by kicker"""
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, w, h)
    cr = cairo.Context(s)
    g = cairo.LinearGradient(0, 0, 0, h)
    g.add_color_stop_rgba(0, *rgb("#f6f9fd"))
    g.add_color_stop_rgba(0.48, *rgb("#e2ebf6"))
    g.add_color_stop_rgba(0.52, *rgb("#d3e0f0"))
    g.add_color_stop_rgba(1, *rgb("#c3d4ea"))
    cr.set_source(g); cr.paint()
    cr.set_source_rgba(*rgb("#9bb2ce")); cr.rectangle(0, 0, w, 1); cr.fill()
    cr.set_source_rgba(1, 1, 1, 0.9); cr.rectangle(0, 1, w, 1); cr.fill()
    os.makedirs(os.path.dirname(path), exist_ok=True)
    s.write_to_png(path)


wallpaper(1920, 1080, WALL)
print(WALL)
