# Modela los nueve tipos de vehículo y los exporta a modelos/*.glb (recurso propio).
# Uso: blender --background --python herramientas/blender/vehiculos.py
# Las medidas van en coordenadas del juego: x derecha, y arriba, z atrás (el frente es -z).
# Los materiales solo llevan nombre; el juego pone colores y brillo.
import math
import os

import bpy

DESTINO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "modelos")
COLORES = {
    "pintura": (0.8, 0.1, 0.1), "vidrio": (0.05, 0.08, 0.15), "negro": (0.03, 0.03, 0.03),
    "goma": (0.02, 0.02, 0.02), "metal": (0.75, 0.76, 0.8), "luz": (1.0, 0.95, 0.7), "freno": (0.9, 0.05, 0.05),
}


def material(nombre):
    m = bpy.data.materials.get(nombre)
    if m is None:
        m = bpy.data.materials.new(nombre)
        m.diffuse_color = (*COLORES[nombre], 1.0)
    return m


def vacio(nombre, padre=None, lugar=(0, 0, 0)):
    o = bpy.data.objects.new(nombre, None)
    bpy.context.collection.objects.link(o)
    o.parent = padre
    o.location = (lugar[0], -lugar[2], lugar[1])
    return o


def malla(nombre, padre, puntos, caras, mat, filo=40.0):
    me = bpy.data.meshes.new(nombre)
    me.from_pydata([(x, -z, y) for x, y, z in puntos], [], caras)
    me.validate()
    # Todas las caras hacia fuera.
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(material(mat))
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(filo))
    o = bpy.data.objects.new(nombre, me)
    bpy.context.collection.objects.link(o)
    o.parent = padre
    return o


def unir(anillos, cerrar=True):
    """Caras entre anillos de puntos iguales en número; tapa los extremos."""
    n = len(anillos[0])
    puntos = [p for a in anillos for p in a]
    caras = []
    for i in range(len(anillos) - 1):
        for k in range(n):
            a, b = i * n + k, i * n + (k + 1) % n
            caras.append((a, b, b + n, a + n))
    if cerrar:
        caras.append(tuple(range(n)))
        caras.append(tuple(range((len(anillos) - 1) * n, len(anillos) * n)))
    return puntos, caras


def suave(tabla, z):
    """Interpola con curva (Catmull-Rom) las filas (z, a, b, c) de la tabla."""
    i = 0
    while i < len(tabla) - 2 and z > tabla[i + 1][0]:
        i += 1
    p0 = tabla[max(i - 1, 0)]
    p1, p2 = tabla[i], tabla[i + 1]
    p3 = tabla[min(i + 2, len(tabla) - 1)]
    t = (z - p1[0]) / (p2[0] - p1[0])
    res = []
    for c in range(1, len(p1)):
        m1 = (p2[c] - p0[c]) / 2.0
        m2 = (p3[c] - p1[c]) / 2.0
        t2, t3 = t * t, t * t * t
        res.append((2 * t3 - 3 * t2 + 1) * p1[c] + (t3 - 2 * t2 + t) * m1
                   + (-2 * t3 + 3 * t2) * p2[c] + (t3 - t2) * m2)
    return res


def casco(nombre, padre, tabla, mat, x=0.0, redondo=3.2, arcos=(), cortes=56, lados=36):
    """Carrocería por secciones. tabla: (z, medio_ancho, abajo, arriba).
    arcos: (z, radio, altura_del_eje) que recortan el paso de las ruedas."""
    anillos = []
    z0, z1 = tabla[0][0], tabla[-1][0]
    for i in range(cortes + 1):
        # Más secciones en las puntas, donde la curva es más cerrada.
        u = i / cortes
        z = z0 + (z1 - z0) * (u * u * (3 - 2 * u) * 0.5 + u * 0.5)
        ancho, abajo, arriba = suave(tabla, z)
        piso = abajo
        for az, radio, eje in arcos:
            d = z - az
            if abs(d) < radio:
                piso = max(piso, min(eje + math.sqrt(radio * radio - d * d), arriba - 0.12))
        cy, h = (arriba + piso) / 2.0, max((arriba - piso) / 2.0, 0.01)
        anillo = []
        for k in range(lados):
            a = 2 * math.pi * k / lados
            c, s = math.cos(a), math.sin(a)
            e = 2.0 / redondo
            anillo.append((x + math.copysign(abs(c) ** e, c) * max(ancho, 0.01),
                           cy + math.copysign(abs(s) ** e, s) * h, z))
        anillos.append(anillo)
    p, f = unir(anillos)
    return malla(nombre, padre, p, f, mat)


def barra(nombre, padre, a, b, radio, mat, lados=10):
    """Cilindro del punto a al b."""
    ax = [b[i] - a[i] for i in range(3)]
    largo = math.sqrt(sum(v * v for v in ax))
    d = [v / largo for v in ax]
    ref = (0, 1, 0) if abs(d[1]) < 0.9 else (1, 0, 0)
    u = (d[1] * ref[2] - d[2] * ref[1], d[2] * ref[0] - d[0] * ref[2], d[0] * ref[1] - d[1] * ref[0])
    n = math.sqrt(sum(v * v for v in u))
    u = [v / n for v in u]
    v = (d[1] * u[2] - d[2] * u[1], d[2] * u[0] - d[0] * u[2], d[0] * u[1] - d[1] * u[0])
    anillos = []
    for p in (a, b):
        anillos.append([tuple(p[i] + radio * (math.cos(t) * u[i] + math.sin(t) * v[i]) for i in range(3))
                        for t in (2 * math.pi * k / lados for k in range(lados))])
    p, f = unir(anillos)
    return malla(nombre, padre, p, f, mat)


def bola(nombre, padre, centro, medidas, mat, lados=20):
    anillos = []
    for i in range(1, 12):
        f = math.pi * i / 12
        r, y = math.sin(f), -math.cos(f)
        anillos.append([(centro[0] + medidas[0] * r * math.cos(2 * math.pi * k / lados),
                         centro[1] + medidas[1] * y,
                         centro[2] + medidas[2] * r * math.sin(2 * math.pi * k / lados)) for k in range(lados)])
    p, f = unir(anillos)
    return malla(nombre, padre, p, f, mat)


def ala(nombre, padre, puntos_planta, y, grueso, mat):
    """Ala o alerón: polígono visto desde arriba (x, z) con grosor."""
    anillos = [[(x, y - grueso / 2, z) for x, z in puntos_planta],
               [(x, y + grueso / 2, z) for x, z in puntos_planta]]
    p, f = unir(anillos)
    return malla(nombre, padre, p, f, mat, 30.0)


