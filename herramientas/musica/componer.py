# Compone la música del juego (obra propia, sintetizada nota por nota).
# Uso: python herramientas/musica/componer.py
# La menor; flauta tipo ocarina en escala pentatónica y tambor grave tipo huéhuetl
# sobre una base de carreras.
import array
import math
import os
import random
import wave

HZ = 22050
DESTINO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "musica")
azar = random.Random(7)


def nota(n):   # número MIDI a hertz
    return 440.0 * 2.0 ** ((n - 69) / 12.0)


def sumar(pista, inicio, muestras):
    total = len(pista)
    i = int(inicio * HZ)
    for k, v in enumerate(muestras):
        pista[(i + k) % total] += v   # la cola da la vuelta: el ciclo no tiene corte


def tono(n, largo, forma, volumen, ataque=0.01, suelta=0.08, vibrato=0.0):
    f = nota(n)
    total = int((largo + suelta) * HZ)
    salida = []
    fase = 0.0
    for i in range(total):
        t = i / HZ
        fase += f * (1.0 + vibrato * math.sin(2 * math.pi * 5.5 * t) * min(t * 3, 1)) / HZ
        x = fase % 1.0
        if forma == "seno":
            v = math.sin(2 * math.pi * x)
        elif forma == "ocarina":
            v = math.sin(2 * math.pi * x) + 0.18 * math.sin(4 * math.pi * x) + azar.uniform(-0.03, 0.03)
        elif forma == "sierra":
            v = sum(math.sin(2 * math.pi * x * h) / h for h in range(1, 6)) * 0.6
        else:   # cuadrada suave
            v = math.sin(2 * math.pi * x) + math.sin(6 * math.pi * x) / 3 + math.sin(10 * math.pi * x) / 5
        env = min(t / ataque, 1.0) * (1.0 if t < largo else max(0.0, 1.0 - (t - largo) / suelta))
        salida.append(v * env * volumen)
    return salida


def bombo(volumen=0.9):
    s, fase = [], 0.0
    for i in range(int(0.22 * HZ)):
        t = i / HZ
        fase += (45 + 110 * math.exp(-28 * t)) / HZ
        s.append(math.sin(2 * math.pi * fase) * math.exp(-13 * t) * volumen)
    return s


def huehuetl(volumen=0.5):   # tambor de madera, grave y con cuerpo
    s, fase = [], 0.0
    for i in range(int(0.5 * HZ)):
        t = i / HZ
        fase += (82 + 30 * math.exp(-20 * t)) / HZ
        s.append((math.sin(2 * math.pi * fase) + 0.3 * math.sin(5.3 * math.pi * fase)) * math.exp(-7 * t) * volumen)
    return s


def ruido(largo, caida, volumen, agudo):
    s, antes = [], 0.0
    for i in range(int(largo * HZ)):
        r = azar.uniform(-1, 1)
        v = r - antes if agudo else (r + antes) * 0.5
        antes = r
        s.append(v * math.exp(-caida * i / HZ) * volumen)
    return s


# Am - F - C - G: nota grave y acorde.
ACORDES = [(45, [57, 60, 64]), (41, [53, 57, 60]), (48, [55, 60, 64]), (43, [55, 59, 62])]
# Melodía en pentatónica de La menor: (pulso dentro de 4 compases, nota, duración en pulsos).
FRASE_A = [(0, 76, 1.5), (1.5, 74, .5), (2, 72, 1), (3, 69, 1), (4, 72, 2), (6, 74, 1), (7, 76, 1),
           (8, 79, 1.5), (9.5, 76, .5), (10, 74, 2), (12, 74, 1), (13, 72, 1), (14, 69, 2)]
FRASE_B = [(0, 81, 1), (1, 79, .5), (1.5, 76, 1.5), (3, 79, 1), (4, 81, 1.5), (5.5, 79, .5), (6, 76, 2),
           (8, 76, .5), (8.5, 79, .5), (9, 81, 1), (10, 84, 2), (12, 81, 1), (13, 79, 1), (14, 76, 2)]


def componer(nombre, bpm, carrera):
    pulso = 60.0 / bpm
    compases = 16
    pista = [0.0] * int(compases * 4 * pulso * HZ)
    for c in range(compases):
        t = c * 4 * pulso
        grave, acorde = ACORDES[c % 4]
        for n in acorde:   # colchón
            sumar(pista, t, tono(n, 4 * pulso * 0.95, "seno", 0.07, 0.25, 0.35))
        if carrera:
            for k in range(8):   # bajo en corcheas
                sumar(pista, t + k * pulso / 2, tono(grave + (12 if k % 2 else 0), pulso * 0.38, "sierra", 0.16, 0.005, 0.05))
            for k in range(16):  # arpegio
                if c >= 4:
                    sumar(pista, t + k * pulso / 4, tono(acorde[k % 3] + 12 + (12 if k % 8 > 3 else 0), pulso * 0.18, "cuadrada", 0.05, 0.003, 0.04))
            for k in range(4):
                sumar(pista, t + k * pulso, bombo(0.55))
                sumar(pista, t + (k + 0.5) * pulso, ruido(0.05, 70, 0.11, True))
            for k in (1, 3):
                sumar(pista, t + k * pulso, ruido(0.18, 22, 0.28, False))
            if c % 4 == 3:       # redoble de tambor
                for k in range(4):
                    sumar(pista, t + (3 + k / 4) * pulso, huehuetl(0.3 + k * 0.08))
        else:
            sumar(pista, t, tono(grave, pulso * 1.6, "seno", 0.22, 0.02, 0.3))
            sumar(pista, t + 2 * pulso, tono(grave + 7, pulso * 1.4, "seno", 0.16, 0.02, 0.3))
            for k in range(8):
                sumar(pista, t + k * pulso / 2, tono((acorde + [acorde[0] + 12])[[0, 1, 2, 3, 2, 1, 2, 1][k]] + 12, pulso * 0.3, "cuadrada", 0.035, 0.005, 0.2))
                if c >= 2:
                    sumar(pista, t + k * pulso / 2, ruido(0.04, 90, 0.035, True))
            for k in (0, 1.5, 2):
                sumar(pista, t + k * pulso, huehuetl(0.34 if k == 0 else 0.2))
    for bloque in (1, 2, 3):     # la flauta entra en el compás 5
        for p, n, d in (FRASE_B if bloque == 2 else FRASE_A):
            sumar(pista, (bloque * 16 + p) * pulso, tono(n, d * pulso * 0.9, "ocarina", 0.14 if carrera else 0.16, 0.03, 0.15, 0.006))
    pico = max(abs(v) for v in pista)
    datos = array.array("h", (int(v / pico * 0.85 * 32767) for v in pista))
    with wave.open(os.path.join(DESTINO, nombre + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(HZ)
        f.writeframes(datos.tobytes())
    print(nombre, round(len(pista) / HZ, 1), "s")


componer("menu", 108, False)
componer("carrera", 140, True)
