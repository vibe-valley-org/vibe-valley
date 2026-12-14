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
| D-008 | 2026-12-09 | Assets gratuits CC0 ou OFL uniquement | Zéro budget, zéro risque de licence | Validé |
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
| D-029 | 2026-12-11 | Les bâtiments sont des meshes procéduraux en GDScript | Sans Blender ni asset externe, les paliers de niveau et l'état en veille restent une source unique, versionnable et sans import binaire | Validé |
| D-030 | 2026-12-11 | Les bâtiments de la démo sont construits en GDScript procédural, sans GLB ni Blender | Les props de niveau et la veille se pilotent par matériaux et visibilité, les triangles restent comptés en test, et il n'y a aucun asset binaire à importer | Validé |
| D-031 | 2026-12-12 | Les events à choix restent hors tirage tant que #55 n'est pas livrée : `choice_events_enabled` vaut `false` et `EventManager` les écarte. | Le tick ne peut pas se suspendre sans interface de choix ; le drapeau sera activé avec l'UI. | Validé |
| D-032 | 2026-12-12 | Au chargement d'une sauvegarde v1, la fenêtre `commercial_revenue_60s` repart à zéro ; la v2 (#45) la sauvegarde et la restaure. | La v1 ne contient pas cette fenêtre ; la reconstruire à zéro évite d'inventer des recettes, et la v2 corrige la persistance. | Validé |
| D-033 | 2026-12-13 | Une victoire fige la simulation comme une défaite : le tick s'arrête, les achats, les contrats et le slop meter sont refusés ; `victory` reste vrai et `finished` reste faux. | Laisser tourner l'économie en mode libre après l'IPO fait grimper le cash et accepte encore des achats sur une run pourtant terminée. | Remplacé par D-046 |
| D-034 | 2026-12-13 | La sauvegarde v1 persiste `victory`, `finished`, `cash_negative_ticks` et `zero_reputation_ticks`. Une clé absente garde sa valeur par défaut, une valeur mal typée ou un état victoire et défaite à la fois rendent la sauvegarde corrompue. | Sans ces champs, recharger remet le compteur de faillite à zéro et ressuscite une run terminée. | Validé |
| D-035 | 2026-12-13 | `ContractManager.reset` et `EventManager.reset` prennent un `start_tick` : au chargement, `GameState` leur passe le tick restauré. | Repartir de zéro décalait le prochain rafraîchissement des contrats et le prochain event de plusieurs minutes sur une vieille sauvegarde. | Validé |
| D-036 | 2026-12-13 | L'overlay de debug (`src/debug/debug_overlay.gd`) reste en français codé en dur, hors i18n. | C'est un outil de développement jamais montré au joueur : le traduire ajouterait des clés CSV sans bénéfice, et F3 suffit à le masquer. | Validé |
| D-037 | 2026-12-13 | **Sauvegarde partielle assumée.** Les bâtiments, `purchase_counts` et la fenêtre de revenus 60 s ne sont pas sauvegardés : recharger rase la ville et remet l'inflation à zéro. | Risque assumé pour la démo, la sauvegarde complète est traitée en v2 (#45). | Validé |
| D-038 | 2026-12-13 | **Placement sans rendu 3D.** Aucune vue 3D n'est instanciée sur `building_placed` : le placement est validé en simulation mais invisible dans le monde. | Fonctionnalité à planifier avec la passe rendu, le placement reste jouable en attendant. | Validé |
| D-039 | 2026-12-13 | **Ombres dynamiques conservées pour la démo.** Le soleil directionnel de `main.tscn` garde ses ombres dynamiques, portée 80 m, sur tous les bâtiments. | Le rendu low-poly y gagne beaucoup en lisibilité et le coût reste tenable sur la cible ; le budget d'`AGENTS.md` §7 est relevé pour cette phase et l'optimisation repart avec la passe art (#51). | Validé |
| D-040 | 2026-12-13 | **Champs de production déclaratifs.** `BuildingData.production_kind` et `base_production` ne sont pas consommés : le studio tire son bonus d'`EconomyProfile` et seul le PR a un gain explicite. | Évite de dupliquer l'équilibrage dans les Resources, à brancher ou retirer en v2. | Validé |
| D-041 | 2026-12-13 | La sauvegarde se migre par une table `{ version_source: Callable }` appliquée en boucle jusqu'à `SAVE_VERSION`, partagée par `load_slot` et `load_backup`. Tout changement de schéma de `SimState` bump `SAVE_VERSION` et ajoute une migration. | Un stub inatteignable rendait toute sauvegarde antérieure illisible et le `.bak` inutilisable après un bump. | Validé |
| D-042 | 2026-12-13 | Le chargement valide strictement les champs structurants (`tick`, `cash`, `run_seed`, `act`, `speed`) et tolère l'absence des autres (`compute`, `hype`, `slop_meter`...). | Exiger tous les champs rendrait « corrompues » les sauvegardes v1 le jour où #45 retire `compute` du format. | Validé |
| D-043 | 2026-12-13 | `run_seed` est stocké en chaîne dans la sauvegarde, relu en nombre pour les v0, et borné sous 2^53. | Passer par un flottant JSON faisait converger deux seeds distincts au-delà de 2^53. | Validé |
| D-044 | 2026-12-13 | `run_time_s` n'est plus écrit : il se dérive de `tick * DT_SECONDS` au chargement. | Une seconde source de vérité pour la même durée ne peut que diverger du tick. | Validé |
| D-045 | 2026-12-13 | Un chargement refusé émet `load_failed(slot, reason, backup_available)` en plus de `game_loaded`. | Sans ce signal, `corrupted`, `migration_failed` et `economy_mismatch` restaient invisibles pour l'UI. | Validé |
| D-046 | 2026-12-13 | Une victoire fige la simulation, puis le joueur peut entrer en mode libre par une action explicite : `GameState.enter_free_mode()` lève le gel et émet `free_mode_started`, `is_run_over()` reste vrai. La défaite et le double appel sont refusés. Le mode libre n'est pas sauvegardé. | L'équipe veut laisser le joueur profiter de son empire après l'IPO, sans qu'une run gagnée reparte toute seule ni qu'une run perdue ressuscite. | Validé |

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
