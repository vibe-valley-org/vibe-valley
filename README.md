# Vibe Valley

> Le tycoon 3D où tu bâtis l'empire du code IA. Un slop à la fois.

Vibe Valley est un jeu de gestion 3D low-poly, solo, sur Windows. Tu commences seul dans un garage, tu produis du contenu IA, tu le vends, tu réinvestis, et tu fais grandir ta boîte jusqu'à ce que ta vallée devienne **Slop City**, la capitale mondiale du slop.

## Statut

- Phase 0 : cadrage validé, GDD v0.2.
- Objectif : démo 3 actes, 30 à 45 minutes, en 2 à 3 semaines.
- GDD validé par Lucas, à confirmer par Mattia et Vitoff.
- Moteur : Godot 4.x, GDScript.
- Plateforme : Windows desktop, Steam plus tard.
- Langues : FR + EN.
- Multijoueur : aucun serveur en v1, solo, classement local et carte de partage.

## Documents

- [GDD](docs/GDD.md)
- [Prompts DeepSeek](docs/PROMPT-DEEPSEEK.md)
- [Prompts ChatGPT](docs/PROMPT-CHATGPT.md)
- [Roadmap 3 semaines](docs/ROADMAP.md)
- [Workflow d'équipe](docs/WORKFLOW.md)
- [Journal des décisions](docs/DECISIONS.md)
- [Règles pour les assistants IA](AGENTS.md)
- [Charte graphique](https://github.com/vibe-valley-org/vibe-valley-brand)

## Démarrage rapide

1. Installer Godot 4.x, version stable, depuis le site officiel.
2. Cloner ce dépôt.
3. Lire `AGENTS.md`, puis `docs/GDD.md`.
4. Créer le projet Godot dans `game/` en suivant le jour 1 de la roadmap.
5. Ouvrir une issue par tâche, une branche par issue, une PR par branche.

## Structure prévue

```text
vibe-valley/
├── AGENTS.md              Règles communes à tous les assistants IA
├── README.md
├── docs/
│   ├── DECISIONS.md       Journal des choix validés
│   ├── GDD.md             Game design document
│   ├── PROMPT-DEEPSEEK.md Prompt de démarrage et prompts de session
│   ├── ROADMAP.md         Plan jour par jour sur 3 semaines
│   └── WORKFLOW.md        Organisation et conventions Git
└── game/                  Projet Godot (créé au jour 1)
    ├── assets/
    ├── data/
    ├── scenes/
    └── src/
        ├── sim/           Simulation pure, testable sans 3D
        ├── render/        Rendu, caméra, effets
        └── ui/            HUD, menus, composants
```

## Équipe

- [@LucasDECEBAL](https://github.com/LucasDECEBAL)
- [@MattiaPARRINELLO](https://github.com/MattiaPARRINELLO)
- [@Vitoff22](https://github.com/Vitoff22)

## Licence

Projet privé, tous droits réservés. Les assets tiers conservent leur licence d'origine, voir `CREDITS.md` dans le projet Godot.