def lamina(nombre, padre, perfil, x, grueso, mat):
    """Pieza vertical: polígono visto de lado (z, y) con grosor."""
    anillos = [[(x - grueso / 2, y, z) for z, y in perfil], [(x + grueso / 2, y, z) for z, y in perfil]]
    p, f = unir(anillos)
    return malla(nombre, padre, p, f, mat, 30.0)


def revolver(nombre, padre, perfil, mat, lados=36):
    """Gira un perfil cerrado (x, radio) alrededor del eje X de la rueda."""
    anillos = [[(x, r * math.cos(a), r * math.sin(a)) for x, r in perfil]
               for a in (2 * math.pi * k / lados for k in range(lados))]
    n = len(perfil)
    puntos = [p for a in anillos for p in a]
    caras = []
    for i in range(lados):
        j = (i + 1) % lados
        for k in range(n):
            l = (k + 1) % n
            caras.append((i * n + k, i * n + l, j * n + l, j * n + k))
    return malla(nombre, padre, puntos, caras, mat)


def rueda(raiz, numero, lugar, radio, ancho, rayos=5, rin="metal", tacos=False):
    r = vacio("Rueda%d" % numero, raiz, lugar)
    w, ri = ancho / 2.0, radio * 0.64
    revolver("Llanta%d" % numero, r, [(-w * 0.8, ri), (-w, radio * 0.8), (-w * 0.85, radio * 0.95),
             (-w * 0.6, radio), (w * 0.6, radio), (w * 0.85, radio * 0.95), (w, radio * 0.8), (w * 0.8, ri)], "goma")
    revolver("Aro%d" % numero, r, [(-w * 0.86, ri * 1.03), (-w * 0.86, ri * 0.86), (w * 0.86, ri * 0.86),
             (w * 0.86, ri * 1.03)], rin)
    revolver("Disco%d" % numero, r, [(-w * 0.25, 0.01), (-w * 0.25, ri * 0.9), (w * 0.25, ri * 0.9),
             (w * 0.25, 0.01)], "negro")
    for cara in (-1, 1):
        for k in range(rayos):
            a = 2 * math.pi * k / rayos
            barra("Rayo%d" % numero, r, (cara * w * 0.62, 0, 0),
                  (cara * w * 0.78, math.cos(a) * ri * 0.92, math.sin(a) * ri * 0.92), radio * 0.075, rin, 6)
        bola("Centro%d" % numero, r, (cara * w * 0.66, 0, 0), (w * 0.3, radio * 0.17, radio * 0.17), rin, 12)
    for cara in (-1, 1):
        revolver("Ceja%d" % numero, r, [(cara * w * 0.99, radio * 0.8), (cara * w * 1.05, radio * 0.82),
                 (cara * w * 1.05, radio * 0.86), (cara * w * 0.97, radio * 0.88)], "negro")
        for k in range(5):
            a = 2 * math.pi * (k + 0.5) / 5
            bola("Birlo%d" % numero, r, (cara * w * 0.92, math.cos(a) * radio * 0.26, math.sin(a) * radio * 0.26),
                 (w * 0.07, radio * 0.035, radio * 0.035), "negro", 6)
    if not tacos:
        for x in (-0.3, 0.0, 0.3):
            revolver("Surco%d" % numero, r, [(x * w - w * 0.04, radio * 0.99), (x * w - w * 0.04, radio * 1.004),
                     (x * w + w * 0.04, radio * 1.004), (x * w + w * 0.04, radio * 0.99)], "negro")
    barra("Valvula%d" % numero, r, (w * 0.8, ri * 0.7, 0), (w * 1.0, ri * 0.82, 0), radio * 0.025, "negro", 6)
    if tacos:
        for k in range(16):
            a = 2 * math.pi * k / 16
            y, z = math.cos(a) * radio, math.sin(a) * radio
            barra("Taco%d" % numero, r, (-w * 0.75, y, z), (w * 0.75, y, z), radio * 0.07, "goma", 6)


def cuatro_ruedas(raiz, radio, ancho, x, y, z=1.35, **mas):
    for n, (lx, lz) in enumerate([(-x, -z), (x, -z), (-x, z), (x, z)]):
        rueda(raiz, n, (lx, y, lz), radio, ancho, **mas)


def focos(c, x, y, frente, atras, ancho=0.16, alto=0.07):
    for lado in ([0.0] if x == 0.0 else [-x, x]):
        bola("Faro", c, (lado, y, frente), (ancho, alto, 0.07), "luz", 12)
        bola("Calavera", c, (lado, y, atras), (ancho, alto, 0.05), "freno", 12)


def espejos(c, x, y, z):
    for s in (-1, 1):
        barra("Brazo", c, (s * (x - 0.2), y - 0.08, z), (s * x, y, z), 0.035, "negro", 6)
        bola("Espejo", c, (s * (x + 0.05), y + 0.02, z), (0.13, 0.09, 0.09), "pintura", 12)


def limpiadores(c, y, z, ancho=0.4):
    for s in (-1, 1):
        barra("Limpiador", c, (s * ancho, y, z), (s * 0.08, y + 0.14, z + 0.16), 0.014, "negro", 6)


def marcos_faros(c, x, y, frente, ancho, alto):
    for s in (-1, 1):
        bola("Cuenca", c, (s * x, y, frente + 0.035), (ancho * 1.25, alto * 1.45, 0.07), "negro", 16)
        bola("Lupa", c, (s * (x - ancho * 0.35), y, frente - 0.045), (alto * 0.6, alto * 0.6, 0.04), "metal", 10)


def pinzas(c, x, y, z, radio):
    """Pinzas de freno: van en el chasis, detrás de cada rin, y no giran."""
    for s in (-1, 1):
        for lz in (-z, z):
            barra("Pinza", c, (s * x, y + radio * 0.36, lz + radio * 0.2), (s * x, y + radio * 0.05, lz + radio * 0.4),
                  radio * 0.09, "freno", 8)


def cabina(c, tabla_vidrio, tabla_techo, redondo=3.0):
    casco("Vidrios", c, tabla_vidrio, "vidrio", redondo=redondo)
    casco("Techo", c, tabla_techo, "pintura", redondo=redondo, cortes=24)


