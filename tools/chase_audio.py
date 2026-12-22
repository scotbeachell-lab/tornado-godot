#!/usr/bin/env python3
"""Renders the truck engine loop and the sensor telemetry loop. Needs numpy."""
import os, wave
import numpy as np
SR = 48000; rng = np.random.default_rng(5)
def save(name, o, peak):
    o = o/abs(o).max()*peak
    with wave.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), f'../audio/{name}.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((o*32767).astype('<i2').tobytes())
N = 2*SR; t = np.arange(N)/SR; o = np.zeros(N)
for h in range(1, 40):                              # V8 rumble: whole numbers of cycles, so it loops
    o += np.sin(2*np.pi*27.5*h*t+rng.uniform(0, 6.28))*(1.6 if h % 4 == 0 else .8)/h**.9
f = np.fft.rfftfreq(N, 1/SR); n = np.fft.irfft(np.fft.rfft(rng.normal(size=N))*((f > 90) & (f < 1400)), N)
save('engine', np.tanh(o*.5+n/n.std()*.12*(1+np.sin(2*np.pi*110*t))), .8)
N = 6*SR; o = np.zeros(N)
for _ in range(90):                                 # pips from many small transmitters
    n = int(.045*SR); i = (rng.integers(N)+np.arange(n)) % N; t = np.arange(n)/SR
    o[i] += np.sin(2*np.pi*rng.choice([1175, 1397, 1760, 2349, 2794])*t)*np.sin(np.pi*t/.045)*rng.uniform(.2, 1)
save('pips', o, .6)
