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
def crochet(d, c, k):
    d.line([(c-30*k, c+30*k), (c+4*k, c-4*k)], fill=B, width=int(7*k)); d.arc((c-8*k, c-34*k, c+32*k, c+6*k), 150, 60, fill=B, width=int(8*k)); d.polygon([(c+30*k, c+14*k), (c+8*k, c+2*k), (c+26*k, c-6*k)], fill=B)
bouton('harpon', crochet, (150, 170, 200), 50)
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
# Tous les bruits : vrais enregistrements, voir fabriquer_armes_sons.py et fabriquer_bruitages.py
# Les musiques sont composées par fabriquer_musique.py
print('ok')
