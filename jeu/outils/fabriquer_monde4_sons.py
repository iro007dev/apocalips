#!/usr/bin/env python3
"""Bruits ajoutés avec le monde 4 : techniques de combat, passager infecté, tourelle, portes, lasers, MÈRE.
   Mêmes enregistrements CC0 et mêmes outils que fabriquer_bruitages.py.
   RÈGLE pour les voix : jamais de gémissement ni de plainte humaine, seulement du rauque, bref et agressif."""
import os
ici = os.path.dirname(os.path.abspath(__file__)); code = open(ici+'/fabriquer_bruitages.py').read()
tete = code.split('# --- Le soldat')[0].replace('os.path.abspath(__file__)', repr(ici+'/fabriquer_bruitages.py'))
exec(compile(tete, 'outils2', 'exec'))
def serie(nom, sons, niveau, chaleur=1.3):
    for i, y in enumerate(sons): ecrire(f'{nom}_{i+1}', y, niveau, chaleur)
X = '100-cc0-sfx/**/'; air = lambda n, vit: net(v(f'swishes*/**/swish-{n}.wav', vit)); lame = lambda n, vit: filtre(net(v(f'20-sword*/**/sword.{n}.ogg', vit)), 200, 11000)
t = lambda y: np.arange(len(y))/F
chair = net(v(S2+'footstep_wet_02.ogg', .7), .3); os_ = net(v('35-wooden*/**/crack04.mp3.flac', 1.1), .3); terre = net(v(CH+'rock_breaking_01.ogg', .8), .9); roc = net(v(CH+'rock_falling_03.ogg', .8), 1.)
claque = net(v(X+'slam_02.ogg', .7), .8); tole = net(v(X+'metal_08.ogg', .6), 1.4); chaine = filtre(net(v('fantasy*/**/keys-rattle-01.wav', .7), .5), 200, 7000)
moteur = lambda n, vit, d: filtre(net(v(X+f'machine_0{n}.ogg', vit), d), 50, 4500)

# --- Techniques ---
serie('fente', [mix((0, filtre(air(n, .75), 150, 6000), 1), (.03, lame(m, .9), .55)) for n, m in ((3, 4), (7, 8))], .16, 1.3)
serie('execution', [salle(mix((0, lame(4, .8), .6), (.02, chair, 1), (.05, os_, .7), (.02, grave(110, 40, .25, .08), .8)), .4, .1, .15), salle(mix((0, lame(8, .75), .6), (.02, chair, 1), (.03, net(v(X+'hit_02.ogg', .7), .3), .8), (.02, grave(100, 38, .25, .08), .8)), .4, .1, .15)], .24, 1.6)
ecrire('plongeon', salle(mix((0, grave(95, 30, .5, .16), 1), (0, claque, .8), (.02, terre, .8), (.1, roc, .5)), .7, .18, .25), .27, 1.7)
ecrire('contre', salle(mix((0, filtre(net(v('20-sword*/**/sword_clash.2.ogg', .7), .8), 200, 10000), 1), (0, claque, .5), (0, grave(120, 45, .3, .1), .7)), .8, .22, .3), .2, 1.5)
ecrire('harpon', mix((0, filtre(net(v('100-cc0-sfx/**/spring_03.ogg', .8), .25), 200, 6000), .35), (0, net(lire('reload/cock.wav', .9)), .8), (.02, filtre(air(7, .9), 200, 5000), .5), (.06, chaine, .8)), .15, 1.3)
boum = lire('voix/'+os.path.relpath(max(glob.glob(SRC+'/voix/tonnerre/*'), key=os.path.getsize), SRC+'/voix')); g = filtre(boum, 0, 400); h = F//10; e = np.sqrt((g[:len(g)//h*h].reshape(-1, h)**2).mean(1)); k = max(0, int(e.argmax())-2)*h
orage = filtre(boum[k:k+int(2.6*F)], 25, 3500); orage = orage/np.abs(orage).max()*np.exp(-t(orage)/1.1); tir = coup(lire(A('Mossberg/N_30P')), 1.7, .8)
ecrire('deluge', salle(mix((0, filtre(tir, 30, 5000), 1), (0, grave(90, 24, 1.8, .6), 1.1), (.03, orage, 1), (.08, terre, .6), (.25, roc, .5), (0, tole, .4)), 1.6, .45, .4), .34, 1.9)

