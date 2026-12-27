#!/usr/bin/env python3
"""Фон зала суда и кнопки. Запуск из корня проекта."""
from pathlib import Path

W, H, FLOOR = 1440, 2400, 1500
LINE = "#1a0b2e"


def grad(i, a, b):
    return (f'<linearGradient id="{i}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{a}"/>'
            f'<stop offset="1" stop-color="{b}"/></linearGradient>')


def rect(x, y, w, h, fill, rx=0, sw=0, extra=""):
    s = f'stroke="{LINE}" stroke-width="{sw}"' if sw else ""
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{fill}" {s} {extra}/>'


def p(d, fill, sw=0, stroke=LINE, extra=""):
    s = f'stroke="{stroke}" stroke-width="{sw}"' if sw else ""
    return f'<path d="{d}" fill="{fill}" {s} {extra}/>'


def courtroom():
    out = [rect(0, 0, W, H, "url(#wall)")]
    # Стенные панели
    for x in range(60, W, 190):
        out.append(rect(x, 760, 130, 660, "#2f1755", 16, 0, 'opacity="0.7"'))
    # Арка и сияние за судьёй
    out.append(p("M360 1420 L360 700 C360 230 1080 230 1080 700 L1080 1420 Z", "url(#arch)", 18, "#c98b2c"))
    out.append('<ellipse cx="720" cy="900" rx="420" ry="520" fill="url(#glow)"/>')
    # Колонны
    for x in (170, 1150):
        out += [rect(x, 420, 120, 1040, "url(#column)", 10, 8),
                rect(x - 22, 390, 164, 60, "url(#gold)", 14, 8),
                rect(x - 22, 1430, 164, 80, "url(#gold)", 14, 8)]
        out += [p(f"M{x+d} 470 L{x+d} 1410", "none", 8, "#6c51a0") for d in (32, 60, 88)]
    # Занавес
    out.append(p("M0 0 H1440 V250 " + "".join(f"Q{x-90} 390 {x-180} 250 " for x in range(1440, 0, -180)) + "Z",
                 "url(#curtain)", 10))
    for left in (True, False):
        d = p("M0 200 H250 C230 600 90 800 130 950 C80 1100 120 1300 150 1500 H0 Z", "url(#curtain)", 10)
        d += p("M70 300 C90 600 20 800 60 930 M160 300 C150 560 70 760 95 900", "none", 10, "#5c0f3c")
        d += rect(20, 915, 130, 44, "url(#gold)", 20, 7)
        out.append(d if left else f'<g transform="translate({W} 0) scale(-1 1)">{d}</g>')
    out.append(rect(0, 240, W, 22, "url(#gold)", 0, 5, 'opacity="0.55"'))
    # Пол в перспективе
    out.append(rect(0, FLOOR - 80, W, H - FLOOR + 80, "url(#floor)", 0, 8))
    out += [p(f"M{720+i*90} {FLOOR-80} L{720+i*260} {H}", "none", 6, "#2a0f24") for i in range(-8, 9)]
    # Ковровая дорожка
    out.append(p(f"M520 {FLOOR-80} H920 L1180 {H} H260 Z", "url(#carpet)", 8))
    out.append(p(f"M548 {FLOOR-80} L320 {H} M892 {FLOOR-80} L1120 {H}", "none", 12, "#d9961c"))
    # Скамьи по бокам
    for x in (-40, 1180):
        out += [rect(x, 1300, 300, 240, "url(#wood)", 18, 10), rect(x - 12, 1280, 324, 50, "#c47a42", 14, 9),
                rect(x + 40, 1370, 220, 130, "none", 14, 8)]
    grads = (grad("wall", "#2a1150", "#3b1c6b") + grad("arch", "#5a2f9a", "#2d1458")
             + grad("column", "#9b7fd0", "#4d3586") + grad("gold", "#ffe38a", "#c9831a")
             + grad("curtain", "#b3245f", "#6e1447") + grad("floor", "#5b2a46", "#1c0a28")
             + grad("carpet", "#8c1f55", "#3a0c33") + grad("wood", "#8a4a2a", "#4a2018")
             + '<radialGradient id="glow"><stop offset="0" stop-color="#ffd77a" stop-opacity="0.38"/>'
               '<stop offset="1" stop-color="#ffd77a" stop-opacity="0"/></radialGradient>')
    Path("assets/images/courtroom.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}"><defs>{grads}</defs>{"".join(out)}</svg>\n')


def button(name, top, bottom, edge, pressed=False):
    y = 14 if pressed else 0
    depth = 6 if pressed else 20
    body = (rect(4, y + 14, 192, 142 - 14 + depth - 6, "#08020f", 46, 0, 'opacity="0.35"')
            + rect(6, y + 4, 188, 130 + depth, edge, 44, 6)
            + rect(6, y + 4, 188, 130, "url(#f)", 44, 6)
            + rect(30, y + 14, 140, 22, "#fff", 11, 0, 'opacity="0.28"'))
    Path(f"assets/ui/{name}.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="200" height="170"><defs>{grad("f", top, bottom)}</defs>{body}</svg>\n')


courtroom()
for name, colors in {"gold": ("#ffe169", "#ff9d14", "#a8520a"),
                     "purple": ("#9b62e8", "#5c2bab", "#321264")}.items():
    button(name, *colors)
    button(name + "_pressed", *colors, pressed=True)
Path("assets/ui/knob.svg").write_text(
    f'<svg xmlns="http://www.w3.org/2000/svg" width="72" height="72"><circle cx="36" cy="36" r="31" fill="#ffd34d" stroke="{LINE}" stroke-width="6"/>'
    '<circle cx="36" cy="36" r="12" fill="#fff0a8"/></svg>\n')
