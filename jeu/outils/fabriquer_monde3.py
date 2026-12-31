#!/usr/bin/env python3
"""Dessine ce qui est arrivé avec la version 2.0 : le drone, le Faucheur (robot-lame recoloré), les icônes de
   l'atelier, le faisceau de la lampe.   Usage : python3 fabriquer_monde3.py"""
import math, os, wave
import numpy as np
from PIL import Image, ImageDraw
J = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); R = os.path.dirname(J)+'/ressources_2d/'
NOIR = (14, 14, 20, 255)

def contour(im):
    a = np.array(im); m = a[..., 3] > 0; p = np.pad(m, 1); c = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~m
    a[c] = NOIR; return Image.fromarray(a, 'RGBA')

# ---------- drone : 12 images de 64x64 (0-3 vol, 4-6 visée, 7-8 touché, 9-11 chute) ----------
def drone(i):
    im = Image.new('RGBA', (64, 64)); d = ImageDraw.Draw(im); vise, touche, mort = 4 <= i <= 6, i in (7, 8), i >= 9
    y = [0, 1, 0, -1][i % 4] if i < 4 else 0; C, S, L = (108, 120, 142), (66, 74, 94), (168, 182, 202)
    if touche: C, S, L = (210, 200, 200), (150, 130, 130), (255, 250, 245)
    for s in (-1, 1):  # bras et rotors
        x = 32+s*20; d.line([(32+s*8, 36+y), (x, 30+y)], fill=S, width=4); d.rectangle((x-3, 25+y, x+3, 32+y), fill=C); d.line([(x-3, 25+y), (x+3, 25+y)], fill=L)
        l = [13, 7, 11, 4][i % 4]
        if mort: l = 5 if s < 0 else 12
        d.line([(x-l, 23+y), (x+l, 23+y)], fill=(200, 216, 230, 255)); d.line([(x-l+2, 22+y), (x+l-3, 22+y)], fill=(130, 146, 168, 255))
    d.polygon([(22, 32+y), (27, 27+y), (40, 27+y), (45, 33+y), (42, 42+y), (36, 46+y), (27, 46+y), (22, 41+y)], fill=C)
    d.polygon([(22, 40+y), (43, 40+y), (36, 46+y), (27, 46+y)], fill=S); d.line([(27, 28+y), (40, 28+y)], fill=L, width=2)
    for k in range(3): d.line([(25+k*3, 32+y), (25+k*3, 36+y)], fill=S)
    o = (255, 96, 60) if not mort else (70, 40, 44); d.ellipse((35, 31+y, 43, 39+y), fill=(24, 22, 34)); d.ellipse((37, 33+y, 42, 38+y), fill=o)
    if vise: q = (i-4); d.ellipse((37-q, 33-q+y, 42+q, 38+q+y), fill=(255, 150, 90)); d.ellipse((38, 34+y, 41, 37+y), fill=(255, 250, 225))
    d.rectangle((36, 45+y, 44, 48+y), fill=S); d.rectangle((44, 46+y, 49, 47+y), fill=L)  # canon
    if mort or touche:
        for a, b in ((26, 24), (40, 22), (31, 20)): d.rectangle((a+i % 3, b-i % 2*2, a+2+i % 3, b+1), fill=(255, 190, 90))
    return contour(im)
bande = Image.new('RGBA', (64*12, 64))
for i in range(12): bande.paste(drone(i), (i*64, 0))
bande.save(J+'/images/drone.png')

# ---------- Faucheur : toutes les poses à la suite, armure noire et rouge, lames écarlates ----------
def rougir(im):
    a = np.array(im.convert('RGBA')).astype(float); r, g, b = a[..., 0], a[..., 1], a[..., 2]; lum = (r*.3+g*.59+b*.11)/255
    cyan = (g > 150) & (b > 170) & (r < 170); orange = (r > 180) & (b < 110); clair = (r > 235) & (g > 235) & (b > 235); reste = ~(cyan | orange | clair) & (lum > .12)
    n = a.copy(); n[cyan, 0] = 255; n[cyan, 1] = 40+50*lum[cyan]; n[cyan, 2] = 60
    n[orange, 0] = 60+190*lum[orange]; n[orange, 1] = 150*lum[orange]**2; n[orange, 2] = 30
    for c, (p, q) in enumerate(((34, 118), (24, 52), (36, 74))): n[reste, c] = p+(q-p)*np.clip(lum[reste]*1.25-.1, 0, 1)
    return Image.fromarray(np.clip(n, 0, 255).astype(np.uint8), 'RGBA')
