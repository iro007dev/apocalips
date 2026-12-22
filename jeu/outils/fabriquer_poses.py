#!/usr/bin/env python3
"""Dessine les poses qui manquent au soldat (saut, chute, boule, atterrissage, échelle vue de dos).
   Haut du corps repris des planches CraftPix, membres dessinés dans la même palette.
   Résultat : jeu/images/poses_soldat.png (cases de 128 px)."""
import os, math
from PIL import Image, ImageDraw
RAC = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = RAC + '/ressources_2d/joueur/soldat/Soldier_1/'
NOIR = (0, 0, 0, 255)
SHORT = ((26, 28, 28, 255), (52, 45, 38, 255), (72, 60, 44, 255))   # ombre, base, lumière
BOTTE = ((30, 18, 20, 255), (48, 30, 32, 255), (66, 42, 40, 255))
MANCHE = ((34, 31, 26, 255), (54, 48, 38, 255), (76, 66, 50, 255))
GANT = ((60, 30, 34, 255), (92, 48, 48, 255), (120, 66, 58, 255))
GILET = ((16, 16, 28, 255), (24, 25, 42, 255), (38, 40, 62, 255))
CUIR = ((70, 36, 30, 255), (112, 60, 48, 255), (140, 80, 60, 255))
BOIS = ((104, 66, 42, 255), (176, 120, 78, 255), (214, 156, 104, 255))
CASQUE = ((34, 36, 26, 255), (54, 50, 40, 255), (92, 108, 58, 255))

def ligne(d, a, b, w, c):
    d.line([a, b], fill=c, width=w); r = w/2-.5
    for x, y in (a, b): d.ellipse((x-r, y-r, x+r, y+r), fill=c)