# --- Le passager : une créature dans un casque, étouffée, avec de la buée ---
def casque(y): return salle(mix((0, filtre(y, 180, 2600), 1), (.004, filtre(y, 500, 1500), .5)), .25, .05, .3)
GR, MO, C1, C2 = 'monster-sound*/**/monster-', '16-monster*/**/monster.', '80-cc0-creature-sfx/**/', '80-cc0-creture*/**/'
serie('passager_cri', [casque(net(v(m, vit), .7)) for m, vit in (('80-cc0*/**/monster_05.ogg', .85), (GR+'10.wav', .95), (MO+'8.ogg', .85))], .14, 1.6)
serie('passager_mal', [casque(net(v(m, vit), .22)) for m, vit in ((GR+'4.wav', 1.), ('80-cc0*/**/monster_12.ogg', .95))], .11)
verre = net(v(CH+'glass_breaking_03.ogg'), .6)
serie('passager_mort', [mix((0, casque(net(v(m, .8), .6)), 1), (.2, claque, .4), (.24, filtre(verre, 400, 9000), .35)) for m in ('80-cc0*/**/monster_14.ogg', GR+'6.wav')], .16, 1.4)
ecrire('releve', salle(mix((0, casque(net(v(GR+'9.wav', .75), .9)), 1), (.1, os_, .5), (.35, os_, .35)), .5, .12, .25), .17, 1.6)

# --- La tourelle, les portes, les lasers ---
arme = net(lire('reload/cock.wav', .7)); serie('tourelle_cri', [mix((0, moteur(1, 1.6, .3), .7), (.12, arme, .8)), mix((0, moteur(2, 1.5, .3), .7), (.12, arme, .8))], .12)
petit = coup(lire(A('Mossberg/N_30P')), 1.7, .4)
serie('tourelle_mort', [mix((0, petit, .9), (0, grave(90, 35, .4, .1), .6), (.1, net(v(CH+f'metal_falling_0{n}.ogg', .8), 1.), .8)) for n in (2, 4)], .23, 1.5)
ecrire('porte', salle(mix((0, net(v(S2+'air_02.ogg', .8), .6), .7), (.05, moteur(3, .8, .8), .5), (0, filtre(claque, 40, 2500), .6), (.7, filtre(claque, 40, 2500), .8)), .9, .25, .35), .18, 1.4)
x = np.arange(int(.7*F))/F; hache = (R.random(len(x)//150+1) > .4).repeat(150)[:len(x)].astype(float); arc = filtre(bruit(.7)[:len(x)]*filtre(hache, 0, 900), 500, 7000)*np.minimum(1, x*30)*np.exp(-x/.35)
ecrire('laser', mix((0, arc/np.abs(arc).max(), 1), (0, moteur(2, .6, .6), .4)), .07, 1.2)
ecrire('journal', mix((0, net(v(X+'paper_02.ogg'), .6), 1), (.25, net(v(X+'paper_03.ogg'), .5), .7)), .1, 1.2)

# --- MÈRE : tôles géantes, turbines, jamais de voix ---
ecrire('mere', salle(mix((0, filtre(tole, 25, 900), 1), (.05, moteur(1, .35, 1.6), .7), (0, grave(60, 28, 1.6, .6), .9)), 1.6, .5, .5), .24, 1.8)
ecrire('mere_rayon', salle(mix((0, moteur(3, .5, 1.1)*np.linspace(.2, 1, len(moteur(3, .5, 1.1))), .8), (.3, arc/np.abs(arc).max(), .9), (.3, grave(110, 45, .8, .3), .8)), .8, .25, .3), .2, 1.6)
ecrire('alarme', salle(mix(*[(.62*i, filtre(net(v(X+'metal_04.ogg', .55), .5), 80, 1800), 1) for i in range(3)]), 1.2, .35, .5), .17, 1.4)
