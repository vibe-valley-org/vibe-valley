# Vibe Valley, game design document v0.3

Statut : validé par Lucas, Mattia et Vitoff le 10 décembre 2026.
Dernière mise à jour : 10 décembre 2026.
Économie : profil A, croissance accessible, contrats inclus, sans stock ni crédit (D-026).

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
| Date de la démo | 8 janvier 2027 |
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
4. Rejouer avec le même seed ou un seed aléatoire. Le défi hebdomadaire est hors démo.

## 5. Ressources

| Ressource | Symbole | Rôle | Stockage |
|---|---|---|---|
| Cash | $ | Acheter, construire, payer les charges | Peut devenir négatif |
| Compute | UC/min | Faire tourner les bureaux et les studios | Flux, aucun stock |
| Hype | H | Multiplie la demande | 0 à 100, demi-vie 90 s |
| Réputation | R | Qualité, PR, contrats, événements | 0 à 100 |
| Slopshare | % | Score principal, part cumulée du marché de référence | 0 à 100, ne redescend pas |

### 5.1 Règles de lecture

- Le cash est la ressource de décision à court terme.
- Le compute est la ressource de planification à moyen terme, en UC/min.
- La hype est un pic, pas une réserve : elle accélère la demande et retombe.
- La réputation est une assurance : elle débloque les contrats et évite le shutdown.
- Le slopshare est le score, pas une ressource à dépenser. C'est une conquête cumulée, pas une part instantanée du débit mondial.

## 6. Chaîne de production

```text
Bureau d'agent -> Slop -> Hub de distribution -> Cash + Hype
       ^                        |
       |                        v
   Compute <--- Rack GPU    Réputation <--- Bureau PR
```

### 6.1 Bâtiments v0.3

Tous les bâtiments font 2 × 2 cases, sauf le campus en 4 × 4. Le prix de la première copie est indiqué ; chaque copie suivante coûte 15 % de plus.

| Bâtiment | Coût | Charges/min | Effet niveau 1 | Compute | Déblocage |
|---|---:|---:|---|---:|---|
| Bureau d'agent | 300 $ | 20 $ | 60 slops/min | 4 UC/min | Acte 1 |
| Rack GPU | 500 $ | 30 $ | 20 UC/min | 0 | Acte 1 |
| Hub de distribution | 400 $ | 10 $ | Débit de 100 slops/min | 0 | Acte 1 |
| Bean bag | 250 $ | 0 $ | +10 % aux bureaux adjacents, deux bonus max | 0 | Acte 1 |
| Studio de contenu | 1 800 $ | 40 $ | +10 qualité globale, plafond +20 | 3 UC/min | Acte 2 |
| Bureau PR | 1 600 $ | 30 $ | +1,5 R/min | 0 | Acte 2 |
| Sous-station | 1 200 $ | 15 $ | +15 % aux racks adjacents, deux bonus max | 0 | Acte 2 |
| Campus | 20 000 $ | 100 $ | Autorise le passage à l'acte 3 | 0 | Acte 2, si G ≥ 80 000 $ et R ≥ 40 |

Plafonds : 12 bâtiments à l'acte 1, 24 à l'acte 2, 40 à l'acte 3. Le campus compte dans le plafond et reste unique. Un bâtiment peut être mis en veille : zéro production, zéro besoin compute, 25 % des charges.

### 6.2 Niveaux

Seuls les bureaux, racks, hubs et bureaux PR montent en niveau. Les niveaux maximum sont 2 à l'acte 1, 4 à l'acte 2 et 5 à l'acte 3.

```text
coût L -> L+1 = arrondi10(coût_base * 2,6 ^ L)
débit(L) = débit_base * 1,6 ^ (L - 1)
charges(L) = charges_base * 1,35 ^ (L - 1)
```

`arrondi10(x) = 10 * ceil(x / 10)`. Les prix des améliorations n'utilisent pas l'inflation du nombre de copies.

### 6.3 Synergies

L'adjacence est un segment de bord partagé, pas une diagonale. Les bonus se comptent par bâtiment distinct, avec deux maximum par type.

