class_name Battuta
extends Resource
## Una battuta recitata, uguale per chi la dice in faccia (Personaggio) e per chi la sente in radio (basta `voce`).
## Si prepara con strumenti/personaggi (voci.py, poi cuoci_battute.gd); il testo dei sottotitoli sta nelle traduzioni.

const CARTELLA: String = "res://personaggi/voci"
## Ognuno parla la sua lingua, come nel 1942, e chi gioca legge i sottotitoli nella sua (scelta di Davide, 22/12/2026). Le battute di
## una missione sono recitate una volta sola; quelle che valgono in ogni missione (gregari, avvisi) in tutte e due, e decide per chi si vola.
const LINGUE: Array[String] = ["en", "ja"]

@export var chiave: StringName = &""
@export var lingua: String = ""
## chi la dice: la cartella in personaggi/, oppure una voce radio (controllo, capo, tre, quattro, gregario)
@export var chi: StringName = &""
## che cosa c'è alle spalle di chi parla: &"ponte" della portaerei o &"campo" di volo
@export var sfondo: StringName = &"ponte"
## secondi, movimenti finali compresi
@export var durata: float = 0.0
## voce asciutta, mono, senza filtro radio
@export var voce: AudioStream
## forme della bocca e sopracciglia; le tracce partono dal nodo del personaggio. null = si sente solo in radio
@export var movimenti: Animation
## in radio: 0 subito (tira su, dietro di te), 1 obiettivi e pericoli, 2 notizie. Le urgenze di missione le dice la missione
@export var priorita: int = 1
## a che secondo comincia ogni frase
@export var frasi: PackedFloat32Array = PackedFloat32Array()


## Solo per le prove: le battute che cominciano così fanno finta di non essere registrate. Una missione vera non può fare da esempio:
## prima o poi riceve la voce.
static var finta_muta: String = ""


## la lingua di chi vola per quella squadra
static func lingua_della_parte(squadra: int) -> String:
	return "ja" if squadra == Mezzo.GIAPPONE else "en"


## in che lingua si sente: quella chiesta se c'è, se no l'unica in cui è recitata; "" se non è ancora registrata
static func lingua_di(quale: StringName, meglio: String = "") -> String:
	if finta_muta != "" and String(quale).begins_with(finta_muta):
		return ""
	if meglio != "" and ResourceLoader.exists("%s/%s/%s.res" % [CARTELLA, meglio, quale]):
		return meglio
	for l: String in LINGUE:
		if ResourceLoader.exists("%s/%s/%s.res" % [CARTELLA, l, quale]):
			return l
	return ""


static func carica(quale: StringName, meglio: String = "") -> Battuta:
	var l: String = lingua_di(quale, meglio)
	if l == "":
		push_error("battuta sconosciuta: %s" % quale)
		return null
	return load("%s/%s/%s.res" % [CARTELLA, l, quale]) as Battuta


## dalla chiave dell'evento RADIO: &"op3-m1.radio.aiuto" e &"op3-m1_radio_aiuto" sono la stessa battuta
static func da_evento(nome: StringName) -> Battuta:
	return carica(StringName(String(nome).replace(".", "_")))


## la chiave del testo nelle traduzioni: op3-m1_briefing_1, _2 …
func chiave_frase(numero: int) -> StringName:
	return StringName("%s_%d" % [chiave, numero + 1])
