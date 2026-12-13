class_name VvPalette
extends RefCounted
## Palette de rendu et de HUD, gelée depuis `vibe-valley-brand/04-colors.md`.
##
## Le dépôt `vibe-valley-brand` reste la référence de la charte : ce fichier en
## est la copie exécutable. Une couleur de marque s'ajoute là-bas d'abord, puis
## ici. Les retours de placement et les contours de labels sont des valeurs du
## rendu, pas des rôles de marque, mais ils vivent ici pour rester uniques.

## Rôles de marque : Cloud, Ink, Cash Gold, Slop Lime, et le beige neutre.
const CLOUD := Color("#F4F1EA")
const INK := Color("#0B1026")
const GOLD := Color("#FFC53D")
const LIME := Color("#C6FF00")
const BEIGE := Color("#D8CCB2")

## Dérivés neutres : veille, or terni et cloud éteint.
const STANDBY := Color("#2A2E36")
const DECAY := Color("#7A6A45")
const FADED := Color("#8D8D88")

## Retours du mode placement : case valide, case refusée, refus simulation, survol.
const PLACE_VALID := Color(0.32, 0.95, 0.44, 0.6)
const PLACE_INVALID := Color(1.0, 0.24, 0.24, 0.6)
const PLACE_REJECT := Color(1.0, 0.1, 0.1, 0.9)
const PLACE_HOVER := Color(1.0, 1.0, 1.0, 0.16)

## Contours des labels 3D : fond sombre commun, texte de raison en saumon.
const LABEL_OUTLINE := Color(0.03, 0.05, 0.09)
const LABEL_REASON := Color(1.0, 0.55, 0.55)

## Surfaces du HUD : fond de carte, bordure neutre et alerte.
const SURFACE := Color("#151B33")
const SURFACE_BORDER := Color("#2A3352")
const DANGER := Color("#FF5C5C")
