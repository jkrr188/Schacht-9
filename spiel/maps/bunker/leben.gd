class_name Leben
extends Einrichtung
## Leben im Bunker: alles, was man anfassen, anschalten, zerschießen oder finden kann. Hier stehen die Sammlung
## (Wichtel, Notizen, Schießbude) und die Zettel; aufgestellt wird alles bei seinem Raum (kristallgrube/*.gd,
## ruestkammer.gd, zeche/*.gd, chefetage.gd). Die Bausteine dafür – _dingo, _wichtel, _notiz, _spind, _radio,
## _schalter, _schirm, _schreck – stehen in einrichtung.gd.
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
	"befehl": ["Befehl Nr. 41 der Direktion",
		"Seilfahrt zur 3. Sohle ab sofort eingestellt. Der Korb bleibt oben. Wer von unten Signal gibt, wird nicht geholt. Wer ihn trotzdem holt, fährt mit hinunter und bleibt dort. Die Lohnhalle bleibt bis auf Weiteres geschlossen. gez. W."],
	"lohnliste": ["Lohnliste 3. Sohle, nicht ausgezahlt",
		"Kowalke, Brandt, Irma Hess, Marek, die zwei Neuen aus dem Stimmlabor ... 118 Namen, alle mit rotem Strich. Daneben: Lohn einbehalten bis zur Klärung. Die Klärung kam nie. Das Geld liegt noch im Tresor, wo jetzt die Waffenkammer ist."],
	"einsatz": ["Einsatzbefehl Grubenwehr, versiegelt",
		"Offiziell: Rettung der letzten Schicht. Tatsächlich: Proben aus dem Krater bergen, alle Unterlagen der 3. Sohle vernichten. Überlebende nicht an die Oberfläche bringen. Der Trupp meldet sich bei der Direktion, nicht beim Werkschutz. Diesen Zettel nach dem Lesen verbrennen."],
	"fernschreiben": ["Fernschreiben an die Direktion",
		"+++ 3. SOHLE MELDET: KRATER SINGT WIEDER +++ 40 MANN NOCH UNTEN +++ BITTE UM SEILFAHRT +++ ANTWORT DIREKTION: ABGELEHNT +++ LEITUNGEN ZUR 3. SOHLE KAPPEN +++ NOTRUFE NICHT DURCHSTELLEN +++"],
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
