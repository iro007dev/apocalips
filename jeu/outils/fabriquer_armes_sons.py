#!/usr/bin/env python3
"""Bruits d'armes et d'explosions réalistes, montés à partir de vrais enregistrements CC0 (domaine public).
   Usage : python3 fabriquer_armes_sons.py [dossier des enregistrements]   (défaut : ~/.cache/apocalips-sons)
   Sources, toutes sur opengameart.org :
     lib/      The Free Firearm Sound Library      content/the-free-firearm-sound-library
     shotgun/  Shotgun Reload Sound effects        content/shotgun-reload-sound-effects
     reload/   Gun reload sounds                   content/gun-reload-sounds
     dyna/     Dynamite sound effect               node/94062"""
import os, subprocess, sys, wave
import numpy as np
SRC = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser('~/.cache/apocalips-sons')
SON = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/sons/'; F = 44100; R = np.random.default_rng(12)
def lire(f, vitesse=1.):
    f = f'{SRC}/{f}'; p = subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-ac', '1', '-ar', str(int(F/vitesse)), '-f', 'f32le', '-'], capture_output=True, check=True)
    y = np.frombuffer(p.stdout, np.float32).astype(float); assert len(y), f; return y
A = lambda n: f'lib/Prepared SFX Library/{n}.wav'
def coup(y, vers, duree, avant=.004):
    """Découpe un coup de feu : cherche la vraie crête près de « vers » et part juste avant."""
    i = int((vers-.06)*F); z = np.abs(y[max(i, 0):i+int(.16*F)]); k = max(i, 0)+int(np.argmax(z > z.max()*.25))
    k = max(0, k-int(avant*F)); z = y[k:k+int(duree*F)].copy(); z[:60] *= np.linspace(0, 1, 60); return z/np.abs(z).max()
def filtre(y, bas=0, haut=20000):
    f = np.fft.rfftfreq(len(y), 1/F); return np.fft.irfft(np.fft.rfft(y)/(1+(f/haut)**4)*(1/(1+(bas/np.maximum(f, 1))**4) if bas else 1), len(y))
def baisse(y, tau): return y*np.exp(-np.arange(len(y))/F/tau)
def mix(*p):
    z = np.zeros(max(int(F*o)+len(y) for o, y, v in p))
    for o, y, v in p: i = int(F*o); z[i:i+len(y)] += y*v
    return z
