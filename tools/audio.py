#!/usr/bin/env python3
"""Renders the TORNADO tune twice (HD and SID style, same length, so they can be
cross-faded in step) plus wind and thunder. Run with a Python that has numpy."""
import os, wave
import numpy as np
SR = 48000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'audio')
STEP = .12                                  # 6 PAL frames, as on the C64
N = int(256*STEP*SR); S = int(STEP*SR)
rng = np.random.default_rng(7)
# ---- note data, taken from c64-tornado/tools/gen.py
R = dict(C=0, D=2, G=7, A=9, B=10)
chords = [('D', (2, 5, 9)), ('D', (2, 5, 9)), ('B', (10, 14, 17)), ('C', (12, 16, 19)),
          ('D', (2, 5, 9)), ('G', (7, 10, 14)), ('B', (10, 14, 17)), ('A', (9, 13, 16))]
mel = [[(0, 62, 6), (6, 65, 2), (8, 69, 8)], [(0, 67, 3), (3, 65, 3), (6, 64, 2), (8, 62, 8)],
       [(0, 65, 6), (6, 67, 2), (8, 70, 8)], [(0, 67, 6), (6, 64, 2), (8, 60, 4), (12, 64, 4)],
       [(0, 62, 6), (6, 65, 2), (8, 69, 4), (12, 74, 4)], [(0, 74, 3), (3, 72, 3), (6, 70, 2), (8, 67, 8)],
       [(0, 65, 4), (4, 67, 4), (8, 70, 4), (12, 74, 4)], [(0, 73, 8), (8, 69, 4), (12, 64, 4)]]
hz = lambda n: 440*2**((n-57)/12)
bass, drum, lead = [], [], []               # (step, note, length)
for bar in range(16):
    root, tri = chords[bar % 8]
    for s in range(16):
        k = bar*16+s
        bass.append((k, 12+R[root]+(12 if s in (3, 6, 11, 14) else 0), 1))
        if s in (0, 6, 8) or (s == 14 and bar % 4 == 3): drum.append((k, 1))
        elif s in (4, 12): drum.append((k, 2))
        if bar < 8: lead.append((k, 36+tri[[0, 1, 2, 1, 0, 2, 1, 2][s % 8]]+(12 if s % 8 == 5 else 0), 1))
    if bar >= 8: lead += [(bar*16+s, n-12, l) for s, n, l in mel[bar-8]]

def add(buf, at, sig, pan=0., g=1.):        # circular, so tails wrap round the loop
    i = (int(at)+np.arange(len(sig))) % N
    np.add.at(buf[0], i, sig*g*np.sqrt(.5*(1-pan))); np.add.at(buf[1], i, sig*g*np.sqrt(.5*(1+pan)))
def saw(f, n, bright, decay):               # band-limited, upper partials die away faster
    t = np.arange(n)/SR; o = np.zeros(n); ph = rng.random()
    for h in range(1, int(min(40, 16000/f))+1):
        o += np.sin(2*np.pi*h*(f*t+ph))/h*np.exp(-h*f/bright-t*decay*h)
    return o
def env(n, a, r):
    e = np.ones(n); a = int(a*SR); r = min(n-a, int(r*SR))
    e[:a] = np.linspace(0, 1, a); e[n-r:] *= np.linspace(1, 0, r)**2
    return e
def filt(x, lo, hi):                        # circular FFT band pass
    f = np.fft.rfftfreq(x.shape[-1], 1/SR); X = np.fft.rfft(x)
    return np.fft.irfft(X/(1+(f/hi)**4)*(1-1/(1+(f/max(lo, 1e-3))**4)), x.shape[-1])
def kick(n=int(.32*SR)):
    t = np.arange(n)/SR
    return np.sin(2*np.pi*(46*t+110*(1-np.exp(-t*32))/32))*np.exp(-t*11)+.25*rng.normal(size=n)*np.exp(-t*400)
def snare(n=int(.3*SR)):
    t = np.arange(n)/SR
    return .6*filt(rng.normal(size=n), 900, 9000)*np.exp(-t*17)+.6*np.sin(2*np.pi*185*t)*np.exp(-t*24)
def write(name, st, peak=.89):
    st = np.atleast_2d(st); st = st/np.abs(st).max()*peak
    with wave.open(f'{OUT}/{name}.wav', 'wb') as w:
        w.setnchannels(st.shape[0]); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((st.T*32767).astype('<i2').tobytes())

# ---------------------------------------------------------------- HD version
dry = np.zeros((2, N)); wet = np.zeros((2, N)); drums = np.zeros((2, N))
for k, n, _ in bass:
    m = int(S*1.05); t = np.arange(m)/SR; f = hz(n)
    b = saw(f, m, 900, 1.2)+.7*np.sin(2*np.pi*f*2*t)
    add(dry, k*S, np.tanh(1.3*b)*env(m, .003, .03), 0, .42)
