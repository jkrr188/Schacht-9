class_name NahkampfDaten
extends Resource
## Werte einer Nahkampfwaffe (Taste V). Winkel in Grad, Distanzen in Metern, Zeiten in Sekunden.
## Die Bewegungen der Schläge stehen in Schwung, das Aussehen in Nahkampfmodell, der Ablauf in Nahkampf.

@export var name: String = "Nahkampfwaffe"
@export var beschreibung: String = ""        ## eine Zeile fürs Menü und die Tafel
@export var schaden: float = 60.0            ## Schaden eines Schlags auf den Rumpf
@export var kopf_faktor: float = 1.6
@export var glied_faktor: float = 1.0        ## Treffer auf Arm oder Bein (Klingen trennen damit Glieder ab)
@export var dauer: float = 0.5               ## ein Schlag vom Ausholen bis zurück in die Deckung
@export var reichweite: float = 2.0          ## vom Auge bis zur Spitze
@export var bogen: float = 1.0               ## Breite des Trefferfächers im Verhältnis zur Bewegung (Hammer: breiter)
@export var ziele: int = 1                   ## so viele Zombies trifft ein Schlag höchstens
@export var schwuenge: PackedStringArray = ["hieb_rechts", "hieb_links"]   ## Folge der Schläge (Schwung.ARTEN)
@export var sturm: String = "spalten"        ## Schlag aus dem Sprint (Sturmschlag)
@export var zweihaendig: bool = false        ## linke Hand am Stiel statt in Deckung
@export var griff_abstand: float = 0.16      ## zweihändig: so weit unter der rechten Hand greift die linke
@export var wucht: float = 1.0               ## wie weit der Getroffene taumelt (1 = ein harter Treffer)
@export var zerreisst: bool = false          ## tödliche Schläge zerlegen den Zombie in seine Kästen
@export var festhalten: float = 0.0          ## so lange hängt ein Getroffener fest (Keilhaue)
@export var welle: float = 0.0               ## Umkreis einer Schallwelle um den Treffer (Stimmgabel), 0 = keine
@export var welle_schaden: float = 0.0
@export var laerm: float = 4.0               ## so weit hören Zombies einen Treffer
@export var schwer: float = 1.0              ## Gewicht fürs Gefühl: Kamera, Hitstop, Klang (Messer leicht, Hammer schwer)
@export var halten: Vector3 = Vector3.ZERO   ## Versatz in der Hand (lange Waffen etwas tiefer und weiter weg)
@export var leuchten: Color = Color(0, 0, 0, 0)   ## Glimmen (Stimmgabel); Alpha 0 = keins