poses = [('Idle', 5), ('Attack_1', 4), ('Attack_2', 2), ('Attack_3', 2), ('Attack_4', 4), ('Hurt', 3), ('Dead', 4)]; total = sum(n for _, n in poses)
b = Image.new('RGBA', (128*total, 128)); x = 0
for nom, n in poses:
    im = Image.open(f'{R}ennemis/robots/Swordsman/{nom}.png'); assert im.width == n*128, nom; print(nom, 'à partir de', x//128)
    im = rougir(im); b.paste(im, (x, 0)); x += im.width
b.save(J+'/images/faucheur.png')

# ---------- icônes de l'atelier (48x48) ----------
def icone(nom, f):
    im = Image.new('RGBA', (48, 48)); f(ImageDraw.Draw(im)); contour(im).save(f'{J}/images/apo/atelier_{nom}.png')
def lame(d):
    d.polygon([(8, 36), (34, 8), (40, 7), (39, 13), (13, 40)], fill=(190, 200, 210)); d.line([(12, 37), (38, 9)], fill=(245, 250, 255), width=2)
    d.line([(6, 28), (20, 42)], fill=(150, 104, 52), width=4); d.line([(5, 43), (11, 37)], fill=(92, 58, 36), width=5)
def gilet(d):
    d.polygon([(11, 6), (18, 6), (20, 13), (28, 13), (30, 6), (37, 6), (41, 18), (37, 22), (38, 42), (10, 42), (11, 22), (7, 18)], fill=(92, 104, 66))
    d.rectangle((13, 24, 22, 38), fill=(66, 76, 48)); d.rectangle((26, 24, 35, 38), fill=(66, 76, 48)); d.line([(24, 14), (24, 41)], fill=(48, 56, 36), width=2); d.line([(13, 24), (35, 24)], fill=(146, 158, 104), width=2)
def bottes(d):
    for x in (0, 17): d.polygon([(8+x, 9), (18+x, 9), (18+x, 27), (28+x, 33), (28+x, 39), (8+x, 39)], fill=(122, 82, 48) if x else (92, 60, 38)); d.rectangle((8+x, 38, 28+x, 41), fill=(50, 42, 42)); d.line([(9+x, 10), (17+x, 10)], fill=(186, 138, 84), width=2)
    for y in (18, 23, 28): d.line([(2, y), (7, y)], fill=(150, 220, 255))
def fureur(d):
    d.polygon([(24, 3), (31, 14), (38, 20), (39, 32), (32, 43), (16, 43), (9, 33), (11, 21), (17, 24), (18, 12)], fill=(220, 70, 30)); d.polygon([(25, 16), (32, 28), (30, 39), (18, 39), (16, 30), (21, 30)], fill=(255, 160, 50)); d.polygon([(24, 28), (28, 35), (25, 40), (20, 38)], fill=(255, 236, 160))
for n in ('lame', 'gilet', 'bottes', 'fureur'): icone(n, globals()[n])

# ---------- faisceau de lampe torche ----------
Y, X = np.mgrid[0:128, 0:256]; u = X/255; v = np.abs(Y-63.5)/(8+54*u); a = np.clip(1-v, 0, 1)**1.3*(1-u)**1.25*np.clip(u*14, 0, 1)
Image.fromarray(np.dstack([np.full((128, 256, 3), 255, np.uint8), (a*255).astype(np.uint8)]), 'RGBA').save(J+'/images/apo/faisceau.png')

print('ok')
