#!/usr/bin/env python3
"""Fabrique l'atlas de tuiles, les boutons tactiles, l'icône et les sons du jeu.
   Tout le son est synthétisé ici (aucun fichier externe). Usage : python3 fabriquer_images_sons.py"""
import os, subprocess, wave
import numpy as np
from PIL import Image, ImageDraw, ImageFont
J = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); R = os.path.dirname(J) + '/ressources_2d/'
IMG, SON = J + '/images/', J + '/sons/'

# --- Atlas de tuiles 64x64 (même disposition pour les deux décors) ---
NOMS = ['Ground 02','Ground 04','Ground 08','Ground 06','Ground 09','Ground 13','Ground 05','Ground 07',
        'Ground 10','Ground 11','Ground 12','Brick 01','Brick 02','Stone','Ladder','Spike']
for sortie, d, pre in [('atlas_titans','terrains_titans','Ancient_Titan_Remains'),('atlas_execution','terrains_execution','Execution_Grounds')]:
    a = Image.new('RGBA', (512, 128))
    for i, n in enumerate(NOMS):
        t = Image.open(f'{R}decors/{d}/Platfromer/{pre}_2D_Platformer_Tileset_Platformer - {n}.png').convert('RGBA')
        x, y = i % 8 * 64, i // 8 * 64
        if n == 'Spike':
            t = t.crop(t.getbbox()).resize((64, 34), Image.LANCZOS); a.paste(t, (x, y + 30))
        else:
            a.paste(t.resize((64, 64), Image.LANCZOS), (x, y))
    a.save(IMG + sortie + '.png')

# --- Boutons tactiles (dessinés en 4x puis réduits) ---
def bouton(nom, dessin, couleur=(214, 160, 52), r=70):
    for etat, alpha in (('', 95), ('_appui', 190)):
        k = 4; T = r * 2 * k
        im = Image.new('RGBA', (T, T)); d = ImageDraw.Draw(im)
        d.ellipse((6*k, 6*k, T-6*k, T-6*k), fill=(18, 16, 14, alpha), outline=couleur + (235,), width=4*k)
        dessin(d, T/2, k*r/70); im.resize((r*2, r*2), Image.LANCZOS).save(f'{IMG}tactile_{nom}{etat}.png')
B = (255, 244, 220, 240)
def fleche(dx, dy):
    def f(d, c, k):
        p = [(30, 0), (-18, -30), (-18, 30)]
        d.polygon([(c + (x*dx - y*dy)*k, c + (x*dy + y*dx)*k) for x, y in p], fill=B)
    return f
def saut(d, c, k):
    for o in (-16, 14): d.line([(c-26*k, c+(o+14)*k), (c, c+(o-12)*k), (c+26*k, c+(o+14)*k)], fill=B, width=int(11*k), joint='curve')
def tir(d, c, k):
    d.ellipse((c-24*k, c-24*k, c+24*k, c+24*k), outline=B, width=int(6*k))
    for x, y in ((1,0),(-1,0),(0,1),(0,-1)): d.line([(c+x*14*k, c+y*14*k), (c+x*36*k, c+y*36*k)], fill=B, width=int(6*k))
    d.ellipse((c-5*k, c-5*k, c+5*k, c+5*k), fill=B)
def grenade(d, c, k):
    d.ellipse((c-20*k, c-14*k, c+20*k, c+30*k), fill=B); d.rectangle((c-8*k, c-26*k, c+8*k, c-12*k), fill=B)
    d.line([(c+6*k, c-26*k), (c+24*k, c-18*k), (c+26*k, c-2*k)], fill=B, width=int(5*k))
def pause(d, c, k):
    for x in (-14, 14): d.rectangle((c+(x-7)*k, c-24*k, c+(x+7)*k, c+24*k), fill=B)
def lame(d, c, k):
    d.polygon([(c-30*k, c+30*k), (c-22*k, c+14*k), (c+18*k, c-26*k), (c+32*k, c-32*k), (c+26*k, c-18*k), (c-14*k, c+22*k)], fill=B); d.line([(c-26*k, c+4*k), (c-4*k, c+26*k)], fill=B, width=int(7*k))
def esquive(d, c, k):
    d.ellipse((c+4*k, c-14*k, c+32*k, c+14*k), fill=B)
    for y, l in ((-14, 22), (0, 34), (14, 22)): d.line([(c-l*k, c+y*k), (c-4*k, c+y*k)], fill=B, width=int(7*k))
def armes(d, c, k):
    for s in (1, -1): d.arc((c-28*k, c-28*k, c+28*k, c+28*k), 20 if s > 0 else 200, 150 if s > 0 else 330, fill=B, width=int(8*k)); d.polygon([(c+s*(x)*k, c+s*(y)*k) for x, y in ((38, 0), (14, 4), (30, 24))], fill=B)
