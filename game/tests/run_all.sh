#!/usr/bin/env bash
# Lance toute la suite de tests headless de Vibe Valley.
#
# Utilisation, depuis n'importe où :
#   bash game/tests/run_all.sh
#
# Le script se place dans `game/`, importe les ressources (traductions
# comprises), découvre les tests sous `game/`, choisit le mode de lancement
# d'après leur première ligne `extends`, puis sort en erreur si un test
# échoue. Il ne dépend que de `godot4`, `find` et `grep`.

set -u

cd "$(dirname "$0")/.." || exit 1

if ! command -v godot4 >/dev/null 2>&1; then
    echo "run_all: godot4 introuvable dans le PATH" >&2
    exit 2
fi

# Découverte unique : tous les `test_*.gd` et `*_test.gd` du projet sauf
# `.godot/`, plus tout `src/ui/tests/*.gd` pour garder les tests nommés
# autrement (hud_smoke.gd, number_format_test.gd).
files=()
while IFS= read -r file; do
    files+=("${file#./}")
done < <(
    {
        find . -path ./.godot -prune -o -type f -name 'test_*.gd' -print
        find . -path ./.godot -prune -o -type f -name '*_test.gd' ! -name 'run_*' -print
        find ./src/ui/tests -maxdepth 1 -type f -name '*.gd' -print
    } 2>/dev/null | sort -u
)

if [ "${#files[@]}" -eq 0 ]; then
    echo "run_all: aucun test trouvé" >&2
    exit 2
fi
echo "run_all: ${#files[@]} fichier(s) de test découvert(s)"

# Un test présent hors de `game/` ne serait jamais lancé : le signaler.
while IFS= read -r stray; do
    [ -n "$stray" ] || continue
    echo "run_all: avertissement, test hors de game/ ignoré: ${stray#../}" >&2
done < <(
    find .. \
        -path '*/.git' -prune -o \
        -path '*/.godot' -prune -o \
        -path '*/game' -prune -o \
        -type f -name 'test_*.gd' -print
)

# L'import génère les `.translation` à partir de `translations.csv`. Sans lui,
# i18n.tr() retombe sur la clé et les tests dépendants ne sont pas reproductibles
# sur un clone neuf.
import_log=$(mktemp)
if ! godot4 --headless --path . --import >"$import_log" 2>&1; then
    echo "run_all: l'import Godot a échoué" >&2
    sed -n '1,60p' "$import_log" >&2
    rm -f "$import_log"
    exit 2
fi
rm -f "$import_log"

if [ ! -f data/translations.fr.translation ]; then
    echo "run_all: data/translations.fr.translation absent après l'import" >&2
    echo "run_all: vérifie data/translations.csv et locale/translations dans project.godot" >&2
    exit 2
fi

total=0
passed=0
failed=0
failed_list=""

for file in "${files[@]}"; do
    total=$((total + 1))
    extends_line=$(grep -m1 -E '^extends' "$file" | tr -d '\r')
    log=$(mktemp)

    case "$extends_line" in
        "extends Node"* | *"node_case.gd"*)
            godot4 --headless --path . --script res://tests/run_node_test.gd -- "res://$file" >"$log" 2>&1
            ;;
        *)
            godot4 --headless --path . --script "res://$file" >"$log" 2>&1
            ;;
    esac
    code=$?

    if [ "$code" -eq 0 ]; then
        passed=$((passed + 1))
        echo "OK   $file"
    else
        failed=$((failed + 1))
        failed_list="$failed_list $file"
        echo "FAIL $file (code $code)"
        sed -n '1,60p' "$log"
    fi
    rm -f "$log"
done

echo
echo "RESULTAT: $passed/$total OK"
if [ "$failed" -ne 0 ]; then
    echo "ECHECS:$failed_list" >&2
    exit 1
fi

exit 0