# ---------- Los vehículos ----------
def calle(raiz, c):
    arcos = [(-1.35, 0.54, -0.05), (1.35, 0.54, -0.05)]
    casco("Carroceria", c, [(-2.05, 0.55, -0.12, 0.08), (-1.85, 0.93, -0.24, 0.24), (-1.2, 1.03, -0.3, 0.36),
                            (-0.5, 0.98, -0.3, 0.4), (0.6, 0.98, -0.3, 0.44), (1.35, 1.04, -0.28, 0.46),
                            (1.85, 0.95, -0.22, 0.42), (2.04, 0.7, -0.08, 0.3)], "pintura", arcos=arcos)
    cabina(c, [(-0.75, 0.6, 0.3, 0.38), (-0.2, 0.82, 0.3, 0.86), (0.4, 0.84, 0.3, 0.96), (1.0, 0.8, 0.3, 0.9),
               (1.55, 0.62, 0.3, 0.46)],
           [(-0.2, 0.55, 0.8, 0.9), (0.35, 0.72, 0.88, 1.0), (0.85, 0.68, 0.86, 0.97), (1.15, 0.45, 0.8, 0.87)])
    for s in (-1, 1):
        barra("Zocalo", c, (s * 0.96, -0.24, -0.72), (s * 0.96, -0.24, 0.72), 0.07, "negro")
        barra("Escape", c, (s * 0.55, -0.12, 1.9), (s * 0.55, -0.12, 2.1), 0.08, "metal")
    casco("Parrilla", c, [(-2.08, 0.4, -0.12, 0.0), (-1.98, 0.5, -0.16, 0.05)], "negro", cortes=4)
    for s in (-1, 1):
        casco("Toma", c, [(0.45, 0.04, -0.06, 0.16), (0.75, 0.09, -0.12, 0.2), (1.05, 0.03, 0.0, 0.14)], "negro",
              x=s * 0.97, cortes=8, redondo=4.0)
        barra("Manija", c, (s * 1.0, 0.24, -0.05), (s * 1.0, 0.24, 0.2), 0.025, "metal", 6)
        barra("LineaPuerta", c, (s * 0.99, -0.14, -0.62), (s * 0.99, 0.32, -0.58), 0.012, "negro", 6)
        barra("LineaPuerta", c, (s * 0.99, -0.14, 0.4), (s * 0.99, 0.34, 0.42), 0.012, "negro", 6)
    ala("Spoiler", c, [(-0.85, 1.78), (0.85, 1.78), (0.8, 2.02), (-0.8, 2.02)], 0.52, 0.05, "pintura")
    ala("Divisor", c, [(-0.8, -2.14), (0.8, -2.14), (0.9, -1.9), (-0.9, -1.9)], -0.22, 0.05, "negro")
    barra("Placa", c, (-0.22, 0.1, 2.05), (0.22, 0.1, 2.05), 0.06, "metal", 4)
    limpiadores(c, 0.5, -0.66)
    marcos_faros(c, 0.62, 0.12, -1.93, 0.2, 0.07)
    pinzas(c, 1.0, -0.05, 1.35, 0.45)
    barra("Antena", c, (0.45, 0.95, 1.05), (0.45, 1.2, 1.4), 0.012, "negro", 6)
    for i in range(5):
        barra("Rejilla", c, (-0.46, -0.14 + i * 0.035, -2.09), (0.46, -0.14 + i * 0.035, -2.09), 0.008, "metal", 6)
    for x in (-0.45, -0.15, 0.15, 0.45):
        lamina("Aleta", c, [(1.82, -0.24), (2.08, -0.2), (2.08, -0.1), (1.9, -0.12)], x, 0.025, "negro")
    for s in (-1, 1):
        barra("Vena", c, (s * 0.35, 0.385, -1.45), (s * 0.42, 0.405, -0.75), 0.014, "negro", 6)
    focos(c, 0.62, 0.12, -1.93, 2.0, 0.2, 0.07)
    espejos(c, 1.1, 0.52, -0.55)
    cuatro_ruedas(raiz, 0.45, 0.4, 0.98, -0.05)


def pista(raiz, c):
    arcos = [(-1.35, 0.57, -0.05), (1.35, 0.57, -0.05)]
    casco("Carroceria", c, [(-2.15, 0.6, -0.22, -0.1), (-1.8, 1.0, -0.28, 0.08), (-1.3, 1.08, -0.3, 0.26),
                            (-0.4, 0.95, -0.3, 0.2), (0.5, 0.96, -0.3, 0.28), (1.35, 1.12, -0.28, 0.4),
                            (1.9, 1.04, -0.24, 0.38), (2.1, 0.85, -0.14, 0.3)], "pintura", arcos=arcos, redondo=2.8)
    cabina(c, [(-0.7, 0.45, 0.14, 0.2), (-0.1, 0.68, 0.16, 0.6), (0.45, 0.7, 0.18, 0.68), (1.15, 0.5, 0.2, 0.46),
               (1.6, 0.3, 0.2, 0.34)],
           [(0.05, 0.4, 0.55, 0.65), (0.45, 0.55, 0.6, 0.72), (0.9, 0.38, 0.52, 0.62)], 2.6)
    ala("Aleron", c, [(-1.15, 1.72), (1.15, 1.72), (1.1, 2.14), (-1.1, 2.14)], 0.74, 0.08, "pintura")
    for s in (-1, 1):
        lamina("Deriva", c, [(1.7, 0.6), (2.16, 0.6), (2.18, 0.84), (1.8, 0.84)], s * 1.15, 0.05, "negro")
        lamina("Soporte", c, [(1.75, 0.3), (2.0, 0.3), (2.08, 0.74), (1.9, 0.74)], s * 0.7, 0.07, "negro")
        barra("Escape", c, (s * 0.4, -0.14, 1.95), (s * 0.4, -0.14, 2.16), 0.09, "metal")
    ala("Difusor", c, [(-1.05, -2.3), (1.05, -2.3), (1.12, -1.85), (-1.12, -1.85)], -0.27, 0.06, "negro")
    limpiadores(c, 0.36, -0.52, 0.32)
    marcos_faros(c, 0.68, 0.04, -1.9, 0.22, 0.05)
    pinzas(c, 1.07, -0.05, 1.35, 0.45)
    for x in (-0.6, -0.2, 0.2, 0.6):
        lamina("Aleta", c, [(1.85, -0.32), (2.3, -0.26), (2.3, -0.14), (2.0, -0.18)], x, 0.025, "negro")
    for i in range(4):
        barra("Persiana", c, (-0.4, 0.62 - i * 0.055, 1.15 + i * 0.14), (0.4, 0.62 - i * 0.055, 1.15 + i * 0.14),
              0.022, "negro", 6)
    focos(c, 0.68, 0.04, -1.9, 2.06, 0.22, 0.05)
    espejos(c, 1.08, 0.38, -0.45)
    cuatro_ruedas(raiz, 0.45, 0.5, 1.05, -0.05)