def grave(f0, f1, s, tau): t = np.arange(int(F*s))/F; f = f1+(f0-f1)*np.exp(-t*14); return np.sin(2*np.pi*np.cumsum(f)/F)*np.exp(-t/tau)*np.minimum(1, t*400)
def bruit(s): return R.standard_normal(int(F*s))/3
def force(y): n = int(.05*F); return np.sqrt(np.convolve(y**2, np.ones(n)/n, 'same').max()) if len(y) > n else np.sqrt((y**2).mean())
def ecrire(nom, y, niveau, chaleur=1.6):
    """Compression douce (le poids d'un tir), puis volume réglé sur la force ressentie, pas sur la crête."""
    y = y/np.abs(y).max(); y = np.tanh(y*chaleur)/np.tanh(chaleur); y = filtre(y, 28, 17000); k = min(len(y)//3, int(.12*F)); y[-k:] *= np.linspace(1, 0, k)**2
    y *= niveau/force(y); m = np.abs(y).max(); y = np.tanh(y/.92)*.92 if m > .92 else y
    with wave.open(SON+nom+'.wav', 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(F); w.writeframes((np.clip(y, -1, 1)*32767).astype('<i2').tobytes())
    print(f'{nom:14s} {len(y)/F:.2f} s  crête {np.abs(y).max():.2f}  force {force(y):.2f}')

# Fusil d'assaut : 4 coups d'AK-47 pris de près + l'écho du même fusil pris de loin
pres, loin = lire(A('AK-47/C_28P')), lire(A('AK-47/C_31P'))
for i, t in enumerate((.61, 3.25, 6.02, 9.15)):
    echo = filtre(coup(loin, .33, .5), 90, 5200); ecrire(f'tir_{i+1}', mix((0, coup(pres, t, .3), 1), (0, grave(130, 52, .16, .045), .5), (.012, baisse(echo, .13), .42)), .2, 1.1)
# Fusil à pompe : Mossberg et Nova, puis la pompe qu'on actionne
rack = lire('shotgun/ShotgunSounds/Rack.mp3'); rack = rack/np.abs(rack).max(); nr = np.argmax(np.abs(rack) > .08); rack = rack[max(0, nr-200):][:int(.42*F)]
m, n, l = lire(A('Mossberg/N_30P')), lire(A('Nova/O_21P')), lire(A('Mossberg/N_26P'))
for i, (y, t) in enumerate(((m, 1.7), (n, .43), (m, 4.96))):
    ecrire(f'pompe_{i+1}', mix((0, coup(y, t, .4), 1), (0, grave(105, 38, .32, .09), .75), (.015, baisse(filtre(coup(l, .78, .9), 60, 4200), .26), .5), (.24, rack, .2)), .29, 1.2)
# Robots : PPSh étouffé, avec une décharge électrique pour les reconnaître à l'oreille
p = lire(A('PPSh/P_30P'))
for i, t in enumerate((.97, 4.39, 8.24)):
    x = np.arange(int(F*.2))/F; zap = np.sin(2*np.pi*np.cumsum(220+1500*np.exp(-x*26))/F)*np.exp(-x*20)
    ecrire(f'tir_robot_{i+1}', mix((0, filtre(coup(p, t, .3), 120, 5000), 1), (0, zap, .38)), .12, 1.8)
# Explosions : détonation, souffle grave de la dynamite, coup de canon ralenti, gravats qui retombent
dy = lire('dyna/dynamite.wav'); h = F//50; e = np.array([np.abs(dy[k:k+h]).max() for k in range(0, len(dy)-h, h)]); k = max(0, int(np.argmax(e > e.max()*.3))*h-300); souffle = dy[k:k+int(2.2*F)]; souffle = souffle/np.abs(souffle).max()
def gravats(s, nb):
    z = np.zeros(int(F*s))
    for _ in range(nb):
        d = R.uniform(.006, .035); g = filtre(bruit(d), R.uniform(250, 900), R.uniform(1500, 6500))*np.exp(-np.arange(int(F*d))/F/(d/4)); i = int(F*(.18+R.beta(1.4, 2.6)*(s-.25))); g = g[:len(z)-i]; z[i:i+len(g)] += g*R.uniform(.2, 1)
    return z/np.abs(z).max()
for i, (nom, t, v) in enumerate((('Mossberg/N_26P', .78, .42), ('Nova/O_17P', .69, .38), ('Tikka/W_24P', .75, .46))):
    gros = coup(lire(A(nom), v), t/v, 1.7); b = filtre(bruit(1.8), 40, 1100); x = np.arange(len(b))/F; roule = b*np.exp(-x/.38)*np.minimum(1, x*60)
    ecrire(f'explosion_{i+1}', mix((0, coup(m, 1.7, .2), .55), (0, gros, 1), (0, souffle, .55), (0, grave(92, 27, 1.1, .3), .8), (.01, roule/np.abs(roule).max(), .5), (0, gravats(1.9, 70), .13)), .4, 1.4)
# Mécanique : chargeur, percuteur à vide, goupille + lancer, rebond de la grenade
ch = lire('reload/assault.wav'); ch = ch/np.abs(ch).max(); ecrire('recharge', mix((0, ch[int(.22*F):int(.56*F)], .8), (.44, ch[int(.98*F):int(1.5*F)], 1)), .13, 1.2)
cl = lire('reload/cock.wav'); cl = cl/np.abs(cl).max(); ecrire('vide', filtre(cl[int(.04*F):int(.13*F)], 500, 9000), .06, 1.)
x = np.arange(int(F*.24))/F; vent = filtre(bruit(.24), 350, 2200)*np.sin(np.pi*x/.24)**2
ecrire('grenade', mix((0, filtre(cl[int(.2*F):int(.3*F)], 1200, 12000), .7), (.06, vent/np.abs(vent).max(), .6)), .09, 1.1)
def metal(fs, s, tau): x = np.arange(int(F*s))/F; return sum(np.sin(2*np.pi*f*x+i)*np.exp(-x/(tau/(1+i*.5)))/(1+i*.6) for i, f in enumerate(fs))
ecrire('rebond', mix((0, metal((1130, 1870, 2960, 4210), .16, .03), .6), (0, baisse(filtre(bruit(.08), 200, 3000), .012), 1)), .06, 1.2)
# Balles qui touchent : chair (sourd) ou tôle (claquement et tintement)
for i in (1, 2, 3):
    k = 1+.12*(i-2); ecrire(f'impact_{i}', mix((0, baisse(filtre(bruit(.12), 90, 900*k), .022), 1), (0, grave(150*k, 60, .1, .03), .3), (.002, baisse(filtre(bruit(.06), 1200, 5000), .007), .35)), .1, 1.6)
    ecrire(f'impact_metal_{i}', mix((0, baisse(filtre(bruit(.07), 900, 9000), .007), 1), (0, metal((740*k, 1690*k, 2870*k, 4630*k), .28, .05), .32)), .085, 1.3)
