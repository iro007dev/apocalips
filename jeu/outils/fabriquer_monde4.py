#!/usr/bin/env python3
"""Dessine le monde 4 (le Cratère) : la mer de cendres, l'intérieur de l'Aurore, la salle des dormeurs,
   le passager infecté, la tourelle, MÈRE, les journaux.   Usage : python3 fabriquer_monde4.py [decors] [persos]"""
import math, os, random, sys
import numpy as np
from PIL import Image, ImageDraw
ici = os.path.dirname(os.path.abspath(__file__)); IMG = os.path.dirname(ici)+'/images/'; R = os.path.dirname(os.path.dirname(ici))+'/ressources_2d/'
code = open(ici+'/fabriquer_apocalypse.py').read().split("\nfor i, (nom, t) in enumerate(T.items()):")[0].replace('os.path.abspath(__file__)', repr(ici+'/fabriquer_apocalypse.py'))
exec(compile(code, 'apocalypse', 'exec'))
N4 = {
 'cendres': dict(ciel=['241f22','3b3133','56473f','7a6452','a3876a','c8ab84','e8d3aa'], soleil='fff0cf', loin='7f6c5f', moyen='4e4341', pres='272124', lueur='ff8a3d',
   beton=['2a2627','3a3433','4d4542','625852','7c7067','9b8d80'], bord='ddd2c0', terre=['1a1617','251f20','30292a','3d3534','4d4340'], marque='c2622e', brique=['4c2119','6b2f20','8a4029']),
 'vaisseau': dict(ciel=['080c12','0d141d','131d29','1a2737','233446','2f4459','3d566d'], soleil='bfefff', loin='1c2a3a', moyen='111b27', pres='070c13', lueur='ffb34a',
   beton=['141b25','1e2733','2a3542','384656','4c5c6e','66798c'], bord='a9bccb', terre=['0b1018','111823','18212e','202b3a','2b384a'], marque='e08a2c', brique=['232c3a','303b4b','3f4c5e']),
 'coeur': dict(ciel=['0a0716','120c24','1b1335','271c49','362860','4a387b','634f98'], soleil='d9f8ff', loin='241b44', moyen='17112f', pres='0a0718', lueur='6ff0ff',
   beton=['171428','221d38','302a4c','413a63','574f7e','746b9e'], bord='b9c4f0', terre=['0d0a18','141024','1c1732','262042','342c56'], marque='4fd6e8', brique=['2a2346','382f5a','483d70']),
}
for t in N4.values():
    for k, v in t.items(): t[k] = [hx(c) for c in v] if isinstance(v, list) else hx(v)

# ===================== LA MER DE CENDRES =====================
def cargo(d, x, y, l, h, c, f, pench=0., cont=True, rnd=random):
    """Porte-conteneurs échoué, un peu couché."""
    p = lambda u, v: (x+u*math.cos(pench)+v*math.sin(pench), y+u*math.sin(pench)-v*math.cos(pench)); P = lambda *q: [p(*a) for a in q]
    d.polygon(P((0, h*.62), (l*.05, 0), (l*.9, 0), (l, h*.72), (l*.93, h*.6), (l*.1, h*.55)), fill=c)
    d.line(P((l*.03, h*.28), (l*.93, h*.3)), fill=f, width=2)
    d.polygon(P((l*.06, h*.5), (l*.06, h*1.45), (l*.1, h*1.5), (l*.2, h*1.5), (l*.22, h*.5)), fill=c)  # château
    for v in (1.35, 1.18, 1.0, .84): d.line(P((l*.08, h*v), (l*.2, h*v)), fill=f, width=2)
    d.line(P((l*.14, h*1.5), (l*.14, h*1.95)), fill=c, width=2); d.line(P((l*.1, h*1.75), (l*.18, h*1.75)), fill=c)
    if cont:
        u = l*.27
        while u < l*.86:
            for e in range(rnd.randint(0, 3)):
                a, b = h*.56+e*h*.2, h*.56+(e+1)*h*.2-1; d.polygon(P((u, a), (u, b), (u+l*.075, b), (u+l*.075, a)), fill=c if (e+int(u)) % 2 else f)
            u += l*.082