for k, n, l in lead:
    long = l > 1; m = int(S*l*(1.0 if long else 1.6)); f = hz(n)
    for det, pan in ((-.05, -.7), (0, 0), (.06, .7)):
        v = saw(f*2**(det/12), m, 5200 if long else 3000, .12 if long else 1.6)
        v *= env(m, .012 if long else .003, .1 if long else .12)
        add(dry, k*S, v, pan, .17); add(wet, k*S, v, -pan, .15)
        for e in range(1, 4): add(wet, k*S+3*e*S, v, pan*(-1)**e, .12*.5**e)   # dotted echo
for bar in range(16):                       # pad: the chords the C64 had no voice for
    for j, n in enumerate(chords[bar % 8][1]):
        m = 17*S
        for d in (-.07, .08): add(wet, bar*16*S, saw(hz(24+n+12)*2**(d/12), m, 1100, .02)*env(m, .25, .3), (j-1)*.8*np.sign(d), .085)
for k, d in drum: add(drums, k*S, kick() if d == 1 else snare(), 0, 1.0 if d == 1 else .75)
for k in range(256):
    if k % 2 == 0 or k % 16 > 12:
        n = int(.05*SR); add(drums, k*S, filt(rng.normal(size=n), 7000, 15000)*np.exp(-np.arange(n)/SR*90), .3 if k % 4 else -.3, .16)
m = int(2.2*SR); t = np.arange(m)/SR
for c in (0, 1):                            # reverb, circular convolution
    ir = np.zeros(N); ir[:m] = filt(rng.normal(size=m)*np.exp(-t*3.2), 200, 6500); ir /= np.sqrt((ir**2).sum())
    wet[c] += .55*np.fft.irfft(np.fft.rfft(wet[c]+.12*drums[c])*np.fft.rfft(ir), N)
duck = np.ones(N)                           # side chain
for k, d in drum:
    if d == 1:
        n = int(.2*SR); i = (k*S+np.arange(n)) % N; duck[i] = np.minimum(duck[i], .45+.55*np.linspace(0, 1, n))
mix = dry*(.5+.5*duck)+wet*duck+drums*.85
write('tune_hd', np.tanh(mix/np.abs(mix).max()*2.2))

# ---------------------------------------------------------------- SID style version
OV = 4
def voice(freq, width, amp):                # freq/width/amp per PAL frame
    F = SR//50; n = N*OV
    ph = np.cumsum(np.repeat(freq, F*OV)/(SR*OV)) % 1
    o = np.where(ph < np.repeat(width, F*OV), 1., -1.)
    return o.reshape(-1, OV).mean(1)*np.repeat(amp, F)
nf = 256*6; fr = np.arange(nf)
f1 = np.repeat([hz(n) for _, n, _ in bass], 6); a1 = np.where(fr % 6 == 5, .55, 1.); noise = np.zeros(nf)
for k, d in drum:
    if d == 1: f1[k*6:k*6+3] = (720, 180, 90); noise[k*6] = .8; a1[k*6] = .2
    else: noise[k*6:k*6+4] = (1, .3, .8, .4); a1[k*6:k*6+4] = (.1, .8, .1, .1); f1[k*6+1] = 300
f2 = np.zeros(nf); a2 = np.zeros(nf)
for k, n, l in lead:
    i = np.arange(l*6); f2[k*6:k*6+l*6] = hz(n)*(1+.006*((i >= 20) & (i % 8 >= 4)))
    a2[k*6:k*6+l*6] = np.maximum(.45, 1-i/14)
tri = np.abs((fr/128) % 2-1)
hold = np.repeat(rng.uniform(-1, 1, N//6+1), 6)[:N]
sid = voice(f1, np.full(nf, .5), a1)*.5+voice(f2, .27+.2*tri, a2)*.33+hold*np.repeat(noise, SR//50)*.5
write('tune_sid', filt(sid, 25, 12000), .8)

# ---------------------------------------------------------------- weather
n = 16*SR; f = np.fft.rfftfreq(n, 1/SR); w = []
for c in (0, 1):
    o = 0; T = np.arange(n)/n*2*np.pi
    for lo, hi, a, p in ((30, 160, 1.3, 1), (180, 420, .5, 3), (420, 800, .3, 5), (1200, 4000, .1, 2)):
        X = np.fft.rfft(rng.normal(size=n)); b = np.fft.irfft(X*((f > lo) & (f < hi)), n)
        o = o+b/b.std()*a*(.65+.35*np.sin(p*T+c+lo))
    w.append(o)
write('wind', np.array(w), .8)
n = int(5.5*SR); t = np.arange(n)/SR; th = []
for c in (0, 1):
    x = np.cumsum(rng.normal(size=n)); x = filt(x-x.mean(), 28, 380); x /= x.std()
    e = np.zeros(n)
    for at, a, d in ((.0, 1, 5), (.25, .7, 3), (.7, .8, 2), (1.5, .5, 1.6), (2.3, .3, 1.2)): e += (t > at)*a*np.exp(-np.maximum(t-at, 0)*d)
    crack = filt(rng.normal(size=n), 500, 9000)*np.exp(-t*14)*(1+np.sin(t*190))
    th.append((x*e*.7+crack*1.1)*np.minimum(1, (5.5-t)/1.))
write('thunder', np.tanh(np.array(th)*.8))