- Bureau : +5 % par autre bureau actif adjacent, +10 % par bean bag actif adjacent. Maximum +30 %.
- Rack : +15 % par sous-station active adjacente. Maximum +30 %.
- Studio : bonus global déjà inclus dans la qualité, aucun bonus de proximité.
- Aucun autre bonus, notamment aucun cumul multiplicatif caché du campus.

## 7. Qualité et volume

Le joueur a un curseur global, le **Slop Meter**, de 0 à 100. Valeur initiale : 50.

| Réglage | Production | Qualité | Prix relatif | Dérive de réputation |
|---|---:|---:|---:|---:|
| 0 | ×0,75 | 90 | ×1,20 | +2/min |
| 50 | ×1 | 60 | ×1 | 0 |
| 100 | ×1,25 | 30 | ×0,80 | -2/min |

```text
m_volume = 0,75 + 0,005 * s
q = clamp(90 - 0,60 * s + bonus_studios + bonus_événements, 0, 100)
prix_unitaire = 10 * (0,60 + q / 150)
R_dot_qualité = (q_livré - 60) / 15 par minute, uniquement si des unités sont livrées
```

Le studio donne +10 de qualité, avec un plafond de +20. Le Slop Meter est la décision centrale. Il est visible dans le HUD et modifie la couleur des bâtiments.

**Décision validée :** curseur global en v1.0. Le réglage par bâtiment est repoussé en v1.1.

## 8. Formules

Les débits sont par minute. Un tick dure 0,1 seconde simulée, donc une minute vaut 600 ticks. La quantité d'un tick vaut `débit / 600`.

### 8.1 Production de slop

```text
P = somme(capacité_bureau(L) * (1 + bonus_adjacence)) * a * m_volume * multiplicateur_événement_production
```

### 8.2 Compute

```text
F = somme(racks * 20 * 1,6^(L-1) * (1 + bonus_sous_station))
N = somme(bureaux * 4 * 1,6^(L-1)) + somme(studios * 3)
a = min(1, F / N) si N > 0, sinon 1
```

Les bureaux partagent la pénurie proportionnellement, sans priorité cachée. Aucun stock de compute n'est conservé.

### 8.3 Qualité

```text
q = clamp(90 - 0,60 * s + min(20, 10 * nb_studios_actifs * a) + bonus_événements, 0, 100)
```

### 8.4 Ventes sans stock

```text
disponible_tick = P / 600
vendu_tick = min(disponible_tick, V / 600, D / 600)
prix_unitaire = 10 * (0,60 + q / 150)
recettes_tick = vendu_tick * prix_unitaire
déchets_tick = disponible_tick - vendu_tick
```

Une unité produite mais invendue est perdue au tick suivant : aucun report, aucun stock. Le hub limite le débit, la demande limite le marché. Les ventes publiques alimentent U et les recettes alimentent G.

### 8.5 Demande

```text
D = demande_base_acte * (1 + 0,005 * H) * (0,5 + R / 120) * multiplicateur_événement_demande
demande_base = 1 200 / 3 500 / 10 000 slops/min selon l'acte
```

### 8.6 Hype

```text
H = clamp(H * exp(-ln(2) * dt_sec / 90) + 0,01 * unités_livrées_tick + bonus_contrats, 0, 100)
```

La hype a une demi-vie de 90 secondes simulées. Elle est alimentée par les ventes et les contrats réussis. Elle ne multiplie pas la production.

### 8.7 Réputation

```text
R_dot = (q_livré - 60) / 15 + gain_PR + effets_événements + contrats
R = clamp(R + R_dot * dt_min, 0, 100)
```

La dérive de qualité ne s'applique que si des unités sont réellement livrées pendant le tick. Le bureau PR rapporte +1,5 R/min à niveau 1, multiplié par 1,6 par niveau.

### 8.8 Slopshare

```text
U = unités livrées cumulées
M = 134 200 slops
slopshare = min(100, 100 * U / M)
```

`M` est fixé au début de la run et ne change pas d'acte en acte. L'IPO de la démo est à 50 %, soit 67 100 unités livrées. Le slopshare ne redescend pas.

