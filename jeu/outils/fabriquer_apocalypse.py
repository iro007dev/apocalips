#!/usr/bin/env python3
"""Dessine tout le décor post-apocalyptique en pixel art (fonds, tuiles, objets, interface).
   Usage : python3 fabriquer_apocalypse.py   -> jeu/images/apo/"""
import os, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/images/apo/'
os.makedirs(OUT, exist_ok=True)
hx = lambda s: tuple(int(s[i:i+2], 16) for i in (0, 2, 4))

def bruit(w, h, cell, rng, oct=3):
    """Bruit de valeur qui se répète sans raccord."""
    z = np.zeros((h, w)); amp = 1; tot = 0
    for o in range(oct):
        cx, cy = max(1, w//cell), max(1, h//cell); g = rng.random((cy, cx))
        xs, ys = np.arange(w)*cx/w, np.arange(h)*cy/h
        x0, y0 = xs.astype(int), ys.astype(int); fx, fy = xs-x0, ys-y0
        fx, fy = fx*fx*(3-2*fx), fy*fy*(3-2*fy); x1, y1 = (x0+1) % cx, (y0+1) % cy
        a = g[y0][:, x0]*(1-fx)+g[y0][:, x1]*fx; b = g[y1][:, x0]*(1-fx)+g[y1][:, x1]*fx
        z += amp*(a*(1-fy[:, None])+b*fy[:, None]); tot += amp; amp *= .55; cell = max(2, cell//2)
    return z/tot
BAYER = np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16
def tramer(v, pal):
    """Valeur 0..1 -> palette, avec tramage façon pixel art."""
    h, w = v.shape; b = np.tile(BAYER, (h//4+1, w//4+1))[:h, :w]
    k = np.clip((v*(len(pal)-1)+b*.9).astype(int), 0, len(pal)-1)
    return np.array(pal, np.uint8)[k]
def rgba(a): return Image.fromarray(np.dstack([a, np.full(a.shape[:2], 255, np.uint8)]), 'RGBA')

T = {
 'ruines': dict(ciel=['3a1d1f','5a2a22','7e3a24','a5522a','c97335','e39a4b','f0bd6c'], soleil='ffe2a0', loin='a2592f', moyen='6e3826', pres='3c2020', lueur='ffb347',
   beton=['2b2422','3b322e','4d423b','62554a','796a5a','948471'], bord='c4ae8a', terre=['1c1515','261c1a','31241f','3d2d26','4a382d'], marque='d9a53a', brique=['4a231c','65301f','824026']),
 'nuit': dict(ciel=['060d14','0a1820','0f262b','153835','1e4d42','2c6650','468562'], soleil='d6f5b8', loin='163c3a', moyen='0e2628', pres='07151a', lueur='9dff6a',
   beton=['151b20','1f282e','2b373d','39484d','4a5c5f','5f7473'], bord='92aba0', terre=['0a0f13','0f161b','151f24','1c292e','25363a'], marque='a8c93f', brique=['1f2a30','2a3940','384b50']),
 # L'aube : seulement pour la fin de l'histoire
 'aube': dict(ciel=['24304a','3d4566','6a5a7c','a8718a','dd9488','f4bd94','fde3b4'], soleil='fff4d2', loin='8a7390', moyen='554e6c', pres='2c2b42', lueur='ffd98a',
   beton=['26262e','35353f','4a4954','615f69','7a7680','96909a'], bord='d8c4b4', terre=['17161f','211f2a','2c2935','383340','4a4250'], marque='d9b05a', brique=['4a2e34','653c40','7e4c4c']),
 # L'hiver nucléaire : monde 3
 'hiver': dict(ciel=['0e1430','18244c','28396c','44588f','6d86b4','a3bbd6','dce9f2'], soleil='ffffff', loin='5a7199', moyen='34466e', pres='17213f', lueur='ffc76b',
   beton=['222a3c','303a50','44506a','5c6a86','7888a2','98a8be'], bord='eef6fc', terre=['11172a','192138','222c48','2d3959','3e4c70'], marque='7fb6d8', brique=['34304e','463f62','5a5478']),
}
for t in T.values():
    for k, v in t.items(): t[k] = [hx(c) for c in v] if isinstance(v, list) else hx(v)
def mel(a, b, k): return tuple(int(a[i]*(1-k)+b[i]*k) for i in range(3))

# ===================== FONDS (960x360, se répètent) =====================
W, H = 960, 360
def ciel(nom, t, rng):
    y = np.linspace(0, 1, H)[:, None]*np.ones((1, W)); n = bruit(W, H, 120, rng, 4); n2 = bruit(W, H//2, 60, rng, 3).repeat(2, 0)
    v = y**1.25*.95 + (n-.5)*.38 + (n2-.5)*.14
    sx, sy, r = 610, 170, 46; X, Y = np.meshgrid(np.arange(W), np.arange(H)); d = np.hypot(X-sx, Y-sy)
    v += np.exp(-(d/120)**2)*.42
    im = tramer(np.clip(v, 0, 1), t['ciel'])
    disque = (d < r) & ~((n2 > .60) & (Y > sy-12)); im[disque] = t['soleil']; im[(d < r+3) & (d >= r)] = mel(t['ciel'][-1], t['soleil'], .5)
    if nom == 'nuit':  # cratères + étoiles
        for a, b, q in ((-14, -10, 9), (12, 8, 12), (-6, 20, 6), (18, -18, 5)): im[(np.hypot(X-sx-a, Y-sy-b) < q) & disque] = mel(t['soleil'], t['ciel'][-1], .45)
        for _ in range(150):
            a, b = rng.integers(W), rng.integers(170)
            if d[b, a] > 110: im[b, a] = mel(t['ciel'][4], t['soleil'], rng.random()*.8)
    if nom == 'hiver':  # aurore : rideaux verts et violets
        f = im.astype(float); x = np.arange(W)/W*2*math.pi
        for base, amp, c, force in ((92, 26, (96, 240, 190), .5), (62, 18, (170, 120, 240), .36), (128, 16, (90, 200, 230), .26)):
            bas = base+amp*np.sin(x*2+base)+amp*.5*np.sin(x*5+base*2); h = (Y-bas[None, :]); r = np.where(h < 0, np.exp(h/46), np.exp(-h/5)); r *= (.55+.45*np.sin(x*31+3*np.sin(x*3))[None, :]*.6)
            k = np.floor(np.clip(r*force, 0, 1)*8+np.tile(BAYER, (H//4+1, W//4+1))[:H, :W])/8; f = f*(1-k[..., None])+np.array(c)*k[..., None]
        im = f.astype(np.uint8)
    rgba(im).save(f'{OUT}fond_{nom}_0.png')

def immeuble(d, x, w, h, c, fen, rnd, base=H, lum=None, ruine=.8):
    """Tour éventrée : sommet déchiqueté, étages à nu, fenêtres."""
    top = base-h; pts = [(x, base), (x, top+rnd.randint(0, 18))]; cx = x
    while cx < x+w:
        s = rnd.randint(4, 14); cx = min(x+w, cx+s)
        y = top+int(rnd.random()**2*h*.32*ruine)
        pts += [(cx-s, y), (cx, y)]
    pts += [(x+w, base)]; d.polygon(pts, fill=c)
    for _ in range(rnd.randint(1, 4)):  # ferraille qui dépasse
        a = rnd.randint(x+2, x+w-3); d.line([(a, top+12), (a+rnd.randint(-5, 5), top-rnd.randint(4, 14))], fill=c)
    pas = rnd.choice((8, 9, 11)); lw = rnd.choice((3, 4, 5))
    for fy in range(top+int(h*.12)+14, base-6, pas+3):
        for fx in range(x+5, x+w-lw-3, pas):
            r = rnd.random()
            if r < .62: d.rectangle((fx, fy, fx+lw-1, fy+5), fill=fen)
            elif lum and r > .985: d.rectangle((fx, fy, fx+lw-1, fy+5), fill=lum)
    for _ in range(int(w/26*ruine)):  # trous d'obus
        a, b, q = rnd.randint(x+6, x+w-6), rnd.randint(top+20, max(top+21, base-20)), rnd.randint(4, 11)
        d.polygon([(a+int(math.cos(k)*q*rnd.uniform(.6, 1.2)), b+int(math.sin(k)*q*rnd.uniform(.6, 1.2))) for k in np.arange(0, 6.2, .8)], fill=fen)

def boucle(f):
    """Dessine sur une toile 3 fois plus large puis replie, pour un raccord parfait."""
    im = Image.new('RGBA', (W*3, H)); f(ImageDraw.Draw(im)); z = Image.new('RGBA', (W, H))
    for k in (0, 2, 1): z.alpha_composite(im.crop((W*k, 0, W*k+W, H)))
    return z
def voile(im, c, haut, force):
    """Brume qui monte du sol (dégradé tramé) sur la silhouette."""
    a = np.array(im); y = np.clip((np.arange(H)-haut)/(H-haut), 0, 1)[:, None]*force
    b = np.tile(BAYER, (H//4+1, W//4+1))[:H, :W]; k = np.floor(y*6+b)/6
    for i in range(3): a[..., i] = (a[..., i]*(1-k)+c[i]*k).astype(np.uint8)
    return Image.fromarray(a, 'RGBA')

def skyline(nom, t, rnd):
    # 1 : ville lointaine
    c = t['loin']; f = mel(c, t['ciel'][-2], .28)
    def loin(d):
        x = W
        while x < 2*W-20:
            w = rnd.randint(26, 64); immeuble(d, x, w, rnd.randint(70, 190), c, f, rnd, ruine=.6); x += w+rnd.randint(-6, 14)
        a = W+300; d.polygon([(a, H), (a+10, 95), (a+16, 92), (a+22, 97), (a+34, H)], fill=c)  # tour de radio
        for y in range(110, H, 14): d.line([(a+2, y), (a+30, y+8)], fill=f)
        d.line([(a+16, 92), (a+13, 62)], fill=c)
        d.rectangle((W, H-60, 2*W, H), fill=c)
    voile(boucle(loin), t['ciel'][-2], 190, .75).save(f'{OUT}fond_{nom}_1.png')
    # 2 : immeubles proches, tour penchée, grue
    c = t['moyen']; f = mel(c, t['loin'], .55); f2 = mel(c, (0, 0, 0), .35)
    def moyen(d):
        for x, w, h in ((W+10, 92, 196), (W+116, 70, 128), (W+330, 104, 232), (W+450, 66, 150), (W+640, 84, 176), (W+740, 58, 108), (W+838, 96, 210)):
            immeuble(d, x, w, h, c, f, rnd, lum=t['lueur'])
            d.line([(x+w-4, H), (x+w-4, H-int(h*.7))], fill=f2, width=3)
        # tour qui s'effondre sur sa voisine
        p = lambda u, v: (W+215+u*math.cos(.36)+v*math.sin(.36), H+10+u*math.sin(.36)-v*math.cos(.36))
        d.polygon([p(0, 0), p(0, 190), p(16, 204), p(30, 186), p(44, 200), p(58, 180), p(58, 0)], fill=c)
        for v in range(24, 176, 12):
            for u in range(7, 50, 10):
                if rnd.random() < .7: d.polygon([p(u, v), p(u+5, v), p(u+5, v+6), p(u, v+6)], fill=f)
        a = W+575; d.rectangle((a, 120, a+7, H), fill=c)  # grue
        for y in range(126, H, 12): d.line([(a, y), (a+7, y+10)], fill=f)
        d.polygon([(a-70, 128), (a+3, 104), (a+46, 128)], outline=c); d.rectangle((a-72, 126, a+48, 131), fill=c); d.rectangle((a+34, 130, a+48, 144), fill=c)
        d.line([(a-58, 131), (a-58, 214)], fill=c); d.rectangle((a-68, 214, a-46, 224), fill=c)
        d.rectangle((W, H-34, 2*W, H), fill=c)
    voile(boucle(moyen), t['loin'], 200, .7).save(f'{OUT}fond_{nom}_2.png')
    # 3 : premier plan : autoroute cassée, poteaux, gravats
    c = t['pres']; f = mel(c, t['moyen'], .7)
    def pres(d):
        y = 232
        d.polygon([(W+40, y), (W+356, y), (W+372, y+7), (W+350, y+12), (W+362, y+20), (W+40, y+20)], fill=c)
        d.polygon([(W+470, y+6), (W+486, y), (W+700, y), (W+712, y+10), (W+690, y+20), (W+476, y+20)], fill=c)
        for a in (W+70, W+190, W+306, W+530, W+650): d.polygon([(a, H), (a+3, y+30), (a-8, y+18), (a+34, y+18), (a+23, y+30), (a+26, H)], fill=c)
        for a in range(W+44, W+350, 14): d.line([(a, y), (a, y-7)], fill=c)
        d.line([(W+42, y-7), (W+300, y-7), (W+345, y+2)], fill=c)
        for k in range(5): d.line([(W+360+k*2, y+6+k*3), (W+372+k*4, y+14+k*5)], fill=c)
        d.rectangle((W+120, y-13, W+158, y-2), fill=c); d.rectangle((W+128, y-22, W+150, y-12), fill=c)  # épave sur le pont
        for a in (W+124, W+146): d.ellipse((a, y-6, a+9, y+3), fill=c)
        pot = [(W+770, 176, 3), (W+880, 188, -7), (W+W+20, 182, 5), (W+420, 190, 9)]
        for a, b, p in pot:
            d.line([(a, H), (a+p, b)], fill=c, width=4); d.line([(a+p-20, b+10), (a+p+20, b+8)], fill=c, width=3); d.line([(a+p-14, b+22), (a+p+14, b+20)], fill=c, width=2)
        for (a, b, p), (a2, b2, p2) in (((pot[0]), (pot[1])), ((pot[1]), (pot[2]))):
            for o in (-18, 18): d.line([(a+p+o+(a2+p2-a-p)*k/14, b+9+(b2-b)*k/14+math.sin(k/14*math.pi)*22) for k in range(15)], fill=c)
        x = W-10
        while x < 2*W:  # gravats
            w = rnd.randint(30, 90); h = rnd.randint(10, 34)
            d.polygon([(x, H), (x+w*.2, H-22-h*.5), (x+w*.4, H-24-h), (x+w*.55, H-20-h*.8), (x+w*.8, H-22-h*.3), (x+w, H)], fill=c)
            if rnd.random() < .5: d.line([(x+w*.4, H-22-h), (x+w*.4+rnd.randint(-8, 8), H-36-h)], fill=c)
            x += int(w*.6)
        d.rectangle((W, H-24, 2*W, H), fill=c)
    voile(boucle(pres), t['moyen'], 250, .35).save(f'{OUT}fond_{nom}_3.png')

# ===================== TUILES 64x64 =====================
def tuiles(nom, t, seed):
    rng = np.random.default_rng(seed); rnd = random.Random(seed)
    B, Te = t['beton'], t['terre']; noir = mel(Te[0], (0, 0, 0), .55)
    nb = bruit(64, 64, 16, rng, 4); nt = bruit(64, 64, 16, rng, 4)
    def base(): return rgba(tramer(np.clip((nt-.22)*1.45, 0, 1), Te[:4]))
    def debris(im, n, zone=(6, 6, 58, 58)):
        d = ImageDraw.Draw(im)
        for _ in range(n):
            x, y = rnd.randint(zone[0], zone[2]-14), rnd.randint(zone[1], zone[3]-10); g = rnd.random()
            if g < .4:  # brique ou parpaing
                c = rnd.choice(t['brique']+[B[2]]); w, h = rnd.randint(8, 14), rnd.randint(5, 8)
                d.rectangle((x, y, x+w, y+h), fill=noir); d.rectangle((x, y, x+w-1, y+h-1), fill=c); d.line([(x, y), (x+w-1, y)], fill=mel(c, t['bord'], .3))
            elif g < .7:  # caillou
                q = rnd.randint(4, 7); p = [(x+int(math.cos(k)*q*rnd.uniform(.7, 1.1)), y+int(math.sin(k)*q*.7)) for k in np.arange(0, 6.2, .9)]
                d.polygon(p, fill=B[1], outline=noir); d.line(p[4:6], fill=B[3])
            elif g < .88:  # fer à béton
                d.line([(x, y), (x+rnd.randint(10, 20), y+rnd.randint(-6, 6))], fill=mel(t['brique'][2], t['marque'], .25))
            else:  # os
                c = mel(t['bord'], Te[3], .35); d.line([(x, y), (x+10, y+3)], fill=c, width=2); d.rectangle((x-1, y-1, x+1, y+2), fill=c); d.rectangle((x+9, y+2, x+12, y+5), fill=c)
        return im
    def dalle(im, x0=0, x1=64, ligne=False):
        """Route : bord clair, asphalte fissuré, tranche de béton cassée."""
        d = ImageDraw.Draw(im); tx = tramer(np.clip((nb-.2)*1.3, 0, 1), B[1:5]); a = np.array(im); ep = [20+int(6*nt[5, x]+4*nb[9, x]) for x in range(64)]
        for x in range(x0, x1):
            a[0:ep[x], x, :3] = tx[0:ep[x], x]; a[0:2, x, :3] = t['bord']; a[2, x, :3] = B[5]; a[3:5, x, :3] = mel(B[4], B[5], .4)
            a[ep[x]-6:ep[x], x, :3] = (a[ep[x]-6:ep[x], x, :3]*.72).astype(np.uint8); a[ep[x]:ep[x]+3, x, :3] = noir; a[ep[x]+3:ep[x]+6, x, :3] = (a[ep[x]+3:ep[x]+6, x, :3]*.7).astype(np.uint8); a[:, x, 3] = 255
        im.paste(Image.fromarray(a, 'RGBA')); d = ImageDraw.Draw(im)
        for _ in range(rnd.randint(1, 3)):  # fissures
            x, y = rnd.randint(x0+8, x1-10), 2
            while y < 22: n = (x+rnd.randint(-4, 4), y+rnd.randint(3, 6)); d.line([(x, y), n], fill=noir); x, y = min(max(n[0], x0+2), x1-3), n[1]
        if ligne: d.rectangle((14, 0, 46, 3), fill=t['marque']); d.line([(20, 0), (20, 3)], fill=B[2]); d.line([(37, 1), (40, 3)], fill=B[2])
        for _ in range(rnd.randint(1, 3)):  # fers qui sortent sous la dalle
            x = rnd.randint(x0+8, x1-10); y = ep[x]; d.line([(x, y), (x+rnd.randint(-3, 3), y+rnd.randint(5, 11))], fill=mel(t['brique'][2], t['marque'], .3))
        return im
    def ronger(im, gauche=False, droite=False, haut=0):
        """Bord de falaise irrégulier, contour sombre et arête éclairée."""
        a = np.array(im); prof = [3+int(6*nb[y, 7])+int(4*nt[y, 30]) for y in range(64)]
        for y in range(haut, 64):
            p = prof[y]
            if gauche: a[y, :p, 3] = 0; a[y, p:p+2, :3] = noir; a[y, p+2:p+4, :3] = mel(B[3], Te[3], .4)
            if droite: a[y, 64-p:, 3] = 0; a[y, 62-p:64-p, :3] = noir; a[y, 60-p:62-p, :3] = mel(B[2], Te[2], .4)
        return Image.fromarray(a, 'RGBA')
    def coin_dalle(im, g):
        d = ImageDraw.Draw(im); y = 0  # la dalle dépasse, fers tordus
        for k in range(3): x = 0 if g else 63; s = 1 if g else -1; d.line([(x+s*8, 26+k*3), (x+s*3, 28+k*4), (x+s*1, 34+k*4)], fill=mel(t['brique'][2], t['marque'], .3))
        return im
    P = {}
    P[0] = dalle(debris(base(), 2, (4, 30, 60, 60)))
    P[1] = coin_dalle(dalle(ronger(debris(base(), 1, (16, 32, 60, 60)), gauche=True, haut=20)), True)
    P[2] = coin_dalle(dalle(ronger(debris(base(), 1, (4, 32, 50, 60)), droite=True, haut=20)), False)
    P[3] = base(); P[4] = ronger(debris(base(), 1, (16, 4, 60, 60)), gauche=True); P[5] = ronger(debris(base(), 1, (4, 4, 48, 60)), droite=True)
    P[6] = debris(base(), 1); P[7] = debris(base(), 1)
    # Plateforme : passerelle métallique rouillée
    for i, (g, dr) in {8: (1, 0), 9: (0, 0), 10: (0, 1)}.items():
        im = Image.new('RGBA', (64, 64)); d = ImageDraw.Draw(im); fer = mel(B[3], t['brique'][2], .35); som = mel(fer, (0, 0, 0), .5)
        d.rectangle((0, 4, 63, 12), fill=fer); d.rectangle((0, 4, 63, 5), fill=t['bord']); d.rectangle((0, 12, 63, 13), fill=noir)
        for x in range(0, 64, 8): d.rectangle((x+2, 8, x+4, 10), fill=som)
        d.rectangle((0, 24, 63, 28), fill=fer); d.line([(0, 24), (63, 24)], fill=mel(fer, t['bord'], .5)); d.line([(0, 28), (63, 28)], fill=noir)
        for x in range(0, 64, 16): d.line([(x, 24), (x+8, 13)], fill=som, width=2); d.line([(x+8, 13), (x+16, 24)], fill=som, width=2)
        for x in range(4, 64, 16): d.rectangle((x, 25, x+1, 26), fill=t['bord'])
        a = np.array(im); r = (nt > .56) & (a[..., 3] > 0) & (np.arange(64)[:, None] > 5); a[r, :3] = (a[r, :3]*.55+np.array(t['brique'][2])*.45).astype(np.uint8); im = Image.fromarray(a, 'RGBA'); d = ImageDraw.Draw(im)
        if g or dr:  # bout rayé jaune et noir
            for x in range(0, 14):
                for y in range(4, 14):
                    X = x if g else 63-x; im.putpixel((X, y), (t['marque'] if ((x+y)//4) % 2 else noir)+(255,))
            X = 5 if g else 58; d.line([(X, 28), (X, 40)], fill=som, width=2); d.line([(X, 40), (X+(4 if g else -4), 45)], fill=som, width=2)
        P[i] = im
    # Briques, bloc béton, dalle de métal
    im = Image.new('RGBA', (64, 64), noir+(255,)); d = ImageDraw.Draw(im)
    for r in range(8):
        for k in range(-1, 5):
            x = k*16+(8 if r % 2 else 0); c = rnd.choice(t['brique']); d.rectangle((x+1, r*8+1, x+15, r*8+7), fill=c); d.line([(x+1, r*8+1), (x+15, r*8+1)], fill=mel(c, t['bord'], .28))
    P[11] = im
    im = rgba(tramer(np.clip((nb-.15)*1.2, 0, 1), B[1:5])); d = ImageDraw.Draw(im); d.rectangle((0, 0, 63, 63), outline=noir, width=2); d.line([(2, 2), (61, 2)], fill=t['bord'], width=2); d.line([(2, 2), (2, 61)], fill=B[4], width=2)
    for x in range(4, 60):
        for y in range(46, 56): im.putpixel((x, y), (mel(t['marque'], B[2], .25) if ((x+y)//7) % 2 else noir)+(255,))
    for x, y in ((8, 8), (54, 8), (8, 38), (54, 38)): d.rectangle((x, y, x+2, y+2), fill=noir)
    P[13] = im; P[12] = im.copy()
    # Échelle de fer
    im = Image.new('RGBA', (64, 64)); d = ImageDraw.Draw(im); f = mel(B[4], t['brique'][2], .4)
    for x in (15, 45): d.rectangle((x-1, 0, x+4, 63), fill=noir); d.rectangle((x, 0, x+3, 63), fill=f); d.line([(x, 0), (x, 63)], fill=t['bord'])
    for y in range(5, 64, 16): d.rectangle((19, y-1, 44, y+4), fill=noir); d.rectangle((19, y, 44, y+3), fill=f); d.line([(19, y), (44, y)], fill=t['bord'])
    P[14] = im
    # Piques : fers à béton et verre
    im = Image.new('RGBA', (64, 64)); d = ImageDraw.Draw(im); fr = mel(t['brique'][2], t['marque'], .35)
    d.polygon([(0, 64), (6, 57), (20, 59), (34, 55), (50, 59), (58, 57), (64, 64)], fill=noir)
    for x, h, p in ((6, 26, -3), (15, 32, 2), (25, 24, -2), (34, 33, 3), (44, 27, -1), (54, 31, 2)):
        d.polygon([(x-3, 63), (x+p, 63-h), (x+4, 63)], fill=noir); d.polygon([(x-1, 62), (x+p, 65-h), (x+2, 62)], fill=fr); d.line([(x+p, 65-h), (x-1, 60)], fill=(236, 226, 200)); d.point((x+p, 64-h), fill=(255, 255, 240))
    P[15] = im
    for i in range(16, 20): P[i] = dalle(debris(base(), rnd.randint(1, 3), (4, 30, 60, 60)), ligne=i in (17, 19))
    for i in range(20, 24): P[i] = debris(base(), rnd.randint(1, 3))
    if nom == 'hiver':  # neige épaisse sur le dessus, stalactites sous les passerelles
        for i in (0, 1, 2, 8, 9, 10, 16, 17, 18, 19):
            a = np.array(P[i]); haut = 4 if i in (8, 9, 10) else 0; ref = a[..., 3].copy()
            for x in range(64):
                e = (3 if haut else 7)+int(5*nb[20, x]+3*math.sin(x*math.pi/16))
                if ref[haut+2, x] == 0: continue
                a[haut:haut+e, x, :3] = (238, 246, 252); a[haut+max(1, e-3):haut+e, x, :3] = (176, 202, 226); a[haut:haut+e, x, 3] = 255
                if e > 1: a[haut+e, x, :3] = noir
            im = Image.fromarray(a, 'RGBA'); d = ImageDraw.Draw(im)
            if haut:
                for x in range(6, 62, 11): l = 5+int(9*nt[x, 11]); d.polygon([(x-2, 29), (x+2, 29), (x, 29+l)], fill=(176, 212, 238)); d.line([(x-1, 29), (x-1, 29+l//2)], fill=(238, 246, 252))
            P[i] = im
    a = Image.new('RGBA', (512, 192))
    for i, im in P.items(): a.paste(im, (i % 8*64, i//8*64))
    a.save(f'{OUT}atlas_{nom}.png')

# ===================== OBJETS DU DÉCOR =====================
def finir(im, seed, rouille=(130, 66, 32), force=.38, noir=(16, 12, 14)):
    """Patine : saleté, rouille, ombre vers le bas, contour sombre d'un pixel."""
    im = im.crop((0, 0, im.width, im.height)); a = np.array(im).astype(float); h, w = a.shape[:2]; rng = np.random.default_rng(seed)
    n = bruit(w, h, 14, rng, 4); m = a[..., 3] > 0
    a[..., :3] *= (0.78+.44*n)[..., None]*(1.06-.28*np.linspace(0, 1, h))[:, None, None]
    r = np.clip((n-.56)*7, 0, 1)*force; a[..., :3] = a[..., :3]*(1-r[..., None])+np.array(rouille)*r[..., None]
    a[..., :3] = np.round(a[..., :3]/10)*10
    p = np.pad(m, 1); c = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~m
    a[c] = (*noir, 255); return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA')
def toile(w, h): im = Image.new('RGBA', (w, h)); return im, ImageDraw.Draw(im)
def roue(d, x, y, r, plat=0):
    d.ellipse((x-r, y-r, x+r, y+r-plat), fill=(34, 32, 34)); d.ellipse((x-r//2, y-r//2, x+r//2, y+r//2), fill=(92, 88, 84)); d.point((x, y), fill=(20, 20, 20))
def rayures(im, x0, y0, x1, y1, a=(214, 160, 46), b=(30, 26, 26), p=6):
    for x in range(x0, x1):
        for y in range(y0, y1): im.putpixel((x, y), (a if ((x+y)//p) % 2 else b)+(255,))
def objets():
    O = {}
    # Voiture brûlée
    im, d = toile(154, 62); c = (118, 86, 64); v = (28, 28, 34)
    d.polygon([(4, 50), (6, 32), (34, 27), (52, 8), (98, 7), (116, 27), (144, 32), (149, 50)], fill=c); d.polygon([(42, 27), (56, 12), (74, 12), (74, 27)], fill=v); d.polygon([(79, 27), (79, 12), (95, 12), (107, 27)], fill=v)
    d.polygon([(79, 27), (90, 14), (95, 27)], fill=(88, 100, 104)); d.line([(6, 36), (148, 36)], fill=(152, 116, 84)); d.line([(76, 27), (76, 48)], fill=(70, 48, 38)); d.rectangle((84, 33, 90, 34), fill=(60, 44, 36)); d.rectangle((4, 40, 12, 44), fill=(200, 170, 110)); d.rectangle((141, 38, 148, 43), fill=(120, 34, 26))
    for x in (34, 118): d.ellipse((x-15, 34, x+15, 64), fill=(22, 18, 20)); roue(d, x, 50, 11, 3)
    O['epave_voiture'] = finir(im, 3, force=.75)
    # Bus éventré
    im, d = toile(236, 98); c = (172, 118, 44); d.polygon([(4, 84), (4, 12), (12, 5), (206, 5), (228, 14), (232, 50), (232, 84)], fill=c); d.rectangle((4, 56, 232, 62), fill=(60, 46, 40))
    for k in range(6): d.rectangle((16+k*31, 16, 40+k*31, 42), fill=(26, 27, 34)); d.line([(18+k*31, 40), (30+k*31, 18)], fill=(78, 92, 98)) if k % 2 else None
    d.rectangle((204, 18, 226, 80), fill=(30, 28, 32)); d.line([(215, 18), (215, 80)], fill=c, width=2); d.polygon([(84, 5), (92, 18), (104, 10), (112, 20), (118, 5)], fill=(0, 0, 0, 0))
    for x in (46, 170): d.ellipse((x-18, 64, x+18, 100), fill=(20, 17, 20)); roue(d, x, 82, 14, 3)
    O['epave_bus'] = finir(im, 5, force=.7)
    # Glissière en béton
    im, d = toile(74, 40); d.polygon([(2, 39), (6, 30), (20, 24), (24, 3), (50, 3), (54, 24), (68, 30), (72, 39)], fill=(140, 130, 118)); d.line([(25, 4), (49, 4)], fill=(196, 184, 164), width=2); rayures(im, 25, 9, 50, 17); d.polygon([(44, 3), (50, 3), (52, 14), (47, 10)], fill=(0, 0, 0, 0)); O['bloc_beton'] = finir(im, 8, force=.2)
    # Tas de gravats
    im, d = toile(112, 46); rnd = random.Random(4)
    for k in range(34):
        x = rnd.gauss(56, 22); y = 44-max(0, 32-abs(x-56)*.62)*rnd.random(); w = rnd.randint(6, 16); c = rnd.choice([(122, 112, 102), (92, 84, 78), (126, 64, 40), (150, 138, 122)])
        d.polygon([(x, y), (x+w, y-3), (x+w+2, min(45, y+7)), (x+2, min(45, y+9))], fill=c, outline=(40, 34, 34))
    for a, b in ((44, 60), (66, 52)): d.line([(a, 26), (b, 3)], fill=(150, 82, 40), width=2)
    O['gravats'] = finir(im, 9, force=.25)
    # Lampadaire tordu
    im, d = toile(64, 150); c = (96, 98, 100); d.line([(16, 149), (17, 62), (22, 28), (40, 12)], fill=c, width=5); d.line([(15, 149), (16, 62)], fill=(150, 150, 146)); d.polygon([(36, 8), (58, 14), (56, 22), (34, 15)], fill=(70, 72, 76)); d.rectangle((40, 18, 52, 21), fill=(236, 214, 130)); d.rectangle((9, 138, 24, 149), fill=(74, 74, 78)); d.line([(50, 22), (48, 38), (51, 46)], fill=(50, 40, 40)); O['lampadaire'] = finir(im, 10, force=.6)
    # Panneau danger radioactif
    im, d = toile(50, 84); d.rectangle((22, 34, 27, 83), fill=(112, 108, 102)); d.polygon([(25, 2), (48, 42), (2, 42)], fill=(214, 160, 40)); d.polygon([(25, 8), (43, 39), (7, 39)], fill=(232, 184, 58))
    for k in range(3): a = math.radians(-90+60+120*k); d.pieslice((15, 18, 35, 38), math.degrees(a)-30, math.degrees(a)+30, fill=(28, 24, 24))
    d.ellipse((22, 25, 28, 31), fill=(232, 184, 58)); d.ellipse((24, 27, 26, 29), fill=(28, 24, 24)); O['panneau_radiation'] = finir(im, 11, force=.45)
    # Panneau d'aide (tôle peinte)
    im, d = toile(70, 72); d.rectangle((14, 36, 19, 71), fill=(104, 98, 92)); d.rectangle((50, 36, 55, 71), fill=(104, 98, 92)); d.polygon([(3, 5), (66, 2), (67, 42), (4, 45)], fill=(58, 92, 78)); d.polygon([(6, 8), (63, 5), (64, 39), (7, 42)], outline=(206, 208, 182)); d.rectangle((32, 12, 37, 27), fill=(238, 224, 180)); d.rectangle((32, 31, 37, 35), fill=(238, 224, 180)); O['panneau_aide'] = finir(im, 12, force=.45)
    # Panneau publicitaire déchiré
    im, d = toile(176, 172); c = (88, 82, 80)
    for x in (34, 136): d.rectangle((x, 84, x+7, 171), fill=c); d.line([(x+1, 84), (x+1, 171)], fill=(130, 122, 114))
    d.line([(38, 160), (138, 96)], fill=c, width=3); d.rectangle((4, 6, 171, 88), fill=(70, 62, 60)); d.rectangle((9, 11, 166, 83), fill=(186, 166, 130)); d.polygon([(9, 11), (96, 11), (84, 40), (98, 60), (80, 83), (9, 83)], fill=(150, 52, 38))
    d.ellipse((24, 22, 66, 66), fill=(224, 178, 82)); d.ellipse((34, 32, 56, 56), fill=(150, 52, 38)); d.rectangle((108, 24, 156, 30), fill=(96, 82, 68)); d.rectangle((108, 38, 146, 43), fill=(126, 110, 90)); d.polygon([(166, 11), (166, 48), (150, 34), (156, 20), (142, 11)], fill=(44, 38, 40)); d.polygon([(9, 83), (9, 62), (26, 72), (32, 83)], fill=(44, 38, 40)); O['panneau_pub'] = finir(im, 13, force=.55)
    # Pneus
    im, d = toile(62, 44)
    for x, y in ((2, 30), (30, 30), (4, 18), (31, 17), (17, 5)): d.rounded_rectangle((x, y, x+28, y+12), 5, fill=(46, 44, 48)); d.line([(x+5, y+2), (x+23, y+2)], fill=(92, 90, 92)); [d.line([(x+k, y+5), (x+k, y+9)], fill=(26, 25, 28)) for k in range(5, 26, 4)]
    O['pneus'] = finir(im, 14, force=.12)
    # Fûts toxiques
    im, d = toile(66, 50)
    for x, y in ((3, 8), (36, 10)): d.rounded_rectangle((x, y, x+26, y+39), 3, fill=(92, 112, 48)); d.rectangle((x, y+11, x+26, y+13), fill=(56, 68, 32)); d.rectangle((x, y+27, x+26, y+29), fill=(56, 68, 32)); d.ellipse((x+1, y-3, x+25, y+4), fill=(120, 142, 66)); d.polygon([(x+13, y+14), (x+20, y+25), (x+6, y+25)], fill=(232, 196, 60))
    d.polygon([(42, 46), (52, 34), (58, 36), (63, 49), (38, 49)], fill=(150, 236, 72)); O['futs_toxiques'] = finir(im, 15, force=.4)
    # Arbre mort
    im, d = toile(116, 142); c = (74, 60, 54)
    def branche(x, y, a, l, e, r):
        x2, y2 = x+math.cos(a)*l, y+math.sin(a)*l; d.line([(x, y), (x2, y2)], fill=c, width=max(1, int(e)))
        if e > 1.2:
            for _ in range(r.choice((2, 2, 3))): branche(x2, y2, a+r.uniform(-.75, .75), l*r.uniform(.6, .8), e*.62, r)
    branche(56, 141, -1.52, 44, 10, random.Random(21)); O['arbre_mort'] = finir(im, 16, force=.1)
    # Mur écroulé avec fenêtre
    im, d = toile(150, 128); d.polygon([(2, 127), (2, 20), (18, 8), (34, 26), (50, 14), (70, 34), (92, 30), (104, 56), (124, 64), (130, 92), (148, 104), (148, 127)], fill=(128, 70, 46))
    for r in range(16):
        for k in range(-1, 11):
            x, y = k*16+(8 if r % 2 else 0), r*8; d.line([(x, y), (x+16, y)], fill=(84, 48, 38)); d.line([(x, y), (x, y+8)], fill=(84, 48, 38))
    m = Image.new('L', im.size); ImageDraw.Draw(m).polygon([(2, 127), (2, 20), (18, 8), (34, 26), (50, 14), (70, 34), (92, 30), (104, 56), (124, 64), (130, 92), (148, 104), (148, 127)], fill=255); ImageDraw.Draw(m).rectangle((26, 50, 60, 92), fill=0); im.putalpha(m); d = ImageDraw.Draw(im)
    d.rectangle((23, 46, 63, 50), fill=(150, 140, 124)); d.rectangle((23, 92, 63, 96), fill=(150, 140, 124)); d.line([(43, 50), (43, 92)], fill=(90, 78, 68), width=2); d.line([(26, 70), (43, 71)], fill=(90, 78, 68), width=2); O['mur_ecroule'] = finir(im, 17, force=.2)
    # Barbelés
    im, d = toile(120, 46)
    for x in (8, 60, 110): d.line([(x-7, 45), (x+5, 6)], fill=(104, 84, 66), width=4); d.line([(x+7, 45), (x-5, 6)], fill=(104, 84, 66), width=4)
    for y in (14, 26): 
        d.line([(k, y+3*math.sin(k/9)) for k in range(2, 118)], fill=(158, 150, 144))
        for k in range(8, 116, 9): yy = y+3*math.sin(k/9); d.line([(k-2, yy-3), (k+2, yy+3)], fill=(190, 182, 172)); d.line([(k+2, yy-3), (k-2, yy+3)], fill=(190, 182, 172))
    O['barbeles'] = finir(im, 18, force=.3)
    # --- Objets de jeu ---
    im, d = toile(60, 60); d.rectangle((0, 0, 59, 59), fill=(104, 82, 52)); d.rectangle((4, 4, 55, 55), fill=(134, 106, 66))
    for y in (17, 30, 43): d.line([(4, y), (55, y)], fill=(84, 64, 42), width=2)
    d.line([(6, 54), (54, 6)], fill=(104, 82, 52), width=7); [d.rectangle((x, y, x+7, y+7), fill=(108, 108, 108)) for x in (0, 52) for y in (0, 52)]; [d.point((x+3, y+3), fill=(200, 196, 186)) for x in (0, 52) for y in (0, 52)]; O['caisse'] = finir(im, 20, force=.15)
    def coffret(c, dessin, s):
        im, d = toile(60, 60); d.rectangle((0, 6, 59, 59), fill=c); d.rectangle((0, 6, 59, 18), fill=mel(c, (255, 255, 255), .16)); d.line([(0, 19), (59, 19)], fill=mel(c, (0, 0, 0), .5), width=2); d.rectangle((22, 1, 38, 6), fill=(70, 70, 72)); [d.rectangle((x, 15, x+7, 25), fill=(170, 166, 156)) for x in (9, 44)]; dessin(d); return finir(im, s, force=.3)
    def croix(d): d.rectangle((17, 28, 43, 54), fill=(228, 220, 204)); d.rectangle((27, 31, 33, 51), fill=(190, 36, 30)); d.rectangle((20, 38, 40, 44), fill=(190, 36, 30))
    def gren(d): d.ellipse((21, 33, 39, 54), fill=(226, 200, 92)); d.rectangle((26, 27, 34, 33), fill=(226, 200, 92)); d.line([(34, 28), (41, 34)], fill=(226, 200, 92), width=2)
    O['caisse_soin'] = coffret((150, 146, 132), croix, 21); O['caisse_grenades'] = coffret((74, 90, 52), gren, 22)
    # Coffre blindé (fermé / ouvert)
    for nom, ouv in (('coffre_ferme', 0), ('coffre_ouvert', 1)):
        im, d = toile(92, 84); c = (92, 98, 104); d.rectangle((2, 38, 89, 82), fill=c); rayures(im, 6, 66, 86, 76, p=7); d.rectangle((2, 38, 89, 41), fill=(156, 160, 158))
        if ouv: d.polygon([(6, 34), (2, 8), (89, 8), (85, 34)], fill=mel(c, (0, 0, 0), .25)); d.rectangle((8, 28, 83, 40), fill=(250, 206, 90)); [d.ellipse((x, 24+(x*7) % 6, x+12, 36+(x*7) % 6), fill=(255, 224, 120)) for x in range(8, 74, 9)]
        else: d.polygon([(2, 38), (8, 18), (83, 18), (89, 38)], fill=mel(c, (255, 255, 255), .14)); d.rectangle((38, 34, 54, 54), fill=(214, 160, 46)); d.ellipse((43, 39, 49, 45), fill=(26, 22, 22)); d.rectangle((45, 43, 47, 50), fill=(26, 22, 22))
        O[nom] = finir(im, 23, force=.35)
    # Bidon en feu (point de contrôle, sans les flammes)
    im, d = toile(40, 48); d.rounded_rectangle((4, 4, 35, 47), 3, fill=(120, 72, 46)); [d.rectangle((3, y, 36, y+2), fill=(164, 104, 62)) for y in (4, 18, 32)]
    for x, y in ((9, 24), (18, 25), (27, 24), (13, 38), (23, 38)): d.rectangle((x, y, x+3, y+5), fill=(255, 176, 60))
    O['bidon'] = finir(im, 25, force=.4)
    # Clé magnétique dorée
    im, d = toile(44, 30); d.rounded_rectangle((1, 2, 42, 27), 3, fill=(236, 182, 58)); d.rectangle((1, 6, 42, 11), fill=(56, 40, 30)); d.rectangle((6, 15, 17, 23), fill=(255, 232, 150)); d.line([(22, 17), (37, 17)], fill=(150, 104, 30)); d.line([(22, 21), (33, 21)], fill=(150, 104, 30)); O['carte'] = finir(im, 26, force=0)
    im, d = toile(34, 28); d.rectangle((0, 6, 33, 27), fill=(84, 92, 58)); d.rectangle((0, 6, 33, 10), fill=(116, 124, 80)); d.rectangle((13, 2, 20, 6), fill=(60, 60, 62))
    for x in (6, 13, 20): d.rectangle((x, 14, x+4, 23), fill=(222, 164, 60)); d.rectangle((x, 12, x+4, 15), fill=(176, 58, 40))
    O['munitions'] = finir(im, 27, force=.15)
    for nom, c in (('arme_fusil', (176, 128, 84)), ('arme_pompe', (150, 74, 44)), ('arme_plasma', (76, 104, 104))):
        im, d = toile(64, 24); m = (92, 94, 98)
        d.polygon([(2, 9), (18, 7), (18, 14), (4, 19)], fill=c); d.rectangle((17, 6, 40, 13), fill=m); d.polygon([(20, 13), (26, 13), (24, 21), (18, 21)], fill=c)
        if nom == 'arme_fusil': d.rectangle((40, 8, 61, 10), fill=m); d.rectangle((36, 6, 48, 12), fill=c); d.polygon([(30, 13), (36, 13), (39, 22), (33, 22)], fill=(60, 60, 64)); d.rectangle((24, 2, 34, 5), fill=(60, 60, 64))
        elif nom == 'arme_pompe': d.rectangle((40, 6, 62, 9), fill=m); d.rectangle((40, 11, 60, 13), fill=m); d.rectangle((42, 9, 54, 15), fill=c)
        else: d.rectangle((38, 3, 58, 16), fill=m); [d.rectangle((x, 4, x+3, 15), fill=(110, 255, 190)) for x in (24, 31, 42, 49)]; d.rectangle((58, 6, 62, 13), fill=(180, 255, 220))
        O[nom] = finir(im, 28, force=.1)
    # Plaques d'identité militaires (les « étoiles » du jeu)
    im, d = toile(46, 46); d.arc((8, -14, 38, 20), 10, 170, fill=(150, 154, 160), width=2)
    for x in range(10, 38, 4): d.point((x, 17-abs(x-23)//3), fill=(220, 224, 228))
    d.polygon([(26, 14), (42, 20), (36, 42), (20, 36)], fill=(120, 126, 134)); d.rounded_rectangle((7, 15, 27, 43), 5, fill=(186, 192, 198)); d.rounded_rectangle((9, 17, 25, 41), 4, outline=(226, 230, 232)); d.ellipse((15, 18, 19, 22), fill=(40, 42, 46))
    for y, l in ((26, 12), (30, 9), (34, 12), (38, 7)): d.line([(11, y), (11+l, y)], fill=(92, 98, 106))
    O['plaque_identite'] = finir(im, 31, force=.08)
    im, d = toile(40, 32); d.rounded_rectangle((14, 0, 26, 8), 2, outline=(70, 66, 62), width=2); d.rounded_rectangle((0, 5, 39, 31), 3, fill=(206, 198, 180)); d.rectangle((0, 17, 39, 18), fill=(140, 130, 116)); d.ellipse((11, 9, 28, 27), fill=(232, 226, 212)); d.rectangle((17, 11, 22, 25), fill=(196, 40, 32)); d.rectangle((13, 15, 26, 21), fill=(196, 40, 32)); O['trousse'] = finir(im, 32, force=.2)
    im, d = toile(40, 30); d.rectangle((0, 7, 39, 29), fill=(78, 92, 54)); d.rectangle((0, 7, 39, 11), fill=(108, 122, 76))
    for x in (4, 15, 26): d.ellipse((x, 1, x+10, 13), fill=(92, 112, 60)); d.rectangle((x+3, 0, x+7, 3), fill=(190, 176, 120))
    d.rectangle((13, 16, 27, 25), fill=(216, 196, 110)); d.line([(16, 20), (24, 20)], fill=(60, 60, 40), width=2); O['boite_grenades'] = finir(im, 33, force=.2)
    im, d = toile(44, 60); c = (168, 46, 32); d.rounded_rectangle((1, 4, 42, 59), 4, fill=c); d.ellipse((1, 0, 42, 9), fill=(196, 74, 52)); d.ellipse((8, 2, 16, 6), fill=(70, 26, 22))
    for y in (18, 40): d.rectangle((0, y, 43, y+3), fill=(206, 84, 56)); d.line([(0, y+4), (43, y+4)], fill=(96, 26, 22))
    d.polygon([(22, 21), (34, 39), (10, 39)], fill=(236, 186, 62)); d.polygon([(22, 25), (26, 32), (25, 37), (19, 37), (18, 32)], fill=(40, 24, 20)); O['baril'] = finir(im, 34, force=.45)
    # --- Pour les cinématiques ---
    im, d = toile(92, 70); d.line([(72, 22), (86, 0)], fill=(150, 150, 150), width=2); d.rounded_rectangle((26, 6, 60, 22), 4, outline=(60, 62, 56), width=3); d.rounded_rectangle((2, 18, 88, 68), 4, fill=(86, 94, 66)); d.rectangle((2, 18, 88, 23), fill=(118, 126, 92)); d.rounded_rectangle((8, 28, 42, 62), 3, fill=(38, 40, 36))
    for y in range(32, 60, 5): d.line([(12, y), (38, y)], fill=(104, 108, 96), width=2)
    d.rectangle((48, 28, 82, 42), fill=(30, 54, 40)); d.line([(50, 35), (56, 35), (59, 30), (63, 40), (67, 33), (72, 36), (80, 35)], fill=(130, 255, 150)); [d.ellipse((x, 48, x+11, 59), fill=(188, 180, 160)) for x in (48, 65)]; d.ellipse((80, 50, 84, 54), fill=(255, 70, 50)); O['radio'] = finir(im, 35, force=.35)
    im, d = toile(58, 40); d.pieslice((4, 2, 54, 58), 180, 360, fill=(78, 86, 58)); d.rectangle((1, 28, 57, 34), fill=(58, 62, 44)); d.arc((8, 5, 48, 50), 190, 270, fill=(132, 142, 98), width=2); d.line([(30, 6), (36, 16), (32, 24)], fill=(24, 22, 20), width=2); d.polygon([(10, 34), (18, 34), (22, 39), (16, 39)], fill=(66, 48, 38)); O['casque'] = finir(im, 36, force=.4)
    im, d = toile(150, 300); g = (92, 92, 104)  # fusée et sa tour
    for x in (104, 138): d.rectangle((x, 40, x+6, 299), fill=g)
    for y in range(44, 296, 22): d.line([(104, y), (142, y+20)], fill=g, width=2); d.line([(142, y), (104, y+20)], fill=g, width=2)
    for y in (90, 170, 240): d.rectangle((72, y, 106, y+6), fill=(150, 104, 50))
    d.polygon([(48, 0), (66, 26), (74, 60), (74, 262), (22, 262), (22, 60), (30, 26)], fill=(196, 194, 196)); d.polygon([(48, 0), (66, 26), (74, 60), (22, 60), (30, 26)], fill=(176, 66, 44)); d.rectangle((22, 60, 32, 262), fill=(224, 222, 222)); d.rectangle((22, 120, 74, 128), fill=(176, 66, 44)); d.ellipse((40, 78, 58, 96), fill=(46, 64, 84)); d.polygon([(22, 206), (2, 270), (22, 262)], fill=(176, 66, 44)); d.polygon([(74, 206), (94, 270), (74, 262)], fill=(150, 54, 38)); d.polygon([(32, 262), (64, 262), (72, 284), (24, 284)], fill=(70, 70, 78)); O['fusee'] = finir(im, 37, force=.35)
    for nom, ouv in (('bunker_ferme', 0), ('bunker_ouvert', 1)):
        im, d = toile(220, 150); d.polygon([(0, 149), (8, 40), (34, 12), (186, 12), (212, 40), (219, 149)], fill=(122, 118, 114)); d.polygon([(8, 40), (34, 12), (186, 12), (212, 40)], fill=(150, 146, 140)); d.rectangle((56, 42, 164, 149), fill=(52, 52, 56)); rayures(im, 50, 34, 170, 42, p=7); d.rectangle((96, 18, 124, 30), fill=(40, 40, 44))
        if ouv: d.rectangle((62, 48, 158, 149), fill=(255, 224, 150)); d.polygon([(62, 149), (158, 149), (146, 128), (74, 128)], fill=(236, 186, 108)); d.rectangle((62, 48, 70, 149), fill=(92, 96, 100)); d.rectangle((150, 48, 158, 149), fill=(92, 96, 100))
        else: d.rectangle((62, 48, 109, 149), fill=(94, 98, 102)); d.rectangle((111, 48, 158, 149), fill=(94, 98, 102)); d.line([(110, 48), (110, 149)], fill=(20, 20, 22), width=2); [d.rectangle((x, y, x+34, y+3), fill=(66, 70, 74)) for x in (68, 118) for y in (66, 96, 126)]
        O[nom] = finir(im, 38, force=.22)
    for k, v in O.items(): v.save(f'{OUT}{k}.png')
    # Ferraille (la monnaie) : roue dentée en laiton, 6 images de rotation
    im = Image.new('RGBA', (32*6, 32))
    for i, l in enumerate((1, .78, .4, .14, .4, .78)):
        g = Image.new('RGBA', (32, 32)); d = ImageDraw.Draw(g); c = (206, 142, 62)
        for k in range(8):
            a = k*math.pi/4; p = [(16+math.cos(a+b)*q, 16+math.sin(a+b)*q) for b, q in ((-.24, 9), (-.17, 14), (.17, 14), (.24, 9))]; d.polygon(p, fill=c)
        d.ellipse((5, 5, 27, 27), fill=c); d.ellipse((8, 8, 24, 24), fill=(168, 106, 46)); d.ellipse((9, 9, 24, 24), fill=(224, 168, 84)); d.arc((6, 6, 26, 26), 180, 290, fill=(255, 224, 150), width=2); d.ellipse((12, 12, 20, 20), fill=(0, 0, 0, 0))
        for x, y in ((9, 21), (22, 11)): d.rectangle((x, y, x+1, y+1), fill=(140, 72, 36))
        w = max(4, int(30*l)); g = g.resize((w, 30), Image.NEAREST)
        if l < .2: g = Image.new('RGBA', (4, 26), (206, 142, 62, 255)); ImageDraw.Draw(g).line([(1, 0), (1, 25)], fill=(255, 224, 150))
        z = Image.new('RGBA', (32, 32)); z.paste(g, (16-g.width//2, 16-g.height//2)); a = np.array(z); m = a[..., 3] > 0; p = np.pad(m, 1); o = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~m; a[o] = (34, 18, 14, 255); im.paste(Image.fromarray(a, 'RGBA'), (i*32, 0))
    im.save(OUT+'ferraille.png')

# ===================== LUMIÈRES, BRUME, INTERFACE =====================
def effets():
    Y, X = np.mgrid[0:128, 0:128]; d = np.hypot(X-63.5, Y-63.5)/64; v = np.clip(1-d, 0, 1)**2
    Image.fromarray(np.dstack([np.full((128, 128, 3), 255, np.uint8), (v*255).astype(np.uint8)]), 'RGBA').save(OUT+'lueur.png')
    n = bruit(512, 128, 64, np.random.default_rng(5), 4); f = np.sin(np.linspace(0, math.pi, 128))[:, None]
    Image.fromarray(np.dstack([np.full((128, 512, 3), 255, np.uint8), (np.clip((n-.38)*2.4, 0, 1)*f*255).astype(np.uint8)]), 'RGBA').save(OUT+'brume.png')
    Y, X = np.mgrid[0:180, 0:320]; r = np.hypot((X-160)/160, (Y-90)/90); v = np.clip((r-.45)/1.0, 0, 1)**2*.8; v += np.random.default_rng(3).uniform(-.012, .012, v.shape)*(v > .02)
    Image.fromarray(np.dstack([np.zeros((180, 320, 3), np.uint8), (np.clip(v, 0, 1)*255).astype(np.uint8)]), 'RGBA').save(OUT+'vignette.png')
    Image.fromarray(np.dstack([np.full((180, 320, 3), 255, np.uint8), (np.clip(v*1.2, 0, 1)*255).astype(np.uint8)]), 'RGBA').save(OUT+'vignette_blanche.png')
    rng = np.random.default_rng(9)
    for nom, fond, bord in (('normal', (58, 48, 42), (150, 96, 50)), ('survol', (92, 62, 38), (236, 172, 66)), ('appui', (150, 92, 36), (255, 214, 110)), ('bloque', (40, 38, 38), (74, 68, 64)), ('cadre', (34, 29, 28), (138, 88, 48))):
        w, h = (480, 288) if nom == 'cadre' else (320, 64); n = bruit(w, h, 32, rng, 5); a = np.array(fond)*(.72+.5*n)[..., None]; ru = np.clip((n-.6)*6, 0, 1)*.4; a = a*(1-ru[..., None])+np.array((120, 60, 30))*ru[..., None]
        im = rgba(np.clip(np.round(a/6)*6, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(im); d.rectangle((0, 0, w-1, h-1), outline=(14, 11, 11), width=2); d.rectangle((2, 2, w-3, h-3), outline=bord, width=2); d.line([(4, 4), (w-5, 4)], fill=mel(bord, (255, 240, 210), .35)); d.line([(4, h-5), (w-5, h-5)], fill=(16, 13, 13), width=2)
        for x in (8, w-12): [(d.rectangle((x, y, x+3, y+3), fill=(16, 13, 13)), d.rectangle((x, y, x+2, y+2), fill=mel(bord, (220, 210, 190), .4))) for y in (8, h-12)]
        for x, y in ((0, 0), (w-1, 0), (0, h-1), (w-1, h-1)):
            for k in range(4):
                for l in range(4-k): im.putpixel((abs(x-k), abs(y-l)), (0, 0, 0, 0))
        im.putalpha(Image.eval(im.getchannel('A'), lambda v: v*240//255)); im.save(f'{OUT}plaque_{nom}.png')
    im = Image.new('RGBA', (48, 12)); rayures(im, 0, 0, 48, 12, p=12); im.save(OUT+'rayures.png')

for i, (nom, t) in enumerate(T.items()):
    ciel(nom, t, np.random.default_rng(11+i)); skyline(nom, t, random.Random(31+i)); tuiles(nom, t, 51+i)
objets(); effets(); print('ok', len(os.listdir(OUT)))