def todoterreno(raiz, c):
    arcos = [(-1.35, 0.78, 0.15), (1.35, 0.78, 0.15)]
    casco("Carroceria", c, [(-1.98, 0.82, 0.02, 0.5), (-1.8, 0.95, -0.08, 0.66), (-0.8, 0.98, -0.1, 0.72),
                            (0.6, 0.98, -0.1, 0.72), (1.8, 0.96, -0.06, 0.7), (1.98, 0.84, 0.04, 0.62)],
          "pintura", arcos=arcos, redondo=5.0)
    cabina(c, [(-0.85, 0.82, 0.6, 0.72), (-0.55, 0.9, 0.6, 1.36), (0.4, 0.92, 0.6, 1.42), (1.35, 0.9, 0.6, 1.36),
               (1.55, 0.8, 0.6, 0.8)],
           [(-0.6, 0.78, 1.3, 1.42), (-0.3, 0.94, 1.33, 1.52), (1.1, 0.94, 1.33, 1.52), (1.4, 0.78, 1.28, 1.42)], 4.5)
    for s in (-1, 1):
        for z in (-1.35, 1.35):
            pts = [(s * 1.08, 0.15 + math.sin(a) * 0.8, z - math.cos(a) * 0.8)
                   for a in (math.radians(15 + 25 * i) for i in range(7))]
            for a, b in zip(pts, pts[1:]):
                barra("Salpicadera", c, a, b, 0.09, "negro", 8)
        barra("Estribo", c, (s * 1.05, -0.08, -0.55), (s * 1.05, -0.08, 0.55), 0.08, "metal")
        barra("Barra", c, (s * 0.75, 1.5, -0.3), (s * 0.75, 1.5, 1.1), 0.04, "metal")
    barra("Defensa", c, (-1.1, 0.14, -2.1), (1.1, 0.14, -2.1), 0.14, "negro", 14)
    barra("DefensaT", c, (-1.0, 0.14, 2.08), (1.0, 0.14, 2.08), 0.1, "negro")
    for x in (-0.55, 0.0, 0.55):
        bola("Buscador", c, (x, 1.62, -0.45), (0.14, 0.14, 0.12), "luz", 12)
    casco("Parrilla", c, [(-2.02, 0.45, 0.2, 0.48), (-1.92, 0.55, 0.16, 0.52)], "negro", cortes=4, redondo=5.0)
    limpiadores(c, 0.82, -0.82, 0.45)
    marcos_faros(c, 0.72, 0.4, -1.96, 0.15, 0.12)
    for s in (-1, 1):
        for z in (-0.72, 1.98):
            lamina("Loderas", c, [(z, -0.28), (z + 0.05, -0.28), (z + 0.05, 0.2), (z, 0.2)], s * 1.12, 0.36, "goma")
        barra("Canastilla", c, (s * 0.6, 1.66, 0.1), (s * 0.6, 1.66, 1.05), 0.03, "negro", 6)
    for z in (0.1, 0.42, 0.74, 1.05):
        barra("Canastilla", c, (-0.6, 1.66, z), (0.6, 1.66, z), 0.025, "negro", 6)
    for i in range(5):
        barra("Reja", c, (-0.4 + i * 0.2, 0.22, -2.04), (-0.4 + i * 0.2, 0.46, -2.04), 0.018, "metal", 6)
    focos(c, 0.72, 0.4, -1.96, 1.98, 0.15, 0.12)
    espejos(c, 1.12, 0.92, -0.62)
    barra("Esnorquel", c, (1.02, 0.55, -0.95), (1.02, 1.55, -0.62), 0.07, "negro", 10)
    bola("BocaAire", c, (1.02, 1.6, -0.62), (0.11, 0.1, 0.13), "negro", 10)
    barra("Malacate", c, (-0.3, 0.3, -2.2), (0.3, 0.3, -2.2), 0.1, "metal", 12)
    for s in (-1, 1):
        barra("Gancho", c, (s * 0.55, 0.1, -2.16), (s * 0.55, 0.1, -2.3), 0.04, "freno", 8)
        barra("Jaula", c, (s * 0.82, 0.66, 1.62), (s * 0.82, 1.55, 1.3), 0.055, "negro", 8)
        barra("Jaula", c, (s * 0.82, 1.55, 1.3), (s * 0.82, 1.55, -0.45), 0.045, "negro", 8)
        barra("Manija", c, (s * 0.99, 0.55, 0.0), (s * 0.99, 0.55, 0.26), 0.028, "metal", 6)
    barra("Jaula", c, (-0.82, 1.55, 1.3), (0.82, 1.55, 1.3), 0.045, "negro", 8)
    bola("Refaccion", c, (0.0, 0.55, 2.08), (0.46, 0.46, 0.16), "goma")
    cuatro_ruedas(raiz, 0.65, 0.55, 1.18, 0.15, tacos=True, rayos=6)