### 8.9 Cash et charges

```text
charges = somme(charges_base * 1,35^(L-1)) + 25 % pour les bâtiments en veille
cash += recettes_commerciales + primes - charges - amendes
```

Le cash peut devenir négatif. Une faillite se déclenche après 60 secondes de cash strictement négatif.

## 9. Contrats

Trois offres sont proposées en permanence. Elles sont recréées toutes les 120 secondes simulées. Un seul contrat peut être actif à la fois.

Accepter un contrat ne détourne aucune unité : les ventes publiques comptent pour le quota si leur qualité atteint le minimum du contrat. Une vente ne peut être comptée qu'une fois.

```text
r_ref = clamp(débit moyen livré sur les 60 dernières secondes, 60, 10 000)
quota = ceil(r_ref * durée_min * fraction)
prime = arrondi10(quota * 10 * taux_prime)
```

| Contrat | Acte min. | Durée | Fraction | Qualité min. | Condition | Prime | H à la réussite | R réussite / échec |
|---|---:|---:|---:|---:|---|---:|---:|---:|
| App douteuse | 1 | 120 s | 0,60 | 0 | Aucune | 15 % | +5 | +1 / -3 |
| Campagne de marque | 2 | 180 s | 0,60 | 70 | R ≥ 50 | 25 % | +8 | +3 / -5 |
| Client licorne | 3 | 240 s | 0,70 | 85 | R ≥ 75 | 40 % | +12 | +5 / -8 |
| Mission de remise à niveau | 2 | 120 s | 0,40 | 80 | R < 50 | 10 % | +3 | +10 / -3 |
| Mème sponsorisé | 1 | 90 s | 0,55 | 0 | H ≥ 40 | 20 % | +10 | +1 / -4 |

La prime est fixée à la création de l'offre. Elle ne dépend ni de la qualité, ni du marché. Une vente de contrat est payée une seule fois, au prix public normal. Un contrat échoué ou abandonné retire de la réputation et annule la prime. Un contrat réussi donne un bonus de hype. Les conditions H et R sont vérifiées à l'acceptation seulement ; la qualité minimale reste requise pour chaque unité comptée.

## 10. Progression et actes

| Acte | Nom | Déclencheur | Plafond | Niveau max | Déblocages |
|---|---|---|---:|---:|---|
| 1 | Garage | Début de run | 12 | 2 | Bureau, rack, hub, bean bag |
| 2 | Open space | G ≥ 15 000 $ | 24 | 4 | Studio, PR, sous-station ; campus si G ≥ 80 000 $ et R ≥ 40 |
| 3 | Datacenter | Campus construit, G ≥ 80 000 $ et R ≥ 40 | 40 | 5 | Les huit types ; IPO |

Les seuils de G comptent uniquement les recettes commerciales, pas les primes, subventions ou reventes. Le campus est un investissement d'accès : il ne donne aucun bonus caché. La démo s'arrête à l'acte 3, sur l'IPO à 50 % de slopshare et R ≥ 10.

### 10.1 Prestige et acte 4 (hors démo)

L'acte 4, la Singularité et le prestige ne sont pas dans la démo. Ils sont repoussés à la version complète, avec une décision séparée sur leur économie.

## 11. Events

Premier event après 180 secondes simulées, puis un event toutes les 120 à 180 secondes, jamais deux fois de suite le même. Le profil A utilise une gravité de 0,5 : les réductions de débit sont multipliées par ce coefficient, les bonus positifs ne le sont pas.

```text
réduction = max(0, 1 - p * 0,5)
amende = arrondi10(clamp(0,25 * G_60s, 100, 5 000) * 0,5)
```

`G_60s` est la recette commerciale des 60 dernières secondes, jamais les primes.

