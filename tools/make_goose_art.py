#!/usr/bin/env python3
"""Генерирует SVG-детали Гуся-Судьи. Все координаты в общем холсте персонажа.
Запуск из корня проекта: python3 tools/make_goose_art.py"""
from pathlib import Path

OUT = Path("assets/goose/parts")
LINE = "#2b1736"

GRADS = {
    "white": ("#ffffff", "#d9d6ee"), "robe": ("#453b55", "#17121f"),
    "orange": ("#ffb733", "#f27a0c"), "gold": ("#ffe38a", "#d9961c"),
    "wood": ("#c47a42", "#6f361b"),
}


def svg(name, box, body):
    x, y, w, h = box
    defs = "".join(
        f'<linearGradient id="{k}" x1="0" y1="0" x2="0" y2="1">'
        f'<stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>'
        for k, (a, b) in GRADS.items() if f"url(#{k})" in body)
    (OUT / f"{name}.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{x} {y} {w} {h}">'
        f'<defs>{defs}</defs>{body}</svg>\n', encoding="utf-8")


def path(d, fill="none", width=8, stroke=LINE):
    return (f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{width}" '
            'stroke-linecap="round" stroke-linejoin="round"/>')


def ellipse(cx, cy, rx, ry, fill, width=0, extra=""):
    stroke = f'stroke="{LINE}" stroke-width="{width}"' if width else ""
    return f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{fill}" {stroke} {extra}/>'


def both(fn):
    return fn(335) + fn(465)


# Тень, лапки, тело в мантии, воротник
svg("shadow", (130, 910, 540, 60), ellipse(400, 940, 260, 26, "#08030f", extra='opacity="0.4"'))

def foot(cx):
    return path(f"M{cx-18} 800 L{cx-18} 905 C{cx-75} 912 {cx-88} 945 {cx-62} 944 Q{cx-42} 932 {cx-24} 946 "
                f"Q{cx} 930 {cx+24} 946 Q{cx+42} 932 {cx+62} 944 C{cx+88} 945 {cx+75} 912 {cx+18} 905 "
                f"L{cx+18} 800 Z", "url(#orange)")
svg("feet", (210, 790, 380, 165), foot(315) + foot(485))

svg("body", (170, 500, 460, 420),
    path("M300 525 C215 575 195 720 190 885 Q295 915 400 900 Q505 915 610 885 "
         "C605 720 585 575 500 525 Q400 500 300 525 Z", "url(#robe)")
    + path("M400 590 L400 895", width=6, stroke="#0c0911")
    + path("M350 560 L372 893", width=12, stroke="url(#gold)")
    + path("M450 560 L428 893", width=12, stroke="url(#gold)")
    + path("M255 700 Q240 790 245 860 M545 700 Q560 790 555 860", width=6, stroke="#5b4f70"))

svg("collar", (270, 515, 260, 180),
    path("M305 540 Q400 580 495 540 Q500 585 455 600 L435 672 Q418 655 400 678 "
         "Q382 655 365 672 L345 600 Q300 585 305 540 Z", "#fdfcff")
    + path("M400 590 L400 650 M375 592 L370 640 M425 592 L430 640", width=4, stroke="#b9b3d1")
    + ellipse(400, 585, 22, 18, "url(#gold)", 6))

# Крылья: чёрный рукав и белые перья
def wing(flip):
    body = (path("M560 580 C625 590 665 660 678 725 Q650 755 608 752 C575 710 535 660 520 610 "
                 "Q525 578 560 580 Z", "url(#robe)")
            + path("M612 750 Q650 758 677 724 C705 748 708 785 690 800 Q680 785 668 784 "
                   "Q668 808 646 812 Q642 793 630 790 Q622 805 604 798 C594 780 598 762 612 750 Z",
                   "url(#white)")
            + path("M608 752 Q650 756 678 725", width=14, stroke="url(#gold)"))
    return f'<g transform="translate(800 0) scale(-1 1)">{body}</g>' if flip else body
svg("wing_right", (505, 565, 215, 260), wing(False))
svg("wing_left", (80, 565, 215, 260), wing(True))

# Молоток: кисть в точке (650,765), боёк на 177 px от неё
svg("gavel", (610, 530, 150, 270),
    f'<g transform="rotate(-74 650 765)">'
    f'<rect x="625" y="754" width="180" height="22" rx="11" fill="url(#wood)" stroke="{LINE}" stroke-width="7"/>'
    f'<rect x="792" y="695" width="70" height="140" rx="18" fill="url(#wood)" stroke="{LINE}" stroke-width="8"/>'
    f'<rect x="792" y="718" width="70" height="18" fill="url(#gold)" stroke="{LINE}" stroke-width="5"/>'
    f'<rect x="792" y="794" width="70" height="18" fill="url(#gold)" stroke="{LINE}" stroke-width="5"/></g>'
    + ellipse(655, 752, 24, 17, "#fbfaff", 7, 'transform="rotate(-30 655 752)"'))

svg("block", (720, 800, 180, 160),
    path("M780 855 L770 930 Q810 952 850 930 L840 855 Z", "url(#wood)")
    + path("M730 828 L730 852 Q810 892 890 852 L890 828 Z", "url(#wood)")
    + ellipse(810, 828, 80, 22, "#d99a5b", 8)
    + ellipse(810, 828, 48, 11, "none", 4))