def flamme(d, c, k):
    d.polygon([(c+x*k, c+y*k) for x, y in ((0, -38), (10, -18), (20, -24), (28, 6), (20, 28), (0, 36), (-20, 28), (-28, 6), (-14, -8), (-10, -22))], fill=B); d.polygon([(c+x*k, c+y*k) for x, y in ((0, 0), (10, 16), (6, 30), (-6, 30), (-10, 16))], fill=(255, 110, 40, 255))
bouton('gauche', fleche(-1, 0)); bouton('droite', fleche(1, 0)); bouton('haut', fleche(0, -1), r=46); bouton('bas', fleche(0, 1), r=46)
bouton('saut', saut, (96, 190, 120), 74); bouton('tir', tir, (214, 84, 60), 74); bouton('grenade', grenade, r=52); bouton('frappe', lame, (222, 214, 196), 56); bouton('esquive', esquive, (110, 190, 220), 56); bouton('arme', armes, r=42); bouton('fureur', flamme, (255, 110, 40), 56); bouton('pause', pause, r=36)

# --- Icône ---
def icone(T, fond=True, zoom=1.0):
    im = Image.new('RGBA', (T, T))
    f = Image.new('RGBA', (960, 360))
    for k in range(4): f.alpha_composite(Image.open(f'{IMG}apo/fond_ruines_{k}.png').convert('RGBA'))
    f = f.crop((450, 40, 730, 320)).resize((T, T), Image.NEAREST)
    if fond: im = f
    if zoom < .1: return im
    e = Image.open(IMG + 'apo/plaque_identite.png').convert('RGBA')
    n = int(T*.46*zoom); e = e.crop(e.getbbox()); e = e.resize((n, int(n*e.height/e.width)), Image.NEAREST); im.alpha_composite(e, (int(T/2 + T*.0*zoom), int(T/2 - T*.40*zoom)))
    s = Image.open(R + 'joueur/soldat/Soldier_1/Shot_1.png').convert('RGBA').crop((0, 0, 128, 128)); s = s.crop(s.getbbox())
    h = int(T*.74*zoom); s = s.resize((int(s.width*h/s.height), h), Image.NEAREST); im.alpha_composite(s, (int(T/2 - T*.36*zoom), int(T/2 - T*.27*zoom)))
    return im
icone(192).save(IMG + 'icone.png'); icone(432, False, .62).save(IMG + 'icone_avant.png'); icone(432, True, 0.001).save(IMG + 'icone_fond.png')

# --- Écran de démarrage (à la place du logo Godot) ---
def demarrage():
    im = Image.new('RGBA', (1152, 648)); d = ImageDraw.Draw(im); I = J + '/interface/'
    d.text((576, 300), 'APOCALIPS', font=ImageFont.truetype(I + 'RubikDistressed-Regular.ttf', 150), fill=(245, 168, 66), anchor='mm')
    d.text((576, 392), 'LE DERNIER SOLDAT', font=ImageFont.truetype(I + 'BlackOpsOne-Regular.ttf', 30), fill=(232, 214, 180), anchor='mm')
    im.save(IMG + 'demarrage.png')
demarrage()

# --- Sons ---
F = 22050; rng = np.random.default_rng(7)
def t(s): return np.arange(int(F*s))/F
def glisse(a, b, s, forme='carre', d=6.):
    x = t(s); f = np.geomspace(a, b, len(x)); ph = np.cumsum(f)/F
    y = np.sign(np.sin(2*np.pi*ph))*.6 if forme == 'carre' else np.sin(2*np.pi*ph) if forme == 'sin' else 2*np.abs(2*(ph % 1)-1)-1
    return y*np.exp(-x*d)
def bruit(s, d=10., lisse=1):
    x = t(s); y = rng.uniform(-1, 1, len(x))
    if lisse > 1: y = np.convolve(y, np.ones(lisse)/lisse, 'same')*lisse**.5
    return y*np.exp(-x*d)
def mix(*p):
    n = max(int(F*o)+len(y) for o, y, v in p); z = np.zeros(n)
    for o, y, v in p: i = int(F*o); z[i:i+len(y)] += y*v
    return z
