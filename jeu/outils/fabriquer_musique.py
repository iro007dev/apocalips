#!/usr/bin/env python3
"""Compose et synthétise les 4 musiques post-apocalyptiques du jeu (aucun son externe).
   Usage : python3 fabriquer_musique.py [menu|desert|nuit|boss|histoire]
   Tout est écrit dans une boucle circulaire : la fin s'enchaîne sur le début sans coupure."""
import math, os, subprocess, sys, wave
import numpy as np
SON = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/sons/'
F = 44100
hz = lambda m: 440*2**((m-69)/12)
tps = lambda s: np.arange(int(F*s))/F

class Morceau:
    def __init__(s, bpm, mesures, graine):
        s.noire = 60/bpm; s.N = int(F*s.noire*4*mesures); s.sec = np.zeros((2, s.N)); s.mouille = np.zeros((2, s.N)); s.rng = np.random.default_rng(graine)
    def pose(s, temps, y, vol=1., pan=0., rev=.2):
        """temps en noires ; ce qui dépasse la fin revient au début."""
        i = int(F*s.noire*temps) % s.N; y = y[:s.N]; k = np.arange(i, i+len(y)) % s.N
        for c, g in enumerate((np.cos((pan+1)*np.pi/4), np.sin((pan+1)*np.pi/4))): s.sec[c, k] += y*vol*g; s.mouille[c, k] += y*vol*g*rev
    def finir(s, nom, duree_rev=2.6, sombre=3200, niveau=.15):
        t = tps(min(duree_rev*1.6, s.N/F)); out = np.zeros_like(s.sec); f = np.fft.rfftfreq(s.N, 1/F)
        for c in range(2):
            ir = np.zeros(s.N); ir[:len(t)] = s.rng.standard_normal(len(t))*np.exp(-t*6.9/duree_rev)*np.minimum(1, t*60); IR = np.fft.rfft(ir)/np.sqrt((ir**2).sum())
            W = np.fft.rfft(s.mouille[c])*IR/(1+(f/sombre)**2)*(f > 90); out[c] = s.sec[c]+np.fft.irfft(W, s.N)
            X = np.fft.rfft(out[c]); X[f < 28] = 0; out[c] = np.fft.irfft(X, s.N)
        out *= niveau/np.sqrt((out**2).mean()); out = np.tanh(out*1.15)/1.15; out *= min(1, .89/np.abs(out).max())
        tmp = f'{SON}_{nom}.wav'
        with wave.open(tmp, 'wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(F); w.writeframes((out.T*32767).astype('<i2').tobytes())
        subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', tmp, '-c:a', 'libvorbis', '-q:a', '3', f'{SON}musique_{nom}.ogg'], check=True); os.remove(tmp)
        print(nom, f'{s.N/F:.0f} s')

# ---------- instruments ----------
R = np.random.default_rng(1)
def filtre(y, bas=0, haut=20000, pente=2):
    f = np.fft.rfftfreq(len(y), 1/F); X = np.fft.rfft(y)/np.sqrt(1+(f/haut)**(2*pente))
    if bas: X *= np.sqrt(1/(1+(bas/np.maximum(f, 1))**(2*pente)))
    return np.fft.irfft(X, len(y))
def env(n, a, r): t = np.arange(n)/F; return np.minimum(1, t/a)*np.minimum(1, (n/F-t)/r)
def guitare(m, s=3., dur=.5, sale=0.):
    """Corde pincée (Karplus-Strong) désaccordée, avec corps en bois ou ampli saturé."""
    y = np.zeros(int(F*s))
    for det in (-.05, .06):
        p = int(round(F/hz(m+det))); b = filtre(R.uniform(-1, 1, max(p, 64)), haut=1200+5200*dur)[:p]; b -= b.mean(); n = len(y)//p; L = []
        for _ in range(n): L.append(b); b = .9975*(.5*b+.5*np.roll(b, 1)) if p < 260 else .996*(.72*b+.28*np.roll(b, 1))
        z = np.concatenate(L); y[:len(z)] += z
    y /= np.abs(y).max()
    if sale: y = filtre(np.tanh(y*(2+10*sale)), 110, 2600)
    else: y = filtre(y, 70, 5200)
    y /= np.abs(y).max(); y[-2000:] *= np.linspace(1, 0, 2000); return y
def scie(f, t): return 2*((f*t) % 1)-1
def nappe(notes, s, haut=900, vie=.15):
    t = tps(s); y = np.zeros(len(t))
    for m in notes:
        for d in (-.09, 0, .08): y += scie(hz(m+d), t+R.random())
    y = filtre(y, 60, haut); y *= 1+vie*np.sin(2*np.pi*.21*t+R.random()*6); y *= env(len(y), s*.3, s*.3); return y/np.abs(y).max()
def basse(m, s, sale=3., haut=700):
    t = tps(s); f = hz(m); y = np.tanh(sale*(np.sin(2*np.pi*f*t)+.5*scie(f*1.003, t)+.4*scie(f*.997, t))); y = filtre(y, 30, haut)*np.exp(-t*1.6/s)*env(len(t), .004, .03); return y/np.abs(y).max()
def grosse_caisse(s=.55, bas=42, clic=.3):
    t = tps(s); y = np.sin(2*np.pi*(bas*t+(110/28)*(1-np.exp(-t*28))))*np.exp(-t*7); y[:300] += clic*R.uniform(-1, 1, 300)*np.linspace(1, 0, 300); return np.tanh(y*1.6)
def tom(m, s=.6): t = tps(s); f = hz(m); return np.tanh(1.7*(np.sin(2*np.pi*(f*t+f*.03*(1-np.exp(-t*18))))*np.exp(-t*7)+.25*filtre(R.uniform(-1, 1, len(t)), 200, 1500)*np.exp(-t*30)))
def caisse(s=.45, haut=6500): t = tps(s); return filtre(R.uniform(-1, 1, len(t)), 700, haut)*np.exp(-t*13)+.6*np.sin(2*np.pi*185*t)*np.exp(-t*22)
def metal(base=310, s=1.6, dur=5.):
    """Coup sur une tôle : partiels inharmoniques."""
    t = tps(s); y = sum(np.sin(2*np.pi*base*r*t+R.random()*6)*np.exp(-t*(dur*.5+dur*.35*i))/(1+.3*i) for i, r in enumerate((1, 1.47, 2.09, 2.56, 3.42, 4.17, 5.43))); y[:500] += R.uniform(-1, 1, 500)*np.linspace(2, 0, 500); return y/np.abs(y).max()
def souffle(s=.06, bas=5000): t = tps(s); return filtre(R.uniform(-1, 1, len(t)), bas, 14000)*np.exp(-t*60)
def vent(M, vol):
    n = M.N; f = np.fft.rfftfreq(n, 1/F); 
    for c in range(2):
        X = np.fft.rfft(M.rng.standard_normal(n))*np.exp(-((np.log2(np.maximum(f, 1)/420))**2)/1.1); y = np.fft.irfft(X, n); y /= np.abs(y).max(); t = np.arange(n)/n*2*np.pi
        g = .45+.3*np.sin(3*t+c)+.25*np.sin(7*t+2*c+1); M.sec[c] += y*np.clip(g, 0, 1)*vol
def cloche(m, s=3.): t = tps(s); f = hz(m); y = np.sin(2*np.pi*f*t+2.2*np.exp(-t*3)*np.sin(2*np.pi*f*3.01*t))*np.exp(-t*1.7); return y*env(len(t), .003, .1)
def voix(m, s, vib=5., prof=.12, haut=1500):
    t = tps(s); ph = 2*np.pi*np.cumsum(hz(m+prof*np.sin(2*np.pi*vib*t)*np.minimum(1, t*2)))/F; y = sum(np.sin(ph*k)/k for k in range(1, 9)); return filtre(y, 150, haut)*env(len(t), min(.12, s*.3), min(.25, s*.4))/1.6
def echo(M, temps, y, vol, pan, pas, n=4, rev=.4):
    for k in range(n): M.pose(temps+k*pas, y, vol*.5**k, pan*(-1)**k, rev)

# ---------- morceaux ----------
def menu():
    """Feu de camp dans les ruines : guitare seule, vent, grondement au loin."""
    M = Morceau(66, 16, 4); vent(M, .5)
    acc = [(45, 52, 57, 60, 64), (41, 48, 57, 60, 65), (36, 48, 55, 60, 64), (40, 47, 55, 59, 64)]*2 + [(45, 52, 57, 60, 64), (41, 48, 53, 57, 60), (38, 50, 57, 62, 65), (40, 47, 56, 59, 64)]*2
    motif = [0, 2, 3, 4, 3, 2, 3, 1]
    for m, a in enumerate(acc):
        M.pose(m*4, nappe((a[0], a[0]+7, a[0]+12), M.noire*5.5, 420), .34, 0, .6); M.pose(m*4, basse(a[0]-12, M.noire*3.8, 1.2, 220), .3, 0, .1)
        for k, i in enumerate(motif):
            if m % 4 == 3 and k in (5, 6): continue
            M.pose(m*4+k*.5+M.rng.uniform(-.012, .012), guitare(a[i], 3.2, .35), .5 if k else .75, -.25, .45)
    for t, n, l in ((16, 76, 2), (18, 74, 1), (19, 72, 1), (20, 69, 3), (23.5, 71, .5), (24, 72, 2), (26, 67, 2), (28, 71, 4), (32, 76, 1.5), (33.5, 77, .5), (34, 76, 2), (36, 72, 3), (40, 74, 1.5), (41.5, 72, .5), (42, 69, 2), (44, 68, 2), (46, 71, 2), (48, 69, 3), (52, 65, 2), (54, 69, 2), (56, 74, 3), (59, 72, 1), (60, 71, 3)):
        M.pose(t, guitare(n, 3.6, .6), .72, .3, .7)
    for t in (7, 29, 47.5): M.pose(t, metal(170, 3, 2.2), .12, .6, 1.)
    for t in (0, 32): M.pose(t, grosse_caisse(1.2, 34, 0), .7, 0, .8)
    M.finir('menu', 3.4, 2600, .13)

def desert():
    """Traversée des ruines : percussions de ferraille, basse sale, guitare désertique."""
    M = Morceau(98, 32, 6); vent(M, .22); fond = [45, 45, 41, 43, 45, 45, 46, 40]
    riff = [(0, 0), (.75, 0), (1.5, 12), (2, 0), (2.5, 3), (3.25, 1), (3.5, 0)]
    for m in range(32):
        r = fond[m % 8]; sec = m//8; calme = sec == 2
        M.pose(m*4, nappe((r, r+7, r+12, r+15 if r in (45, 40) else r+16), M.noire*5, 800 if calme else 520), .3 if calme else .2, 0, .6)
        if calme: M.pose(m*4, basse(r-12, M.noire*3.6, 1.6, 300), .5, 0, .1)
        else:
            for t, d in riff: M.pose(m*4+t, basse(r-12+d, M.noire*.7, 4, 850), .52, 0, .05)
        for t in ((0, 2.5) if calme else (0, 1.75, 2.5)): M.pose(m*4+t, grosse_caisse(), .85, 0, .12)
        for t in (1, 3): M.pose(m*4+t, metal(260+20*(m % 3), 1.1, 9), .2 if calme else .34, .25, .5); (None if calme else M.pose(m*4+t, caisse(), .34, -.05, .35))
        if not calme:
            for k in range(8): M.pose(m*4+k*.5, souffle(), .13 if k % 2 else .2, .45, .1)
        if m % 4 == 3:
            for k, n in enumerate((50, 50, 47, 45, 43, 40)): M.pose(m*4+2.5+k*.25, tom(n-5), .5, -.5+.2*k, .4)
    theme = [(0, 76, 1.5), (1.5, 74, .5), (2, 72, 1), (3, 74, 1), (4, 69, 3), (7, 67, .5), (7.5, 69, .5), (8, 72, 1.5), (9.5, 71, .5), (10, 69, 2), (12, 67, 1), (13, 71, 1), (14, 74, 2), (16, 76, 1.5), (17.5, 77, .5), (18, 76, 1), (19, 72, 1), (20, 69, 4), (24, 70, 1.5), (25.5, 74, .5), (26, 70, 2), (28, 68, 1.5), (29.5, 71, .5), (30, 64, 2)]
    for sec in (1, 2, 3):
        for t, n, l in theme:
            M.pose(sec*32+t, guitare(n-(12 if sec == 2 else 0), 2.6, .8, .0 if sec == 2 else .35), .5 if sec == 2 else .42, .3, .6)
            if sec == 3: M.pose(sec*32+t, voix(n-12, M.noire*l*1.02), .16, -.3, .5)
    for m in (0, 2, 4, 6): echo(M, m*4+3.5, guitare(57 if m % 4 else 64, 2, .9), .4, .5, .75)
    M.finir('desert', 2.0, 3600, .155)

def nuit():
    """Nuit toxique : battement de cœur, arpège empoisonné, compteur Geiger."""
    M = Morceau(84, 24, 8); racines = [38, 38, 34, 33, 38, 38, 31, 33]
    for m in range(24):
        r = racines[m % 8]; sec = m//8; tierce = 4 if r in (34, 33) else 3; ac = (r+12, r+19, r+24+tierce)
        M.pose(m*4, nappe(ac, M.noire*5.4, 480+260*sec, .3), .36, 0, .7); M.pose(m*4, basse(r-12 if r > 33 else r, M.noire*3.9, 1.8, 240), .6, 0, .05)
        for t, v in ((0, .9), (.38, .55), (2, .75), (2.38, .45)): M.pose(m*4+t, grosse_caisse(.6, 38, .1), v, 0, .15)
        if sec: M.pose(m*4+3 if m % 2 else m*4+1, caisse(.6, 3000), .26, 0, 1.)
        ar = [0, 7, 12, 12+tierce, 7, 12, 19, 12+tierce]
        for k in range(16):
            if sec == 0 and k % 2: continue
            y = scie(hz(r+24+ar[k % 8]), tps(.32)); y = filtre(y, 120, 500+900*(.5-.5*np.cos(2*np.pi*(m*16+k)/(24*16)*3)))*env(len(y), .004, .22); M.pose(m*4+k*.25, y/np.abs(y).max(), .17, .55*np.sin(k*.9), .4)
        for _ in range(int(M.rng.integers(5, 15))): M.pose(m*4+M.rng.random()**1.6*4, souffle(.02, 2600), .3, M.rng.uniform(-.7, .7), .05)
        if m % 4 == 2: M.pose(m*4+2, metal(118, 4, 1.4), .13, -.6, 1.)
    for t, n in ((32, 74), (34.5, 77), (36, 76), (40, 74), (42.5, 70), (44, 69), (48, 74), (50.5, 77), (52, 81), (56, 79), (58.5, 77), (60, 76), (64, 86), (68, 81), (70, 82), (72, 81), (76, 76), (80, 77), (84, 74), (88, 70), (90, 74), (92, 73)): echo(M, t, cloche(n, 2.6), .24, .4, .75, 4, .8)
    for t, n, l in ((64, 62, 4), (68, 65, 4), (72, 65, 3), (75, 64, 1), (76, 61, 4), (80, 62, 4), (84, 57, 4), (88, 58, 4), (92, 61, 4)): M.pose(t, voix(n, M.noire*l*1.1, 4.5, .15, 1100), .3, 0, .8)
    M.finir('nuit', 3.6, 2800, .145)

def boss():
    """Le Destructeur : machine industrielle, sirène et basse saturée."""
    M = Morceau(142, 40, 10); rac = [40, 40, 41, 40, 40, 43, 41, 39]
    for m in range(40):
        r = rac[m % 8]; sec = m//8; creux = sec == 2
        for k in range(16):
            if creux and k % 4: continue
            if (k % 16) in (3, 11) and not creux: continue
            M.pose(m*4+k*.25, basse(r-12+(12 if k in (6, 14) else 1 if k == 10 else 0), M.noire*(.24 if not creux else .9), 7, 1100), .46, 0, .04)
        for t in ((0, 2) if creux else (0, 1, 2, 3)): M.pose(m*4+t, grosse_caisse(.4, 46, .5), .95, 0, .06)
        if not creux:
            for t in (1, 3): M.pose(m*4+t, caisse(.4, 8000), .55, 0, .3)
            for k in range(8): M.pose(m*4+k*.5+.25, souffle(.07, 6000), .22, .35*(-1)**k, .05)
        for t in ((3.5,) if sec == 0 else (1.5, 2.75, 3.5)): M.pose(m*4+t, metal(400 if t > 3 else 290, .8, 11), .3, .5 if t > 3 else -.5, .35)
        if m % 2 == 0: M.pose(m*4, nappe((r+12, r+13, r+19), M.noire*9, 1100, .4), .17, 0, .4)
        if m % 8 == 7:
            for k in range(12): M.pose(m*4+1+k*.25, tom(48-k), .55, -.6+.1*k, .25)
        if sec in (1, 3, 4):
            for t in (0, .75, 1.5): M.pose(m*4+t, filtre(np.tanh(6*sum(scie(hz(r+d), tps(.3)) for d in (0, 7, 12))), 90, 2300)*env(int(F*.3), .003, .12), .3, -.35, .15); M.pose(m*4+t+.01, filtre(np.tanh(6*sum(scie(hz(r+d+.12), tps(.3)) for d in (0, 7, 12))), 90, 2300)*env(int(F*.3), .003, .12), .3, .35, .15)
    for m in (16, 18, 20, 22, 0, 4):  # sirène
        t = tps(M.noire*7); ph = 2*np.pi*np.cumsum(430+190*np.sin(2*np.pi*t/(M.noire*4)-1.57))/F; M.pose(m*4, filtre(np.sign(np.sin(ph)), 200, 1300)*env(len(t), .3, .6), .13, 0, .9)
    th = [(0, 76, 1), (1, 77, .5), (1.5, 76, .5), (2, 71, 2), (4, 76, 1), (5, 79, 1), (6, 77, 1), (7, 76, 1), (8, 77, 3), (11, 74, 1), (12, 76, 4), (16, 76, 1), (17, 77, .5), (17.5, 76, .5), (18, 83, 2), (20, 82, 1), (21, 79, 1), (22, 78, 2), (24, 77, 2), (26, 81, 2), (28, 75, 4)]
    for sec in (3, 4):
        for t, n, l in th: M.pose(sec*32+t, voix(n-(12 if sec == 3 else 0), M.noire*l, 6, .2, 2600), .32, .15, .35)
    M.finir('boss', 1.3, 4200, .17)

def histoire():
    """Cinématiques : nappes, piano lointain, voix ; mélancolique mais avec de l'espoir à la fin."""
    M = Morceau(62, 16, 12); vent(M, .3)
    acc = [(45, 57, 60, 64), (41, 57, 60, 65), (48, 55, 60, 64), (43, 55, 59, 62), (45, 57, 60, 64), (38, 57, 62, 65), (40, 56, 59, 64), (40, 56, 59, 62), (41, 57, 60, 65), (43, 55, 59, 62), (45, 57, 60, 64), (45, 57, 60, 67), (41, 57, 60, 65), (43, 59, 62, 67), (48, 60, 64, 67), (40, 56, 59, 64)]
    for m, a in enumerate(acc):
        M.pose(m*4, nappe(a, M.noire*5.8, 620 if m < 8 else 900), .42, 0, .7); M.pose(m*4, basse(a[0]-12, M.noire*3.9, 1.1, 200), .32, 0, .1)
        for k, i in enumerate((1, 2, 3, 2, 1, 2, 3, 2)):
            if m < 8 and k % 2: continue
            y = cloche(a[i]+12, 2.6)*.6+guitare(a[i]+12, 2.6, .25)*.5; M.pose(m*4+k*.5+M.rng.uniform(-.015, .015), y, .3, .4*math.sin(k), .8)
        if m % 4 == 0: M.pose(m*4, grosse_caisse(1.3, 32, 0), .6, 0, .9)
    for t, n, l in ((0, 76, 3), (3, 72, 1), (4, 69, 4), (8, 67, 2), (10, 72, 2), (12, 71, 4), (16, 76, 3), (19, 77, 1), (20, 74, 4), (24, 71, 2), (26, 68, 2), (28, 64, 4), (32, 72, 2), (34, 77, 2), (36, 79, 3), (39, 77, 1), (40, 76, 4), (44, 79, 4), (48, 81, 3), (51, 79, 1), (52, 79, 2), (54, 83, 2), (56, 84, 4), (60, 80, 3)):
        M.pose(t, voix(n-12, M.noire*l*1.15, 4.6, .1, 1000), .26, .1, .8)
        if t >= 32: M.pose(t, cloche(n, 3), .16, -.3, .9)
    M.finir('histoire', 3.8, 3000, .13)

if __name__ == '__main__':
    for n in (sys.argv[1:] or ['menu', 'desert', 'nuit', 'boss', 'histoire']): globals()[n]()
