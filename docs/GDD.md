# Vibe Valley, game design document v0.2

Statut : validé par Lucas le 9 décembre 2026, à confirmer par Mattia et Vitoff.
Dernière mise à jour : 9 décembre 2026.

## 1. Fiche produit

| Champ | Valeur |
|---|---|
| Titre | Vibe Valley |
| Endgame | Slop City |
| Genre | Tycoon, gestion, construction |
| Fantasy | Une seule entreprise, une chaîne de production mondiale |
| Perspective | 3D low-poly, caméra isométrique fixe |
| Plateforme | Windows desktop |
| Moteur | Godot 4.x, GDScript |
| Mode | Solo |
| Langues | FR, EN |
| Durée d'une run | 30 à 45 minutes pour la démo, 45 à 60 pour la version complète |
| Durée d'une session | 15 à 30 minutes |
| Public | 16 à 35 ans, gamers, développeurs, curieux d'IA |
| Référence | Data Center Tycoon, Two Point Campus, Game Dev Tycoon |
| Prix visé | Gratuit pour la démo, prix à définir pour la version complète |

## 2. Pitch

Tu es un vibecoder fauché. Dans ton garage, tu génères des apps médiocres, des vidéos, des newsletters et des NPC avec un modèle d'IA. Tu les vends, tu réinvestis dans des GPU et des agents, et tu transformes ta vallée en **Slop City**, la capitale mondiale du contenu généré par IA.

Tu ne joues pas un maire : tu possèdes une seule chaîne de production, et c'est elle qui devient une ville.

Tagline FR : « Bâtis l'empire du code IA, un slop à la fois. »
Tagline EN : « Build the AI slop empire, one bad idea at a time. »

## 3. Piliers

1. **Lisible en trois secondes.** Un screenshot doit raconter la blague : une ville absurde, des agents qui grouillent, des chiffres qui montent.
2. **Escalade visible.** Le garage devient un open space, puis un datacenter, puis une ville. Le joueur voit physiquement sa réussite.
3. **Décisions absurdes, conséquences sérieuses.** Chaque choix est drôle sur la forme et lisible sur le fond.
4. **Un slop de plus.** La boucle doit donner envie de relancer une run, pas seulement de finir la première.
5. **Partageable.** La carte de fin de run et le défi hebdomadaire sont conçus pour être montrés à des amis.

## 4. Boucle de jeu

### 4.1 Boucle de 30 secondes

1. Le joueur pose un bureau d'agent sur la grille.
2. L'agent produit du slop.
3. Le hub de distribution vend le slop.
4. Le cash tombe, les chiffres montent.

### 4.2 Boucle de 5 minutes

1. Arbitrer entre volume et qualité.
2. Acheter un bâtiment ou une amélioration.
3. Choisir un contrat.
4. Réagir à un event.

### 4.3 Boucle de session

1. Lire les objectifs de l'acte.
2. Optimiser la chaîne de production.
3. Atteindre le seuil de slopshare.
4. Débloquer l'acte suivant.
5. Enchaîner ou sauvegarder.

### 4.4 Boucle méta

1. Finir une run, gagner ou perdre.
2. Recevoir une carte d'empire partageable.
3. Comparer son slopshare au classement local.
4. Rejouer avec un seed hebdomadaire et des modificateurs.

## 5. Ressources

| Ressource | Symbole | Rôle | Stockage |
|---|---|---|---|
| Cash | $ | Acheter, construire, payer les salaires | Cumulable |
| Compute | ⚡ | Faire tourner les agents | Flux, consommé en continu |
| Hype | 🔥 | Multiplie la demande et les ventes | Cumulable, décroît |
| Réputation | ⭐ | Débloque les contrats premium, réduit le risque régulateur | 0 à 100 |
| Slopshare | % | Score principal, part du contenu mondial | 0 à 100 |

### 5.1 Règles de lecture

- Le cash est la ressource de décision à court terme.
- Le compute est la ressource de planification à moyen terme.
- La hype est un pic, pas une réserve.
- La réputation est une assurance.
- Le slopshare est le score, pas une ressource à dépenser.

## 6. Chaîne de production

```text
Bureau d'agent -> Slop -> Hub de distribution -> Cash + Hype
       ^                        |
       |                        v
   Compute <--- Rack GPU    Réputation <--- Bureau PR
```

### 6.1 Bâtiments v0.1