def camion(raiz, c):
    arcos = [(-1.35, 0.98, 0.35), (1.35, 0.98, 0.35)]
    casco("Carroceria", c, [(-2.18, 0.9, 0.3, 0.95), (-2.0, 1.08, 0.2, 1.05), (-0.6, 1.1, 0.18, 1.05),
                            (0.6, 1.08, 0.2, 0.9), (2.0, 1.1, 0.2, 0.95), (2.18, 0.95, 0.3, 0.85)],
          "pintura", arcos=arcos, redondo=5.5)
    cabina(c, [(-1.36, 0.92, 0.95, 1.1), (-1.18, 1.0, 0.95, 1.85), (-0.3, 1.02, 0.95, 1.92), (0.2, 0.98, 0.95, 1.85)],
           [(-1.22, 0.86, 1.8, 1.92), (-0.9, 1.04, 1.84, 2.02), (-0.1, 1.04, 1.84, 2.02), (0.22, 0.86, 1.78, 1.9)], 5.0)
    casco("Caja", c, [(0.35, 1.05, 0.85, 1.4), (0.5, 1.16, 0.85, 1.45), (2.0, 1.16, 0.85, 1.45), (2.14, 1.05, 0.85, 1.4)],
          "negro", redondo=7.0, cortes=20)
    for s in (-1, 1):
        for z in (-1.35, 1.35):
            pts = [(s * 1.18, 0.35 + math.sin(a) * 1.0, z - math.cos(a) * 1.0)
                   for a in (math.radians(20 + 23.3 * i) for i in range(7))]
            for a, b in zip(pts, pts[1:]):
                barra("Salpicadera", c, a, b, 0.11, "negro", 8)
        barra("Escape", c, (s * 1.02, 1.0, 0.3), (s * 1.02, 2.45, 0.3), 0.1, "metal", 14)
        barra("Tanque", c, (s * 1.08, 0.32, -0.3), (s * 1.08, 0.32, 0.4), 0.2, "metal", 16)
    barra("Defensa", c, (-1.22, 0.42, -2.3), (1.22, 0.42, -2.3), 0.18, "metal", 14)
    casco("Parrilla", c, [(-2.22, 0.5, 0.52, 0.92), (-2.12, 0.6, 0.48, 0.96)], "metal", cortes=4, redondo=5.0)
    for i in range(4):
        barra("Reja", c, (-0.5, 0.58 + i * 0.1, -2.24), (0.5, 0.58 + i * 0.1, -2.24), 0.022, "negro", 6)
    limpiadores(c, 1.18, -1.4, 0.55)
    marcos_faros(c, 0.85, 0.72, -2.15, 0.17, 0.14)
    for s in (-1, 1):
        for z in (-0.5, 2.2):
            lamina("Loderas", c, [(z, -0.3), (z + 0.06, -0.3), (z + 0.06, 0.45), (z, 0.45)], s * 1.3, 0.5, "goma")
        barra("Escalon", c, (s * 1.22, 0.55, -0.5), (s * 1.22, 0.55, 0.0), 0.05, "metal", 8)
    for x in (-0.6, -0.2, 0.2, 0.6):
        bola("LuzTecho", c, (x, 2.06, -0.75), (0.1, 0.06, 0.07), "luz", 10)
    focos(c, 0.85, 0.72, -2.15, 2.16, 0.17, 0.14)
    espejos(c, 1.3, 1.5, -1.15)
    cuatro_ruedas(raiz, 0.85, 0.65, 1.3, 0.35, tacos=True, rayos=6)


def formula(raiz, c):
    casco("Carroceria", c, [(-2.62, 0.1, -0.22, -0.08), (-1.8, 0.22, -0.24, 0.04), (-0.8, 0.36, -0.26, 0.2),
                            (0.3, 0.46, -0.28, 0.22), (0.9, 0.42, -0.26, 0.55), (1.6, 0.26, -0.2, 0.3),
                            (2.1, 0.16, -0.12, 0.16)], "pintura", redondo=2.6)
    for s in (-1, 1):
        casco("Ponton", c, [(-0.5, 0.18, -0.26, 0.06), (-0.2, 0.34, -0.28, 0.14), (0.8, 0.3, -0.28, 0.1),
                            (1.5, 0.12, -0.24, -0.04)], "pintura", x=s * 0.7, redondo=3.0, cortes=24)
        lamina("Deriva", c, [(-2.72, -0.34), (-2.22, -0.34), (-2.26, -0.12), (-2.6, -0.1)], s * 1.2, 0.05, "pintura")
        lamina("Placa", c, [(1.75, 0.45), (2.3, 0.4), (2.32, 0.86), (1.85, 0.86)], s * 0.92, 0.05, "pintura")
        lamina("Aire", c, [(-0.3, -0.05), (-0.15, -0.05), (-0.15, 0.1), (-0.3, 0.1)], s * 0.55, 0.12, "negro")
        for z in (-1.35, 1.35):
            barra("Brazo", c, (s * 0.25, -0.02, z - 0.25), (s * 1.0, -0.02, z), 0.03, "negro", 6)
            barra("Brazo", c, (s * 0.25, -0.02, z + 0.25), (s * 1.0, -0.02, z), 0.03, "negro", 6)
            barra("Brazo", c, (s * 0.2, 0.14, z), (s * 1.0, -0.04, z), 0.03, "negro", 6)
    ala("AlaDelantera", c, [(-1.2, -2.6), (0.0, -2.72), (1.2, -2.6), (1.2, -2.3), (0.0, -2.42), (-1.2, -2.3)],
        -0.28, 0.05, "metal")
    ala("Plano", c, [(-1.15, -2.42), (1.15, -2.42), (1.15, -2.22), (-1.15, -2.22)], -0.19, 0.04, "negro")
    ala("AlaTrasera", c, [(-0.92, 1.78), (0.92, 1.78), (0.92, 2.22), (-0.92, 2.22)], 0.74, 0.08, "negro")
    ala("AlaBaja", c, [(-0.92, 1.95), (0.92, 1.95), (0.92, 2.2), (-0.92, 2.2)], 0.56, 0.05, "negro")
    lamina("Soporte", c, [(1.85, 0.1), (2.08, 0.1), (2.12, 0.72), (1.95, 0.72)], 0.0, 0.1, "negro")
    bola("Casco", c, (0.0, 0.4, 0.2), (0.24, 0.24, 0.27), "metal")
    bola("Visor", c, (0.0, 0.42, -0.01), (0.19, 0.08, 0.08), "vidrio")
    pts = [(math.cos(a) * 0.34, 0.5 + math.sin(a) * 0.14, -0.05 + math.sin(a) * 0.1)
           for a in (math.radians(30 * i) for i in range(7))]
    for a, b in zip(pts, pts[1:]):
        barra("Halo", c, a, b, 0.035, "negro", 8)
    barra("HaloPie", c, (0.0, 0.2, -0.3), (0.0, 0.64, 0.05), 0.035, "negro", 8)
    espejos(c, 0.66, 0.36, -0.35)
    bola("TomaAire", c, (0.0, 0.66, 0.52), (0.14, 0.13, 0.16), "negro", 14)
    barra("Camara", c, (-0.12, 0.8, 0.62), (0.12, 0.8, 0.62), 0.03, "metal", 8)
    barra("Antena", c, (0.0, 0.2, -1.1), (0.0, 0.42, -1.05), 0.012, "negro", 6)
    for s in (-1, 1):
        for x in (0.55, 0.85):
            lamina("Aletin", c, [(-2.55, -0.28), (-2.3, -0.28), (-2.32, -0.16), (-2.5, -0.18)], s * x, 0.025, "negro")
    bola("Calavera", c, (0.0, 0.0, 2.12), (0.09, 0.07, 0.05), "freno", 10)
    cuatro_ruedas(raiz, 0.48, 0.55, 1.15, -0.02, rin="metal", rayos=7)


