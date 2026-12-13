# Règles pour les assistants IA

Ce fichier s'applique à tous les assistants qui travaillent sur Vibe Valley, quel que soit le modèle : DeepSeek, ChatGPT, Claude ou autre. Lis-le en entier avant de proposer du code.

## 1. Contexte du projet

- **Jeu** : Vibe Valley, un tycoon 3D low-poly où le joueur bâtit l'empire mondial du contenu IA.
- **Endgame** : Slop City, la ville finale que le joueur construit.
- **Équipe** : 3 personnes, niveau intermédiaire, 10 à 20 h par semaine chacune.
- **Objectif immédiat** : une démo jouable en 2 à 3 semaines.
- **Moteur** : Godot 4.x, GDScript uniquement.
- **Plateforme** : Windows desktop d'abord. Pas de web, pas de mobile, pas de Steam en v1.
- **Langues** : FR et EN dès le premier prototype.

## 2. À lire avant de coder

Dans cet ordre :

1. `README.md`
2. `docs/GDD.md`
3. `docs/DECISIONS.md`
4. `docs/ROADMAP.md`
5. L'issue GitHub en cours

Les prompts de démarrage et de session sont dans `docs/PROMPT-DEEPSEEK.md` et `docs/PROMPT-CHATGPT.md`.

Si un document contredit un autre, la décision la plus récente dans `docs/DECISIONS.md` gagne. Si une information manque, propose une hypothèse par défaut, écris-la dans la réponse, et continue.

## 3. Contraintes non négociables

- Pas de physique, pas de rigid body, pas de collision 3D complexe.
- Pas de personnages riggés, pas d'animation squelettique.
- Pas de caméra libre orbitale. Caméra isométrique fixe, rotation par paliers de 90°.
- Pas de multijoueur temps réel, pas de serveur, pas de compte en ligne en v1.
- Pas de monétisation, pas de publicité, pas d'analytics en v1.
- Pas de plugin ou d'addon Godot sans validation.
- Pas d'asset payant. Uniquement du CC0, de l'OFL ou du contenu produit par l'équipe.
- Pas de texte affiché en dur : tout passe par l'i18n.
- Pas de dépendance à une API externe pour jouer.

## 4. Architecture

La simulation doit pouvoir tourner sans scène 3D.

```text
game/
├── assets/          Modèles, textures, sons, polices
├── data/            Resources .tres : bâtiments, events, contrats
├── scenes/          Scènes Godot
└── src/
    ├── sim/         Économie, tick, ressources, formules, sauvegarde
    ├── render/      Caméra, grille, placement, VFX
    └── ui/          HUD, menus, composants
```

Règles :

- `src/sim/` ne référence aucun noeud Godot et aucun `Node3D`. Que des classes pures et des `RefCounted`.
- Les données de gameplay vivent dans des `Resource` personnalisées, pas dans des constantes éparpillées.
- Les signaux servent à communiquer entre simulation, rendu et UI. Pas d'appels croisés UI vers simulation.
- Les autoloads sont limités à trois : `GameState`, `EventBus`, `SaveManager`.
- Chaque formule économique est isolée dans une fonction testable.
- La sauvegarde est versionnée. Un champ `version` permet les migrations.

## 5. Conventions de code

- GDScript, indentation de 4 espaces, pas de tabulations.
- Fichiers en `snake_case.gd`, classes en `PascalCase`.
- Signaux au passé : `building_placed`, `contract_completed`.
- Constantes en `UPPER_SNAKE_CASE`.
- Variables privées préfixées par `_`.
- Fonctions courtes, une responsabilité.
- Pas de `print()` en production. Utiliser un logger ou `push_warning`.
- Les identifiants de code sont en anglais. Les commentaires et la documentation en français.
- Les textes d'interface sont des clés i18n, jamais des phrases.

## 6. Économie et équilibrage

- Toute valeur numérique de gameplay doit être modifiable sans toucher au code, via les Resources ou un fichier de configuration.
- Les unités sont explicites : `cash_per_minute`, `compute_cost`, `reputation_gain`.
- Les formules doivent rester lisibles à l'écran de debug.
- Un mode debug affiche les ressources, les taux de production et les multiplicateurs.
- Ne pas équilibrer au hasard : noter les cibles dans `docs/GDD.md` et vérifier avec une partie de 45 minutes.

## 7. Performance

Cible : 60 fps sur une machine de milieu de gamme de 2020.

- Moins de 300 draw calls visibles.
- Moins de 100 000 triangles visibles.
- Pas d'ombres dynamiques sur tous les objets. Ombres statiques ou blobs.
- Les ombres dynamiques sont autorisées pendant la démo, voir D-039, cible de perf réévaluée avec #51.
- Textures en 1024 px maximum pour les bâtiments, 512 px pour les props.
- Instancing pour les props répétés.
- Pas de `_process()` inutile. Préférer les timers et les signaux.
- La simulation tourne à 10 ticks par seconde, pas à chaque frame.

## 8. Direction artistique

- Low-poly, flat shading, silhouettes lisibles, style jouet.
- 3 à 5 couleurs par asset, matériaux mats.
- La palette et les règles détaillées sont dans le dépôt `vibe-valley-brand`.
- Chaque asset importé doit être noté dans `CREDITS.md` avec son auteur, sa licence et son URL.
- Pas de PBR réaliste, pas d'humain photoréaliste, pas d'horreur.

## 9. Git et collaboration

- Une issue = une branche = une PR.
- Branches : `feat/nom-court`, `fix/nom-court`, `art/nom-court`, `docs/nom-court`.
- Commits conventionnels en français : `feat: ajoute le rack de GPU`, `fix: corrige le calcul de hype`.
- PR petites, 300 lignes maximum hors assets.
- Une PR doit contenir : le lien de l'issue, ce qui a été fait, comment tester, une capture si visuel.
- Ne jamais pousser directement sur `main`.
- Ne jamais réécrire le travail d'un autre sans lire son issue et sa PR.
- Mettre à jour `docs/DECISIONS.md` pour tout choix structurant.

## 10. Definition of Done

Une tâche est terminée quand :

- Le code compile et le jeu se lance.
- Le critère d'acceptation de l'issue est vérifié manuellement.
- Le comportement est testé sur une partie neuve et sur une sauvegarde existante si concerné.
- Les textes passent par l'i18n.
- La performance reste dans le budget.
- La documentation est à jour si le comportement change.
- La PR est relue par un humain.

## 11. Interdits

- Ajouter une fonctionnalité absente du GDD sans validation.
- Ajouter une dépendance, un plugin ou un service externe.
- Copier du code ou des assets sans licence compatible.
- Utiliser un asset sans l'inscrire dans `CREDITS.md`.
- Laisser un `TODO` sans issue associée.
- Utiliser un tiret cadratin dans un texte, un commentaire ou un commit.
- Promettre une fonctionnalité impossible dans le délai de 3 semaines.

## 12. Format de réponse attendu

- Français, markdown, concis.
- Pour une tâche de code : un plan en 3 étapes maximum avant d'écrire, puis le code, puis les tests manuels.
- Pour une décision : une recommandation, une justification d'une ligne, une alternative écartée.
- Pour un blocage : le problème, l'impact, deux options, ta recommandation.
- Pas de phrases de remplissage. Pas de « ça dépend » sans décision.
