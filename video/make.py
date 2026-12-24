#!/usr/bin/env python3
"""YouTube video, Short and thumbnail for TORNADO on the PC. Rebuild steps: youtube.md.
make.py WORK still long|short SEC... | long | short | thumb       WORK holds capture.sh's output"""
import math, os, subprocess, sys, wave
from multiprocessing import get_context
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__)); T = os.path.abspath(sys.argv[1]); OLD = HERE+'/../../c64-tornado/video/out/tornado_video.mp4'
FPS, RATE = 60, 48000; LOOP = round(30.72*FPS); END = 7373          # four rounds of the tune
WHITE, YELLOW, GREY = (255, 255, 255), (237, 241, 113), (190, 190, 200)
CHAR = np.fromfile(os.path.expanduser('~/.local/share/vice/C64/chargen-901225-01.bin'), np.uint8).reshape(-1, 8)[256:512]
BITS = np.unpackbits(CHAR[:, :, None], axis=2).astype(bool)
def text(img, s, x, y, kx, ky, top=WHITE, bot=YELLOW, centre=False, pop=1.):
    if not s: return
    m = np.concatenate([BITS[ord(c)-96 if 'a' <= c <= 'z' else ord(c)] for c in s], 1).repeat(ky, 0).repeat(kx, 1)
    c = np.empty(m.shape+(3,), np.uint8); h = m.shape[0]//2; c[:h] = top; c[h:] = bot
    a, c = Image.fromarray(m), Image.fromarray(c)
    if pop != 1: z = (max(1, round(a.width*pop)), max(1, round(a.height*pop))); a, c = a.resize(z, 0), c.resize(z, 0)
    if centre: x -= a.width//2; y -= a.height//2
    o = max(3, kx*3//4)
    for d in (1, 2) if centre else (1,): img.paste((0, 0, 0), (x+o*d//(2 if centre else 1), y+o*d//(2 if centre else 1)), a)
    img.paste(c, (x, y), a)
ease = lambda u: (lambda v: v*v*(3-2*v))(min(1, max(0, u)))
def frame(kind, n): return Image.open(f'{T}/{kind}/{n:05d}.jpg').convert('RGB')

# ---------------------------------------------------------------- 16:9 video. Seconds; the truck comes at 14, the lid opens at 30.5
CUT = 7.68                                 # from the C64 to the PC, on a bar line; both demos play the same tune
PANELS = [
 (8.6, 14.4, 'TORNADO', ['My Commodore 64 demo,', 'remade for the PC.', 'Same farm, same tune,', 'same flying cow.', 'vibed by LunarjetmaN']),
 (31.5, 37.6, 'THE SENSORS', ['300 of them. The laptop', 'plots where they really', 'are, and the wind speed', 'is how fast they move.']),
 (38.6, 45.2, 'THE FUNNEL', ['Smoke, not a model:', 'every pixel looks', 'through 3D noise, in', 'up to 110 steps.']),
 (46.6, 53.2, 'THE C64 LOOK', ['One key turns it back:', '16 colours, fat pixels', 'and the tune in the', 'style of the SID chip.']),
 (57.6, 64.5, 'THE END', ['The twister runs out of', 'breath, and all it', 'carried comes down.']),
 (103.0, 109.5, 'HERE WE GO', ['A new one forms, and', 'the farm is rebuilt.', 'It never plays the', 'same way twice.']),
 (112.6, 122.0, 'THANKS', ['for watching! It is', 'free, with source, on', 'GitHub. Made in Godot,', 'code written with', 'Claude.'])]
def panel(img, p, t):
    a, b, head, lines = p; o = ease(min(t-a, b-t)/.35)
    if o <= 0: return
    w, h = 610, 150+46*len(lines); x = round(36-60*(1-o)); y = 36
    box = img.crop((x, y, x+w, y+h)); q = Image.blend(box.filter(ImageFilter.GaussianBlur(9)), Image.new('RGB', (w, h), (10, 9, 18)), .74); d = ImageDraw.Draw(q)
    d.rectangle([0, 0, 6, h], fill=(111, 61, 134)); text(q, head, 30, 28, 5, 7)
    for i, l in enumerate(lines): text(q, l, 30, 118+i*46, 3, 4, WHITE, GREY)
    img.paste(Image.blend(box, q, o), (x, y))
def long(n):
    t = n/FPS; w = ease((t-CUT+.25)/.5); img = None
    if w > 0: img = frame('long', n)
    if w < 1:
        old = Image.open(f'{T}/c64/{min(max(3, int(t*50)+1), len(os.listdir(T+"/c64"))):05d}.jpg').convert('RGB')
        if img is None: img = old
        else: e = round(1920*w); img.paste(old.crop((e, 0, 1920, 1080)), (e, 0)); ImageDraw.Draw(img).rectangle([e-8, 0, e+8, 1080], fill=WHITE)
    for p in PANELS: panel(img, p, t)
    if n > END-90: img = Image.blend(img, Image.new('RGB', img.size), min(1, (n-END+90)/85))
    return img

# ---------------------------------------------------------------- Short: one round of the tune, so it loops
SLOT = LOOP/8
CAPS = [('MY C64 TORNADO', 'NOW ON PC'), ('STORM CHASERS!', 'DROP THE DRUM'), ('AND NOW', 'DRIVE!'), ('IT IS COMING', 'THIS WAY'),
        ('UP THEY GO:', '300 SENSORS'), ('THE LAPTOP SHOWS', 'REAL DATA'), ('AND WITH ONE KEY', 'C64 MODE'), ('FREE DOWNLOAD', 'WITH SOURCE')]
def short(n):
    W, H, h, y = 1080, 1920, 1172, 430; g = frame('short', n); i = min(7, int(n/SLOT)); f = (n-i*SLOT)*50/60
    img = g.resize((54, 96), Image.BILINEAR).filter(ImageFilter.GaussianBlur(4)).resize((W, H), Image.BICUBIC).point(lambda v: v*.4)
    ImageDraw.Draw(img).rectangle([0, y-10, W, y+h+9], fill=(111, 61, 134)); img.paste(g.resize((W, h), Image.LANCZOS), (0, y))
    pop = lambda s: 1. if s > 10 else max(.05, 1+.18*math.sin(s/10*math.pi)-(1-s/10)**2)
    a, b = CAPS[i]; ka = min(7, 1010//(8*len(a))); kb = min(11, 1010//(8*len(b)))
    text(img, a, W//2, 165, ka, ka+2, (200, 200, 205), (200, 200, 205), centre=True, pop=1. if i == 0 else pop(f))
    if i == 0 or f >= 24: text(img, b, W//2, 310, kb, kb+5, centre=True, pop=1. if i == 0 else pop(f-24))
    return img

# ---------------------------------------------------------------- sound
def load(f):
    with wave.open(f) as w: a = np.frombuffer(w.readframes(-1), '<i2').reshape(-1, w.getnchannels()).astype(float)/32768; assert w.getframerate() == RATE
    return a if a.shape[1] == 2 else a.repeat(2, 1)
def old_sound():
    f = T+'/c64.wav'
    if not os.path.exists(f): subprocess.run(['gst-launch-1.0', '-q', 'filesrc', 'location='+OLD, '!', 'qtdemux', 'name=d', 'd.audio_0', '!', 'queue', '!', 'decodebin', '!', 'audioconvert', '!', 'audioresample', '!', 'audio/x-raw,format=S16LE,rate=48000,channels=2', '!', 'wavenc', '!', 'filesink', 'location='+f], check=True)
    return load(f)
def old_picture():
    d = T+'/c64'
    if os.path.isdir(d) and len(os.listdir(d)) > 390: return
    os.makedirs(d, exist_ok=True)
    subprocess.run(['gst-launch-1.0', '-q', 'filesrc', 'location='+OLD, '!', 'qtdemux', '!', 'h264parse', '!', 'avdec_h264', '!', 'videoconvert', '!', 'identity', 'eos-after=402', '!', 'jpegenc', 'quality=95', '!', 'multifilesink', 'index=1', f'location={d}/%05d.jpg'], check=True)
def loud(y):                               # to -14 LUFS with a soft limiter
    n = len(y); fq = np.fft.rfftfreq(n, 1/RATE); z = np.exp(-2j*np.pi*fq/RATE)[:, None]; y = np.fft.irfft(np.fft.rfft(y, axis=0)*(fq > 25)[:, None], n, axis=0)
    K = (1.53512485958697-2.69169618940638*z+1.19839281085285*z*z)/(1-1.69065929318241*z+.73248077421585*z*z)*(1-2*z+z*z)/(1-1.99004745483398*z+.99007225036621*z*z)
    def lufs(y):
        w = (np.fft.irfft(np.fft.rfft(y, axis=0)*K, n, axis=0)**2).sum(1); h = RATE//10; c = np.add.reduceat(w, np.arange(0, n-h, h))/h; b = np.convolve(c, np.ones(4)/4, 'valid')
        l = lambda p: -.691+10*np.log10(p+1e-12); b = b[l(b) > -70]; return l(b[l(b) > l(b.mean())-10].mean())
    lim = lambda y: np.where(abs(y) > .7, np.sign(y)*(.7+.19*np.tanh((abs(y)-.7)/.19)), y)
    for _ in range(4): y = y*10**((-14-lufs(lim(y)))/20)
    y = lim(y); print('%.1f LUFS, peak %.2f, %.2f s' % (lufs(y), abs(y).max(), n/RATE)); return y
def track(kind):
    N = END if kind == 'long' else LOOP; m = N*RATE//FPS; y = load(f'{T}/{kind}.wav'); y = np.pad(y, ((0, max(0, m-len(y))), (0, 0)))[:m]
    if kind == 'long':                     # the C64's own sound first, levelled to match, then a short cross-fade on the bar
        o = old_sound()[:m]; k = int(CUT*RATE); o = o*(y[k:k*3].std()/o[:k].std()); w = np.clip((np.arange(m)-k+1200)/2400, 0, 1)[:, None]
        y = np.pad(o, ((0, m-len(o)), (0, 0)))*(1-w)+y*w; q = RATE*2; y[-q:] *= np.linspace(1, 0, q)[:, None]
    y = loud(y); y[:144] *= np.linspace(0, 1, 144)[:, None]; y[-144:] *= np.linspace(1, 0, 144)[:, None]
    with wave.open(f'{T}/{kind}_mix.wav', 'wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(RATE); w.writeframes((y*32767).astype('<i2').tobytes())
    return N

def encode(job):
    kind, a, b = job; W, H = (1920, 1080) if kind == 'long' else (1080, 1920); q = f'{T}/seg_{kind}_{a:05d}.mp4'
    g = subprocess.Popen(['gst-launch-1.0', '-q', 'fdsrc', 'fd=0', f'blocksize={W*H*3}', '!', 'rawvideoparse', f'width={W}', f'height={H}', 'format=rgb', f'framerate={FPS}/1', '!', 'videoconvert', '!', 'video/x-raw,format=I420,colorimetry=bt709', '!',
      'x264enc', 'pass=quant', 'quantizer=20', 'speed-preset=superfast', 'bframes=0', 'key-int-max=120', 'threads=1', '!', 'video/x-h264,profile=high', '!', 'h264parse', '!', 'mp4mux', '!', 'filesink', 'location='+q], stdin=subprocess.PIPE)
    for n in range(a, b): g.stdin.write((long if kind == 'long' else short)(n).tobytes())
    g.stdin.close()
    if g.wait(): raise RuntimeError(q)
    return q
def render(kind):
    N = track(kind); out = f'{HERE}/out/tornado_pc_{"video" if kind == "long" else "short"}.mp4'
    with get_context('fork').Pool(11) as p: segs = p.map(encode, [(kind, a, min(N, a+120)) for a in range(0, N, 120)], chunksize=1)
    c = ['gst-launch-1.0', '-q', 'concat', 'name=c', '!', 'h264parse', '!', 'queue', '!', 'mp4mux', 'name=m', 'faststart=true', '!', 'filesink', 'location='+out]
    for q in segs: c += ['filesrc', 'location='+q, '!', 'qtdemux', '!', 'h264parse', '!', 'queue', '!', 'c.']
    subprocess.run(c+['filesrc', f'location={T}/{kind}_mix.wav', '!', 'wavparse', '!', 'audioconvert', '!', 'avenc_aac', 'bitrate=256000', '!', 'aacparse', '!', 'queue', '!', 'm.'], check=True)
    for q in segs: os.remove(q)
    print(N, 'frames', out, os.path.getsize(out)//1000000, 'MB')
def thumb(new, old):                       # C64 on the left, PC on the right, split on a slant
    W, H = 1280, 720; a = Image.open(old).convert('RGB').crop((162, 165, 1298, 804)); b = new.crop((160, 0, 1760, 900)).resize((W, H), Image.LANCZOS)
    m = Image.new('L', (W, H)); ImageDraw.Draw(m).polygon([(0, 0), (690, 0), (560, H), (0, H)], fill=255); b.paste(a.resize((W, H), Image.LANCZOS), (0, 0), m)
    ImageDraw.Draw(b).line([(690, 0), (560, H)], fill=WHITE, width=10)
    text(b, 'C64', 220, 88, 14, 16, centre=True); text(b, 'PC', 1110, 88, 14, 16, centre=True); return b
if __name__ == '__main__':
    mode = sys.argv[2]
    if mode != 'short': old_picture()
    if mode == 'still':
        for s in sys.argv[4:]: (long if sys.argv[3] == 'long' else short)(int(float(s)*FPS)).save(f'{T}/still_{sys.argv[3]}_{s}.png')
    elif mode == 'thumb':                  # make.py WORK thumb SECOND C64FRAME
        thumb(frame('long', int(float(sys.argv[3])*FPS)), f'{T}/c64/{int(sys.argv[4]):05d}.jpg').save(HERE+'/out/thumbnail.png')
    else: render(mode)
