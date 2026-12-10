class_name Sprache
extends RefCounted
## Sprache der Oberfläche: Deutsch (Standard) oder Englisch. Der deutsche Text im Code ist zugleich der Schlüssel,
## die englischen Texte stehen in sprache/englisch.gd (Englisch.TEXTE: deutsch → englisch). Godots
## TranslationServer übersetzt damit Labels, Knöpfe und Label3D von selbst; zusammengesetzte Texte übersetzen
## ihre Vorlage mit tr("Welle %d") % n (in statischen Funktionen Sprache.t). Fehlt ein Eintrag, bleibt es deutsch.
## Gespeichert wird die Wahl im Abschnitt [einstellungen] von user://einstellungen.cfg (Einstellungen.laden/speichern).

const SPRACHEN := {"de": "Deutsch", "en": "English"}   ## Code → Name in der eigenen Sprache (nie übersetzt)
const STANDARD := "de"

static var aktuell := STANDARD
static var _katalog: Translation


## Sprache umstellen; alles, was Godot selbst übersetzt, zeigt sich sofort neu.
static func setze(code: String) -> void:
	aktuell = code if code in SPRACHEN else STANDARD
	_einrichten()
	TranslationServer.set_locale(aktuell)


## Übersetzung eines Textes in die eingestellte Sprache (für statische Funktionen, sonst tr()).
static func t(text: String) -> String:
	return String(TranslationServer.translate(text))


static func englisch() -> bool:
	return aktuell == "en"


## Der englische Katalog wird einmal gebaut und beim TranslationServer angemeldet.
static func _einrichten() -> void:
	if _katalog:
		return
	_katalog = Translation.new()
	_katalog.locale = "en"
	for deutsch: String in Englisch.TEXTE:
		_katalog.add_message(deutsch, String(Englisch.TEXTE[deutsch]))
	TranslationServer.add_translation(_katalog)