# Голова с шеей
svg("head", (210, 160, 380, 440),
    path("M318 455 Q335 520 310 575 Q400 620 490 575 Q465 520 482 455 Z", "url(#white)")
    + path("M400 185 C505 185 578 260 578 355 C590 440 515 505 400 505 "
           "C285 505 210 440 222 355 C222 260 295 185 400 185 Z", "url(#white)"))

svg("cheeks", (225, 385, 350, 80),
    ellipse(270, 420, 34, 20, "#ff8fa3", extra='opacity="0.65"')
    + ellipse(530, 420, 34, 20, "#ff8fa3", extra='opacity="0.65"'))

EYES = (270, 255, 260, 150)
svg("eyes_open", EYES, both(lambda x: ellipse(x, 330, 48, 56, "#fff", 8)))
svg("eyes_wide", EYES, both(lambda x: ellipse(x, 328, 57, 68, "#fff", 8)))
svg("eyes_happy", EYES, both(lambda x: path(f"M{x-42} 345 Q{x} 285 {x+42} 345", width=15)))

def pupils(r):
    return both(lambda x: ellipse(x, 336, r, r * 1.15, LINE)
                + ellipse(x - r * 0.3, 336 - r * 0.45, r * 0.34, r * 0.34, "#fff")
                + ellipse(x + r * 0.35, 336 + r * 0.45, r * 0.15, r * 0.15, "#fff"))
svg("pupils", EYES, pupils(27))
svg("pupils_small", EYES, pupils(17))

# Веки для моргания: закрывают открытые глаза любого размера
svg("lids", EYES, both(lambda x: ellipse(x, 329, 60, 71, "#f7f6fd")
                       + path(f"M{x-45} 338 Q{x} 372 {x+45} 338", width=11)))

BROWS = (260, 205, 280, 100)
def brows(name, left, right):
    svg(name, BROWS, path(left, width=17) + path(right, width=17))
brows("brows_neutral", "M298 262 Q332 248 368 260", "M432 260 Q468 248 502 262")
brows("brows_raised", "M298 242 Q330 215 365 232", "M435 232 Q470 215 502 242")
brows("brows_angry", "M290 244 L378 288", "M510 244 L422 288")

BEAK = (270, 370, 260, 200)
def nostrils():
    return ellipse(377, 410, 6, 9, LINE) + ellipse(423, 410, 6, 9, LINE)
UPPER = "M400 378 C455 378 468 420 515 448 Q530 468 495 470 Q400 492 305 470 Q270 468 285 448 C332 420 345 378 400 378 Z"
svg("beak_closed", BEAK,
    path("M325 462 Q400 535 475 462 Z", "#e66a08") + path(UPPER, "url(#orange)") + nostrils())
def open_beak(name, inner, tongue):
    svg(name, BEAK, path(inner, "#6b1f2e") + path(tongue, "#ff6f7d", 5)
        + path(UPPER, "url(#orange)") + nostrils())
open_beak("beak_surprised", "M345 465 C335 565 465 565 455 465 Z", "M368 525 Q400 500 432 525 Q400 552 368 525 Z")
open_beak("beak_laugh", "M298 462 C310 585 490 585 502 462 Z", "M350 530 Q400 490 450 530 Q400 572 350 530 Z")
open_beak("beak_angry", "M318 468 Q400 455 482 468 L470 522 Q400 495 330 522 Z", "M370 500 Q400 488 430 500 L425 505 Q400 498 375 505 Z")

# Большая судейская шапка
svg("hat", (225, 40, 350, 200),
    path("M285 200 C270 140 250 105 262 85 Q330 45 400 55 Q470 45 538 85 C550 105 530 140 515 200 Z", "url(#robe)")
    + path("M320 75 Q310 130 325 185 M480 75 Q490 130 475 185", width=6, stroke="#5b4f70")
    + path("M270 190 Q400 160 530 190 L528 222 Q400 196 272 222 Z", "url(#gold)")
    + ellipse(400, 128, 32, 32, "url(#gold)", 7)
    + path("M380 117 L420 117 M400 110 L400 144 M388 146 L412 146 M380 117 L372 134 Q380 142 388 134 Z M420 117 L412 134 Q420 142 428 134 Z", width=4))

# Эффекты
svg("tears", (205, 325, 390, 110),
    path("M272 345 Q215 370 225 405 Q245 428 265 400 Q275 378 272 345 Z", "#7fd4ff", 5)
    + path("M528 345 Q585 370 575 405 Q555 428 535 400 Q525 378 528 345 Z", "#7fd4ff", 5))
svg("anger", (505, 195, 100, 100),
    path("M540 215 Q545 240 522 243 M568 213 Q562 240 588 243 M522 262 Q548 260 543 285 "
         "M588 262 Q562 262 567 287", width=11, stroke="#ff3b4e"))
svg("exclaim", (580, 90, 80, 160),
    path("M600 110 Q625 95 645 112 L630 190 L610 190 Z", "url(#gold)")
    + ellipse(620, 222, 17, 17, "url(#gold)", 8))
svg("impact", (690, 690, 240, 180),
    path("M810 700 L830 770 L905 735 L862 800 L920 830 L845 835 L775 835 L700 830 L758 800 "
         "L715 735 L790 770 Z", "url(#gold)", 6))
print(len(list(OUT.glob("*.svg"))), "SVG")