| Bâtiment | Coût | Effet | Consomme | Déblocage |
|---|---|---|---|---|
| Bureau d'agent | 500 $ | +10 slop/min | 4 compute/min, 1 $/s de salaire | Acte 1 |
| Rack GPU | 1 200 $ | +20 compute/min | 2 $/s d'électricité | Acte 1 |
| Hub de distribution | 2 000 $ | Convertit 10 slop/min en 15 $/min | 10 slop/min | Acte 1 |
| Bean bag | 300 $ | +10 % de vitesse aux bureaux adjacents | Aucun | Acte 1 |
| Studio de contenu | 5 000 $ | +25 % de qualité, -10 % de volume | 5 compute/min | Acte 2 |
| Bureau PR | 8 000 $ | +2 réputation/min | 5 $/s | Acte 2 |
| Sous-station | 1 500 $ | +15 % de compute aux racks adjacents | Aucun | Acte 2 |
| Campus | 50 000 $ | Débloque l'acte 3 et 4 places de bâtiment | 20 $/s | Acte 3 |

### 6.2 Niveaux

Chaque bâtiment a 5 niveaux. Le coût du niveau suivant suit :

```text
cout_niveau_n = cout_base * 1.8 ^ (n - 1)
```

Le gain suit :

```text
gain_niveau_n = gain_base * 1.35 ^ (n - 1)
```

### 6.3 Synergies

- Deux bureaux adjacents donnent +5 % de vitesse à chacun.
- Un bean bag adjacent donne +10 % de vitesse aux bureaux.
- Une sous-station adjacente donne +15 % de compute aux racks.
- Un studio adjacent donne +10 % de qualité aux hubs.
- Les synergies ne se cumulent pas au-delà de deux fois le même type.

## 7. Qualité et volume

Le joueur a un curseur global, le **Slop Meter**, de 0 à 100.

| Valeur | Production | Qualité | Réputation | Prix de vente |
|---|---|---|---|---|
| 0 à 30 | -30 % | +25 % | +1/min | +20 % |
| 31 à 70 | Neutre | Neutre | Neutre | Neutre |
| 71 à 100 | +50 % | -25 % | -2/min | -15 % |

Le Slop Meter est la décision centrale. Il est visible dans le HUD et modifie la couleur des bâtiments.

**Décision validée :** curseur global en v0.1. Le réglage par bâtiment est repoussé en v1.1.

## 8. Formules

### 8.1 Production de slop

```text
slop_par_min = nb_bureaux * 10 * multiplicateur_niveau * (1 + synergies) * multiplicateur_slop * (1 + hype / 200)
```

### 8.2 Compute

```text
compute_par_min = nb_racks * 20 * multiplicateur_niveau * (1 + synergies)
compute_consomme = nb_bureaux * 4 + nb_studios * 5
```

Si `compute_consomme > compute_par_min`, les bureaux tournent au rythme :

```text
ratio = compute_par_min / compute_consomme
slop_par_min = slop_par_min * ratio
```

### 8.3 Ventes

```text
slop_vendu = min(slop_par_min, demande)
demande = 50 + hype * 2 + reputation * 1.5
cash_par_min = slop_vendu * prix_unitaire * multiplicateur_contrat
```

### 8.4 Hype

```text
hype = hype * 0.95 ^ (secondes / 10)
```

La hype décroît de 5 % toutes les 10 secondes. Elle est alimentée par les ventes, les contrats et les events.

### 8.5 Réputation

```text
reputation = clamp(reputation + gain_pr - perte_slop - penalites_event, 0, 100)
```

### 8.6 Slopshare

```text
slopshare = production_totale / production_mondiale * 100
production_mondiale = 10 000 * (1 + acte * 4)
```

Le slopshare est recalculé toutes les 10 secondes. Il ne redescend pas, sauf event majeur.

## 9. Contrats

Trois contrats sont proposés en permanence. Ils se rafraîchissent toutes les 2 minutes ou après acceptation.

| Type | Durée | Récompense | Risque | Condition |
|---|---|---|---|---|
| App de merde | 60 s | 1 000 $ | Faible | Aucune |
| Campagne de marque | 120 s | 5 000 $ | Moyen | Réputation > 40 |
| Licorne | 180 s | 20 000 $ | Élevé | Réputation > 70 |
| Audit | 90 s | 2 000 $ | Moyen | Réputation < 50 |
| Mème sponsorisé | 45 s | 3 000 $ | Faible | Hype > 50 |

Un contrat échoué coûte de la réputation et annule la récompense. Un contrat réussi donne un bonus de hype.

## 10. Progression et actes

| Acte | Nom | Objectif | Déblocages | Périmètre |
|---|---|---|---|---|
| 1 | Garage | 10 000 $ et 1 % de slopshare | Bureau, rack, hub, bean bag | Démo |
| 2 | Open space | 100 000 $ et 10 % | Studio, PR, sous-station, contrats premium | Démo |
| 3 | Datacenter | 1 000 000 $ et 50 %, puis IPO | Campus, events majeurs, automatisation | Démo, victoire |
| 4 | Singularité | 100 % de slopshare | Mega projets, prestige | Version complète |