def cendres():
    nom, t, rnd = 'cendres', N4['cendres'], random.Random(7); ciel(nom, t, np.random.default_rng(23))
    c, f = t['loin'], mel(t['loin'], t['ciel'][-2], .3)
    def loin(d):  # l'Aurore plantée dans l'horizon, et sa fumée
        d.rectangle((W, H-64, 2*W, H), fill=c)
        p = lambda u, v, a=-.42: (W+250+u*math.cos(a)-v*math.sin(a), H-52+u*math.sin(a)+v*math.cos(a))
        d.polygon([p(0, -26), p(40, -38), p(230, -40), p(296, -22), p(318, 0), p(296, 20), p(230, 34), p(0, 30)], fill=c)
        for u in range(30, 280, 22): d.line([p(u, -34), p(u, 28)], fill=f)
        for u, s in ((60, -1), (60, 1)): d.polygon([p(u, 30*s), p(u-46, 78*s), p(u-10, 76*s), p(u+70, 32*s)], fill=c)
        for u in range(60, 270, 12): d.rectangle((*p(u, -8), *(q+2 for q in p(u, -8))), fill=mel(f, t['lueur'], .5 if rnd.random() < .3 else 0))
        for k in range(26): q = 10+k*2.1; x, y = W+560+k*7+rnd.randint(-6, 6), 190-k*7; d.ellipse((x-q, y-q*.7, x+q, y+q*.7), fill=mel(c, t['ciel'][-2], .25+.02*k))
        for x, l, h in ((W+20, 170, 40), (W+700, 210, 46)): cargo(d, x, H-50, l, h, c, f, rnd=rnd)
        for x in (W+640, W+930): grue(d, x, H-60, 150, c, f)
    def grue(d, x, y, h, c, f):  # portique de port
        for a in (0, 34): d.line([(x+a, y), (x+a, y-h)], fill=c, width=3); d.line([(x, y-h*.5), (x+34, y-h*.5)], fill=c, width=2); d.line([(x, y), (x+34, y-h*.5)], fill=c); d.line([(x+34, y), (x, y-h*.5)], fill=c)
        d.line([(x-70, y-h*.82), (x+66, y-h*.82)], fill=c, width=4); d.line([(x+10, y-h*1.1), (x-70, y-h*.82)], fill=c); d.line([(x+10, y-h*1.1), (x+66, y-h*.82)], fill=c); d.line([(x-44, y-h*.8), (x-44, y-h*.35)], fill=c); d.rectangle((x-52, y-h*.35, x-36, y-h*.3), fill=c)
    voile(boucle(loin), t['ciel'][-2], 200, .7).save(f'{OUT}fond_{nom}_1.png')
    c, f = t['moyen'], mel(t['moyen'], t['loin'], .5)
    def moyen(d):
        cargo(d, W+60, H-28, 330, 78, c, f, .05, rnd=rnd); cargo(d, W+560, H-24, 380, 92, c, f, -.07, rnd=rnd); grue(d, W+470, H-20, 220, c, f)
        for x in range(W, 2*W, 6): d.line([(x, H-26+3*math.sin(x*.05)), (x, H)], fill=c, width=6)
    voile(boucle(moyen), t['loin'], 200, .65).save(f'{OUT}fond_{nom}_2.png')
    c, f = t['pres'], mel(t['pres'], t['moyen'], .7)
    def pres(d):
        for x0, piles in ((W+20, (2, 3, 1)), (W+420, (1, 2)), (W+720, (3, 2, 2, 1))):  # conteneurs empilés
            for i, n in enumerate(piles):
                for e in range(n):
                    a, b = x0+i*58+(e*5 if i % 2 else 0), H-30-e*27; d.rectangle((a, b-26, a+55, b), fill=c); d.line([(a, b-26), (a+55, b-26)], fill=f)
                    for k in range(5, 55, 7): d.line([(a+k, b-22), (a+k, b-4)], fill=f)
        d.line([(W+300, H), (W+318, 214)], fill=c, width=5); d.line([(W+318, 214), (W+394, 240)], fill=c, width=4); d.line([(W+384, 237), (W+380, 300)], fill=c)  # bossoir
        d.arc((W+366, 296, W+394, 324), 20, 200, fill=c, width=4)
        for x in range(W, 2*W, 4): h = 24+7*math.sin(x*2*math.pi/W*5)+4*math.sin(x*2*math.pi/W*11+1); d.line([(x, H-h), (x, H)], fill=c, width=4)
        for x in range(W+20, 2*W, 74): h = rnd.randint(8, 22); d.line([(x, H-24), (x+rnd.randint(-6, 6), H-30-h)], fill=c, width=2)
    voile(boucle(pres), t['moyen'], 250, .3).save(f'{OUT}fond_{nom}_3.png')
    tuiles(nom, t, 71)
    a = np.array(Image.open(f'{OUT}atlas_{nom}.png')); rng = np.random.default_rng(4)  # cendre posée sur les bords
    for i in (0, 1, 2, 8, 9, 10, 16, 17, 18, 19):
        x0, y0 = i % 8*64, i//8*64; dep = 4 if i in (8, 9, 10) else 0
        for x in range(64):
            k = int(3+2.2*math.sin(x*.4+i)+rng.integers(0, 3)); m = a[y0+dep:y0+dep+k, x0+x, 3] > 0; a[y0+dep:y0+dep+k, x0+x, :3][m] = mel(t['bord'], t['beton'][5], .25+.5*rng.random())
    Image.fromarray(a, 'RGBA').save(f'{OUT}atlas_{nom}.png')

