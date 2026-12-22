#!/usr/bin/env python3
"""Renders the looping fire crackle, audio/fire.wav. Needs numpy."""
import os, wave
import numpy as np
SR = 48000; N = 8*SR; rng = np.random.default_rng(3)
f = np.fft.rfftfreq(N, 1/SR); out = []
def band(lo, hi):
    b = np.fft.irfft(np.fft.rfft(rng.normal(size=N))*((f > lo) & (f < hi)), N); return b/b.std()
hits = [(rng.integers(N), rng.exponential(.5), rng.uniform(300, 1500), rng.uniform(-.8, .8)) for _ in range(420)]
for side in (-1, 1):
    o = .09*band(60, 300)*(1+.4*band(.5, 6)*.5)+.02*band(800, 5000)
    for at, a, decay, pan in hits:              # pops, wrapped round the loop
        n = int(SR*8/decay); i = (at+np.arange(n)) % N
        o[i] += min(a, 2)*.45*(1+side*pan)/2*rng.normal(size=n)*np.exp(-np.arange(n)/SR*decay)
    out.append(o)
o = np.tanh(np.array(out)*1.5); o *= .8/abs(o).max()
with wave.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../audio/fire.wav'), 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((o.T*32767).astype('<i2').tobytes())
