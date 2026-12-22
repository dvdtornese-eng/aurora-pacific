class_name Battuta
extends Resource
## Una battuta recitata, uguale per chi la dice in faccia (Personaggio) e per chi la sente in radio (basta `voce`).
## Si prepara con strumenti/personaggi (voci.py, poi cuoci_battute.gd); il testo dei sottotitoli sta nelle traduzioni.

const CARTELLA: String = "res://personaggi/voci"
## la voce che si usa quando manca quella nella lingua di chi gioca: i sottotitoli restano nella sua lingua
const LINGUA_DI_RISERVA: String = "en"

@export var chiave: StringName = &""
@export var lingua: String = ""
## chi la dice: la cartella in personaggi/, oppure una voce radio (controllo, capo, tre, quattro, gregario)
@export var chi: StringName = &""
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


static func carica(quale: StringName, in_lingua: String = "") -> Battuta:
	if in_lingua == "":
		in_lingua = TranslationServer.get_locale().left(2)
	for l: String in [in_lingua, LINGUA_DI_RISERVA]:
		var via: String = "%s/%s/%s.res" % [CARTELLA, l, quale]
		if ResourceLoader.exists(via):
			return load(via) as Battuta
	push_error("battuta sconosciuta: %s" % quale)
	return null


## dalla chiave dell'evento RADIO: &"op3-m1.radio.aiuto" e &"op3-m1_radio_aiuto" sono la stessa battuta
static func da_evento(nome: StringName, in_lingua: String = "") -> Battuta:
	return carica(StringName(String(nome).replace(".", "_")), in_lingua)


## la chiave del testo nelle traduzioni: op3-m1_briefing_1, _2 …
func chiave_frase(numero: int) -> StringName:
	return StringName("%s_%d" % [chiave, numero + 1])
