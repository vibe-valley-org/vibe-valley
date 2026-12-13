class_name NumberFormat
extends RefCounted
## Formatage des nombres affichés, en français et en anglais.
##
## Une seule implémentation du groupement des milliers sert au HUD et au coût
## du ghost, pour qu'une même valeur s'écrive pareil partout.


## Nombre arrondi à `decimals` décimales, avec séparateur de milliers.
## Au-delà du milliard, le suffixe i18n prend le relais.
static func amount(value: float, decimals: int) -> String:
    if absf(value) >= 1e15:
        return "%.2e" % value
    for scale in [1e9, 1e6, 1e3]:
        if absf(value) >= scale * (10.0 if scale == 1e3 else 1.0):
            var suffix: String = {1e9: "ui.hud.billion", 1e6: "ui.hud.million", 1e3: "ui.hud.thousand"}[scale]
            return amount(value / scale, 2) + TranslationServer.translate(suffix)
    var french := TranslationServer.get_locale().begins_with("fr")
    var parts := (("%." + str(decimals) + "f") % absf(value)).split(".")
    var integer: String = parts[0]
    var grouped := ""
    for index in integer.length():
        if index > 0 and (integer.length() - index) % 3 == 0:
            grouped += "\u202f" if french else ","
        grouped += integer[index]
    if decimals > 0:
        grouped += ("," if french else ".") + parts[1]
    return ("-" if value < 0.0 else "") + grouped


## Montant en argent, deux décimales, avec la clé i18n du HUD.
## En anglais, le signe passe devant le symbole monétaire.
static func money(value: float) -> String:
    var template := TranslationServer.translate(&"ui.hud.cash_value")
    if value < 0.0 and not TranslationServer.get_locale().begins_with("fr"):
        return "-" + (template % amount(absf(value), 2))
    return template % amount(value, 2)
