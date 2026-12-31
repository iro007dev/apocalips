#!/usr/bin/env python3
"""Musiques apocalyptiques du jeu : composées ici, jouées par un vrai orchestre enregistré.
   Usage : python3 fabriquer_musique.py [menu|desert|nuit|hiver|boss|faucheur|histoire|cratere|mere|ouverture]
   Instruments : VSCO 2 Community Edition, Versilian Studios, CC0 (github.com/sgossner/VSCO-2-CE), à placer dans
   ~/.cache/apocalips-sons/orch/s/ avec les mêmes sous-dossiers ; tonnerre : ~/.cache/apocalips-sons/voix/tonnerre/.
   Thème commun : le Dies irae (chant du XIIIe siècle, domaine public). Boucle circulaire : la fin rejoint le début."""
import glob, math, os, re, subprocess, sys, wave
import numpy as np
SON = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/sons/'; CACHE = os.path.expanduser('~/.cache/apocalips-sons/'); O = CACHE+'orch/s/'
F = 44100; hz = lambda m: 440*2**((m-69)/12); PC = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)

def lire(f):
    y = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'quiet', '-i', f, '-ac', '2', '-ar', str(F), '-f', 'f32le', '-'], capture_output=True).stdout, np.float32).astype(float).reshape(-1, 2).T
    if y.shape[1] < 2000: return None
    y = y-y.mean(1, keepdims=True); m = np.abs(y).max(0); k = max(0, int(np.argmax(m > m.max()*.04))-150); return y[:, k:]/m.max()
def filtre(y, bas=0, haut=20000, p=2):
    n = y.shape[-1]; f = np.fft.rfftfreq(n, 1/F); G = 1/np.sqrt(1+(f/haut)**(2*p))
    if bas: G = G/np.sqrt(1+(bas/np.maximum(f, 1))**(2*p))
    return np.fft.irfft(np.fft.rfft(y)*G, n)
def f0(y):
    z = y.mean(0); z = z[int(.25*F):int(.25*F)+16384] if len(z) > .7*F else z[1500:9700]; z = z-z.mean(); n = len(z); a = np.fft.irfft(np.abs(np.fft.rfft(z*np.hanning(n), 2*n))**2)[:n]; a /= a[0]+1e-9
    d, g = int(F/1400), min(int(F/28), n-1); c = a[d:g]; fort = c.max(); k = d+next(i for i in range(1, len(c)-1) if c[i] > .88*fort and c[i] >= c[i-1] and c[i] >= c[i+1]); return 69+12*math.log2(F/k/440)

class Instrument:
    """Notes enregistrées d'un instrument ; joue n'importe quelle hauteur à partir de la plus proche."""
    def __init__(s, dossier, motif='*.wav'):
        s.nom = dossier; s.n = {}; ecarts = []
        for f in sorted(glob.glob(glob.escape(O+dossier)+'/'+motif)):
            m = re.findall(r'_([A-G]#?)(-?\d)(?=[_.])', os.path.basename(f)); y = lire(f)
            if not m or y is None: continue
            nom = 12*(int(m[0][1])+1)+PC[m[0][0][0]]+('#' in m[0][0]); s.n[nom] = y; ecarts.append(f0(y)-nom)
        assert s.n, dossier
        s.dec = 12*round(np.median(ecarts)/12); s.n = {k+s.dec: y for k, y in s.n.items()}; justes = np.mean([abs((e-s.dec+6) % 12-6) < .6 for e in ecarts])
        print(f'  {dossier}: {len(s.n)} notes, {min(s.n)} à {max(s.n)}, octave {s.dec:+d}, justes {justes:.0%}')
    def note(s, m, duree, attaque=.0, fin=.35):
        r = min(s.n, key=lambda k: abs(k-m)); y = s.n[r]; pas = 2**((m-r)/12); n = int((y.shape[1]-2)/pas); x = np.arange(n)*pas; y = np.stack([np.interp(x, np.arange(y.shape[1]), c) for c in y])
        N = int(duree*F)
        if n < N:  # note tenue : l'archet repart, en fondu croisé
            c = int(min(.9*F, n*.3)); deb = int(min(.35*F, n*.15)); z = np.zeros((2, N+n)); z[:, :n] = y*np.minimum(1, (n-np.arange(n))/c); i = n-c
            while i < N: b = y[:, deb:]; k = b.shape[1]; z[:, i:i+k] += (b*np.minimum(1, np.arange(k)/c)*np.minimum(1, (k-np.arange(k))/c))[:, :z.shape[1]-i]; i += k-c
            y = z
        y = y[:, :N].copy(); t = np.arange(y.shape[1])/F; f_ = min(fin, duree*.5); y *= np.minimum(1, (len(t)/F-t)/f_)
        if attaque: y *= np.minimum(1, t/attaque)**1.5
        return y

