# Journal des décisions

Toute décision structurante est écrite ici. Une décision est numérotée, datée, justifiée en une phrase, et peut être remplacée par une plus récente.

| ID | Date | Décision | Justification | Statut |
|---|---|---|---|---|
| D-001 | 2026-12-09 | Le jeu s'appelle Vibe Valley | Nom court, prononçable, identité de marque forte | Validé |
| D-002 | 2026-12-09 | L'endgame s'appelle Slop City | Nom du fantasme final, utilisé comme ville et comme objectif | Validé |
| D-003 | 2026-12-09 | Moteur Godot 4.x, GDScript | Gratuit, léger, export Windows simple, bien connu des assistants | Validé |
| D-004 | 2026-12-09 | Plateforme Windows desktop d'abord | Choix de l'équipe, plus simple à tester et à distribuer sur itch.io | Validé |
| D-005 | 2026-12-09 | 3D low-poly, caméra isométrique fixe | Effet viral de la 3D sans le coût d'une caméra libre | Validé |
| D-006 | 2026-12-09 | Solo, classement local et codes de run, carte de partage | Le social viral sans serveur ni netcode | Validé |
| D-007 | 2026-12-09 | FR et EN dès la démo | Portée virale et audience anglophone | Validé |
| D-008 | 2026-12-09 | Assets gratuits CC0 ou OFL uniquement | Zéro budget, zéro risque de licence | Remplacé par D-033 |
| D-009 | 2026-12-09 | Démo jouable en 2 à 3 semaines | Contrainte de temps de l'équipe | Remplacé par D-025 |
| D-010 | 2026-12-09 | Deux dépôts : jeu et charte graphique | Séparer le code de la marque et des assets de communication | Validé |
| D-011 | 2026-12-09 | Pas de monétisation en v1 | La démo doit être gratuite et sans friction | Validé |
| D-012 | 2026-12-09 | Dépôts sous LucasDECEBAL pour l'instant | L'org vibe-valley-org interdit la création aux membres | Remplacé par D-016 |
| D-013 | 2026-12-09 | Simulation séparée du rendu | Permet de tester l'économie sans 3D et de changer le rendu | Validé |
| D-014 | 2026-12-09 | Pas de physique, pas de rigging | Réduit les bugs et le scope | Validé |
| D-015 | 2026-12-09 | Tick de simulation à 10 Hz | Suffisant pour un tycoon, moins coûteux que 60 Hz | Validé |
| D-016 | 2026-12-09 | Dépôts transférés dans vibe-valley-org | L'org autorise désormais la création et centralise les accès | Validé |
| D-017 | 2026-12-09 | Vitoff22 doit passer en Write | Il n'a que Read après le transfert, un owner doit corriger | Fait via la team devs |
| D-018 | 2026-12-09 | Un prompt dédié par assistant | DeepSeek et ChatGPT n'ont pas les mêmes travers, les prompts compensent | Validé |
| D-019 | 2026-12-09 | Une seule entreprise, chaîne de production mondiale | Plus simple et plus lisible qu'un jeu de territoire | Validé |
| D-020 | 2026-12-09 | Défaite douce avec post-mortem | Des stakes sans punition brutale | Validé |
| D-021 | 2026-12-09 | Slop Meter global en v0.1 | Lisible et testable, le réglage par bâtiment est repoussé en v1.1 | Validé |
| D-022 | 2026-12-09 | Classement local et codes de run, pas de serveur | Social entre joueurs sans backend | Validé |
| D-023 | 2026-12-09 | Démo 3 actes, 30 à 45 minutes, acte 4 hors démo | Scope tenable en quatre semaines, avec une semaine de fêtes | Validé |
| D-024 | 2026-12-09 | Protections de branche actives sur les deux dépôts | PR obligatoire, 1 review, pas de force-push | Validé |
| D-025 | 2026-12-10 | Lucas R2, Mattia R1, Vitoff R3. Démo le 8 janvier 2027. La caméra libre 3D est écartée. | Un propriétaire par chantier, une date commune, et la caméra libre coûte trop cher en assets et en performance. | Validé |
| D-026 | 2026-12-10 | Adoption du profil A pour l'économie v1.0. Contrats inclus, sans stock ni crédit. Slopshare cumulé livré, marché fixe par run, unités par minute, plafonds d'actes 12/24/40, niveaux 2/4/5. | Le profil A est le plus simple et le plus proche du GDD, compatible avec la démo en quatre semaines. | Validé |
| D-027 | 2026-12-10 | Rotation de la caméra sur A et E, déplacement sur ZQSD, flèches et clic droit glissé | Sur AZERTY, le Q de ZQSD occupe la touche que le GDD réservait à la rotation, donc la rotation passe sur A | Validé |
| D-028 | 2026-12-11 | Grille de 2 m, `map_size` cases centrées sur l'origine, case (0, 0) au nord-ouest, x vers l'est et y vers le sud | Un repère unique et documenté évite les erreurs de conversion entre rendu, UI et simulation | Validé |
| D-029 | 2026-12-11 | Les bâtiments sont des meshes procéduraux en GDScript | Sans Blender ni asset externe, les paliers de niveau et l'état en veille restent une source unique, versionnable et sans import binaire | Remplacé par D-034 |
| D-030 | 2026-12-11 | Les bâtiments de la démo sont construits en GDScript procédural, sans GLB ni Blender | Les props de niveau et la veille se pilotent par matériaux et visibilité, les triangles restent comptés en test, et il n'y a aucun asset binaire à importer | Remplacé par D-034 |
| D-031 | 2026-12-12 | Les events à choix restent hors tirage tant que #55 n'est pas livrée : `choice_events_enabled` vaut `false` et `EventManager` les écarte. | Le tick ne peut pas se suspendre sans interface de choix ; le drapeau sera activé avec l'UI. | Validé |
| D-032 | 2026-12-12 | Au chargement d'une sauvegarde v1, la fenêtre `commercial_revenue_60s` repart à zéro ; la v2 (#45) la sauvegarde et la restaure. | La v1 ne contient pas cette fenêtre ; la reconstruire à zéro évite d'inventer des recettes, et la v2 corrige la persistance. | Validé |
| D-033 | 2026-12-14 | Les assets 3D produits par l'équipe sous Blender sont autorisés en plus du pack CC0/OFL. Les sources `.blend` sont versionnées dans le dépôt et les GLB validés vivent dans `game/assets/3d/`, à côté des meshes procéduraux. | L'équipe a déjà commencé ses propres modèles, ils ne posent aucun risque de licence, et le dossier de prototypes pèse 1,3 Mo, donc sans Git LFS. | Validé |
| D-034 | 2026-12-14 | Les décors et les props de l'acte 1 passent en GLB maison dès la démo. Bureau, rack, hub et bean bag restent procéduraux en GDScript jusqu'au 8 janvier 2027. | Les quatre bâtiments plaçables portent déjà la montée en niveau, la veille et la palette de l'acte 1, et les réécrire en GLB avant la démo n'ajouterait que du risque. | Validé |
| D-035 | 2026-12-14 | Le budget de 5 000 triangles et l'emprise de 2 × 2 cases valent par bâtiment plaçable. Le décor d'acte a son propre budget : 6 000 triangles, 8 draw calls et 2 matériaux au maximum. Le garage garde sa géométrie et n'est que nettoyé. | Un décor de scène n'est pas une unité économique posée sur la grille ; le garage optimisé tient déjà ces limites avec 4 572 triangles, 7 maillages, 1 matériau et 3,78 m de côté, soit deux cases. | Validé |

## Modèle

```text
| D-XXX | AAAA-MM-JJ | Décision | Justification en une phrase | Validé / Remplacé par D-XXX |
```

## Décisions à prendre

1. Combien de bâtiments maximum à l'écran ?
2. Quel est le prix de la version complète, si elle existe ?
3. Quelle est la stratégie de communication : TikTok, YouTube, itch.io, X ?
4. Le seed hebdomadaire est-il dans la démo ou en v1.1 ?
5. Le classement local doit-il être exportable en JSON ou seulement en code ?
6. Combien de langues au-delà de FR et EN ?
7. Quelle est la politique de mise à jour après la démo ?
8. Qui gère la page itch.io, les captures et le trailer ?