def membre(im, pts, larg, cols):
    """Chaîne de segments avec contour noir, ombre et lumière."""
    d = ImageDraw.Draw(im)
    for (a, b), w in zip(zip(pts, pts[1:]), larg): ligne(d, a, b, w+2, NOIR)
    for (a, b), w, c in zip(zip(pts, pts[1:]), larg, cols):
        ligne(d, a, b, w, c[0]); o = max(1, w//4); ligne(d, (a[0]+o, a[1]-o*.4), (b[0]+o, b[1]-o*.4), max(1, w-2*o), c[1])
        d.line([(a[0]+o+1, a[1]), (b[0]+o+1, b[1])], fill=c[2])
def pied(im, p, angle=0.):
    d = ImageDraw.Draw(im); c, s = math.cos(angle), math.sin(angle)
    f = lambda x, y: (p[0]+x*c-y*s, p[1]+x*s+y*c)
    d.polygon([f(-3, -2), f(3, -2), f(9, 1), f(9, 3), f(-3, 3)], fill=BOTTE[1], outline=NOIR)
def jambe(im, hanche, genou, cheville, angle=0.):
    pied(im, cheville, angle); membre(im, [genou, cheville], [5], [BOTTE]); membre(im, [hanche, genou], [9], [SHORT])
def haut(fichier, i, coupe):
    im = Image.open(SRC+fichier).convert('RGBA').crop((i*128, 0, i*128+128, 128)); im.paste((0, 0, 0, 0), (0, coupe, 128, 128)); return im
def pose(corps, dy, arriere, avant, bras=None, rot=0):
    """Jambe arrière, haut du corps, jambe avant (dy abaisse le tout)."""
    im = Image.new('RGBA', (128, 128))
    if bras: membre(im, bras, [6, 5], [MANCHE, MANCHE]); d = ImageDraw.Draw(im); x, y = bras[-1]; d.ellipse((x-4, y-4, x+4, y+4), fill=GANT[1], outline=NOIR)
    jambe(im, *arriere); c = Image.new('RGBA', (128, 128)); c.paste(corps, (0, dy))
    if rot: c = c.rotate(rot, Image.NEAREST, center=(52, 98+dy))
    im.alpha_composite(c); jambe(im, *avant); return im

def poses():
    run = haut('Run.png', 0, 99); tir = haut('Shot_1.png', 0, 101); P = []
    # 0 impulsion : genoux pliés
    P.append(pose(run, 9, ((49, 108), (57, 114), (46, 124)), ((54, 108), (66, 113), (57, 124))))
    # 1-2 montée : genou devant, jambe arrière tendue
    P.append(pose(run, 0, ((49, 99), (44, 110), (36, 120), .9), ((55, 99), (68, 102), (64, 114), .25), rot=8))
    P.append(pose(run, 0, ((49, 99), (47, 111), (37, 117), 1.1), ((55, 99), (69, 100), (66, 112), .2), rot=5))
    # 3 sommet : jambes groupées
    P.append(pose(run, 0, ((50, 99), (60, 106), (48, 112), .5), ((55, 99), (69, 101), (61, 111), .3)))
    # 4-5 chute : jambes qui cherchent le sol, bras levé
    P.append(pose(run, 0, ((49, 99), (47, 111), (40, 121), .5), ((55, 99), (64, 109), (63, 121), .15), [(52, 80), (42, 74), (35, 64)], rot=6))
    P.append(pose(run, 0, ((49, 99), (45, 110), (39, 121), .4), ((55, 99), (65, 108), (65, 120), .1), [(52, 80), (41, 76), (32, 68)], rot=8))
    # 6-7 atterrissage : accroupi, main au sol
    P.append(pose(run, 17, ((48, 115), (57, 117), (42, 124)), ((55, 115), (69, 114), (62, 124)), rot=-6))
    P.append(pose(run, 9, ((49, 108), (57, 114), (46, 124)), ((54, 108), (66, 113), (57, 124))))
    # 8 boule (salto et roulade), centrée sur (57, 100)
    im = Image.new('RGBA', (128, 128)); c = Image.new('RGBA', (128, 128)); c.paste(run, (0, 8)); c = c.rotate(-38, Image.NEAREST, center=(54, 98))
    jambe(im, (47, 107), (60, 112), (47, 117), .3); im.alpha_composite(c); jambe(im, (49, 106), (65, 107), (55, 116), .4); P.append(im)
    # 9-10 tir en l'air : montée, chute
    P.append(pose(tir, 0, ((49, 100), (44, 111), (36, 119), .9), ((56, 100), (68, 104), (63, 115), .2)))
    P.append(pose(tir, 0, ((49, 100), (47, 112), (41, 122), .4), ((56, 100), (64, 110), (64, 121), .1)))
    # 11 vide, puis 12-19 échelle vue de dos : mains et pieds alternés
    P.append(Image.new('RGBA', (128, 128)))
    for i in range(8): P.append(grimpe(i/8*2*math.pi))
    return P

def grimpe(t):
    im = Image.new('RGBA', (128, 128)); d = ImageDraw.Draw(im); X = 57; s = math.sin(t); bal = round(1.4*s); y0 = -round(abs(math.cos(t))*1.6)
    E = 92-14+y0  # épaules
    for cote, p in ((-1, s), (1, -s)):
        # jambe : genou écarté quand le pied est haut
        hy = 101+y0; ph = 119-6*p; g = (X+cote*(9+3*max(p, 0))+bal, (hy+ph)/2-1-2*max(p, 0)); ch = (X+cote*7, ph)
        d.rounded_rectangle((ch[0]-4, ch[1]-2, ch[0]+4, ch[1]+5), 2, fill=BOTTE[0], outline=NOIR)
        membre(im, [g, ch], [5], [BOTTE]); membre(im, [(X+cote*5+bal, hy), g], [9], [SHORT])
        # bras : main sur le montant
        main = (X+cote*15, 64-8*p); ep = (X+cote*8+bal, E+2); c = (X+cote*(16+1.5*(1-p)), (E+main[1])/2+5+2*(1-p))
        membre(im, [ep, c, main], [7, 6], [MANCHE, MANCHE]); d.ellipse((main[0]-4, main[1]-4, main[0]+4, main[1]+4), fill=GANT[1], outline=NOIR); d.line([(main[0]-1, main[1]-2), (main[0]+2, main[1]-2)], fill=GANT[2])
    b = X+bal
    d.rounded_rectangle((b-9, 96+y0, b+9, 105+y0), 3, fill=SHORT[1], outline=NOIR); d.line([(b, 100+y0), (b, 104+y0)], fill=NOIR)
    d.polygon([(b-10, E), (b-7, E-4), (b+7, E-4), (b+10, E), (b+8, 97+y0), (b-8, 97+y0)], fill=GILET[1], outline=NOIR)
    d.line([(b-8, E+1), (b-7, 95+y0)], fill=GILET[2]); d.rectangle((b-8, E-2, b+8, E+1), fill=MANCHE[1]); d.line([(b-7, E-2), (b+6, E-2)], fill=MANCHE[2])
    d.line([(b, E+4), (b, 94+y0)], fill=GILET[0]); d.line([(b-7, E+10), (b+7, E+10)], fill=GILET[0])
    d.rectangle((b-8, 95+y0, b+8, 97+y0), fill=(84, 34, 42, 255)); d.rounded_rectangle((b+4, 95+y0, b+10, 102+y0), 1, fill=CUIR[1], outline=NOIR); d.line([(b+6, 97+y0), (b+8, 97+y0)], fill=CUIR[2])
    # fusil en bandoulière
    ligne(d, (b-9, 97+y0), (b+11, 60+y0), 5, NOIR); ligne(d, (b-9, 97+y0), (b+3, 75+y0), 3, BOIS[1]); d.line([(b-9, 95+y0), (b+3, 73+y0)], fill=BOIS[2]); d.line([(b+3, 75+y0), (b+11, 60+y0)], fill=(74, 72, 74, 255), width=2)
    # tête : casque vu de dos
    h = b-1; d.rounded_rectangle((h-6, 64+y0, h+6, 75+y0), 3, fill=MANCHE[0], outline=NOIR); d.pieslice((h-7, 59+y0, h+7, 75+y0), 180, 360, fill=CASQUE[1], outline=NOIR); d.rectangle((h-7, 66+y0, h+7, 69+y0), fill=CASQUE[1], outline=NOIR); d.arc((h-6, 60+y0, h+5, 72+y0), 190, 290, fill=CASQUE[2]); d.line([(h-6, 67+y0), (h+6, 67+y0)], fill=CASQUE[0])
    return im

if __name__ == '__main__':
    P = poses(); o = Image.new('RGBA', (128*len(P), 128))
    for i, p in enumerate(P):
        a = p.getchannel('A').point(lambda v: 255 if v > 127 else 0); p.putalpha(a); o.paste(p, (i*128, 0))
    o.save(RAC+'/jeu/images/poses_soldat.png'); print('ok', len(P), 'poses')

def recul():
    """Marche à reculons en visant : buste du tir, jambes de la marche jouées à l'envers (recul_soldat.png)."""
    COUPE = 101; buste = haut('Shot_1.png', 0, COUPE)
    milieu = lambda im, y: (lambda b: (b[0]+b[2])/2)(im.crop((0, y, 128, y+1)).getbbox())
    n = 7; planche = Image.new('RGBA', (128*n, 128))
    for k in range(n):
        i = n-1-k; m = Image.open(SRC+'Walk.png').convert('RGBA').crop((i*128, 0, i*128+128, 128))
        dx = round(milieu(buste, COUPE-1) - milieu(m, COUPE)); m.paste((0, 0, 0, 0), (0, 0, 128, COUPE-1))
        c = Image.new('RGBA', (128, 128)); c.paste(m, (dx, 0)); c.alpha_composite(buste, (0, k % 4 // 2)); planche.paste(c, (k*128, 0))
    planche.save(RAC + '/jeu/images/recul_soldat.png')
recul()
