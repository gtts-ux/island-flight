#!/usr/bin/env python3
"""Converts FlightGear's warning voice (fgdata, Sounds/mk-viii/*.wav) into audio/flightgear.

    python3 tools/fg_voice.py <folder with the wav files>
"""
import array, math, os, sys, wave

NAMES = {"pull-up": "pull_up", "sink-rate": "sink_rate", "bank-angle": "bank_angle", "too-low-gear": "too_low_gear", "too-low-flaps": "too_low_flaps"}
NAMES.update({"altitude-%d" % h: str(h) for h in [1000, 500, 400, 300, 200, 100, 50, 40, 30, 20, 10]})
TAPS = [math.sin(math.pi * k / 2) / (math.pi * k / 2) * (0.5 + 0.5 * math.cos(math.pi * k / 24)) if k else 1.0 for k in range(24)]

for src, name in NAMES.items():
    with wave.open(os.path.join(sys.argv[1], src + ".wav")) as w:
        assert (w.getnchannels(), w.getsampwidth(), w.getframerate()) == (1, 1, 11025), src
        x = [b - 128.0 for b in w.readframes(w.getnframes())]
    mean = sum(x) / len(x); x = [v - mean for v in x]
    loud = [i for i, v in enumerate(x) if abs(v) > 4]; x = x[max(loud[0] - 110, 0):loud[-1] + 440]
    # twice the rate: zeros in between, then a windowed sinc low-pass
    up = [0.0] * (len(x) * 2); up[::2] = x; y = []
    for i in range(len(up)):
        s = up[i]
        for k in range(1, 24, 2):
            s += TAPS[k] * ((up[i - k] if i >= k else 0.0) + (up[i + k] if i + k < len(up) else 0.0))
        y.append(s)
    n = len(y)
    for i in range(min(120, n)): y[i] *= i / 120; y[n - 1 - i] *= i / 120
    # same loudness for every line, measured on the louder half, soft limit at the top
    e = sorted(sum(v * v for v in y[i:i + 441]) / 441 for i in range(0, n - 441, 441)); rms = math.sqrt(sum(e[len(e) // 2:]) / len(e[len(e) // 2:]))
    out = array.array("h", (int(32000 * math.tanh(v / rms * 0.30)) for v in y))
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio", "flightgear", name + ".bin"), "wb") as f: f.write(out.tobytes())
    print("%-14s %.2f s" % (name, n / 22050))
