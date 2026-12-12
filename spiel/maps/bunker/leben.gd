class_name Leben
extends Einrichtung
## Leben in den Flügeln und auf der mittleren Etage: alles, was man anfassen, anschalten, zerschießen oder finden kann.
## (Die Stationen der Kristallgrube stellen ihr Leben selbst auf: kristallgrube/*.gd, ruestkammer.gd. Die
## Bausteine dafür – _dingo, _wichtel, _notiz, _spind, _radio, _schalter, _schirm, _schreck – stehen in einrichtung.gd.)
## Dosen, Flaschen und Gläser (Schiessding), die Schießbude in der Kantine, Gasflaschen, die Schichtglocke,
## laufende Bildschirme (Bildschirm), Kofferradios, Lichtschalter, Spinde zum Öffnen, die Dampffallen in den Gängen,
## die Zettel der letzten Schicht, Kowalkes Grubenwichtel und ein paar Dinge, die sich von selbst rühren (Spuk).
## Orte in echten Metern (wie im Grundriss gebaut), y über dem Boden der Etage des Raums (_in).

const WICHTEL_LOHN := 1500
const NOTIZEN_LOHN := 1000
const BUDE_LOHN := 300

## Zettel der letzten Schicht: Überschrift und Text (deutsch; Übersetzung in sprache/englisch.gd)
const NOTIZEN := {
	"schichtbuch": ["Schichtbuch, letzter Eintrag",
		"Tagesstollen gesprengt auf Befehl der Direktion. Niemand rein, niemand raus. Wer das liest: Unten ist noch Licht, wenn jemand in der Turbinenhalle den Hauptschalter umlegt. Geh leise. Sie hören besser, als sie sehen."],
	"wichtel": ["Zettel am Schraubstock",
		"Kowalke hat wieder Wichtel geschnitzt, statt die Lager zu fetten. Sechs Stück, sagt er, die passen auf uns auf. Der Chef hat sie verboten, Kowalke hat sie versteckt. Wer alle sechs findet, kriegt von mir ein Bier."],
	"gas": ["Lieferschein",
		"Propan für Brecher und Turbinen, rote Flaschen, mit Vorsicht. Nicht neben den Laufwegen abstellen! (Steht natürlich wieder neben den Laufwegen.) Ein Funke, und wer daneben steht, ist weg."],
	"labor": ["Messbuch Dr. Brandt",
		"Sie hören auf den Kristall, kaum auf Licht. Im Dunkeln laufen sie an uns vorbei, solange wir still stehen. Schlägt man die große Gabel an, stehen alle im Raum wie angenagelt, so lange der Ton trägt. Danach kommen sie von überall her nachsehen. Der Messtrupp sitzt in Kammer K und zählt. Der Code steht nirgends. Er steht überall."],
	"dampf": ["Wartungsplan Dampfnetz",
		"Ventile in den Stollen zur Kaue und zum Reaktor monatlich prüfen. Überdruck NICHT ablassen, solange jemand im Stollen steht. Der Letzte, der es ausprobiert hat, liegt im Lazarett."],
	"sack": ["Krankenblatt Bett 7",
		"Patient reagiert nicht mehr auf Ansprache. Puls: keiner. Bewegt sich trotzdem. Wir haben ihn in den Sack gelegt und zugemacht. Schwester Irma sagt, der Sack hat sich in der Nacht aufgesetzt. Wir fassen ihn nicht mehr an."],
	"brief": ["Brief, nie abgeschickt",
		"Liebe Marta, in zwei Wochen dürfen wir hoch, sagen sie. Das sagen sie seit vierzig Tagen. Oben beim Direktor brennt jede Nacht Licht, und man hört Karten klatschen. Wenn er spielen geht, zieht er am Leuchter. Wir hier unten ziehen an gar nichts."],
	"akte": ["Aktennotiz, vertraulich",
		"Betrifft Einzelstücke: Die Wespe bleibt in der Direktion. Das zweite Stück, Arbeitsname Schlagwetter, geht an den Messtrupp in Kammer K, im Stollen vor dem Reaktor. Zugang nur mit Zahlencode. Der Code wird nicht aufgeschrieben. (Daneben mit Bleistift: Dann malt ihn halt an die Wand.)"],
	"glocke": ["Zettel am Lüfter",
		"Wenn die Lüfter stehen, hört man sie in den Schächten kratzen. Wenn sie laufen, hört man gar nichts mehr. Ich weiß nicht, was schlimmer ist. Die Glocke in der Schachthalle läute ich nie wieder. Sie sind alle gekommen."],
}


## Legt die Sammlung an (Wichtel, Notizen, Schießbude). Muss vor allen Einrichtungen laufen: Die Räume der unteren
## Etage (kristallgrube/*.gd, ruestkammer.gd) stellen ihre Wichtel, Zettel und Büchsen selbst auf.
static func sammlung_anlegen(bunker: Bunker) -> void:
	Kleinklang.vorwaermen()
	var s := Sammlung.new()
	s.bunker = bunker
	bunker.add_child(s)
	bunker.sammlung = s
	s.satz("wichtel", "Grubenwichtel", WICHTEL_LOHN)
	s.satz("notizen", "Notizen", NOTIZEN_LOHN)
	s.satz("bude", "Schießbude", BUDE_LOHN)