def motocicleta(raiz, c, pista_):
    largo = 1.3 if pista_ else 1.12
    radio, ancho, eje = (0.6, 0.34, 0.1) if pista_ else (0.55, 0.26, 0.05)
    rueda(raiz, 0, (0, eje, -largo), radio, ancho, rayos=5 if pista_ else 9, tacos=not pista_)
    rueda(raiz, 1, (0, eje, largo - 0.06), radio, ancho, rayos=5 if pista_ else 9, tacos=not pista_)
    casco("Tanque", c, [(-0.6, 0.12, 0.2, 0.5), (-0.3, 0.27, 0.15, 0.72), (0.2, 0.2, 0.15, 0.6), (0.5, 0.12, 0.2, 0.46)],
          "pintura", redondo=2.4, cortes=24)
    casco("Asiento", c, [(0.15, 0.14, 0.35, 0.52), (0.6, 0.17, 0.35, 0.5), (1.0, 0.1, 0.4, 0.56)], "negro",
          cortes=16)
    casco("Motor", c, [(-0.55, 0.16, -0.05, 0.2), (-0.2, 0.24, -0.15, 0.25), (0.35, 0.18, -0.08, 0.2)], "negro",
          redondo=4.0, cortes=16)
    for s in (-1, 1):
        barra("Horquilla", c, (s * 0.17, eje, -largo), (s * 0.14, 0.72, -0.72), 0.045, "metal")
        barra("Brazo", c, (s * 0.17, eje, largo - 0.06), (s * 0.14, 0.2, 0.3), 0.055, "negro")
    barra("Escape", c, (0.24, -0.08, -0.1), (0.24, 0.18, 1.0), 0.08, "metal", 14)
    barra("Cadena", c, (-0.19, eje, largo - 0.06), (-0.19, 0.05, 0.1), 0.028, "metal", 6)
    bola("Pinon", c, (-0.19, eje, largo - 0.06), (0.04, 0.17, 0.17), "metal", 14)
    bola("Disco", c, (0.19, eje, -largo), (0.025, 0.24, 0.24), "metal", 18)
    barra("Pinza", c, (0.23, eje + 0.16, -largo + 0.08), (0.23, eje + 0.05, -largo + 0.18), 0.05, "freno", 8)
    casco("SalpicaderaT", c, [(0.9, 0.1, 0.72, 0.78), (1.3, 0.15, 0.7, 0.8), (1.7, 0.08, 0.56, 0.66)], "pintura",
          cortes=12)
    barra("Manubrio", c, (-0.55, 0.72, -0.68), (0.55, 0.72, -0.68), 0.04, "negro")
    if pista_:
        casco("Carenado", c, [(-1.22, 0.12, 0.35, 0.55), (-0.95, 0.34, 0.1, 0.78), (-0.5, 0.36, -0.05, 0.6),
                              (0.1, 0.26, -0.1, 0.3), (0.45, 0.12, 0.0, 0.2)], "pintura", redondo=2.6, cortes=28)
        casco("Cola", c, [(0.6, 0.18, 0.42, 0.6), (1.0, 0.2, 0.46, 0.72), (1.45, 0.06, 0.62, 0.72)], "pintura",
              cortes=16)
        lamina("Parabrisas", c, [(-1.05, 0.72), (-0.72, 0.98), (-0.66, 0.94), (-0.92, 0.72)], 0.0, 0.42, "vidrio")
        cadera, hombro, casco_y = (0.0, 0.66, 0.6), (0.0, 1.0, -0.15), (0.0, 1.16, -0.42)
    else:
        casco("Guardalodos", c, [(-1.55, 0.1, 0.66, 0.72), (-1.1, 0.17, 0.68, 0.8), (-0.65, 0.12, 0.56, 0.66)],
              "pintura", cortes=16)
        casco("Numero", c, [(-0.92, 0.2, 0.68, 1.0), (-0.82, 0.22, 0.68, 1.02)], "pintura", cortes=6, redondo=4.0)
        casco("Cola", c, [(0.7, 0.15, 0.46, 0.58), (1.05, 0.14, 0.52, 0.68), (1.5, 0.08, 0.66, 0.72)], "pintura",
              cortes=16)
        cadera, hombro, casco_y = (0.0, 0.72, 0.3), (0.0, 1.22, -0.02), (0.0, 1.52, -0.12)
    # Piloto
    barra("Torso", c, cadera, hombro, 0.2, "pintura" if pista_ else "negro", 14)
    bola("Espalda", c, hombro, (0.26, 0.17, 0.17), "pintura" if pista_ else "negro")
    bola("Casco", c, casco_y, (0.24, 0.23, 0.26), "metal" if pista_ else "pintura")
    bola("Visor", c, (0.0, casco_y[1] + 0.01, casco_y[2] - 0.19), (0.19, 0.09, 0.09), "vidrio")
    for s in (-1, 1):
        rodilla = (s * 0.26, 0.44, -0.12)
        barra("Muslo", c, (s * 0.14, cadera[1], cadera[2]), rodilla, 0.11, "negro")
        barra("Pierna", c, rodilla, (s * 0.27, -0.02, 0.22), 0.085, "negro")
        bola("Bota", c, (s * 0.27, -0.05, 0.14), (0.09, 0.09, 0.17), "negro", 10)
        codo = (s * 0.42, (hombro[1] + 0.72) / 2.0 + 0.02, (hombro[2] - 0.68) / 2.0 + 0.05)
        barra("Brazo1", c, (s * 0.24, hombro[1], hombro[2]), codo, 0.075, "negro", 8)
        barra("Brazo2", c, codo, (s * 0.45, 0.73, -0.68), 0.065, "negro", 8)
    for s in (-1, 1):
        barra("Estribera", c, (s * 0.2, -0.02, 0.24), (s * 0.4, -0.02, 0.24), 0.03, "metal", 8)
        barra("Puno", c, (s * 0.4, 0.72, -0.68), (s * 0.57, 0.72, -0.68), 0.055, "goma", 10)
        barra("Freno", c, (s * 0.38, 0.73, -0.75), (s * 0.55, 0.71, -0.8), 0.015, "metal", 6)
        barra("Resorte", c, (s * 0.12, 0.2, 0.62), (s * 0.12, 0.48, 0.5), 0.045, "freno", 10)
    for i in range(5):
        barra("Aleta", c, (-0.22, -0.02 + i * 0.045, -0.22), (0.22, -0.02 + i * 0.045, -0.22), 0.013, "metal", 6)
    bola("Faro", c, (0.0, 0.5 if pista_ else 0.82, -1.2 if pista_ else -0.96), (0.13, 0.09, 0.07), "luz", 12)
    bola("Calavera", c, (0.0, 0.66, 1.46), (0.08, 0.05, 0.05), "freno", 10)


