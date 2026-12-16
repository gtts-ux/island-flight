# Makes baked/snd_rain.bin and baked/snd_thunder.bin (22050 Hz, 16 bit, mono). Run from the project folder: python3 tools/bake_weather.py
import math, random, array
R = 22050
def save(n, x, top):
    k = top / max(abs(v) for v in x); array.array('h', [int(32767 * v * k) for v in x]).tofile(open('baked/snd_%s.bin' % n, 'wb'))
def rain(sec=5.0, join=0.5):
    random.seed(3); n = int(R * (sec + join)); x = [0.0] * n; lp = hp = lo = 0.0
    for i in range(n):                         # steady hiss without the sharpest and lowest parts
        w = random.uniform(-1, 1); lp += (w - lp) * 0.42; hp += (lp - hp) * 0.09; lo += (w - lo) * 0.02
        x[i] = (lp - hp) * 0.5 + lo * 0.5
    for _ in range(int(sec * 420)):            # single drops
        at = random.randrange(n - 700); f = random.uniform(900, 3800); a = random.uniform(0.04, 0.35) ** 1.4; d = random.uniform(0.0015, 0.006)
        for j in range(int(R * d * 5)): x[at + j] += a * math.exp(-j / (R * d)) * math.sin(6.2832 * f * j / R)
    m = int(R * join); L = n - m               # blend the end into the start, so it loops
    return [x[i] if i >= m else x[i] * math.sqrt(i / m) + x[L + i] * math.sqrt(1 - i / m) for i in range(L)]
def thunder(sec=8.0):
    random.seed(11); n = int(R * sec); x = [0.0] * n; a = b = c = 0.0
    rolls = [(0.0, 1.0, 0.9), (0.35, 0.8, 1.2), (1.1, 0.6, 1.1), (2.0, 0.65, 1.5), (3.3, 0.35, 1.8)]
    for i in range(n):
        t = i / R; w = random.uniform(-1, 1); a += (w - a) * 0.035; b += (a - b) * 0.05; c += (w - c) * 0.3
        e = sum(g * min((t - s) / 0.06, 1.0) * math.exp(-(t - s) / d) for s, g, d in rolls if t >= s)
        x[i] = (b * 5.0 + a * 1.2 + c * 0.22 * math.exp(-t / 0.25)) * e * min((sec - t) / 1.5, 1.0)
    return [math.tanh(v * 2.2) for v in x]
save('rain', rain(), 0.55); save('thunder', thunder(), 0.9)
