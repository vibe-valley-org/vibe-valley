# Vibe Valley

> Le tycoon 3D où tu bâtis l'empire du code IA. Un slop à la fois.

Vibe Valley est un jeu de gestion 3D low-poly, solo, sur Windows. Tu commences seul dans un garage, tu produis du contenu IA, tu le vends, tu réinvestis, et tu fais grandir ta boîte jusqu'à ce que ta vallée devienne **Slop City**, la capitale mondiale du slop.

## Statut

- Phase 1 : prototype Godot en cours, GDD v0.3 et profil A validés.
- Objectif : démo 3 actes, 30 à 45 minutes, pour le 8 janvier 2027.
- GDD validé par Lucas, Mattia et Vitoff le 10 décembre 2026.
- Moteur : Godot 4.x, GDScript.
- Plateforme : Windows desktop, Steam plus tard.
- Langues : FR + EN.
- Multijoueur : aucun serveur en v1, solo, classement local et carte de partage.

## Documents

- [GDD](docs/GDD.md)
- [Plan de travail](docs/PLAN.md)
- [Contrat d'interfaces](docs/INTERFACES.md)
- [Prompts DeepSeek](docs/PROMPT-DEEPSEEK.md)
- [Prompts ChatGPT](docs/PROMPT-CHATGPT.md)
- [Roadmap 4 semaines](docs/ROADMAP.md)
- [Workflow d'équipe](docs/WORKFLOW.md)
- [Journal des décisions](docs/DECISIONS.md)
- [Règles pour les assistants IA](AGENTS.md)
- [Charte graphique](https://github.com/vibe-valley-org/vibe-valley-brand)

## Démarrage rapide

1. Installer Godot 4.x, version stable, depuis le site officiel.
2. Cloner ce dépôt.
3. Lire `AGENTS.md`, puis `docs/GDD.md` et `docs/PLAN.md`.
4. Ouvrir le projet Godot dans `game/`.
5. Ouvrir une issue par tâche, une branche par changement, une PR par changement.

## Structure

```text
vibe-valley/
├── AGENTS.md              Règles communes à tous les assistants IA
├── README.md
├── docs/
│   ├── DECISIONS.md       Journal des choix validés
│   ├── GDD.md             Game design document
│   ├── INTERFACES.md      Contrat signaux, flux et données
│   ├── PLAN.md            Plan de travail et dépendances
│   ├── PROMPT-DEEPSEEK.md Prompt de démarrage et prompts de session
│   ├── ROADMAP.md         Jalons sur 4 semaines
│   └── WORKFLOW.md        Organisation et conventions Git
└── game/                  Projet Godot
    ├── assets/
    ├── data/
    ├── scenes/
    └── src/
        ├── sim/           Simulation pure, testable sans 3D
        ├── render/        Rendu, caméra, effets
        └── ui/            HUD, menus, composants
```

## Équipe

| Personne | Rôle |
|---|---|
| [@LucasDECEBAL](https://github.com/LucasDECEBAL) | R2 Simulation et Économie, lead |
| [@MattiaPARRINELLO](https://github.com/MattiaPARRINELLO) | R1 Rendu et Feel |
| [@Vitoff22](https://github.com/Vitoff22) | R3 UI et Contenu et Viral |

## Licence

Dépôt public, tous droits réservés. Les assets tiers conservent leur licence d'origine, voir `CREDITS.md` dans le projet Godot.
