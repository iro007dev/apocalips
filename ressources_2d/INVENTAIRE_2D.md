# Inventaire des assets 2D ajoutés — Ruée Stellaire

Ce document recense tous les assets 2D générés/complétés dans `ressources_2d/` ainsi que les ressources et scènes Godot prêtes à l'emploi.

## 1. Projectiles et tirs de balles
Dossier : `ressources_2d/effets/projectiles/` (`SpriteFrames` : `projectiles_spriteframes.tres`)

| Fichier | Dimensions | Frames | Usage |
| --- | --- | --- | --- |
| `balle_standard.png` | 128×32 | 4 (32×32) | Balle pistolet / fusil léger (vol + 3 frames d'impact) |
| `balle_lourde_mg.png` | 128×32 | 4 (32×32) | Balle lourde fusil d'assaut / mitrailleuse (vol + 3 frames d'impact) |
| `balle_sniper_bleu.png` | 160×32 | 5 (32×32) | Balle haute vélocité / énergie bleue pour `Soldier_3` (vol + 4 frames d'impact) |
| `balle_chevrotine.png` | 128×32 | 4 (32×32) | Gerbe de plombs (fusil à pompe) + dispersion |
| `roquette_rpg.png` | 192×32 | 4 (48×32) | Roquette RPG avec flamme et fumée animées |
| `flamme_jet.png` | 384×32 | 6 (64×32) | Jet de lance-flammes |
| `grenade_frag.png` | 128×32 | 4 (32×32) | Grenade à fragmentation en rotation |
| `grenade_fumigene.png` | 128×32 | 4 (32×32) | Grenade fumigène en rotation |
| `douille_cartouche.png` | 64×16 | 4 (16×16) | Douille éjectée en rotation |

Sprites statiques individuels (`ressources_2d/effets/projectiles/sprites/`):
- `balle_pistolet_sprite.png` (16×16)
- `balle_fusil_sprite.png` (24×16)
- `balle_sniper_sprite.png` (24×16)
- `roquette_sprite.png` (32×16)
- `grenade_sprite.png` (16×16)

## 2. Éclats de tir (Muzzle Flashes)
Dossier : `ressources_2d/effets/tirs/` (`SpriteFrames` : `muzzle_flash_spriteframes.tres`)

| Fichier | Dimensions | Frames | Usage |
| --- | --- | --- | --- |
| `muzzle_flash_jaune.png` | 128×32 | 4 (32×32) | Éclat de bouche standard (`Soldier_1`, `Soldier_2`) |
| `muzzle_flash_bleu.png` | 128×32 | 4 (32×32) | Éclat bleu énergie (`Soldier_3`, robots) |
| `muzzle_flash_lourd.png` | 192×48 | 4 (48×48) | Éclat lourd (MG, fusil à pompe, RPG) |
| `trainee_balle.png` | 64×16 | 2 (32×16) | Traînée lumineuse de balle |

## 3. Impacts de balles
Dossier : `ressources_2d/effets/impacts/` (`SpriteFrames` : `impacts_spriteframes.tres`)

| Fichier | Dimensions | Frames | Usage |
| --- | --- | --- | --- |
| `impact_etincelles.png` | 160×32 | 5 (32×32) | Ricochet / métal / blindage |
| `impact_sang.png` | 160×32 | 5 (32×32) | Impact organique (zombies / soldats) |
| `impact_electrique.png` | 160×32 | 5 (32×32) | Court-circuit bleu (robots) |
| `impact_poussiere.png` | 160×32 | 5 (32×32) | Impact sur sol / pierre |

## 4. Explosions complétées et spritesheets
Dossier : `ressources_2d/effets/explosions/` (`SpriteFrames` : `explosions_spriteframes.tres`)

Nouvelles explosions ajoutées :
- `explosion_petite_impact.png` (288×48, 6 frames 48×48) — micro-explosion d'impact
- `explosion_grenade.png` (512×64, 8 frames 64×64) — explosion de grenade au sol
- `explosion_rpg_baril.png` (960×96, 10 frames 96×96) — grosse explosion (RPG / baril)
- `explosion_robot_emp.png` (512×64, 8 frames 64×64) — explosion EMP électrique de robot
- `ressources_2d/joueur/soldat/Soldier_2/Explosion.png` (1152×128, 9 frames 128×128) — complète `Soldier_2` (qui n'avait que `Grenade.png`)

Spritesheets horizontales générées depuis les packs CraftPix existants (`ressources_2d/effets/explosions/spritesheets/`) :
- `Circle_explosion_sheet.png` (1920×192, 10 frames)
- `Explosion_sheet.png` (1920×192, 10 frames)
- `Explosion_blue_circle_sheet.png` (1920×192, 10 frames)
- `Explosion_blue_oval_sheet.png` (2020×202, 10 frames)
- `Explosion_gas_sheet.png` (1920×192, 10 frames)
- `Explosion_gas_circle_sheet.png` (1950×195, 10 frames)
- `Explosion_two_colors_sheet.png` (2110×211, 10 frames)
- `Nuclear_explosion_sheet.png` (2560×256, 10 frames)
- `Fire_sheet.png` (768×128, 6 frames)
- `Smoke_sheet.png` (768×128, 6 frames)

## 5. Objets de combat, viseurs et icônes HUD
- `ressources_2d/decors/objets_combat/baril_explosif.png` (144×48, 3 frames 48×48 : intact, endommagé, clignotant)
- `ressources_2d/decors/objets_combat/caisse_munitions.png` (32×32)
- `ressources_2d/decors/objets_combat/trousse_soin.png` (32×32)
- `ressources_2d/decors/objets_combat/boite_grenades.png` (32×32)
- `ressources_2d/decors/objets_combat/gilet_armure.png` (32×32)
- `ressources_2d/interface/Viseurs/viseur_croix.png` (32×32)
- `ressources_2d/interface/Viseurs/viseur_cercle.png` (32×32)
- `ressources_2d/interface/Viseurs/viseur_sniper.png` (32×32)
- `ressources_2d/interface/HUD/CHARACTER HUD/Grenade Icon.png` (32×32)

## 6. Scènes Godot prêtes à l'emploi
- `scenes/effets/projectile_balle.tscn` (`scenes/script/projectile_balle.gd`)
- `scenes/effets/explosion_fx.tscn` (`scenes/script/effet_ponctuel.gd`)
- `scenes/effets/impact_fx.tscn` (`scenes/script/effet_ponctuel.gd`)
- `scenes/effets/muzzle_flash_fx.tscn` (`scenes/script/effet_ponctuel.gd`)
