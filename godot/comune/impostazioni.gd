extends Node
## Le scelte del giocatore, su disco in user://impostazioni.cfg. Una sola fonte: chi deve reagire ascolta `cambiata`.
## Ogni voce ha il suo valore di partenza qui sotto; una chiave che non c'è nell'elenco è un errore, non un valore nuovo.

signal cambiata(gruppo: StringName, chiave: StringName)

const FILE: String = "user://impostazioni.cfg"
const PARTENZA: Dictionary[String, Variant] = {
	"grafica/profilo": "auto",          ## auto, ultra, high, medium, low, mobile
	"grafica/pixel_3d_trovati": {},     ## per profilo: quanti pixel del 3D regge questo dispositivo (Risoluzione); non è una scelta di chi gioca
	"volo/profilo": "arcade",           ## arcade, realistica, personalizzata
	"volo/aiuti": {},                   ## solo per «personalizzata»: chiavi in dati/volo/
	"volo/grandangolo": 80.0,           ## campo della camera da dietro, gradi (col telefono in piedi 6 di più): solo dal lato largo (Davide, 24/12)
	"volo/vista": 56.0,                 ## camera da dietro nella vista vicina, gradi a schermo largo: di base stretta, si allarga (Regia.VISTA_*)
	"gioco/lingua": "auto",             ## auto, en, it, es, fr, de, ja, pt
	"gioco/difficolta": "medio",        ## facile, medio, difficile
	"gioco/danni_nemici": false,        ## se i nemici possono rompere l'aereo di chi gioca
	"gioco/riprese": true,              ## le riprese al rallentatore quando si abbatte qualcuno
	"gioco/mano_battaglia": 0,          ## quante battaglie aperte si sono fatte: i tipi di aerei cambiano ogni volta (ModoAtollo); non è una scelta di chi gioca
	"gioco/tutto_sbloccato": false,     ## fase di prova: nell'officina ogni cosa è libera (si accende dall'officina)
	"comandi/sensibilita": 1.0,
	"comandi/inverti_beccheggio": false,
	"comandi/disposizione_tocco": "destra",
	"comandi/fuoco_automatico": true,   ## col dito: l'aereo spara da sé quando il nemico è nel mirino (chiesto da Davide, 22/12)
	"comandi/inclinazione": false,      ## si pilota inclinando il telefono
	"comandi/vibrazione": true,
	"audio/generale": 1.0,
	"audio/musica": 0.8,
	"audio/effetti": 1.0,
	"audio/voci": 1.0,
	"accesso/sottotitoli": true,        ## la radio scritta, due righe al massimo: accesa di partenza (scelta di Davide, 22/12), è la sola scritta in volo
	"accesso/scossa_camera": 1.0,       ## 0 = camera ferma
	"accesso/colori": "normali",        ## normali, daltonici
}

## il file tiene tutte le voci, anche quelle mai toccate: quando un valore di partenza cambia si alza il numero e si scrive qui la voce,
## così chi aveva un file più vecchio riceve quello nuovo
const VERSIONE: int = 3
const CAMBIATE: Dictionary[String, int] = {"accesso/sottotitoli": 2}
## come sopra, ma la scelta di chi gioca non si perde: si sposta di tanto. [versione, quanto]
const SPOSTATE: Dictionary[String, Array] = {"volo/grandangolo": [3, 4.0]}

var _valori: Dictionary[String, Variant] = {}
## le prove lo mettono a false per non toccare le scelte vere di chi prova
var salva_su_disco: bool = true


func _ready() -> void:
	_valori = PARTENZA.duplicate(true)
	var f: ConfigFile = ConfigFile.new()
	if f.load(FILE) != OK:
		return
	_prendi(f)


func _prendi(f: ConfigFile) -> void:
	var scritto_da: int = f.get_value("file", "versione", 1)
	for voce: String in PARTENZA:
		if CAMBIATE.get(voce, 0) > scritto_da:
			continue
		var v: Variant = f.get_value(voce.get_slice("/", 0), voce.get_slice("/", 1), PARTENZA[voce])
		if typeof(v) == typeof(PARTENZA[voce]):
			_valori[voce] = v
			if SPOSTATE.has(voce) and int(SPOSTATE[voce][0]) > scritto_da:
				_valori[voce] += SPOSTATE[voce][1]


func leggi(voce: String) -> Variant:
	assert(PARTENZA.has(voce), "impostazione sconosciuta: " + voce)
	return _valori[voce]


func scrivi(voce: String, valore: Variant) -> void:
	assert(PARTENZA.has(voce), "impostazione sconosciuta: " + voce)
	assert(typeof(valore) == typeof(PARTENZA[voce]), "tipo sbagliato per " + voce)
	if _valori[voce] == valore:
		return
	_valori[voce] = valore
	if salva_su_disco:
		var f: ConfigFile = ConfigFile.new()
		f.set_value("file", "versione", VERSIONE)
		for v: String in _valori:
			f.set_value(v.get_slice("/", 0), v.get_slice("/", 1), _valori[v])
		f.save(FILE)
	cambiata.emit(StringName(voce.get_slice("/", 0)), StringName(voce.get_slice("/", 1)))


## nel browser i livelli sono tre: «web_fluida», «web» (anche «auto» e le scelte vecchie) e «web_ultra»
static func profilo_per(scelta: String, web: bool, telefono: bool) -> String:
	if web:
		return scelta if scelta in ["web_fluida", "web_ultra"] else "web"
	if scelta == "auto":
		return "mobile" if telefono else "high"
	return scelta


## il profilo grafico da usare adesso. «auto»: Mobile sui telefoni e tablet, High sui computer. Nel browser è sempre Web: lì c'è un
## renderer solo e gli altri profili chiederebbero cose che non ha
func profilo_grafico() -> ProfiloGrafico:
	var nome: String = profilo_per(leggi("grafica/profilo"), OS.has_feature("web"), Schermo.e_telefono())
	var p := load("res://profili/%s.tres" % nome) as ProfiloGrafico
	return p.per_telefono() if Pacchetti.sul_telefono else p
