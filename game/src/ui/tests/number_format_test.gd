extends SceneTree
## Test du formatage partagé des nombres et des montants, FR et EN.

var _failures := 0


func _initialize() -> void:
    _run.call_deferred()


func _check(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error("Format des nombres: " + message)


func _run() -> void:
    TranslationServer.set_locale("fr")
    _check(
        NumberFormat.amount(1234567890123.0, 2) == "1\u202f234,57 Md",
        "groupement français et suffixe milliard"
    )
    _check(NumberFormat.amount(1800.0, 2) == "1\u202f800,00", "deux décimales françaises")
    _check(NumberFormat.amount(1234.0, 0) == "1\u202f234", "coût entier sans décimale")
    _check(NumberFormat.amount(-25.5, 2) == "-25,50", "négatif français")
    _check(NumberFormat.money(1800.0) == "1\u202f800,00 $", "montant français")

    TranslationServer.set_locale("en")
    _check(
        NumberFormat.amount(1234567890123.0, 2) == "1,234.57 B",
        "groupement anglais et suffixe milliard"
    )
    _check(NumberFormat.amount(1234.0, 0) == "1,234", "coût entier anglais")
    _check(NumberFormat.money(-25.5) == "-$25.50", "signe devant le symbole anglais")

    print("Format des nombres: ", "PASS" if _failures == 0 else "FAIL (%d)" % _failures)
    quit(_failures)
