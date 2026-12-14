#!/usr/bin/env bash
# Vérifie les règles de style et de structure du dépôt, sans lancer Godot.
#
# Utilisation, depuis n'importe où :
#   bash game/tests/check_rules.sh
#
# Sort en erreur au premier lot de violations trouvées, en listant chaque
# fichier et chaque ligne concernés. Les règles viennent d'AGENTS.md.

set -uo pipefail

cd "$(dirname "$0")/../.." || exit 1

violations=0

signale() {
    echo "  $1"
    violations=$((violations + 1))
}

titre() {
    echo
    echo "== $1"
}

# 1. Jamais de tiret cadratin, dans aucun fichier texte du dépôt.
titre "Tiret cadratin interdit"
while IFS= read -r ligne; do
    signale "$ligne"
done < <(git grep -nI --text $'\u2014' -- . ':(exclude).git' 2>/dev/null)

# 2. GDScript indenté avec des espaces, jamais de tabulation.
titre "Tabulations dans les scripts"
while IFS= read -r ligne; do
    signale "$ligne"
done < <(git grep -nIP -- '\t' -- '*.gd' 2>/dev/null)

# 3. Pas de print() dans le code de production (les tests impriment, eux).
titre "print() hors des tests"
while IFS= read -r ligne; do
    signale "$ligne"
done < <(git grep -nI -- 'print(' -- 'game/src' 2>/dev/null | grep -v '/tests/' )

# 4. Aucun TODO sans numéro d'issue.
titre "TODO sans issue"
while IFS= read -r ligne; do
    signale "$ligne"
done < <(git grep -nI -- 'TODO' -- '*.gd' 2>/dev/null | grep -vE '#[0-9]+')

# 5. Chaque script a son .uid versionné.
titre "Scripts sans .uid"
while IFS= read -r fichier; do
    [ -f "${fichier}.uid" ] || signale "$fichier"
done < <(git ls-files '*.gd')

# 6. Trois autoloads, pas un de plus, et les bons.
titre "Autoloads"
autoloads=$(sed -n '/^\[autoload\]/,/^\[/p' game/project.godot | grep -E '^[A-Za-z_]+="' | cut -d= -f1 | sort | tr '\n' ' ')
attendu="EventBus GameState SaveManager "
[ "$autoloads" = "$attendu" ] || signale "autoloads = '$autoloads', attendu '$attendu'"

# 7. Aucun fichier de secrets versionné.
titre "Fichiers de secrets"
while IFS= read -r fichier; do
    signale "$fichier"
done < <(git ls-files -- '.env' '.env.*' '*.key' '*.pem' 'secrets/*' 2>/dev/null)

# 8. Aucun artefact de build ou de cache versionné.
titre "Artefacts versionnés"
while IFS= read -r fichier; do
    signale "$fichier"
done < <(git ls-files -- '.godot/*' 'builds/*' 'export/*' '*.pck' '*.exe' 2>/dev/null)

# 9. Budget de taille : un fichier de plus de 2 Mo n'a rien à faire ici.
titre "Fichiers de plus de 2 Mo"
while IFS= read -r fichier; do
    [ -f "$fichier" ] || continue
    taille=$(stat -c %s "$fichier" 2>/dev/null || echo 0)
    [ "$taille" -gt 2097152 ] && signale "$fichier ($taille octets)"
done < <(git ls-files)

echo
if [ "$violations" -ne 0 ]; then
    echo "REGLES: $violations violation(s)"
    exit 1
fi

echo "REGLES: OK"
exit 0