| Event | Effet | Durée / condition |
|---|---|---|
| Un influenceur parle de toi | H +20, demande ×1,30 | H instantanée ; demande 60 s |
| Ton modèle hallucine | Production ×0,90 | 45 s |
| Panne de courant | Compute ×0,85 | 30 s, charges inchangées |
| Bad buzz | R -3, H +15 | Instantané |
| Le régulateur appelle | Amende si R < 35 | Instantané, sinon rien |
| Fuite de données | Payer l'amende ou R -4 | Choix, simulation suspendue |
| Concurrent licorne | Demande ×0,90 | 60 s, contrats non affectés |
| Mème viral | H +25 | Instantané |
| Burnout d'agent | Un bureau actif devient inopérant | 30 s |
| Nouveau modèle | Production ×0,95, qualité +10 | 60 s |
| Subvention IA | Cash + 1 000 × acte | Instantané, hors recettes commerciales |
| Audit surprise | Amende si aucun PR niveau ≥ 2 et R < 65 | Instantané, sinon protection |

Chaque event affiche une carte avec un titre, une illustration simple, une phrase drôle et deux choix quand c'est pertinent. Un event sans pénalité reste consommé et affiche « votre préparation vous protège ».

## 12. Victoire, défaite, relance

### 12.1 Victoire

- **IPO** : à l'acte 3, atteindre 50 % de slopshare et R ≥ 10. C'est la victoire de la démo. Le résultat est gelé, une carte d'empire est générée, et le joueur peut relancer une run ou continuer en mode libre.
- **Singularité** : hors démo, version complète.

### 12.2 Défaite

- **Faillite** : cash strictement négatif pendant 60 secondes simulées consécutives.
- **Shutdown** : réputation à 0 pendant 120 secondes simulées consécutives.
- Pas de mort par timer : 45 minutes est une cible, pas une limite.
- La défaite n'efface pas les records. Elle donne une carte de post-mortem et un conseil.

**Décision validée :** la défaite est douce. Pas de game over brutal, toujours un post-mortem et une relance.

### 12.3 Relance

- Bouton « Nouvelle run » avec le même seed ou un seed aléatoire.
- Le seed est affiché et partageable.
- Le défi hebdomadaire est hors démo. Le simple partage de seed reste disponible.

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

### 13.3 Défi hebdomadaire (hors démo)

- Reporté en v1.1 : seed imposé, un bonus et un malus, classement local et code de partage.
- En v1.1 également, classement en ligne optionnel.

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

## 18. Scope de la démo v1.0

### Inclus

- Profil A : sans stock, sans crédit, contrats comme objectifs de ventes.
- Une carte de 32 x 32 tuiles.
- Huit bâtiments, plafonds 12/24/40, niveaux 2/4/5.
- Trois actes.
- Douze events.
- Cinq modèles de contrats, un contrat actif maximum.
- Sauvegarde automatique toutes les 30 secondes, trois slots.
- Carte d'empire, classement local et codes de run.
- FR et EN.
- Export Windows.

### Exclu

- Multijoueur et serveur.
- Classement en ligne.
- Acte 4 et Singularité.
- Prestige.
- Défi hebdomadaire.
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
| Slop Meter global ou par bâtiment ? | Global en v1.0. Par bâtiment en v1.1. |
| Social local ou en ligne ? | Solo, classement local et codes de run. Pas de serveur. |
| Périmètre de la démo ? | 3 actes, 30 à 45 minutes, victoire à l'IPO, acte 4 hors démo. |

### 21.2 Décisions validées le 10 décembre 2026

| Question | Décision |
|---|---|
| Rôles R1, R2, R3 | Mattia R1, Lucas R2, Vitoff R3. |
| Date de la démo | 8 janvier 2027. |
| Économie | Profil A, croissance accessible, contrats inclus, sans stock ni crédit. |
| Caméra | Isométrique fixe, rotation par paliers de 90°. La caméra libre est écartée. |
| Slopshare | Cumulé livré, marché fixe par run, IPO à 50 %. |
| Plafonds et niveaux | 12/24/40 bâtiments, niveaux 2/4/5, unités par minute. |

### 21.3 Questions à trancher

1. Quel est le prix de la version complète, si elle existe ?
2. Quelle est la stratégie de communication : TikTok, YouTube, itch.io, X ?
3. Combien de langues au-delà de FR et EN ?
4. Quelle est la politique de mise à jour après la démo ?
5. Qui gère la page itch.io, les captures et le trailer ?
