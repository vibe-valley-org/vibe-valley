#!/usr/bin/env bash
# Lance toute la suite de tests headless de Vibe Valley.
#
# Utilisation, depuis n'importe où :
#   bash game/tests/run_all.sh
#
# Le script se place dans `game/`, découvre les tests, choisit le mode de
# lancement d'après leur première ligne, puis sort en erreur si un test échoue.
# Il ne dépend que de `godot4`, `find` et `grep`.
#
# Sous Windows, `godot4` est en général `godot4.exe` : soit l'ajouter au PATH,
# soit créer un alias `godot4` vers l'exécutable, sinon le script s'arrête avec
# le code 2. Le nom attendu est volontairement `godot4` partout, docs comprises.

set -u

cd "$(dirname "$0")/.." || exit 1

if ! command -v godot4 >/dev/null 2>&1; then
    echo "run_all: godot4 introuvable dans le PATH" >&2
    exit 2
fi

files=()
while IFS= read -r file; do
    files+=("$file")
done < <(
    {
        find tests -maxdepth 1 -type f -name 'test_*.gd'
        find src/render/tests -maxdepth 1 -type f -name 'test_*.gd'
        find src/ui/tests -maxdepth 1 -type f -name '*.gd'
    } 2>/dev/null | sort
)

total=0
passed=0
failed=0
failed_list=""

for file in "${files[@]}"; do
    total=$((total + 1))
    first=$(head -n 1 "$file" | tr -d '\r')
    log=$(mktemp)

    case "$first" in
        "extends Node"*)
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
if [ "$total" -eq 0 ]; then
    echo "run_all: aucun test trouvé" >&2
    exit 2
fi

echo "RESULTAT: $passed/$total OK"
if [ "$failed" -ne 0 ]; then
    echo "ECHECS:$failed_list" >&2
    exit 1
fi

exit 0