La démo s'arrête à l'acte 3, sur l'IPO à 50 %. L'acte 4 et la Singularité sont hors démo.

### 10.1 Prestige

Après la Singularité, le joueur peut relancer une run avec un multiplicateur permanent :

```text
multiplicateur_prestige = 1 + 0.1 * niveau_fondateur
```

Chaque prestige débloque des cosmétiques et des modificateurs de départ.

## 11. Events

Un event toutes les 90 à 150 secondes, jamais deux fois de suite le même.

| Event | Effet | Durée |
|---|---|---|
| Un influenceur parle de toi | Hype x2 | 60 s |
| Ton modèle hallucine | Production -20 % | 60 s |
| Panne de courant | Compute -50 % | 30 s |
| Bad buzz | Réputation -10, hype +30 | Instantané |
| Le régulateur appelle | Amende de 5 000 $ si réputation < 30 | Instantané |
| Fuite de données | Payer 3 000 $ ou perdre 15 de réputation | Choix |
| Concurrent licorne | Demande -20 % | 120 s |
| Mème viral | Hype +50 | Instantané |
| Burnout d'agent | Un bureau inactif | 30 s |
| Nouveau modèle | Tous les bureaux -10 %, mais +20 % de qualité | 90 s |
| Subvention IA | +10 000 $ | Instantané |
| Audit surprise | Si PR < niveau 2, amende de 8 000 $ | Instantané |

Chaque event affiche une carte avec un titre, une illustration simple, une phrase drôle et deux choix quand c'est pertinent.

## 12. Victoire, défaite, relance

### 12.1 Victoire

- **IPO** : atteindre 50 % de slopshare. Victoire de la démo, écran de victoire, carte d'empire, possibilité de continuer en mode endless.
- **Singularité** : atteindre 100 % après un prestige. Victoire de la version complète, écran spécial, cosmétique permanent.

### 12.2 Défaite

- **Faillite** : cash négatif pendant 60 secondes.
- **Shutdown** : réputation à 0 pendant 120 secondes.
- La défaite n'efface pas la progression méta. Elle donne une carte de post-mortem et un conseil.

**Décision validée :** la défaite est douce. Pas de game over brutal, toujours un post-mortem et une relance.

### 12.3 Relance

- Bouton « Nouvelle run » avec le même seed ou un seed aléatoire.
- Le seed est affiché et partageable.
- Le seed hebdomadaire est le même pour tout le monde et se termine le lundi.

## 13. Méta et viral

### 13.1 Carte d'empire

En fin de run, le jeu génère une image PNG avec :

- Le nom de la ville et le seed.
- Le slopshare final.
- Le cash total généré.
- Le nombre d'agents.
- Une capture de la ville.
- Un titre drôle généré à partir des stats.
- Le logo Vibe Valley et l'URL du jeu.

### 13.2 Classement local et codes de run

- Stocké en JSON dans le dossier utilisateur.
- Une entrée par run : seed, score, date, durée.
- Affichage des 10 meilleures runs.
- En fin de run, un code compact (seed, slopshare, cash, acte, date) est copiable.
- Un écran « Comparer » permet de coller le code d'un ami et d'afficher ses stats.
- Aucun serveur, aucun compte : le classement entre joueurs se fait par code ou par carte d'empire.

### 13.3 Défi hebdomadaire

- Un seed imposé.
- Deux modificateurs : un bonus et un malus.
- Classement local et code de partage.
- En v1.1, classement en ligne optionnel.

### 13.4 Photo mode (hors démo)

- Caméra libre limitée, filtre, cadre, logo.
- Accessible depuis le menu pause.
- Export PNG.

## 14. UX et caméra

### 14.1 Caméra

- Isométrique, inclinaison de 35°.
- Rotation par paliers de 90° avec Q et E.
- Zoom sur 3 niveaux avec la molette.
- Déplacement avec ZQSD ou les flèches, ou en glissant avec le clic droit.
- Pas de rotation libre, pas de caméra première personne.

### 14.2 Placement

- Grille de 2 mètres.
- Fantôme vert si valide, rouge si invalide.
- Aperçu du coût et de l'effet.
- Annulation avec Ctrl+Z sur les 10 dernières actions.
- Pas de rotation libre des bâtiments, seulement 4 orientations.

### 14.3 HUD

- Barre supérieure : cash, compute, hype, réputation, slopshare.
- Menu de gauche : bâtiments, classés par catégorie.
- Bas de l'écran : vitesse 1x, 2x, 4x, pause.
- Droite : notifications et contrats.
- Touche Tab : vue globale de la ville.
- Touche F1 : aide contextuelle.

### 14.4 Onboarding