def moto(raiz, c):
    motocicleta(raiz, c, False)


def moto_pista(raiz, c):
    motocicleta(raiz, c, True)


def jet(raiz, c):
    casco("Fuselaje", c, [(-3.6, 0.02, -0.02, 0.02), (-2.9, 0.2, -0.16, 0.14), (-1.8, 0.38, -0.28, 0.3),
                          (-0.4, 0.55, -0.34, 0.34), (1.0, 0.62, -0.32, 0.34), (2.3, 0.48, -0.26, 0.28)],
          "pintura", redondo=2.4)
    bola("Cabina", c, (0.0, 0.3, -1.45), (0.26, 0.28, 0.85), "vidrio")
    for s in (-1, 1):
        ala("Ala", c, [(s * 0.45, -0.7), (s * 2.7, 0.9), (s * 2.72, 1.35), (s * 0.5, 1.45)], -0.05, 0.09, "pintura")
        ala("Cola", c, [(s * 0.45, 1.6), (s * 1.45, 2.45), (s * 1.45, 2.72), (s * 0.45, 2.45)], 0.0, 0.07, "pintura")
        lamina("Deriva", c, [(1.3, 0.25), (2.3, 1.35), (2.65, 1.35), (2.4, 0.25)], s * 0.42, 0.08, "pintura")
        casco("Toma", c, [(-0.9, 0.15, -0.3, 0.06), (0.2, 0.22, -0.34, 0.12), (1.6, 0.16, -0.28, 0.08)], "negro",
              x=s * 0.55, redondo=3.0, cortes=16)
        for x in (1.35, 2.05):
            barra("Misil", c, (s * x, -0.2, 0.25), (s * x, -0.2, 1.45), 0.07, "metal")
            bola("Punta", c, (s * x, -0.2, 0.25), (0.07, 0.07, 0.2), "negro", 10)
        barra("Punta", c, (s * 2.72, -0.05, 0.6), (s * 2.72, -0.05, 1.7), 0.06, "metal")
    for s in (-1, 1):
        bola("BocaToma", c, (s * 0.55, -0.11, -0.92), (0.15, 0.17, 0.1), "negro", 14)
        lamina("Ventral", c, [(1.6, -0.2), (2.3, -0.62), (2.55, -0.62), (2.4, -0.2)], s * 0.38, 0.05, "pintura")
        ala("Canard", c, [(s * 0.35, -2.0), (s * 1.05, -1.55), (s * 1.05, -1.38), (s * 0.4, -1.45)], 0.02, 0.05, "pintura")
    barra("Sonda", c, (0.0, 0.0, -3.55), (0.0, 0.0, -4.2), 0.025, "metal", 6)
    lamina("Marco", c, [(-1.3, 0.54), (-1.2, 0.54), (-1.14, 0.46), (-1.24, 0.46)], 0.0, 0.5, "negro")
    lamina("Lomo", c, [(-0.7, 0.3), (0.2, 0.55), (1.6, 0.38), (1.9, 0.25)], 0.0, 0.14, "pintura")
    for s in (-1, 1):
        barra("Junta", c, (s * 0.6, 0.0, 0.55), (s * 2.55, 0.0, 1.22), 0.012, "negro", 6)
        barra("Junta", c, (s * 0.6, 0.0, 1.1), (s * 2.6, 0.0, 1.32), 0.012, "negro", 6)
        bola("LuzAla", c, (s * 2.72, -0.05, 1.74), (0.07, 0.05, 0.08), "freno" if s < 0 else "luz", 8)
        barra("Antena", c, (s * 0.2, 0.34, 0.9), (s * 0.2, 0.55, 1.05), 0.012, "negro", 6)
    for z in (-2.3, -0.4, 0.9):
        ancho = 0.3 if z < -1 else 0.56
        barra("Junta", c, (-ancho * 0.8, 0.29, z), (ancho * 0.8, 0.29, z), 0.01, "negro", 6)
    bola("Piloto", c, (0.0, 0.36, -1.3), (0.13, 0.14, 0.14), "metal", 12)
    for k in range(14):
        a = 2 * math.pi * k / 14
        barra("Petalo", c, (math.cos(a) * 0.34, math.sin(a) * 0.34, 2.5), (math.cos(a) * 0.27, math.sin(a) * 0.27, 2.82),
              0.04, "metal", 6)
    barra("Aro", c, (0, 0, 2.45), (0, 0, 2.62), 0.36, "metal", 20)
    barra("Tobera", c, (0, 0, 2.15), (0, 0, 2.55), 0.32, "negro", 20)
    bola("Fuego", c, (0, 0, 2.52), (0.24, 0.24, 0.1), "freno", 16)


