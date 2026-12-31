#!/usr/bin/env python3
"""Tous les autres bruits du jeu (pas, saut, voix, zombies, métal, bois, menus), montés à partir de vrais
   enregistrements CC0 d'opengameart.org. Même usage que fabriquer_armes_sons.py, dont il reprend les outils.
   Les dossiers de voix/ portent le nom de la page d'origine (opengameart.org/content/<dossier>)."""
import glob, os, re, wave
import numpy as np
ici = os.path.dirname(os.path.abspath(__file__)); code = open(ici+'/fabriquer_armes_sons.py').read()
exec(compile(code.split("# Fusil d'assaut :")[0].replace('__file__', repr(ici+'/x')), 'outils', 'exec'))
def v(motif, vitesse=1.):
    l = sorted(f for f in glob.glob(f'{SRC}/voix/{motif}', recursive=True) if '__MACOSX' not in f); assert l, motif
    return lire(os.path.relpath(l[0], SRC), vitesse)
def net(y, duree=9., seuil=.05):
    """Enlève le silence du début, garde « duree » secondes et adoucit la fin."""
    y = y/np.abs(y).max(); k = max(0, int(np.argmax(np.abs(y) > seuil))-90); y = y[k:k+int(duree*F)].copy(); y[:40] *= np.linspace(0, 1, 40)
    n = min(len(y)//2, int(.06*F)); y[-n:] *= np.linspace(1, 0, n); return y/np.abs(y).max()
def bout(y, a, b): return net(y[int(a*F):int(b*F)])
def salle(y, s=.5, tau=.13, dose=.25):
    """Léger écho de ruines, pour que rien ne sonne « studio »."""
    r = filtre(bruit(s), 150, 3800)*np.exp(-np.arange(int(F*s))/F/tau); n = len(y)+len(r); e = np.fft.irfft(np.fft.rfft(y, n)*np.fft.rfft(r, n), n)
    return mix((0, y, 1), (.012, e/np.abs(e).max(), dose))
S2, CH, ARM = '100-cc0-sfx-2/**/sfx100v2_', '75-cc0*/**/bfh1_', 'fantasy*/**/'

# --- Le soldat : bottes, tissu, souffle, voix ---
botte = [net(v(S2+f'footstep_{n}.ogg'), .22) for n in ('01', '02')]; sourd = [net(v(S2+f'footstep_wood_{n}.ogg', .9), .2) for n in ('01', '03', '04')]
gravier = net(v('different*/**/gravel.ogg'), .6); tissu = [net(v(f'footsteps*/**/step_cloth{n}.ogg'), .22) for n in (1, 2, 3, 4)]; cuir = [net(v(f'footsteps*/**/step_lth{n}.ogg'), .22) for n in ('1', '2', '33', '4')]
for i in range(5): ecrire(f'pas_{i+1}', mix((0, filtre(sourd[i%3], 60, 1800), .8), (.004, filtre(botte[i%2], 150, 5500), .35), (.02, cuir[i%4], .25)), .038+.003*(i%2), 1.1)
for i in range(3): ecrire(f'saut_{i+1}', mix((0, filtre(sourd[i], 60, 1500), .7), (0, filtre(gravier[int(.05*i*F):][:int(.2*F)], 250, 5000), .4), (.03, tissu[i], .55), (.09, cuir[i], .35)), .075, 1.1)
air = lambda n, vit: net(v(f'swishes*/**/swish-{n}.wav', vit))
for i, n in enumerate((3, 7)): ecrire(f'double_saut_{i+1}', mix((0, filtre(air(n, .6), 120, 2500), .6), (.02, tissu[i], .7), (.12, tissu[i+2], .5)), .07, 1.1)
chute = net(v('jump-landing-sound/jumpland.wav'), .3)
for i in range(3): ecrire(f'atterrir_{i+1}', mix((0, chute, .8), (.0, filtre(botte[i%2], 150, 5000), .3), (.05+.015*i, filtre(sourd[i], 60, 2000), .45), (.03, filtre(gravier, 300, 5500), .22), (.04, cuir[i], .3)), .12, 1.2)
for i in range(2): ecrire(f'esquive_{i+1}', mix((0, filtre(air(9-i, .5), 120, 3000), .5), (.02, tissu[i], .6), (.08, filtre(gravier, 300, 6000), .5), (.2, cuir[i], .35)), .09, 1.1)
VOIX = 'voix/grunts-male-death-and-pain/death pain grunts.wav'; homme = lire(VOIX)  # hauteur naturelle : ralentie, elle était trop grave
cri = lambda y, a, b, vit: salle(filtre(bout(y, a/vit, b/vit), 90, 7500), .4, .09, .12)
for i, (a, b) in enumerate(((6.93, 7.34), (29.85, 30.28), (3.96, 4.6), (31.53, 32.0))): ecrire(f'blesse_{i+1}', mix((0, cri(homme, a, b, 1), 1), (0, chute, .3)), .17, 1.2)
for i, (a, b) in enumerate(((35.96, 37.2), (.5, 1.77))): ecrire(f'mort_{i+1}', mix((0, cri(homme, a, b, 1), 1), (.75, chute, .8), (.85, filtre(gravier, 200, 4000), .3), (.95, sourd[1], .5)), .24, 1.2)
for i, n in enumerate((3, 5, 8)): ecrire(f'coup_{i+1}', mix((0, filtre(air(n, .55), 100, 3500), 1), (.03, tissu[i], .4)), .12, 1.2)
bat = net(v('heartbeat-sounds/heartbeat_slow_0.wav'), 1.75); un_bat = bat[:int(.62*F)]

# --- Zombies ---
feu = net(v('fire-crackling/fire-1.wav'), 2.6, .02); t = lambda y: np.arange(len(y))/F
def serie(nom, sons, niveau, chaleur=1.3):
    for i, y in enumerate(sons): ecrire(f'{nom}_{i+1}', y, niveau, chaleur)
def fin_corps(y): return mix((0, y, 1), (.45, chute, .55), (.55, filtre(gravier, 200, 4000), .2))
# RÈGLE : jamais de gémissement ni de plainte humaine (ça sonne pervers). Seulement du rauque, bref et agressif.
def rauque(motif, vit, duree, bas=70, haut=6500): return salle(filtre(net(v(motif, vit), duree), bas, haut), .3, .08, .12)
GR, MO, C1, C2, HU = 'monster-sound*/**/monster-', '16-monster*/**/monster.', '80-cc0-creature-sfx/**/', '80-cc0-creture*/**/', 'zombie-skel*/**/'
# L'homme : grognements de gorge, graves
serie('zombie_homme_cri', [rauque(f'{GR}{n}.wav', .9, .75) for n in (1, 7, 8)], .13, 1.5); serie('zombie_homme_mal', [rauque(f'{GR}{n}.wav', 1., .22) for n in (2, 3)], .1); serie('zombie_homme_mort', [fin_corps(rauque(HU+f'zombieDeath{n}.wav', .8, .65)) for n in (1, 4)], .15)
# La femme : cris rauques et stridents de créature, sans voix humaine
serie('zombie_femme_cri', [rauque(f'{MO}{n}.ogg', .95, .6, 200, 8000) for n in (6, 7, 9)], .12, 1.5); serie('zombie_femme_mal', [rauque(f'{MO}{n}.ogg', 1., .22, 200, 8000) for n in (14, 16)], .1); serie('zombie_femme_mort', [fin_corps(rauque(C1+'scream_02.ogg', .85, .8, 150, 7000)), fin_corps(rauque(f'{MO}11.ogg', .9, .9, 150, 7000))], .15)
# Le sauvage : il court à quatre pattes, c'est une bête
bete = lambda n, vit: filtre(net(v(f'dog-snarl*/**/dog-{n}.flac', vit)), 60, 7000); fauve = lambda n, vit: filtre(net(v(f'16-monster*/**/monster.{n}.ogg', vit)), 90, 7000)
serie('zombie_sauvage_cri', [salle(bete(n, .85), .4, .1, .15) for n in ('snarl', 'growl', 'grumble')], .13, 1.5); serie('zombie_sauvage_mal', [salle(y, .3, .08, .12) for y in (fauve(1, .9), bete('growl', 1.25)[:int(.3*F)], fauve(4, .95))], .11); serie('zombie_sauvage_mort', [fin_corps(mix((0, fauve(3, .75), 1), (0, bete('snarl', .7), .5))), fin_corps(mix((0, fauve(5, .75), 1), (0, bete('grumble', .7), .5)))], .16)
# L'instable : gonflé de liquide, il gargouille
bulle = [net(v(f'80-cc0-creature-sfx/**/burble_0{n}.ogg', .8)) for n in (1, 2)]
def g_(motif, vit, k=0): return salle(mix((0, filtre(net(v(motif, vit), .7), 80, 6000), 1), (.05, filtre(bulle[k], 100, 4000), .7)), .3, .08, .12)
serie('zombie_instable_cri', [g_(C2+'monster_10.ogg', .8), g_(C2+'monster_18.ogg', .8, 1), g_(C2+'monster_08.ogg', .8)], .13, 1.5); serie('zombie_instable_mal', [rauque(C2+f'slime_0{n}.ogg', .9, .25, 100, 5000) for n in (2, 4)], .1); serie('zombie_instable_mort', [g_(C1+'spit_02.ogg', .7, 1), g_(C2+'monster_19.ogg', .8)], .15)
ecrire('meche', mix((0, g_(C2+'monster_19.ogg', .7, 1), .8), (0, filtre(feu[:int(.8*F)], 300, 9000)*np.linspace(.3, 1, int(.8*F)), .7)), .14, 1.3)
# La horde au loin : grognements et bêtes mêlés
horde = [rauque(f'{GR}{n}.wav', .8, 1.) for n in (8, 1, 10, 7)]+[bete('snarl', .7), bete('grumble', .75), rauque(f'{MO}11.ogg', .8, 1.), rauque(f'{GR}2.wav', .7, .5)]
ecrire('horde', salle(mix(*[(.24*i, filtre(horde[i%8], 80, 2200), .5+.04*i) for i in range(12)]), 1.2, .35, .5), .2, 1.3)
# Les machines : chacune son mécanisme, puis sa façon de s'effondrer
arme_ = net(lire('reload/cock.wav', .8)); lame_ = lambda n, vit: filtre(net(v(f'20-sword*/**/sword.{n}.ogg', vit)), 200, 11000); moteur = lambda vit, d: filtre(net(v('100-cc0-sfx/**/machine_01.ogg', vit), d), 80, 4500)
serie('robot_fantassin_cri', [mix((0, arme_, 1), (.04, tole_, .5)) for tole_ in (net(v('100-cc0-sfx/**/metal_01.ogg'), .3), net(v('100-cc0-sfx/**/metal_06.ogg'), .3))], .1)
serie('robot_lame_cri', [salle(mix((0, lame_(n, .85), 1), (0, moteur(1.3, .35), .3)), .4, .12, .2) for n in (4, 8)], .1)
petit = coup(lire(A('Mossberg/N_30P')), 1.7, .4)
serie('robot_fantassin_mort', [mix((0, petit, .9), (0, grave(90, 35, .4, .1), .6), (.12, net(v(CH+f'metal_falling_0{n}.ogg', .85), .9), .7)) for n in (1, 2)], .24, 1.5)
serie('robot_lame_mort', [salle(mix((0, petit, .7), (.05, lame_(n, .6), .5), (.2, net(v(f'100-cc0-sfx/**/metal_{k}.ogg', .8), 1.), .8)), .6, .15, .25) for n, k in ((1, '09'), (6, '07'))], .24, 1.5)
serie('drone_mort', [mix((0, petit, .6), (0, moteur(1.8, .8)*np.linspace(1, .1, len(moteur(1.8, .8))), .5), (.35, net(v(CH+f'metal_falling_0{n}.ogg'), .4), .8)) for n in (3, 5)], .2, 1.4)
ecrire('faucheur', salle(mix((0, lame_(5, .5), 1), (0, moteur(.8, 1.), .6), (0, grave(75, 45, .8, .3), .5)), .8, .2, .35), .2, 1.5)

# --- Métal, bois, objets ---
for i, n in enumerate((2, 8, 5)): ecrire(f'parade_{i+1}', salle(filtre(net(v(f'20-sword*/**/sword_clash.{n}.ogg', .85), .6), 250, 11000), .4, .1, .15), .13, 1.4)
bois = [net(v(f'35-wooden*/**/crack{n}.mp3.flac'), .9) for n in ('01', '04', '06')]; choc = [net(v(f'35-wooden*/**/impactwood{n}.mp3.flac'), .25) for n in ('01', '05', '12')]
planche = net(v(CH+'falling_01.ogg'), .6)
for i in range(3):
    ecrire(f'casse_{i+1}', mix((0, bois[i], 1), (0, choc[i], .6), (.12, planche, .35)), .17, 1.4); ecrire(f'impact_bois_{i+1}', choc[i], .1, 1.3)
ecrire('garde_brisee', mix((0, net(v(CH+'metal_hit_02.ogg'), .5), 1), (.03, net(v(CH+'metal_falling_02.ogg'), .7), .6)), .17, 1.4)
# La machine géante se lance : tôle ralentie qui grince
ecrire('machine', salle(filtre(mix((0, net(v('100-cc0-sfx/**/metal_12.ogg', .5), 1.6), 1), (.1, net(v('metal-impact-sounds/bong1.wav', .45), 1.5), .5)), 40, 4500), .6, .2, .3), .22, 1.5)
for i, n in enumerate(('clink1_0', 'clink2', 'clink3')): ecrire(f'piece_{i+1}', mix((0, net(v(f'metal-impact-sounds/{n}.wav', .9), .26), 1), (.05, net(v(CH+f'metal_falling_0{i+3}.ogg'), .2), .25)), .075, 1.1)
sac = net(v('small-metal*/*.mp3')); ecrire('equipement', mix((0, tissu[1], .8), (.05, filtre(sac, 300, 9000), .6), (.2, cuir[2], .6), (.24, net(v('10-clicks*/**/click.3.ogg'), .2), .4)), .1, 1.1)
ecrire('coeur', mix((0, net(v(ARM+'bottle-pills-shake-02.wav'), .3), .7), (.3, net(v(ARM+'bottle-glass-uncork-01.wav'), .3), .4), (.42, tissu[0], .7)), .1, 1.1)
ecrire('cle', filtre(net(v(ARM+'keys-rattle-02.wav', .9), .8), 300, 11000), .1, 1.2)
ecrire('etoile', salle(mix((0, net(v('metal-impact-sounds/bing1.wav', .7), .9), .7), (0, net(v('metal-impact-sounds/thud3.wav', .8), .4), .6)), .8, .22, .3), .12, 1.1)
allume = filtre(air(7, .3), 90, 1800); ecrire('feu', mix((0, net(v('10-clicks*/**/click.10.ogg'), .3), .35), (.18, allume, .8), (.25, filtre(feu[:int(1.6*F)], 60, 8000)*np.exp(-np.arange(int(1.6*F))/F/.9), .9)), .13, 1.2)

# --- Radio, plasma, tonnerre ---
souffle_r = filtre(v('static/ScatterNoise1.mp3')[int(2*F):int(2.9*F)], 500, 3200); souffle_r /= np.abs(souffle_r).max()
porte = np.interp(np.arange(len(souffle_r))/F, (0, .01, .2, .23, .3, .33, .7, .72, .9), (0, 1, .8, .2, .2, .9, .6, 0, 0)); cl_ = net(v('10-clicks*/**/click.4.ogg'), .1)
ecrire('radio', mix((0, cl_, .5), (.02, souffle_r*porte, 1), (.74, cl_, .4)), .09, 1.6)
# Plasma : départ d'un gros fusil étouffé, et l'arc électrique qui claque (bruit haché, jamais une note)
x = np.arange(int(.55*F))/F; hache = (R.random(len(x)//180+1) > .45).repeat(180)[:len(x)]; arc = filtre(bruit(.55)*filtre(hache.astype(float), 0, 900), 700, 9000)*np.exp(-x/.12)
ecrire('plasma', salle(mix((0, filtre(coup(lire(A('Tikka/W_24P'), .7), .75/.7, .5), 35, 1600), 1), (0, arc/np.abs(arc).max(), .55), (0, grave(120, 34, .4, .12), .6)), .6, .16, .25), .23, 1.8)
to = max(glob.glob(SRC+'/voix/tonnerre/*'), key=os.path.getsize); y = lire(os.path.relpath(to, SRC)); g = filtre(y, 0, 400); h = F//10; e = np.sqrt((g[:len(g)//h*h].reshape(-1, h)**2).mean(1)); k = max(0, int(e.argmax())-6)*h
y = filtre(y[k:k+int(5*F)], 25, 2600); y *= np.minimum(1, np.arange(len(y))/F/.25)*np.minimum(1, (len(y)-np.arange(len(y)))/F/2.2); ecrire('tonnerre', y, .17, 1.4)

# --- Menus et grands moments : interrupteurs, coeur qui bat, portes qui claquent ---
ecrire('clic', filtre(net(v('10-clicks*/**/click.4.ogg'), .09), 200, 7000), .06, 1.); ecrire('refus', mix((0, filtre(net(v('10-clicks*/**/click.3.ogg', .7), .12), 100, 2500), 1), (.11, filtre(net(v('10-clicks*/**/click.3.ogg', .62), .14), 100, 2000), .9)), .08, 1.1)
ecrire('texte', filtre(net(v('10-clicks*/**/click.5.ogg'), .04), 300, 5000), .014, 1.)
claque = net(v('100-cc0-sfx/**/slam_02.ogg', .7), .8); tole = net(v('100-cc0-sfx/**/metal_08.ogg', .6), 1.2)
ecrire('palier', mix((0, claque, .8), (0, un_bat, .8)), .13, 1.3); ecrire('fureur_prete', mix((0, bat, 1), (0, filtre(tole, 40, 700), .25)), .17, 1.5)
ecrire('fureur', salle(mix((0, cri(homme, 3.96, 5.6, 1), .75), (0, claque, .8), (0, grave(95, 30, .8, .25), .8), (.55, bat, .5)), .8, .25, .35), .28, 1.6)
ecrire('vague_finie', salle(mix((0, claque, 1), (.02, filtre(tole, 40, 2500), .6)), 1.4, .4, .5), .17, 1.4)
ecrire('victoire', salle(mix((0, claque, .9), (.02, filtre(tole, 40, 2500), .6), (.55, claque, .7), (1.1, net(v('100-cc0-sfx/**/gong_02.ogg', .5), 2.), .7), (1.1, grave(80, 36, 1.4, .5), .7)), 1.8, .5, .5), .22, 1.4)
lent = mix((0, un_bat, 1), (.95, un_bat, .8), (2.05, un_bat, .55)); ecrire('gameover', salle(mix((0, filtre(tole, 35, 500), .7), (0, grave(70, 26, 2., .7), .7), (.2, lent, 1)), 1.6, .5, .4), .27, 1.5)
# Histoire : trois coups sur la porte en tôle (court, court, long)
p_ = filtre(net(v('100-cc0-sfx/**/slam_04.ogg'), .3), 50, 3000); ecrire('porte_coups', salle(mix((0, p_, .8), (.3, p_, .8), (.85, p_, 1), (.85, filtre(tole, 60, 1500), .4)), .9, .25, .4), .17, 1.3)
