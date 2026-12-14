extends Node
## Test headless de l'apercu du Slop Meter : sens des effets et reference a 50.

var _failures := 0


func _ready() -> void:
    var low: Dictionary = GameState.get_meter_preview(0)
    var middle: Dictionary = GameState.get_meter_preview(50)
    var high: Dictionary = GameState.get_meter_preview(100)

    _check(low["volume"] < middle["volume"], "le volume doit monter avec le reglage")
    _check(middle["volume"] < high["volume"], "le volume doit monter jusqu'a 100")
    _check(low["quality"] > middle["quality"], "la qualite doit baisser avec le reglage")
    _check(middle["quality"] > high["quality"], "la qualite doit baisser jusqu'a 100")
    _check(low["price_ratio"] > 1.0, "le prix relatif monte quand la qualite monte")
    _check(high["price_ratio"] < 1.0, "le prix relatif baisse quand la qualite baisse")
    _check(absf(1.0 - float(middle["price_ratio"])) < 0.001, "le reglage 50 est la reference 1,0")
    _check(float(low["reputation"]) > 0.0, "un reglage bas gagne de la reputation")
    _check(float(high["reputation"]) < 0.0, "un reglage haut perd de la reputation")
    _check(float(low["price"]) > 0.0, "le prix unitaire reste positif")

    if _failures > 0:
        push_error("test_meter_preview: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return
    print("test_meter_preview: apercu OK")
    get_tree().quit(0)


func _check(condition: bool, message: String) -> void:
    if condition:
        return
    _failures += 1
    push_error("test_meter_preview: " + message)