class Morceau:
    def __init__(s, bpm, mesures, graine): s.noire = 60/bpm; s.N = int(F*s.noire*4*mesures); s.mes = mesures; s.sec = np.zeros((2, s.N)); s.mouille = np.zeros((2, s.N)); s.rng = np.random.default_rng(graine)
    def pose(s, temps, y, vol=1., pan=0., rev=.3):
        if y.ndim == 1: y = np.stack([y, y])
        y = y[:, :s.N]; k = np.arange(int(F*s.noire*temps), int(F*s.noire*temps)+y.shape[1]) % s.N
        for c, g in enumerate((min(1, 1-pan), min(1, 1+pan))): s.sec[c, k] += y[c]*vol*g; s.mouille[c, k] += y[c]*vol*g*rev
    def j(s, ins, temps, m, l, vol, pan=0., rev=.4, attaque=0., fin=.4):
        """l en noires ; m = hauteur ou accord."""
        for x in (m if isinstance(m, (tuple, list)) else (m,)): s.pose(temps+s.rng.uniform(0, .012)/s.noire, I(ins).note(x, l*s.noire+fin*.6, attaque, fin), vol, pan, rev)
    def finir(s, nom, duree_rev=3.5, sombre=3000, niveau=.15, chaleur=1.3):
        t = np.arange(int(F*min(duree_rev*1.5, s.N/F)))/F; f = np.fft.rfftfreq(s.N, 1/F); out = np.zeros_like(s.sec)
        for c in range(2):
            ir = np.zeros(s.N); ir[:len(t)] = s.rng.standard_normal(len(t))*np.exp(-t*6.9/duree_rev)*np.minimum(1, t*50); IR = np.fft.rfft(ir)/np.sqrt((ir**2).sum())
            X = np.fft.rfft(s.sec[c])+np.fft.rfft(s.mouille[c])*IR/(1+(f/sombre)**2)*(f > 70); X *= 1/np.sqrt(1+(30/np.maximum(f, 1))**6); out[c] = np.fft.irfft(X, s.N)
        for _ in range(2): out *= niveau/np.sqrt((out**2).mean()); out = np.tanh(out*chaleur)/chaleur
        out *= .89/max(.89, np.abs(out).max()); tmp = f'{SON}_{nom}.wav'
        with wave.open(tmp, 'wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(F); w.writeframes((out.T*32767).astype('<i2').tobytes())
        subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', tmp, '-c:a', 'libvorbis', '-q:a', '3', f'{SON}musique_{nom}.ogg'], check=True); os.remove(tmp); print(nom, f'{s.N/F:.0f} s')

# ---------- l'orchestre ----------
DOS = dict(celli='Strings/Cello Section/susvib', cspic='Strings/Cello Section/spic', basse='Strings/Solo Contrabass/SusVib', bspic='Strings/Solo Contrabass/Spic', altos='Strings/Viola Section/susvib', vtrem='Strings/Violin Section/Trem',
           violons='Strings/Violin Section/susVib', tbn='Brass/Tenor Trombone/sus', tuba='Brass/Tuba/sus', cor='Brass/F Horn/sus')
_I, _P = {}, {}
def I(n):
    if n not in _I: _I[n] = Instrument(DOS[n])
    return _I[n]
V1 = 'VSCO 1 Percussion/'; PERC = dict(gc=V1+'drums/bass/bdrum_fff_*', gc2=V1+'drums/bass/bdrum_f*_1', gcm=V1+'drums/bass/bdrum_muted_ff*', roule=V1+'drums/bass/bdrum_roll_long1', gong=V1+'varMetal/Gong/gong_hit_ff*', gongf=V1+'varMetal/Gong/gong_roll_long_ff',
    grince=V1+'varMetal/Gong/gong_scrape_*', geant=V1+'drums/other/ethnic/giant/*/*_hit_f*', enclume='Percussion/Anvil*', racle=V1+'varMetal/Cymbals/susp/susp_FX_scrape_[123]*', monte=V1+'varMetal/Cymbals/susp/*cresc*', timb='Percussion/Timpani/Timpani1_Hit*', troul='Percussion/Timpani/Rolls/Timpani1*')
def perc(n, vit=1., s=None, k=0, fin=.5):
    if n not in _P: _P[n] = [y for y in (lire(f) for f in sorted(glob.glob(O+PERC[n]+'.wav'))) if y is not None]; assert _P[n], n
    y = _P[n][k % len(_P[n])]; x = np.arange(0, y.shape[1]-1, vit); y = np.stack([np.interp(x, np.arange(y.shape[1]), c) for c in y])
    if s: y = y[:, :int(s*F)].copy()
    m = min(int(fin*F), y.shape[1]//2); y[:, -m:] *= np.linspace(1, 0, m); return y
def envers(y): return y[:, ::-1]
def vent(M, vol, centre=380):
    f = np.fft.rfftfreq(M.N, 1/F); t = np.arange(M.N)/M.N*2*np.pi
    for c in range(2):
        for h, (ct, larg, a) in enumerate(((centre, 1.1, 1), (centre*2.7, .25, .35))):
            y = np.fft.irfft(np.fft.rfft(M.rng.standard_normal(M.N))*np.exp(-((np.log2(np.maximum(f, 1)/ct))**2)/larg), M.N); M.sec[c] += y/np.abs(y).max()*np.clip(.4+.35*np.sin((3+h)*t+c)+.3*np.sin((7+2*h)*t+2*c+1), .05, 1)*vol*a
def tonnerre(M, temps, vol, a=22.5, s=7, vit=.7):
    if 'to' not in _P: _P['to'] = lire(sorted(glob.glob(CACHE+'voix/tonnerre/*'))[0])
    y = _P['to'][:, int(a*F):int((a+s*vit)*F)]; x = np.arange(0, y.shape[1]-1, vit); y = filtre(np.stack([np.interp(x, np.arange(y.shape[1]), c) for c in y]), 30, 900); t = np.arange(y.shape[1])/F; y *= np.minimum(1, t/.6)*np.minimum(1, (t[-1]-t)/3); M.pose(temps, y/np.abs(y).max(), vol, 0, .4)
def braam(M, temps, m, l, vol, sale=2.5):
    """Le grand coup de cuivres graves des films de fin du monde."""
    s = l*M.noire; n = int((s+.6)*F); y = np.zeros((2, n))
    for ins, d, v in (('tuba', 0, 1), ('tbn', 0, .9), ('tbn', 7, .55), ('tbn', 12, .6), ('cor', 12, .5), ('basse', 0, .8), ('basse', -.12, .5)):
        z = I(ins).note(m+d, s+.6, .02, .6*s); y[:, :z.shape[1]] += z*v
    y = np.tanh(y/np.abs(y).max()*sale); t = np.arange(n)/F; ouvert = np.exp(-t/(s*.35)); y = y*.0+filtre(y, 32, 420)*1.1+filtre(y, 32, 3000)*ouvert; M.pose(temps, y/np.abs(y).max(), vol, 0, .5); M.pose(temps, perc('gc'), vol*.9, 0, .4)
def choc(M, temps, vol, k=0): M.pose(temps, perc('gc', .8, k=k), vol, 0, .5); M.pose(temps, perc('geant', .7, k=k+3), vol*.6, 0, .4)
DIES = [(0, 5, 1), (1, 4, 1), (2, 5, 1), (3, 2, 1), (4, 4, 1), (5, 0, 1), (6, 2, 2)]   # fa mi fa ré mi do ré
SUITE = [(0, 5, 1), (1, 5, 1), (2, 7, 1), (3, 5, 1), (4, 4, 1), (5, 2, 1), (6, 4, .5), (6.5, 0, .5), (7, 2, 1)]
def chant(M, ins, temps, base, l, vol, notes=DIES, pan=0., rev=.6, attaque=.05):
    for t, d, q in notes: M.j(ins, temps+t*l, base+d, q*l*1.04, vol, pan, rev, attaque)
def bourdon(M, m, vol, pas=16, haut=True):
    for t in range(0, M.mes*4, pas): M.j('basse', t, m, pas+1.5, vol, 0, .3, 1.2, 1.6); (M.j('celli', t+.5, m+12, pas+1, vol*.55, .2, .4, 1.5, 1.6) if haut else None)

# ---------- morceaux (tous autour de ré) : base = do de l'octave jouée ----------
def menu():
    """Le monde après : vent, tonnerre au loin, le Dies irae au violoncelle seul."""
    M = Morceau(54, 16, 4); vent(M, .3); bourdon(M, 26, .4)
    for t, v in ((3, .5), (30, .7), (50, .45)): tonnerre(M, t, v, 22+t*.2)
    chant(M, 'celli', 8, 36, 2, .5); chant(M, 'celli', 40, 36, 2, .5); chant(M, 'altos', 40, 48, 2, .28, pan=-.3, attaque=.3)
    for t, a in ((24, (50, 53, 57)), (28, (50, 53, 58)), (32, (49, 52, 57)), (36, (50, 51, 57)), (56, (46, 53, 58)), (60, (45, 52, 57))): M.j('altos', t, a, 4.4, .2, .2, .8, 1.2, 1.5)
    for t in (0, 32): M.pose(t, perc('gong', .6, 9), .5, 0, .6); choc(M, t, .8)
    for t in (24, 56): braam(M, t, 26, 6, .55, 2)
    for t in range(0, 64, 4): M.pose(t, perc('gcm', .8), .3, 0, .6); M.pose(t+.55, perc('gcm', .8), .18, 0, .6)
    for t in (20, 52): M.pose(t, perc('grince', .5, 6), .16, .5, .9)
    M.finir('menu', 5, 2400, .12)

def desert():
    """La marche dans les ruines : tambours géants, violoncelles qui grondent, trombones."""
    M = Morceau(80, 28, 6); vent(M, .14); bourdon(M, 26, .22)
    fond = [38, 38, 39, 38, 38, 38, 41, 37]
    for m in range(28):
        s, r = m//4, fond[m % 8]; creux = s == 3
        for t, v in ((0, 1), (1.5, .5), (2, .8), (3.5, .45)) if not creux else ((0, .8),): M.pose(m*4+t, perc('geant', .72, k=m+int(t*2)), v*.62, -.15, .35); (M.pose(m*4+t, perc('gc2', .85, k=m), v*.7, 0, .3) if t in (0, 2) else None)
        if s >= 1 and not creux:
            for k in range(8): M.j('cspic', m*4+k*.5, r+(12 if k == 6 else 1 if k == 7 else 0), .5, .42 if k % 3 == 0 else .26, .2, .25, 0, .1)
            for t in (0, 1.5, 3): M.j('bspic', m*4+t, r-12, .5, .5, 0, .25, 0, .15)
        if s in (2, 5, 6) : M.pose(m*4+1, perc('enclume', .7, 3), .16, .5, .6); M.pose(m*4+3, perc('enclume', .6, 3, 1), .2, -.4, .6)
        if m % 4 == 0: braam(M, m*4, r-12, 5, .5 if m else .65)
        if m % 4 == 3: M.pose(m*4+2, perc('monte', 1, 1.9*M.noire*1.1, fin=.05), .14, 0, .4); [M.pose(m*4+2.5+k*.25, perc('geant', .8+.05*k, k=k), .3+.05*k, -.4+.15*k, .3) for k in range(6)]
    chant(M, 'tbn', 32, 48, 2, .34); chant(M, 'tbn', 80, 48, 2, .36); chant(M, 'cor', 96, 48, 2, .34, SUITE); chant(M, 'violons', 80, 60, 2, .2, pan=-.3, attaque=.2); chant(M, 'celli', 48, 36, 2, .42)
    for t, a in ((48, (62, 63)), (56, (61, 62)), (72, (62, 65)), (104, (62, 63, 69))): M.j('vtrem', t, a, 8, .13, -.3, .7, 2, 2)
    M.pose(48, perc('gong', .6, 9), .5, 0, .6); tonnerre(M, 49, .5)
    M.finir('desert', 3, 3200, .15)

def nuit():
    """La nuit toxique : cordes qui tremblent, grincements, un cœur qui cogne."""
    M = Morceau(60, 18, 8); vent(M, .2, 260); bourdon(M, 25, .4, 12)
    for m in range(18):
        s = m//6
        for t, v in ((0, .8), (.45, .5)) + (((2, .6), (2.45, .4)) if s else ()): M.pose(m*4+t, perc('gcm', .72, k=m), v*.62, 0, .4)
        if s and m % 2: [M.j('bspic', m*4+t, 25+d, .6, .42, .1, .5, 0, .2) for t, d in ((0, 0), (1.5, 1), (3, 0))]
        if s == 2: [M.pose(m*4+t, perc('geant', .6, k=m+int(t)), .42, .3*(-1)**int(t), .5) for t in (1, 2.5, 3.25)]
    for t, a in ((4, (73, 74)), (12, (73, 74, 79)), (24, (72, 73, 78)), (34, (73, 74, 80)), (46, (74, 75, 81)), (58, (73, 74, 79, 80))): M.j('vtrem', t, a, 8, .12, -.35, .8, 3, 2.5)
    for t, a in ((16, (49, 50, 56)), (28, (48, 49, 55)), (40, (49, 52, 56)), (52, (50, 51, 57)), (64, (49, 50, 56))): M.j('altos', t, a, 7, .19, .3, .8, 2, 2)
    chant(M, 'celli', 24, 35, 2, .36, pan=.2); chant(M, 'tbn', 48, 47, 2, .26)
    for k, t in enumerate((8, 22, 38, 54, 68)): M.pose(t, perc('grince', .55, 6, k), .22, .6*(-1)**k, .8)
    for k, t in enumerate((14, 31, 60)): M.pose(t, perc('racle', .5, 4, k), .15, -.6*(-1)**k, .9)
    for t in (0, 24, 48): M.pose(t, perc('gong', .5, 10), .42, 0, .6); choc(M, t, .7); M.pose(t-5, envers(perc('gong', .8, 5*M.noire)), .24, 0, .5) if t else None
    for t in (44, 70): braam(M, t, 25, 4, .5)
    M.finir('nuit', 5, 2600, .13)

def hiver():
    """L'hiver nucléaire : le vent, des cordes gelées, une marche funèbre."""
    M = Morceau(56, 18, 21); vent(M, .42, 520); bourdon(M, 28, .32, 12)
    acc = [(52, 55, 59), (52, 55, 60), (51, 54, 59), (52, 57, 60), (50, 55, 59), (48, 52, 57), (47, 54, 59), (47, 51, 57), (52, 55, 59)]
    for i, a in enumerate(acc*1): M.j('altos', i*8, a, 8.6, .2, .25, .8, 1.8, 2); M.j('violons', i*8+2, a[-1]+12, 6.5, .1, -.4, .9, 2, 2)
    for m in range(18):
        for t, v in ((0, .8), (2, .45), (3, .3)) if m >= 6 else ((0, .6),): M.pose(m*4+t, perc('gcm', .75, k=m), v*.62, 0, .5)
        if m >= 12: [M.pose(m*4+t, perc('geant', .65, k=m+int(t)), .42, -.2, .5) for t in (0, 2.5, 3.5)]; M.pose(m*4+2, perc('enclume', .5, 4, m), .13, .4, .9)
    chant(M, 'celli', 16, 38, 2, .46, pan=.1); chant(M, 'cor', 48, 50, 2, .32); chant(M, 'celli', 48, 38, 2, .4); chant(M, 'violons', 32, 62, 2, .16, SUITE, -.3, .8, .3)
    for t in (0, 24, 48): M.pose(t, perc('gong', .55, 10), .42, 0, .7)
    for t in (46, 64): braam(M, t, 28, 6, .5, 2)
    tonnerre(M, 26, .45)
    M.finir('hiver', 5.5, 3200, .13)

def guerre(M, m, dens, v=1.):
    for k in range(0, 16, 1 if dens > 1 else 2):
        fort = k % 16 in (0, 3, 6, 10, 12); M.pose(m*4+k*.25, perc('geant', .85+.1*(k % 3 == 1), 1.2, k=m*3+k), (.62 if fort else .22)*v, .3*math.sin(k*1.7), .2)
    for t in (0, 1.5, 2.5): M.pose(m*4+t, perc('gc', .95, 1.8, k=m+int(t)), .75*v, 0, .2)

def boss():
    """Le Destructeur : tambours de guerre, enclumes, cuivres écrasants."""
    M = Morceau(116, 36, 10); fond = [26, 26, 27, 26, 26, 29, 27, 25]
    for m in range(36):
        s = m//4; r = fond[m % 8]; creux = s == 4
        if creux: M.pose(m*4, perc('gc', .7), .8, 0, .5); M.j('basse', m*4, r, 4.3, .4, 0, .3, .1); M.pose(m*4+2, perc('grince', .7, 3, m), .22, .4, .7)
        else:
            guerre(M, m, 1 if s == 0 else 2)
            for k in range(8 if s == 0 else 16):
                p = .5 if s == 0 else .25; M.j('cspic', m*4+k*p, r+12+(1 if k % 8 == 6 else 6 if k % 16 == 11 else 0), p, .42 if k % 3 == 0 else .25, .25, .18, 0, .07)
            for t in (0, 1.5, 3): M.j('bspic', m*4+t, r, .5, .5, 0, .2, 0, .1)
            if s: [M.pose(m*4+t, perc('enclume', .75+.1*k, 1.5, k), .22, .5*(-1)**k, .35) for k, t in enumerate((1, 3))]
        if m % 2 == 0 and not creux: braam(M, m*4, r, 3 if s % 2 else 5, .55, 3.5)
        if m % 4 == 3: M.pose(m*4+1, perc('monte', 1.1, 3*M.noire, fin=.04), .16, 0, .3)
        if s in (2, 3, 6, 7): M.j('vtrem', m*4, (r+48, r+49), 4.2, .1, -.4, .5, .3)
    for t in (32, 96): chant(M, 'tbn', t, 48, 2, .4, rev=.35); chant(M, 'cor', t, 48, 2, .3, rev=.35); chant(M, 'tbn', t+16, 48, 2, .4, SUITE, rev=.35)
    chant(M, 'violons', 112, 72, 2, .2, SUITE, -.3)
    for t in (0, 64, 80): M.pose(t, perc('gong', .75, 7), .45, 0, .5)
    M.pose(76, perc('troul', 1, 4*M.noire), .45, 0, .3)
    M.finir('boss', 2.2, 3800, .17, 1.6)

def faucheur():
    """Le Faucheur : la chasse. Archets affolés, lames, tambours rapides."""
    M = Morceau(144, 44, 33); fond = [26, 26, 26, 27, 24, 24, 25, 25]
    for m in range(44):
        s = m//4; r = fond[m % 8]; creux = s in (5,)
        if creux: M.pose(m*4, perc('gcm', .8), .8, 0, .5); M.pose(m*4+.6, perc('gcm', .8), .5, 0, .5); M.j('vtrem', m*4, (r+48, r+49, r+55), 4.3, .12, -.3, .7, .2)
        else:
            for k, a in enumerate((1, 0, 0, 1, 0, 0, 1, 0)): M.pose(m*4+k*.5, perc('geant', 1., 1, k=m+k), .62 if a else .26, .3*(-1)**k, .2); (M.pose(m*4+k*.5, perc('gc', 1.1, 1.2, k=k), .62, 0, .15) if a else None)
            for k in range(16): M.j('cspic', m*4+k*.25, r+12+(0, 0, 0, 3, 0, 0, 1, 0)[k % 8]+(12 if k == 14 else 0), .25, .4 if k % 8 in (0, 3, 6) else .24, .25, .15, 0, .06)
            for t in (0, 1.5, 3): M.j('bspic', m*4+t, r, .5, .5, 0, .2, 0, .1)
            if s % 2: M.pose(m*4+3, perc('racle', 1.4, 1.2, m), .2, .6, .4)
            if s > 1: M.pose(m*4+2, perc('enclume', 1.1, 1.2, m), .2, -.5, .35)
        if m % 4 == 0 and not creux: braam(M, m*4, r, 4, .5, 3.5)
        if m % 8 == 7: M.pose(m*4, perc('monte', 1.2, 4*M.noire, fin=.03), .18, 0, .3)
    for t in (32, 64, 128): chant(M, 'tbn', t, 48, 2, .36, rev=.3); chant(M, 'violons', t, 72, 2, .2, rev=.4, pan=-.3)
    for t in (48, 112, 144): chant(M, 'cor', t, 48, 2, .4, SUITE, rev=.35); chant(M, 'altos', t, 60, 2, .22, SUITE, .3, .4)
    for t in (0, 80, 96): M.pose(t, perc('gong', .9, 6), .42, 0, .5)
    M.finir('faucheur', 1.8, 4200, .17, 1.6)

def histoire():
    """Les cinématiques : un requiem pour cordes, presque sans percussion."""
    M = Morceau(50, 14, 12); vent(M, .2); bourdon(M, 26, .3, 14, False)
    acc = [(50, 53, 57), (50, 53, 58), (48, 53, 57), (49, 52, 57), (50, 55, 58), (50, 53, 57), (49, 52, 57), (50, 53, 57), (46, 53, 58), (48, 52, 55), (50, 53, 57), (50, 55, 58), (49, 52, 57), (50, 54, 57)]
    for m, a in enumerate(acc): M.j('altos', m*4, a, 4.5, .2, .25, .8, .9, 1.3); M.j('celli', m*4, a[0]-12, 4.4, .32, .1, .6, .5, 1.2)
    chant(M, 'violons', 16, 60, 2, .2, pan=-.3, attaque=.3, rev=.8); chant(M, 'celli', 0, 48, 2, .3, attaque=.2); chant(M, 'violons', 32, 72, 2, .15, SUITE, -.3, .9, .4); chant(M, 'cor', 32, 48, 2, .22, attaque=.2)
    for t in (0, 28): M.pose(t, perc('gong', .5, 10), .28, 0, .8); M.pose(t, perc('gcm', .7), .5, 0, .8)
    tonnerre(M, 20, .3)
    M.finir('histoire', 5.5, 2800, .115)

def cratere():
    """Le Cratère : un cargo mort, la coque qui grince, un choeur de cordes qui monte de très loin."""
    M = Morceau(60, 18, 41); vent(M, .34, 260); bourdon(M, 24, .4, 12)
    for m in range(18):  # le pouls de la machine sous la coque
        for t, a in ((0, .75), (.5, .4)): M.pose(m*4+t, perc('gcm', .55, k=m), a*.6, 0, .5)
        if m % 2: M.pose(m*4+2.5, perc('grince', .5+.06*(m % 4), 4, m), .2, .5*(-1)**(m//2), .8)
        if m >= 6: [M.pose(m*4+t, perc('geant', .55, k=m+int(t*2)), .4, .25, .5) for t in (1.5, 3)]; M.pose(m*4+3, perc('enclume', .4, 4, m), .12, -.4, .9)
        if m >= 10: [M.j('bspic', m*4+t, (24, 24, 25, 24, 27, 24)[k], .5, .36, 0, .25, 0, .1) for k, t in enumerate((0, .75, 1.5, 2, 2.75, 3.5))]
    acc = [(48, 51, 55), (48, 51, 56), (47, 50, 56), (48, 53, 56), (46, 51, 55), (47, 50, 55), (44, 51, 56), (47, 53, 56), (48, 51, 55)]
    for i, a in enumerate(acc): M.j('altos', i*8, a, 8.6, .2, .25, .8, 1.8, 2); M.j('vtrem', i*8+4, (a[-1]+12, a[-1]+13), 4.4, .07, -.4, .9, 1.2, 1.2)
    chant(M, 'celli', 16, 36, 2, .44, pan=.1); chant(M, 'cor', 40, 48, 2, .34); chant(M, 'violons', 40, 60, 2, .16, SUITE, -.3, .9, .3); chant(M, 'tbn', 56, 36, 2, .3)
    for t in (0, 32, 56): M.pose(t, perc('gongf' if t == 32 else 'gong', .5, 10), .4, 0, .8)
    for t in (24, 40, 56, 64): braam(M, t, 24, 6, .5, 2.5)
    tonnerre(M, 12, .35)
    M.finir('cratere', 6, 2800, .135)

def mere():
    """MÈRE : une machine qui prie. Tambours mécaniques, Dies irae aux trombones, violons qui montent sans fin."""
    M = Morceau(132, 48, 52); fond = [24, 24, 25, 24, 27, 24, 23, 25]
    for m in range(48):
        s = m//4; r = fond[m//2 % 8]; creux = s in (4, 8)
        if creux:
            M.pose(m*4, perc('gcm', .6), .9, 0, .6); M.pose(m*4+.5, perc('gcm', .6), .5, 0, .6); M.j('altos', m*4, (r+24, r+27, r+31), 4.4, .2, .2, .8, .6); M.pose(m*4+2, perc('grince', .6, 3, m), .2, .4, .8)
        else:
            guerre(M, m, 2 if s > 1 else 1, .95)
            for k in range(16): M.j('cspic', m*4+k*.25, r+12+(0, 0, 7, 0, 0, 8, 0, 0, 7, 0, 0, 3, 0, 1, 0, 0)[k], .25, .42 if k in (0, 2, 5, 8, 11, 13) else .22, .25, .16, 0, .06)
            for t in (0, 1.5, 2.5, 3.5): M.j('bspic', m*4+t, r, .5, .5, 0, .2, 0, .1)
            for k, t in enumerate((1, 2, 3)): M.pose(m*4+t, perc('enclume', .6+.12*k, 1.5, k), .2, .5*(-1)**k, .35)
        if m % 4 == 0 and not creux: braam(M, m*4, r, 6, .58, 4)
        if m % 8 == 7: M.pose(m*4, perc('monte', 1.1, 4*M.noire, fin=.03), .2, 0, .3)
        if s in (3, 6, 7, 10, 11): M.j('vtrem', m*4, (r+48+(m % 4), r+49+(m % 4)), 4.2, .13, -.4, .5, .3)
    for t in (32, 96, 160): chant(M, 'tbn', t, 48, 2, .42, rev=.4); chant(M, 'cor', t, 48, 2, .34, rev=.4); chant(M, 'tuba', t, 36, 2, .3, rev=.4)
    for t in (48, 112, 176): chant(M, 'tbn', t, 48, 2, .4, SUITE, rev=.4); chant(M, 'violons', t, 72, 2, .2, SUITE, -.3, .5)
    for t in (0, 64, 80, 144): M.pose(t, perc('gong', .6, 9), .5, 0, .6)
    for t in (76, 140): M.pose(t, perc('troul', .9, 4*M.noire), .5, 0, .3)
    M.finir('mere', 2.6, 3800, .17, 1.7)

def ouverture():
    """La séquence d'ouverture (ouverture.gd) : 1 noire = 1 seconde, chaque accent tombe sur une image. Ne boucle pas."""
    M = Morceau(60, 11, 77); vent(M, .12)
    # 0-6 : l'aube, une fusée monte
    M.j('basse', 0, 26, 6, .3, 0, .4, 1.5, .3); M.j('altos', 0, (50, 54, 57), 3.1, .26, .2, .8, 1., .6); M.j('altos', 3, (55, 59, 62), 2.9, .32, .2, .8, .5, .2)
    for t, m, l in ((1, 62, 1), (2, 66, 1), (3, 69, 1.5), (4.5, 74, 1.4)): M.j('violons', t, m, l, .3, -.3, .8, .25, .2); M.j('cor', t, m-12, l, .26, .2, .7, .1, .2)
    M.pose(4, perc('monte', 1., 2, fin=.03), .35, 0, .3)
    # 6-11 : le ciel tombe
    choc(M, 6, 1.3); braam(M, 6, 26, 3, .95, 4); M.pose(6, perc('gong', .6, 6), .6, 0, .6); tonnerre(M, 6.3, .8, s=5); M.j('vtrem', 6, (74, 75, 80), 5, .15, -.4, .7, .6, .4)
    for t in (7.4, 8.3, 9.1, 9.8): choc(M, t, .7, int(t))
    braam(M, 9, 25, 2, .7, 4)
    # 11-16 : la marche des morts
    for k in range(10): M.pose(11+k*.5, perc('gc' if k % 2 == 0 else 'gcm', .75, k=k), .95 if k % 2 == 0 else .5, 0, .5)
    for i, b in (('celli', 36), ('tbn', 36), ('altos', 48)): chant(M, i, 11, b, .6, .42, rev=.5)
    M.pose(13.5, perc('grince', .5, 3), .22, .5, .9)
    # 16-21 : les machines ouvrent les yeux
    for k in range(20): M.j('bspic', 16+k*.25, 24+(k % 8 == 6), .25, .3+.012*k, 0, .2, 0, .08)
    for k, t in enumerate((16.5, 17.5, 18.5)): M.pose(t, perc('enclume', .45, 2.5, k), .5, (-.4, .4, 0)[k], .7); M.pose(t, perc('gcm', .6), .9, 0, .6)
    M.j('vtrem', 17, (73, 74), 2.5, .16, -.3, .6, 2, .1); choc(M, 19.5, 1.3, 2); braam(M, 19.5, 24, 1.8, 1., 5)
    # 21-27 : un seul homme
    chant(M, 'violons', 21.6, 60, .75, .3, SUITE[:7], -.15, .9, .2); M.j('celli', 21.4, (38, 45), 5.2, .24, .2, .7, 1., .8)
    for t in (21.5, 22.5, 23.5, 24.5, 25.5): M.pose(t, perc('gcm', .55), .55, 0, .5); M.pose(t+.28, perc('gcm', .55), .32, 0, .5)
    M.pose(24.6, perc('monte', 1., 2.4, fin=.03), .5, 0, .3); M.pose(25, perc('troul', .9, 2, fin=.05), .7, 0, .3)
    # 27-33 : la guerre
    for k in range(24):
        t = 27+k*.25; r = (26, 26, 29, 25, 26, 28)[k//4]
        M.j('bspic', t, r, .25, .5, 0, .15, 0, .06); M.j('cspic', t, r+12+(0, 7, 8, 7)[k % 4], .25, .45, .25, .15, 0, .06); M.pose(t, perc('geant', .8, 1, k), .85 if k % 4 in (0, 3) else .3, .2*(-1)**k, .25)
        if k % 2 == 0: M.pose(t, perc('enclume', .8, .8, k), .22, .4*(-1)**(k//2), .25)
    for t in (27, 28, 29, 30, 30.5, 31, 31.5, 32, 32.5): choc(M, t, .95, int(t*2))
    for i, b in (('tbn', 48), ('cor', 60), ('tuba', 36)): chant(M, i, 27, b, .5, .42, rev=.35); chant(M, i, 31, b, .25, .45, rev=.35)
    M.j('vtrem', 27, (74, 77), 3, .16, -.4, .4, .3, .1); M.j('vtrem', 30, (77, 81), 3, .2, -.4, .4, .2, .05)
    # 33-34 : plus rien, puis 34 : le titre
    M.pose(33.02, envers(perc('gong', 1., .97, fin=.02)), .5, 0, .1)
    choc(M, 34, 1.6); choc(M, 34.03, 1., 4); braam(M, 34, 26, 5, 1.2, 4); M.pose(34, perc('gong', .55, 8), .8, 0, .7); tonnerre(M, 34.2, .6, s=6)
    M.j('altos', 34, (50, 57, 62), 6.5, .3, .2, .8, .05, 2.); M.j('violons', 34, (69, 74), 6.5, .2, -.3, .8, .3, 2.); chant(M, 'cor', 35.5, 48, .7, .4, rev=.8)
    M.pose(38, perc('gcm', .6), .8, 0, .7); M.j('celli', 34, 38, 7, .35, 0, .6, .05, 2.)
    M.finir('ouverture', 3.2, 3400, .15, 1.5)

if __name__ == '__main__':
    for n in (sys.argv[1:] or ['menu', 'desert', 'nuit', 'hiver', 'boss', 'faucheur', 'histoire', 'cratere', 'mere', 'ouverture']): globals()[n]()
