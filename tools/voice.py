#!/usr/bin/env python3
"""Records the cockpit voice into baked/voice. Only needed if you want to change the lines.

    pip install piper-tts numpy
    python3 tools/voice.py en_US-norman-medium.onnx baked/voice

Voice: "norman" from rhasspy/piper-voices, trained on public domain LibriVox recordings.
"""
import sys, os, wave
import numpy as np
from piper_tts import PiperVoice, SynthesisConfig

LINES = {
    "pull_up": "Pull up!", "stall": "Stall, stall!", "sink_rate": "Sink rate.", "too_low_gear": "Too low, gear!", "too_low_flaps": "Too low, flaps!",
    "overspeed": "Over speed.", "bank_angle": "Bank angle.", "rotate": "Rotate.", "your_landing": "Your landing.", "you_have_control": "You have control.",
    "autopilot_off": "Autopilot off.", "hook_down": "Hook down.",
    "1000": "One thousand.", "500": "Five hundred.", "400": "Four hundred.", "300": "Three hundred.", "200": "Two hundred.", "100": "One hundred.",
    "50": "Fifty.", "40": "Forty.", "30": "Thirty.", "20": "Twenty.", "10": "Ten."}
RATE = 22050

def speaker(x):
    """Small cockpit loudspeaker: no deep bass, soft top, slightly squashed so quiet parts stay clear."""
    f = np.fft.rfftfreq(len(x) * 2, 1 / RATE); X = np.fft.rfft(x, len(x) * 2)
    hp = 1 / np.sqrt(1 + (260 / np.maximum(f, 1)) ** 6); lp = 1 / np.sqrt(1 + (f / 5200) ** 6); mid = 1 + 0.5 * np.exp(-((f - 2300) / 1100) ** 2)
    y = np.fft.irfft(X * hp * lp * mid)[:len(x)]
    y /= np.abs(y).max(); y = np.tanh(y * 2.2); return y / np.abs(y).max() * 0.89

def trim(x, two):
    """Cut silence, and the stray sounds the model sometimes adds after a short word: everything after the first long gap."""
    w = 220; e = np.array([np.sqrt((x[i:i + w] ** 2).mean()) for i in range(0, len(x), w)]); on = np.where(e > 0.03 * e.max())[0]
    end = on[-1]
    for a, b in zip(on, on[1:]):
        if b - a > (40 if two else 26) and (a - on[0]) > 12: end = a; break
    return x[max(on[0] * w - 300, 0):(end + 4) * w]

def main(model, out):
    v = PiperVoice.load(model); os.makedirs(out, exist_ok=True)
    for n, text in LINES.items():
        cfg = SynthesisConfig(length_scale=0.80 if n in ("50", "40", "30", "20", "10") else 0.92, noise_scale=0.35, noise_w_scale=0.35)
        for take in range(30):          # keep the first take whose length fits the number of sounds in it
            ch = list(v.synthesize(text, cfg)); assert ch[0].sample_rate == RATE
            x = trim(np.concatenate([c.audio_float_array for c in ch]), "," in text); sounds = len([p for c in ch for p in c.phonemes if p.isalpha()])
            if max(0.035 * sounds + 0.10, 0.95 if "," in text else 0) < len(x) / RATE < 0.10 * sounds + (0.45 if "," in text else 0.25): break
        else: raise SystemExit("no good take of " + text)
        k = 200; x[:k] *= np.linspace(0, 1, k); y = speaker(x); y[-900:] *= np.linspace(1, 0, 900)
        (y * 32767).astype("<i2").tofile(os.path.join(out, n + ".bin"))
        print("%-17s %.2f s  rms %.2f  %s" % (n, len(y) / RATE, np.sqrt((y ** 2).mean()), "".join(sum([list(c.phonemes) for c in ch], []))))

main(*sys.argv[1:3])