func alles() -> void:
	_leitstand_leben()
	_funk_leben()
	_archiv_leben()
	_lueftung_leben()


# --- Mittlere Etage ------------------------------------------------------------------------------

func _leitstand_leben() -> void:
	_bereich(BunkerPlan.LEITSTAND)
	_in("leitstand")
	_schalter(_p(-2.85, 1.35, _r.end.y), Vector3(0, 0, -1), BunkerPlan.LEITSTAND)
	# Überwachung an der Südwand: zwei Schirme, einer zeigt noch das Lager
	_schirm(_p(4.2, 1.9, _r.end.y), Vector3(0, 0, -1), 1.3, "kamera")
	_schirm(_p(5.75, 1.9, _r.end.y), Vector3(0, 0, -1), 1.3, "testbild")
	_schild("ÜBERWACHUNG", _p(4.95, 2.65, _r.end.y - 0.03), Vector3(0, 0, -1), 0.0045, Color(0.8, 0.88, 0.85, 0.8), "email")
	# Kofferradio auf dem Pult in der zweiten Reihe
	_radio(_ort(7.0, 0.965, 10.2) + Vector3(-0.8, 0, 0.2), 0.0)
	_ding("glas", _ort(12.2, 0, 4.6).x - 0.9, 0.965, _ort(12.2, 0, 4.6).z + 0.25)
	_ding("dose", _ort(20.0, 0, 4.6).x - 0.95, 0.965, _ort(20.0, 0, 4.6).z + 0.28, 1)


func _funk_leben() -> void:
	_bereich(BunkerPlan.FUNK)
	_in("funkzentrale")
	# Nachrichtenzentrale: Bildschirmwand an der Westwand, zwei Reihen zu vier Schirmen, davor das Regiepult
	var mitte_z := _r.position.y + 21.1
	var programme := ["zahlen", "tanz", "wetter", "pong", "kamera", "katze", "laden", "testbild"]
	var schirme := []
	for reihe in 2:
		for i in 4:
			var sch := _schirm(_p(_r.position.x, 1.5 + reihe * 1.08, mitte_z + (i - 1.5) * 1.5), Vector3(1, 0, 0), 1.3, programme[reihe * 4 + i])
			sch.versatz = (reihe * 4 + i) * 1.7
			schirme.append(sch)
	_schild("NACHRICHTENZENTRALE", _p(_r.position.x + 0.03, 3.5, mitte_z), Vector3(1, 0, 0), 0.007, Color(0.8, 0.88, 0.85, 0.85))
	_schild("ALLE KANÄLE · ALLE SOHLEN", _p(_r.position.x + 0.03, 3.2, mitte_z), Vector3(1, 0, 0), 0.003, Color(0.8, 0.88, 0.85, 0.6), "schablone")
	var pult := _p(_r.position.x + 2.3, 0, mitte_z)
	bau.block(pult + Vector3(0, 0.42, 0), Vector3(0.7, 0.84, 2.6), Stoffe.metall(Color(0.2, 0.24, 0.23), 0.5, 0.6))
	bau.block(pult + Vector3(-0.03, 0.87, 0), Vector3(0.8, 0.05, 2.7), Stoffe.metall(Color(0.12, 0.13, 0.13), 0.5, 0.6), false, 0.0, false)
	for i in 8:   # Tastenfeld: acht Leuchttasten
		bau.block(pult + Vector3(-0.1, 0.905, -0.9 + i * 0.26), Vector3(0.12, 0.02, 0.12), Stoffe.leucht([Color(0.9, 0.55, 0.15), Color(0.3, 0.9, 0.5)][i % 2], 1.2), false, 0.0, false)
	_umschalter(pult + Vector3(-0.1, 0.95, 0), Vector3(1, 0, 0), schirme, "Sender wechseln", false)
	for z in [-0.7, 0.7]:
		_req("stuhl", pult + Vector3(0.9, 0, z), 90.0, {}, false)
	_ding("dose", pult.x + 0.1, 0.9, pult.z + 1.1, 2)
	_ding("glas", pult.x + 0.12, 0.9, pult.z - 1.15)


func _archiv_leben() -> void:
	_bereich(BunkerPlan.ARCHIV)
	_in("archiv")
	_notiz("akte", _p(_r.end.x, 1.5, 14.5), Vector3(-1, 0, 0))
	_schreck("kiste", _p(-23.5, 0, 17.3), -6.0)
	_wichtel(_p(-35.75, 0, 9.0), 90.0)


func _lueftung_leben() -> void:
	_bereich(BunkerPlan.LUEFTUNG)
	_in("lueftung")
	_gas(-6.45, -44.5)
	_gas(-6.4, -43.85)
	_notiz("glocke", _p(_r.position.x, 1.5, -36.0), Vector3(1, 0, 0))
	# Schnapsversteck in der Südwestecke
	for i in 4:
		_ding("flasche", _r.position.x + 0.5 + 0.2 * (i % 2), 0, _r.end.y - 0.4 - i * 0.16, i)
	_schalter(_p(-27.2, 1.35, _r.end.y), Vector3(0, 0, -1), BunkerPlan.LUEFTUNG)