Cinq étapes, moins de 90 secondes :

1. Pose ton premier bureau.
2. Pose ton premier rack.
3. Pose ton premier hub.
4. Vends ton premier slop.
5. Accepte ton premier contrat.

Chaque étape est un tooltip ancré sur l'élément, avec une phrase drôle et une action.

## 15. Direction artistique

- Low-poly, flat shading, style jouet.
- Palette et règles détaillées dans le dépôt `vibe-valley-brand`.
- Un acte, une ambiance :

| Acte | Ambiance | Couleurs dominantes |
|---|---|---|
| 1 | Garage ensoleillé | beige, orange, vert |
| 2 | Open space saturé | violet, turquoise, blanc |
| 3 | Datacenter nocturne | bleu nuit, cyan, néon |
| 4 | Ville au coucher du soleil | corail, or, violet |

- Les bâtiments ont des silhouettes exagérées et des enseignes lisibles.
- Les agents sont des capsules avec un chapeau, pas des humains détaillés.
- Les effets sont courts et satisfaisants : pièces, confettis, fumée, glitch.

## 16. Audio

- Musique : trois boucles lo-fi tech corporate, une par acte.
- SFX : placement, vente, erreur, event, level up, contrat réussi.
- Pas de voix off en v1. Les agents émettent des sons de gorge absurdes.
- Volume musique, SFX et voix séparés dans les options.

## 17. Internationalisation

- Un fichier CSV `translations.csv` avec les colonnes `key,fr,en`.
- Clés par domaine : `ui.*`, `building.*`, `event.*`, `contract.*`, `tutorial.*`.
- Le français est la langue par défaut, l'anglais le fallback.
- Aucun texte en dur dans les scènes.
- Les nombres sont formatés selon la locale.

## 18. Scope de la démo v0.1

### Inclus

- Une carte de 32 x 32 tuiles.
- Huit bâtiments.
- Trois actes.
- Douze events.
- Cinq contrats.
- Sauvegarde automatique, trois slots.
- Carte d'empire, classement local et codes de run.
- FR et EN.
- Export Windows.

### Exclu

- Multijoueur et serveur.
- Classement en ligne.
- Acte 4 et Singularité.
- Mode photo.
- Steam, succès, cloud save.
- Monétisation.
- Mod support.
- Manette.
- Mobile, macOS, Linux, web.
- Voix off.
- Campagne scénarisée.
- Plus d'une carte.

## 19. Métriques de succès

- 60 fps sur une GTX 1050 ou un iGPU récent.
- Temps de chargement inférieur à 2 secondes.
- Première action en moins de 30 secondes.
- Run complète en 30 à 45 minutes pour la démo, 45 à 60 pour la version complète.
- Cinq playtests amis, avec la question : « tu relancerais une run ? ».
- Zéro crash sur 10 runs consécutives.
- Au moins trois captures d'écran postables par run.

## 20. Références

- **Data Center Tycoon** : thème, lisibilité 3D, montée en puissance.
- **Two Point Campus** : humour, UI, personnalité des agents.
- **Game Dev Tycoon** : fantasme de bâtir une boîte tech.
- **RollerCoaster Tycoon** : échelle et liberté de construction.
- **The Sims** : mode construction lisible.
- **Silicon Valley** : ton satirique.
- **Startup Panic** : boucle de startup.
- **AI slop memes** : matière première des textes et des events.

## 21. Décisions validées et questions restantes

### 21.1 Décisions validées le 9 décembre 2026

| Question | Décision |
|---|---|
| Une entreprise ou un territoire ? | Une seule entreprise, une chaîne de production mondiale. |
| Peut-on perdre ? | Oui, en douceur : faillite ou shutdown, post-mortem et relance. |
| Slop Meter global ou par bâtiment ? | Global en v0.1. Par bâtiment en v1.1. |
| Social local ou en ligne ? | Solo, classement local et codes de run. Pas de serveur. |
| Périmètre de la démo ? | 3 actes, 30 à 45 minutes, victoire à l'IPO, acte 4 hors démo. |

### 21.2 Questions à trancher avant de coder

1. Qui prend les chapeaux R1, R2 et R3 ?
2. Quelle est la date exacte de la démo ?
3. Combien de bâtiments maximum à l'écran pour rester lisible ?
4. Quel est le prix de la version complète, si elle existe ?
5. Quelle est la stratégie de communication : TikTok, YouTube, itch.io, X ?
6. Le seed hebdomadaire est-il dans la démo ou en v1.1 ?
7. Le classement local doit-il être exportable en JSON ou seulement en code ?
8. Combien de langues au-delà de FR et EN ?
9. Quelle est la politique de mise à jour après la démo ?
10. Qui gère la page itch.io, les captures et le trailer ?
