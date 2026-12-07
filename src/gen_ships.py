#!/usr/bin/env python3
"""Genera ships.inc para ships.asm: cuatro naves limón entran por las esquinas, giran en
elipse alrededor del logo y lo construyen a ráfagas de disparos (como orbittingvolley de
ttfx). Al acabar se van por las esquinas mientras aparece la línea 2.

Uso: gen_ships.py ["LINEA1|LINEA2"]   (por defecto LIMONERO|PRODUCTIONS; fuentes de saver.asm)

Salida:
  PARTS  8 bytes por píxel: x, y, color, x de salida, y de salida, tick de disparo, retardo de
         disolución, 0. Línea 1 ordenada por disparo; línea 2 al final con disparo = 255 y
         "x de salida" = tick en que aparece. Centinela 255.
  SHIPT  4 naves x (x, y centro, orientación 0 = horizontal / 1 = vertical) por tick de la construcción
  LEAVT  igual para la salida
"""
import math, os, random, sys
here = os.path.dirname(__file__)
sys.path.insert(0, here)
from font_yellow import FONT7
from font_white import FONT5

arg = " ".join(sys.argv[1:]) if len(sys.argv) > 1 else "LIMONERO|PRODUCTIONS"
L1, _, L2 = arg.upper().partition("|")
COL1, COL2 = 10, 5  # como saver.asm: amarillo oscuro y azul claro
Y1, Y2 = 17, 26     # dos líneas centradas (7 + 2 + 5 filas)
CX, CY = 31.0, 23.5 # centro de la órbita
RX, RY = 28.0, 17.0 # semiejes de la órbita (centro de la nave)
LAP = 90            # ticks por vuelta
INTRO = 28          # ticks de entrada desde las esquinas
FL = 8              # ticks de vuelo de un disparo (fijo: el Z80 divide por 8)
LEAVE = 30          # ticks de salida hacia las esquinas
WIPE = 2            # columnas por tick de la línea 2
WHITE = 6           # ticks en blanco antes de tomar su color
DISS = 46           # retardo máximo de la disolución
SEED = 1974

assert len(L1) <= 8 and len(L2) <= 16
for c in L1: assert c in FONT7, f"carácter no soportado: {c!r}"
for c in L2: assert c in FONT5, f"carácter no soportado: {c!r}"

def line1():
    width = sum(len(FONT7[c][0]) + 1 for c in L1) - 1
    x = (64 - width) // 2
    for c in L1:
        g = FONT7[c]
        for r, row in enumerate(g):
            for i, ch in enumerate(row):
                if ch == '#': yield x + i, Y1 + r
        x += len(g[0]) + 1

def line2():
    x = (64 - (4 * len(L2) - 1)) // 2
    for c in L2:
        for r, row in enumerate(FONT5[c]):
            for i, ch in enumerate(row):
                if ch == '#': yield x + i, Y2 + r
        x += 4

pix1, pix2 = list(line1()), list(line2())

# esquinas fuera de pantalla, por cuadrante del ángulo (y crece hacia abajo)
CORNERS = [(68, 52), (-5, 52), (-5, -5), (68, -5)]

def angle(k, t): return 2 * math.pi * (t / LAP + k / 4 + 0.125)
def orbit(k, t):
    a = angle(k, t)
    return CX + RX * math.cos(a), CY + RY * math.sin(a)
def corner(k, t): return CORNERS[int((angle(k, t) % (2 * math.pi)) // (math.pi / 2))]
def smooth(u): return u * u * (3 - 2 * u)

def pos_build(k, t):
    if t >= INTRO: return orbit(k, t)
    e = smooth(t / INTRO)
    (ox, oy), (qx, qy) = orbit(k, t), corner(k, INTRO)
    return qx + (ox - qx) * e, qy + (oy - qy) * e

def ship_rows(pos, t0, t1):
    rows = []
    for t in range(t0, t1 + 1):
        row = []
        for k in range(4):
            x, y = pos(k, t)
            vx = pos(k, t + 1)[0] - pos(k, t - 1)[0]
            vy = pos(k, t + 1)[1] - pos(k, t - 1)[1]
            row += [round(x) & 255, round(y) & 255, 0 if abs(vx) >= abs(vy) else 1]
        rows.append(row)
    return rows

# disparos: cada nave dispara ráfagas de 1-3 con pausas aleatorias al píxel pendiente más cercano
rnd = random.Random(SEED)
nexts = [INTRO + rnd.randint(0, 6) for _ in range(4)]
burst = [0] * 4
left = set(pix1)
shots = []
t = INTRO
while left:
    for k in range(4):
        if t != nexts[k] or not left: continue
        sx, sy = (round(v) for v in orbit(k, t))
        best = min(left, key=lambda p: ((p[0] - sx) ** 2 + (p[1] - sy) ** 2, p))
        left.remove(best)
        shots.append((best[0], best[1], sx, sy, t))
        if burst[k] == 0: burst[k] = rnd.choice([1, 1, 2, 2, 3])
        burst[k] -= 1
        nexts[k] = t + (1 if burst[k] else rnd.randint(3, 10))
    t += 1
BLEN = shots[-1][4] + FL + 1          # último fotograma: todo aterrizado
assert BLEN < 255, f"construcción demasiado larga ({BLEN} ticks)"
T0 = BLEN

def pos_leave(k, t):                   # t relativo al final de la construcción
    t = max(0, t)
    e = min(1.0, t / LEAVE) ** 2
    (ox, oy), (qx, qy) = orbit(k, T0 + t), corner(k, T0)
    return ox + (qx - ox) * e, oy + (qy - oy) * e

fmax = shots[-1][4]
xmin2 = min(p[0] for p in pix2) if pix2 else 0
wmax = max((p[0] for p in pix2), default=0) - xmin2 or 1
appear = lambda x: (x - xmin2) // WIPE
LLEN = max(LEAVE, (appear(xmin2 + wmax) + WHITE + 1) if pix2 else 0)

out = ["; generado por gen_ships.py - no editar", f"; {L1!r} ({len(pix1)} px) | {L2!r} ({len(pix2)} px)",
       f"BLEN    equ {BLEN}", f"LLEN    equ {LLEN}", f"WHITET  equ {WHITE}", "PARTS:"]
for tx, ty, sx, sy, f in shots:
    out.append(f" db {tx},{ty},{COL1},{sx & 255},{sy & 255},{f},{(f - INTRO) * DISS // (fmax - INTRO or 1)},0")
for x, y in sorted(pix2):
    out.append(f" db {x},{y},{COL2},{appear(x)},0,255,{(x - xmin2) * DISS // wmax},0")
out.append(" db 255")
out.append("SHIPT:   ; 4 x (x, y, orientacion) por tick, ticks 0..BLEN")
out += [" db " + ",".join(map(str, r)) for r in ship_rows(pos_build, 0, BLEN)]
out.append("LEAVT:   ; igual, ticks 0..LLEN (hacia las esquinas)")
out += [" db " + ",".join(map(str, r)) for r in ship_rows(pos_leave, 0, LLEN)]
open(os.path.join(here, "ships.inc"), "w").write("\n".join(out) + "\n")
print(f"{L1}|{L2}: {len(pix1)}+{len(pix2)} px, construcción {BLEN} ticks, salida {LLEN} ticks")