def ecrire(nom, y, vol=.7):
    y = y/max(1e-6, np.abs(y).max())*vol; k = min(len(y)//4, 200); y[-k:] *= np.linspace(1, 0, k)
    with wave.open(SON + nom + '.wav', 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(F); w.writeframes((y*32767).astype('<i2').tobytes())
notes = lambda l, p, s=.18, forme='tri', d=9.: mix(*[(i*p, glisse(f, f, s, forme, d), 1) for i, f in enumerate(l)])
ecrire('saut', glisse(260, 620, .16, 'tri', 9), .45); ecrire('double_saut', glisse(420, 980, .16, 'tri', 9), .45)
ecrire('tir', mix((0, bruit(.13, 38, 2), 1), (0, glisse(520, 90, .1, 'carre', 28), .6)), .5)
ecrire('tir_robot', glisse(1500, 260, .2, 'tri', 13), .45)
ecrire('impact', mix((0, bruit(.07, 50, 3), 1), (0, glisse(300, 120, .06, 'carre', 30), .4)), .4)
ecrire('explosion', mix((0, bruit(.8, 5.5, 14), 1), (0, glisse(130, 32, .6, 'sin', 5), 1.1)), .9)
ecrire('piece', notes([988, 1319], .06, .2), .4); ecrire('etoile', notes([659, 784, 988, 1319, 1568], .07, .35, 'tri', 6), .55)
ecrire('coeur', notes([523, 659, 784], .08, .25), .5); ecrire('cle', notes([784, 1175, 988, 1568], .09, .3), .55)
ecrire('blesse', mix((0, glisse(420, 130, .25, 'carre', 9), 1), (0, bruit(.1, 30, 3), .5)), .5)
ecrire('mort', glisse(440, 60, .8, 'carre', 3), .5); ecrire('zombie', mix((0, glisse(150, 62, .4, 'carre', 5), .7), (0, bruit(.35, 8, 18), .7)), .45)
ecrire('casse', mix((0, bruit(.25, 16, 5), 1), (.05, bruit(.2, 20, 8), .8)), .55); ecrire('clic', glisse(700, 900, .06, 'tri', 30), .35)
ecrire('feu', mix((0, bruit(.5, 6, 20), 1), (0, notes([392, 587, 784], .09, .35), .6)), .5)
ecrire('grenade', glisse(300, 700, .12, 'tri', 14), .35); ecrire('refus', notes([220, 165], .11, .16, 'carre', 9), .35)
ecrire('victoire', notes([523, 659, 784, 1047, 784, 1047, 1319], .13, .5, 'tri', 4), .6)
ecrire('defaite', notes([392, 349, 311, 262], .22, .6, 'tri', 3.5), .55)

ecrire('pompe', mix((0, bruit(.34, 13, 6), 1), (0, glisse(190, 45, .28, 'sin', 12), 1.2), (.3, bruit(.05, 60, 2), .3), (.4, bruit(.05, 60, 3), .35)), .8)
ecrire('plasma', mix((0, glisse(1700, 180, .4, 'tri', 7), 1), (0, glisse(850, 70, .4, 'carre', 9), .4), (0, bruit(.1, 30, 4), .4)), .55)
ecrire('coup', mix((0, bruit(.16, 20, 7)*np.sin(np.linspace(0, np.pi, int(F*.16))), 1), (.03, glisse(900, 260, .1, 'tri', 22), .25)), .5)
ecrire('parade', mix(*[(0, glisse(f, f, .35, 'sin', 12+i*3), 1/(i+1)) for i, f in enumerate((1240, 2110, 3370, 4480))], (0, bruit(.03, 90), .8)), .5)
ecrire('esquive', bruit(.24, 6, 9)*np.sin(np.linspace(0, np.pi, int(F*.24))), .4)
ecrire('recharge', mix((0, bruit(.05, 60, 3), .7), (.22, bruit(.06, 50, 5), .8), (.62, bruit(.05, 60, 2), .8), (.72, mix((0, bruit(.07, 45, 3), 1), (0, glisse(420, 260, .06, 'carre', 40), .5)), 1)), .45)
ecrire('vide', glisse(1500, 1100, .04, 'carre', 60), .25)
ecrire('fureur', mix((0, glisse(70, 340, .7, 'carre', 2), .8), (0, bruit(.8, 4, 14), .9), (.1, glisse(180, 60, .8, 'sin', 3), 1.2)), .8)
ecrire('texte', glisse(620, 560, .018, 'tri', 60), .12)
ecrire('radio', mix((0, bruit(.45, 3, 2), .5), (.05, glisse(1250, 1250, .07, 'sin', 4), .6), (.2, glisse(980, 980, .07, 'sin', 4), .6)), .3)
ecrire('gameover', mix((0, glisse(98, 40, 2.2, 'sin', 1.3), 1.2), (0, bruit(1.6, 3, 20), .7), (.05, glisse(220, 208, 2., 'tri', 1.6), .35), (.05, glisse(262, 247, 2., 'tri', 1.6), .3)), .85)
# Les musiques sont composées par fabriquer_musique.py
print('ok')