def heli(raiz, c):
    casco("Cabina", c, [(-1.75, 0.15, -0.45, -0.1), (-1.4, 0.68, -0.72, 0.32), (-0.6, 0.88, -0.78, 0.7),
                        (0.5, 0.85, -0.74, 0.72), (1.25, 0.45, -0.38, 0.55), (1.6, 0.22, -0.05, 0.42)],
          "pintura", redondo=2.4)
    casco("Cristal", c, [(-1.78, 0.14, -0.2, -0.02), (-1.42, 0.63, -0.2, 0.36), (-0.75, 0.86, -0.12, 0.66),
                         (-0.35, 0.89, 0.0, 0.62)], "vidrio", redondo=2.4, cortes=20)
    casco("Motor", c, [(-0.5, 0.2, 0.6, 0.75), (0.0, 0.45, 0.6, 1.0), (0.8, 0.35, 0.55, 0.9), (1.2, 0.15, 0.45, 0.6)],
          "pintura", cortes=20)
    casco("Cola", c, [(1.3, 0.24, -0.02, 0.45), (2.6, 0.15, 0.08, 0.38), (3.9, 0.08, 0.14, 0.3)], "pintura",
          cortes=20, redondo=2.0)
    lamina("Aleta", c, [(3.5, 0.2), (4.05, 1.3), (4.3, 1.3), (4.05, 0.0), (3.8, -0.25)], 0.0, 0.1, "pintura")
    ala("Estabilizador", c, [(-0.75, 3.0), (0.75, 3.0), (0.75, 3.3), (-0.75, 3.3)], 0.22, 0.06, "pintura")
    cola = vacio("RotorCola", c, (0.16, 0.45, 3.95))
    bola("Buje", cola, (0, 0, 0), (0.08, 0.08, 0.08), "metal", 10)
    for a in (0.3, 0.3 + math.pi / 2):
        dy, dz = math.sin(a) * 0.62, math.cos(a) * 0.62
        barra("Aspita", cola, (0, -dy, -dz), (0, dy, dz), 0.04, "negro", 6)
    barra("Torreta", c, (0.0, -0.72, -1.25), (0.0, -0.95, -1.25), 0.16, "negro", 12)
    barra("Canon", c, (0.0, -0.9, -1.3), (0.0, -0.9, -2.15), 0.05, "metal", 8)
    for s in (-1, 1):
        barra("Cohetera", c, (s * 1.45, -0.52, -0.45), (s * 1.45, -0.52, 0.3), 0.2, "metal", 14)
        bola("Boca", c, (s * 1.45, -0.52, -0.46), (0.17, 0.17, 0.04), "negro", 12)
        barra("Escape", c, (s * 0.38, 0.78, 0.65), (s * 0.55, 0.82, 1.25), 0.11, "negro", 10)
        casco("Puerta", c, [(-0.3, 0.02, -0.5, 0.0), (0.2, 0.03, -0.55, 0.0), (0.75, 0.02, -0.45, 0.0)], "negro",
              x=s * 0.86, cortes=8, redondo=4.0)
    for s in (-1, 1):
        for a, b in (((0.64, 0.33, -1.42), (0.87, 0.67, -0.6)), ((0.87, 0.64, -0.6), (0.89, -0.05, -0.45)),
                     ((0.86, 0.62, -0.05), (0.88, -0.4, -0.05))):
            barra("Marco", c, (s * a[0], a[1], a[2]), (s * b[0], b[1], b[2]), 0.028, "negro", 8)
        barra("Manija", c, (s * 0.89, -0.1, 0.45), (s * 0.89, -0.1, 0.68), 0.025, "metal", 6)
        barra("Junta", c, (s * 0.83, -0.3, -0.4), (s * 0.84, -0.3, 1.0), 0.012, "negro", 6)
        barra("Varilla", c, (s * 0.16, 0.98, 0.1), (s * 0.3, 1.2, 0.02), 0.025, "metal", 6)
        bola("LuzPunta", c, (s * 0.78, 0.24, 3.15), (0.05, 0.05, 0.07), "freno" if s < 0 else "luz", 8)
    barra("Antena", c, (0.0, 0.4, 2.6), (0.0, 0.85, 2.85), 0.014, "negro", 6)
    barra("Pitot", c, (0.3, -0.45, -1.55), (0.3, -0.45, -2.0), 0.014, "metal", 6)
    guarda = [(0.16, 0.45 + math.sin(a) * 0.72, 3.95 + math.cos(a) * 0.72)
              for a in (math.radians(-110 + 22 * i) for i in range(11))]
    for a, b in zip(guarda, guarda[1:]):
        barra("Guarda", c, a, b, 0.028, "metal", 6)
    bola("Baliza", c, (0.0, 1.32, 4.18), (0.06, 0.06, 0.06), "freno", 8)
    barra("Mastil", c, (0, 0.9, 0), (0, 1.2, 0), 0.09, "metal")
    for s in (-1, 1):
        barra("Patin", c, (s * 0.8, -1.15, -1.2), (s * 0.8, -1.15, 1.2), 0.07, "negro")
        barra("PuntaPatin", c, (s * 0.8, -1.15, -1.2), (s * 0.8, -0.95, -1.55), 0.07, "negro")
        for z in (-0.6, 0.6):
            barra("Pata", c, (s * 0.55, -0.6, z), (s * 0.8, -1.15, z), 0.05, "negro", 8)
        ala("Aleta2", c, [(s * 0.8, -0.3), (s * 1.3, -0.2), (s * 1.3, 0.2), (s * 0.8, 0.3)], -0.35, 0.08, "pintura")
        barra("Arma", c, (s * 1.12, -0.5, -0.9), (s * 1.12, -0.5, 0.25), 0.14, "negro", 14)
        bola("Calavera", c, (s * 0.45, -0.1, 1.35), (0.07, 0.07, 0.05), "freno", 10)
        bola("Faro", c, (s * 0.35, -0.48, -1.55), (0.1, 0.07, 0.07), "luz", 10)
    rotor = vacio("Rotor", c, (0, 1.2, 0))
    bola("Buje2", rotor, (0, 0, 0), (0.2, 0.1, 0.2), "metal", 12)
    for k in range(4):
        a = math.pi / 2 * k
        dx, dz = math.cos(a), math.sin(a)
        ala("Aspa", rotor, [(dx * 0.2 - dz * 0.08, dz * 0.2 + dx * 0.08), (dx * 3.2 - dz * 0.17, dz * 3.2 + dx * 0.17),
                            (dx * 3.2 + dz * 0.17, dz * 3.2 - dx * 0.17), (dx * 0.2 + dz * 0.08, dz * 0.2 - dx * 0.08)],
            0.02, 0.035, "negro")


def juntar(padre):
    """Une las piezas hijas en una sola malla por nodo (menos dibujos en el celular)."""
    mallas = [o for o in padre.children if o.type == "MESH"]
    if not mallas:
        return
    bpy.ops.object.select_all(action="DESELECT")
    for o in mallas:
        o.select_set(True)
    bpy.context.view_layer.objects.active = mallas[0]
    if len(mallas) > 1:
        bpy.ops.object.join()
    mallas[0].name = padre.name + "Malla"


def main():
    os.makedirs(DESTINO, exist_ok=True)
    for hacer in (calle, pista, todoterreno, camion, formula, moto, moto_pista, jet, heli):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        raiz = vacio("Modelo")
        chasis = vacio("Chasis", raiz)
        hacer(raiz, chasis)
        for nodo in [o for o in bpy.data.objects if o.type == "EMPTY"]:
            juntar(nodo)
        ruta = os.path.join(DESTINO, hacer.__name__ + ".glb")
        bpy.ops.export_scene.gltf(filepath=ruta, export_format="GLB", export_yup=True)
        caras = sum(len(o.data.polygons) for o in bpy.data.objects if o.type == "MESH")
        print("LISTO", hacer.__name__, "caras", caras)


main()