# ===================== L'INTÉRIEUR DE L'AURORE =====================
def panneaux(im, t, x0, y0, l, h, rnd, clair=0., vis=True):
    """Plaque de coque avec arêtes éclairées, rainures et vis."""
    d = ImageDraw.Draw(im); B = t['beton']; c = mel(B[rnd.choice((1, 2, 2))], B[3], clair); d.rectangle((x0, y0, x0+l-1, y0+h-1), fill=c); d.line([(x0, y0), (x0+l-1, y0)], fill=mel(c, t['bord'], .28)); d.line([(x0, y0), (x0, y0+h-1)], fill=mel(c, t['bord'], .16))
    d.line([(x0, y0+h-1), (x0+l-1, y0+h-1)], fill=mel(c, (0, 0, 0), .6)); d.line([(x0+l-1, y0), (x0+l-1, y0+h-1)], fill=mel(c, (0, 0, 0), .5))
    if vis and l > 14 and h > 14:
        for a, b in ((3, 3), (l-5, 3), (3, h-5), (l-5, h-5)): d.rectangle((x0+a, y0+b, x0+a+1, y0+b+1), fill=mel(c, (0, 0, 0), .55))
    r = rnd.random()
    if r < .22 and l > 24 and h > 18:
        for k in range(4): d.line([(x0+8, y0+7+k*3), (x0+l-9, y0+7+k*3)], fill=mel(c, (0, 0, 0), .55))
    elif r < .32 and h > 18: d.rectangle((x0+6, y0+h//2, x0+9, y0+h//2+1), fill=t['lueur'])
def usure(im, seed, t, force=.35):
    a = np.array(im).astype(float); h, w = a.shape[:2]; n = bruit(w, h, 32, np.random.default_rng(seed), 4); m = np.clip((n-.55)*4, 0, 1)*force; a[..., :3] = a[..., :3]*(1-m[..., None])+np.array(mel(t['terre'][0], (70, 40, 24), .4))*m[..., None]; return Image.fromarray(a.astype(np.uint8), 'RGBA')
def dormeur(d, x, y, l, h, t, allume=True, vide=False):
    """Caisson de sommeil avec une silhouette."""
    C = t['beton']; v = mel(t['terre'][1], t['lueur'], .34 if allume else .06); d.rounded_rectangle((x, y, x+l, y+h), 7, fill=C[3], outline=mel(C[0], (0, 0, 0), .4)); d.rounded_rectangle((x+4, y+6, x+l-4, y+h-12), 6, fill=v)
    if not vide:
        s = mel(v, (0, 0, 0), .55); cx = x+l//2; q = l*.13; d.ellipse((cx-q, y+h*.17, cx+q, y+h*.17+2.3*q), fill=s); d.rounded_rectangle((cx-l*.22, y+h*.37, cx+l*.22, y+h*.68), 4, fill=s); d.rectangle((cx-l*.16, y+h*.62, cx+l*.16, y+h-13), fill=s)
    d.line([(x+7, y+10), (x+7, y+h-18)], fill=mel(v, (255, 255, 255), .4 if allume else .1)); d.rectangle((x+5, y+h-8, x+l-5, y+h-6), fill=t['lueur'] if allume else (150, 40, 36))
def interieur(nom, seed):
    t, rnd = N4[nom], random.Random(seed); coeur = nom == 'coeur'; C = t['ciel']; noir = mel(C[0], (0, 0, 0), .5)
    im = Image.new('RGBA', (W, H), C[1]+(255,)); d = ImageDraw.Draw(im)  # 0 : la paroi du fond
    g = tramer(np.clip(.75-np.abs(np.linspace(0, 1, H)[:, None]-.42)*1.3+(bruit(W, H, 120, np.random.default_rng(seed), 3)-.5)*.4, 0, 1), C[:5]); im.paste(rgba(g)); d = ImageDraw.Draw(im)
    for x in range(0, W, 80):
        d.rectangle((x, 0, x+7, H), fill=C[1]); d.line([(x+8, 0), (x+8, H)], fill=C[4])
        for y in range(18, H, 60): d.line([(x+9, y), (x+79, y)], fill=C[1]); d.line([(x+9, y+1), (x+79, y+1)], fill=C[3])
        if (x//80) % 3 == 1 and not coeur:  # hublot : le ciel de cendres dehors
            d.rounded_rectangle((x+20, 90, x+68, 150), 12, fill=noir); d.rounded_rectangle((x+23, 93, x+65, 147), 10, fill=mel((200, 150, 100), C[3], .45) if not coeur else mel(t['lueur'], C[2], .6)); d.line([(x+30, 98), (x+46, 142)], fill=mel((255, 230, 190), C[3], .5))
        if (x//80) % 3 == 0: d.rectangle((x+16, 40, x+72, 43), fill=t['lueur']); d.rectangle((x+16, 44, x+72, 60), fill=mel(C[3], t['lueur'], .12))
    im.save(f'{OUT}fond_{nom}_0.png')
    c, f = t['loin'], mel(t['loin'], C[5], .55)
    def loin(d):  # 1 : arches, ou murs entiers de dormeurs
        if coeur:
            for x in range(W, 2*W, 48):
                for r in range(4):
                    if rnd.random() < .92: dormeur(d, x+7, 34+r*76, 32, 66, t, rnd.random() < .82, rnd.random() < .1)
            for r in range(5): d.rectangle((W, 26+r*76, 2*W, 31+r*76), fill=c); d.line([(W, 26+r*76), (2*W, 26+r*76)], fill=f)
        else:
            for x in range(W+40, 2*W, 240):
                d.arc((x-130, 20, x+130, 360), 180, 360, fill=c, width=20); d.arc((x-130, 20, x+130, 360), 180, 360, fill=f, width=2)
                for s in (-1, 1): d.rectangle((x+s*120-10, 190, x+s*120+10, H), fill=c); d.line([(x+s*120-10, 190), (x+s*120-10, H)], fill=f)
            for y, e in ((66, 9), (84, 5), (250, 7)):
                d.rectangle((W, y, 2*W, y+e), fill=c); d.line([(W, y), (2*W, y)], fill=f)
                for x in range(W+30, 2*W, 96): d.rectangle((x, y-2, x+7, y+e+2), fill=c, outline=f)
    voile(boucle(loin), C[3], 200, .5).save(f'{OUT}fond_{nom}_1.png')
    c, f = t['moyen'], mel(t['moyen'], C[5], .5)
    def moyen(d):  # 2 : passerelles, colonnes, consoles
        for x in range(W+20, 2*W, 192):
            d.rectangle((x, 0, x+20, H), fill=c); d.line([(x, 0), (x, H)], fill=f); d.line([(x+15, 0), (x+15, H)], fill=mel(c, (0, 0, 0), .5))
            for y in range(20, H, 46): d.rectangle((x-3, y, x+23, y+6), fill=c, outline=f)
            for y in range(48, H, 46): d.rectangle((x+8, y, x+10, y+2), fill=t['lueur'] if rnd.random() < .6 else (160, 50, 40))
        d.rectangle((W, 208, 2*W, 216), fill=c); d.line([(W, 208), (2*W, 208)], fill=f)
        for x in range(W, 2*W, 24): d.line([(x, 208), (x, 188)], fill=c, width=2)
        d.line([(W, 188), (2*W, 188)], fill=c, width=3)
        for x in range(W+80, 2*W, 192):
            d.polygon([(x, H), (x+8, 268), (x+70, 262), (x+80, H)], fill=c); d.line([(x+8, 268), (x+70, 262)], fill=f)
            for k in range(3): d.rectangle((x+16+k*17, 274, x+28+k*17, 284), fill=mel(c, t['lueur'], .4 if rnd.random() < .7 else .1))
        for x in range(W+140, 2*W, 192): pts = [(x+k*6, 0+70*math.sin(k/12*math.pi)) for k in range(13)]; d.line(pts, fill=c, width=3)
    voile(boucle(moyen), t['loin'], 230, .4).save(f'{OUT}fond_{nom}_2.png')
    c, f = t['pres'], mel(t['pres'], t['moyen'], .8)
    def pres(d):  # 3 : câbles qui pendent et tuyaux au premier plan
        d.rectangle((W, 0, 2*W, 16), fill=c); d.rectangle((W, H-22, 2*W, H), fill=c); d.line([(W, H-22), (2*W, H-22)], fill=f)
        for x in range(W+30, 2*W, 160):
            for k in range(3): l = rnd.randint(30, 110); a = x+k*9; d.line([(a+3*math.sin(y*.1+k), y) for y in range(10, l, 5)], fill=c, width=2); d.rectangle((a-1, l, a+2, l+4), fill=t['marque'] if rnd.random() < .3 else c)
        for x, l in ((W+90, 190), (W+560, 250)):
            for k in range(2): y = H-40-k*16; d.rectangle((x, y, x+l, y+11), fill=c); d.line([(x, y), (x+l, y)], fill=f); d.rectangle((x-6, y-2, x+2, y+13), fill=c); d.rectangle((x+l-2, y-2, x+l+6, y+13), fill=c); d.rectangle((x+l//2, y+11, x+l//2+6, H), fill=c)
    boucle(pres).save(f'{OUT}fond_{nom}_3.png')
    # --- tuiles : la grille d'origine pour passerelles, échelles et piques, puis des plaques de coque
    tuiles(nom, t, seed); at = Image.open(f'{OUT}atlas_{nom}.png').convert('RGBA'); B, Te = t['beton'], t['terre']
    def fond(s, plaques=True):
        q = random.Random(seed*100+s); im = Image.new('RGBA', (64, 64), noir+(255,)); z = {'terre': Te, 'beton': [Te[0], Te[2], Te[3], Te[4], B[2]], 'bord': B[4], 'lueur': t['lueur']}
        coupe = q.choice(([(0, 0, 64, 64)], [(0, 0, 32, 64), (32, 0, 32, 64)], [(0, 0, 64, 32), (0, 32, 32, 32), (32, 32, 32, 32)], [(0, 0, 40, 40), (40, 0, 24, 40), (0, 40, 64, 24)])); [panneaux(im, z, *k, q) for k in coupe]; return im
    def pont(im, s):
        d = ImageDraw.Draw(im); q = random.Random(s); d.rectangle((0, 0, 63, 19), fill=B[3]); d.rectangle((0, 0, 63, 2), fill=t['bord']); d.rectangle((0, 3, 63, 4), fill=B[5]); d.rectangle((0, 17, 63, 19), fill=B[1]); d.rectangle((0, 20, 63, 23), fill=noir)
        for x in range(2, 64, 8): d.line([(x, 8), (x+4, 13)], fill=B[2]); d.line([(x+4, 8), (x, 13)], fill=B[4])
        if q.random() < .5: a = q.randint(4, 30); d.rectangle((a, 25, a+24, 27), fill=t['lueur']); d.rectangle((a, 28, a+24, 34), fill=mel(Te[2], t['lueur'], .25))
        return im
    def cote(im, g, haut=0):
        d = ImageDraw.Draw(im); x = 0 if g else 58; d.rectangle((x, haut, x+5, 63), fill=B[3]); d.line([(0 if g else 63, haut), (0 if g else 63, 63)], fill=t['bord']); d.line([(6 if g else 57, haut), (6 if g else 57, 63)], fill=noir)
        for y in range(haut+6, 64, 14): d.rectangle((x+2, y, x+3, y+1), fill=noir)
        return im
    P = {0: pont(fond(0), 1), 1: cote(pont(fond(1), 2), True, 5), 2: cote(pont(fond(2), 3), False, 5), 3: fond(3), 4: cote(fond(4), True), 5: cote(fond(5), False), 6: fond(6), 7: fond(7)}
    for i in range(16, 20): P[i] = pont(fond(i), i)
    for i in range(20, 24): P[i] = fond(i)
    bl = Image.new('RGBA', (64, 64), noir+(255,)); panneaux(bl, t, 1, 1, 62, 62, random.Random(3), .8); d = ImageDraw.Draw(bl); d.rectangle((6, 44, 57, 55), fill=noir)
    for x in range(7, 57):
        for y in range(45, 55): bl.putpixel((x, y), (t['marque'] if ((x+y)//6) % 2 else noir)+(255,))
    P[12] = P[13] = bl
    for i, p in P.items(): at.paste(usure(p, seed*50+i, t, .3), (i % 8*64, i//8*64))
    at.save(f'{OUT}atlas_{nom}.png')

# ===================== OBJETS =====================
def objets4():
    O = {}; t = N4['cendres']
    for nom, c in (('conteneur', (138, 62, 40)), ('conteneur2', (58, 84, 96))):
        im, d = toile(192, 84); d.rectangle((2, 2, 189, 80), fill=c); d.rectangle((2, 2, 189, 7), fill=mel(c, (255, 230, 200), .35)); d.rectangle((2, 74, 189, 80), fill=mel(c, (0, 0, 0), .4))
        for x in range(12, 184, 10): d.rectangle((x, 11, x+4, 71), fill=mel(c, (0, 0, 0), .28)); d.line([(x+5, 11), (x+5, 71)], fill=mel(c, (255, 230, 200), .18))
        d.rectangle((60, 26, 132, 50), fill=mel(c, (230, 220, 200), .5)); [d.line([(66, y), (126, y)], fill=mel(c, (0, 0, 0), .2), width=3) for y in (33, 41)]; O[nom] = finir(im, 21, force=.8)
    im, d = toile(96, 110); c = (92, 78, 72)  # ancre
    d.rectangle((44, 16, 52, 96), fill=c); d.ellipse((38, 2, 58, 22), outline=c, width=5); d.rectangle((26, 28, 70, 35), fill=c); d.arc((8, 40, 88, 104), 10, 170, fill=c, width=9); d.polygon([(4, 70), (20, 58), (18, 82)], fill=c); d.polygon([(92, 70), (76, 58), (78, 82)], fill=c); O['ancre_navire'] = finir(im, 22, force=.8)
    im, d = toile(128, 60); c = (96, 88, 82)  # canot retourné
    d.polygon([(4, 58), (14, 26), (40, 8), (96, 8), (120, 30), (126, 58)], fill=c); d.line([(8, 50), (124, 50)], fill=(196, 92, 44), width=4); d.line([(40, 8), (34, 58)], fill=mel(c, (0, 0, 0), .3)); d.line([(92, 8), (98, 58)], fill=mel(c, (0, 0, 0), .3)); O['canot'] = finir(im, 23, force=.7)
    for nom, th in (('', 'vaisseau'), ('_coeur', 'coeur')):
        t = N4[th]
        for etat in ('caisson', 'caisson_casse'):
            im, d = toile(56, 104); dormeur(d, 4, 4, 47, 94, t, etat == 'caisson', etat != 'caisson')
            if etat != 'caisson': d.polygon([(12, 30), (30, 22), (42, 44), (34, 66), (18, 60)], fill=(6, 8, 14)); [d.line([(28, 44), q], fill=(170, 200, 210)) for q in ((10, 22), (44, 26), (42, 70), (12, 68))]
            O[etat+nom] = finir(im, 24, force=.12 if etat == 'caisson' else .4)
    t = N4['vaisseau']; im, d = toile(96, 72); B = t['beton']  # console
    d.polygon([(8, 70), (14, 34), (82, 28), (90, 70)], fill=B[2]); d.polygon([(14, 34), (22, 20), (80, 14), (82, 28)], fill=B[4])
    for k in range(4): d.rectangle((26+k*14, 21-k, 36+k*14, 28-k), fill=(255, 179, 74) if k % 2 else (90, 220, 240))
    d.rectangle((24, 44, 72, 60), fill=B[1]); [d.rectangle((28+k*8, 48, 31+k*8, 51), fill=random.Random(k).choice(((255, 90, 60), (120, 240, 150), (255, 190, 80)))) for k in range(5)]; O['console'] = finir(im, 25, force=.25)
    im, d = toile(128, 56)  # tuyaux éventrés
    for y, e in ((14, 12), (34, 16)): d.rectangle((0, y, 127, y+e), fill=B[3]); d.line([(0, y+2), (127, y+2)], fill=B[5]); [d.rectangle((x, y-3, x+7, y+e+3), fill=B[2]) for x in (18, 74, 112)]
    d.polygon([(44, 30), (62, 30), (58, 42), (64, 52), (46, 52), (50, 40)], fill=(8, 10, 14)); O['tuyaux'] = finir(im, 26, force=.5)
    im, d = toile(32, 32); d.polygon([(5, 5), (23, 3), (27, 27), (8, 29)], fill=(150, 104, 62)); d.polygon([(8, 6), (24, 5), (26, 25), (10, 27)], fill=(232, 216, 178)); [d.line([(11, y), (22, y-1)], fill=(120, 96, 74)) for y in (10, 13, 16, 19, 22)]; d.rectangle((4, 5, 8, 29), fill=(92, 52, 34)); O['journal'] = finir(im, 27, force=.05)
    # L'Aurore, pour les cinématiques
    im, d = toile(420, 190); c, f, s = (112, 118, 130), (160, 168, 180), (58, 62, 74); p = lambda u, v, a=-.3: (40+u*math.cos(a)-v*math.sin(a), 156+u*math.sin(a)+v*math.cos(a))
    d.polygon([p(0, -34), p(50, -46), p(270, -46), p(340, -28), p(372, 0), p(340, 26), p(270, 42), p(0, 38)], fill=c); d.polygon([p(0, 6), p(372, 0), p(340, 26), p(270, 42), p(0, 38)], fill=s)
    for v in (-1, 1): d.polygon([p(80, 38*v), p(20, 92*v), p(66, 90*v), p(160, 40*v)], fill=s if v > 0 else c)
    for u in range(20, 330, 26): d.line([p(u, -44), p(u, 38)], fill=s)
    for u in range(70, 320, 14): a, b = p(u, -14); d.rectangle((a, b, a+4, b+3), fill=(255, 190, 90) if random.Random(u).random() < .4 else (28, 30, 40))
    d.line([p(4, -33), p(50, -45), p(270, -45), p(340, -27)], fill=f, width=2); d.polygon([p(150, -20), p(190, -30), p(206, 4), p(176, 24), p(148, 8)], fill=(14, 12, 16))
    d.polygon([(0, 189), (20, 160), (70, 172), (120, 150), (170, 168), (260, 160), (330, 176), (419, 189)], fill=(58, 50, 48)); O['aurore'] = finir(im, 28, force=.5)
    for nom, im in O.items(): im.save(f'{OUT}{nom}.png')

# ===================== PERSONNAGES =====================
def contour(im, noir=(14, 14, 20, 255)):
    a = np.array(im); m = a[..., 3] > 0; p = np.pad(m, 1); c = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~m; a[c] = noir; return Image.fromarray(a, 'RGBA')
def passager():
    """Le zombie de base en combinaison de voyage : casque, visière fêlée, bandes orange."""
    poses = [('Idle', 8), ('Walk', 8), ('Run', 7), ('Attack_1', 5), ('Hurt', 3), ('Dead', 5)]; b = Image.new('RGBA', (96*36, 96)); i = 0
    for nom, n in poses:
        im = np.array(Image.open(f'{R}ennemis/zombies/Zombie Man/{nom}.png').convert('RGBA'))
        for k in range(n):
            a = im[:, k*96:k*96+96].copy(); r, g, bl, al = (a[..., c].astype(int) for c in range(4)); vu = al > 0
            peau = vu & (r > 130) & (r > bl+20) & (g > 80) & (abs(r-g) < 90) & (r > g+15); vert = vu & (g > bl+18) & (g >= r-6); bleu = vu & (bl > r+6) & (bl > 50); lum = (r*.3+g*.59+bl*.11)/255
            z = np.zeros((96, 96)); q = np.pad(peau.astype(int), 6)
            for dy in range(-6, 6):
                for dx in range(-5, 6): z += q[6+dy:102+dy, 6+dx:102+dx]
            zc = np.argwhere(z >= .5*z.max()); y0 = zc[:, 0].min(); zc = zc[zc[:, 0] <= y0+5]; k_ = z[zc[:, 0], zc[:, 1]].argmax(); cy, cx = zc[k_]  # la tête : le plus haut des gros amas de peau
            for m, (s, h) in ((vert, ((112, 116, 128), (236, 236, 228))), (bleu, ((70, 74, 90), (178, 182, 190))), (peau, ((120, 122, 132), (214, 214, 208)))):
                for c in range(3): a[..., c][m] = np.clip(s[c]+(h[c]-s[c])*np.clip(lum[m]*1.9-.1, 0, 1), 0, 255)
            yy, xx = np.mgrid[0:96, 0:96]; bande = vert & ((yy-cy) >= 14) & ((yy-cy) <= 16) if k >= 0 else vert; a[bande, :3] = (222, 118, 40)
            im2 = Image.fromarray(a, 'RGBA'); d = ImageDraw.Draw(im2); d.ellipse((cx-8, cy-8, cx+8, cy+8), fill=(214, 214, 210), outline=(24, 24, 32)); d.ellipse((cx-7, cy-7, cx+5, cy+1), fill=(238, 238, 234)); d.ellipse((cx-2, cy-5, cx+8, cy+5), fill=(20, 26, 40), outline=(24, 24, 32)); d.line([(cx+1, cy-3), (cx+3, cy-4)], fill=(120, 190, 220)); d.rectangle((cx+3, cy, cx+5, cy+1), fill=(255, 70, 40)); d.line([(cx+5, cy-4), (cx+3, cy-1), (cx+6, cy+3)], fill=(150, 200, 220))
            b.paste(im2, (i*96, 0)); i += 1
    b.save(IMG+'passager.png')
def tourelle():
    """12 images de 64 px : 0-3 veille, 4-6 tir, 7-8 touchée, 9-11 détruite. Le canon est dessiné par le jeu."""
    b = Image.new('RGBA', (64*12, 64))
    for i in range(12):
        im = Image.new('RGBA', (64, 64)); d = ImageDraw.Draw(im); C, S, L = (96, 108, 126), (56, 64, 80), (164, 178, 196)
        if i in (7, 8): C, S, L = (210, 200, 200), (150, 130, 130), (255, 250, 245)
        d.rectangle((16, 6, 48, 13), fill=S); d.line([(16, 6), (48, 6)], fill=L); d.rectangle((26, 13, 38, 20), fill=S); [d.rectangle((x, 8, x+1, 10), fill=(14, 14, 20)) for x in (20, 43)]
        d.ellipse((16, 17, 48, 47), fill=C); d.chord((16, 17, 48, 47), 20, 160, fill=S); d.arc((18, 19, 46, 45), 190, 300, fill=L, width=2); o = (255, 60, 40) if i < 9 else (60, 34, 36)
        if i < 4 and i % 4 == 3: o = (190, 40, 30)
        d.ellipse((26, 26, 38, 38), fill=(18, 16, 24)); d.ellipse((28, 28, 36, 36), fill=o); d.rectangle((30, 29, 31, 30), fill=(255, 220, 200) if i < 9 else o)
        if i >= 9: [d.rectangle((x+i % 3, y-i % 2*3, x+3, y+1), fill=(255, 190, 90)) for x, y in ((14, 24), (42, 20), (30, 48))]; d.line([(22, 22), (36, 44)], fill=(16, 14, 20), width=2)
        b.paste(contour(im), (i*64, 0))
    b.save(IMG+'tourelle.png')
def mere():
    """MÈRE : un oeil géant dans une cage d'anneaux, des câbles et des plaques de coque. 14 images de 192 px :
       0-5 veille (les anneaux tournent), 6-8 charge, 9-10 touchée, 11-13 agonie."""
    T0 = 192; b = Image.new('RGBA', (T0*14, T0)); rnd = random.Random(5)
    for i in range(14):
        im = Image.new('RGBA', (T0, T0)); d = ImageDraw.Draw(im); C, S, L, N = (74, 78, 104), (40, 42, 62), (150, 160, 200), (12, 11, 20); charge, touche, mort = 6 <= i <= 8, i in (9, 10), i >= 11
        o, o2 = ((255, 70, 60), (255, 190, 130)) if charge else ((90, 220, 240), (210, 250, 255)); o, o2 = ((90, 60, 70), (120, 80, 84)) if mort else (o, o2)
        if touche: C, L = (190, 180, 196), (250, 240, 250)
        for k, (x, l) in enumerate(((40, 34), (62, 22), (96, 14), (130, 22), (152, 34))): d.line([(x, 0), (x+4*math.sin(i+k), 18), (96+(x-96)*.7, l+22)], fill=S, width=7); d.line([(x-2, 0), (x-2+4*math.sin(i+k), 18), (94+(x-96)*.7, l+22)], fill=C, width=2)
        for a0 in range(0, 360, 45):  # couronne de plaques
            a = math.radians(a0+22.5); e = 6 if charge else (2 if mort else 0); g = rnd.randint(-4, 6) if mort else 0; r0, r1 = 58+e, 82+e+g; q = [(96+r*math.cos(a+w), 100+r*math.sin(a+w)) for r, w in ((r0, -.3), (r1, -.24), (r1, .24), (r0, .3))]; d.polygon(q, fill=S if a0 % 90 else C, outline=N); d.line(q[1:3], fill=L, width=2); m = (96+(r0+12)*math.cos(a), 100+(r0+12)*math.sin(a)); d.rectangle((m[0]-2, m[1]-2, m[0]+2, m[1]+2), fill=o)
        d.ellipse((40, 44, 152, 156), fill=S, outline=N, width=3); d.ellipse((48, 52, 144, 148), fill=C); d.chord((48, 52, 144, 148), 15, 165, fill=mel(C, S, .6)); d.arc((51, 55, 141, 145), 190, 310, fill=L, width=3)
        for k in range(12): a = math.radians(k*30+i*10); d.line([(96+40*math.cos(a), 100+40*math.sin(a)), (96+46*math.cos(a), 100+46*math.sin(a))], fill=N, width=3)
        d.ellipse((62, 66, 130, 134), fill=N); d.ellipse((66, 70, 126, 130), fill=mel(o, N, .62)); d.ellipse((74, 78, 118, 122), fill=mel(o, N, .25)); p = 12 if charge else 9
        for k in range(16): a = math.radians(k*22.5); d.line([(96+13*math.cos(a), 100+13*math.sin(a)), (96+27*math.cos(a), 100+27*math.sin(a))], fill=mel(o, o2, .35))
        d.ellipse((96-p, 100-p, 96+p, 100+p), fill=o2); d.ellipse((92, 88, 98, 92), fill=(255, 255, 255) if not mort else o2)
        if mort: d.line([(70, 60), (92, 92), (86, 110), (112, 140)], fill=N, width=4); [d.rectangle((x+rnd.randint(-6, 3), y, x+3, y+3), fill=(255, 190, 90)) for x, y in ((60, 70), (128, 84), (100, 142), (76, 128))]
        b.paste(im, (i*T0, 0))
    b.save(IMG+'mere.png')

if __name__ == '__main__':
    q = sys.argv[1:] or ['decors', 'persos']
    if 'decors' in q: cendres(); interieur('vaisseau', 81); interieur('coeur', 82); objets4()
    if 'persos' in q: passager(); tourelle(); mere()
