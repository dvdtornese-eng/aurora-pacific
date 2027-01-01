class_name Ritmo
extends RefCounted
## Sull'iPhone 30 fotogrammi al secondo fissi invece di un numero che va e viene (28/12, regola «fotogrammi» di dati/volo/regole.json). Lo tiene
## la pagina (`ritmo` in pagina.js); qui si sa qual è, per chi conta i fotogrammi. La simulazione resta a sessanta passi al secondo

const GUARDA_MS: float = 4000.0      ## quanto dura ogni giudizio
const INTOPPO_MS: float = 250.0      ## un caricamento o una pausa, non fatica
const FATICA: float = 1.2            ## oltre il tempo dovuto di tanto, per due giudizi di fila, il dispositivo non ce la fa

static var fps: int = 0      ## il ritmo fisso in vigore, 0 = libero
## il dispositivo non regge il ritmo: le grandi formazioni di bombardieri arrivano con meno aerei. Resta vero finché il gioco è aperto
static var fatica: bool = false
static var _tempo: float = 0.0
static var _quanti: int = 0
static var _lenti: int = 0


## vero sempre sul telefono, altrove solo se il dispositivo non regge: le grandi formazioni arrivano ridotte
static func formazioni_ridotte() -> bool:
	return fatica or Pacchetti.sul_telefono


## quello voluto per una partita. Senza nomi di classe della battaglia: questo si legge all'apertura del gioco (prova_attesa)
static func per(p: Partita) -> int:
	var regole: Variant = p.get(&"regole")
	return int((regole as Dictionary).get("fotogrammi", 0)) if regole is Dictionary else 0


static func metti(voluti: int) -> void:
	var pagina: Object = Pacchetti.fonte
	var puo: bool = pagina != null and (pagina is JavaScriptObject or pagina.has_method(&"ritmo"))
	fps = int(pagina.call(&"ritmo", voluti)) if puo else 0
	if puo:
		Engine.max_physics_steps_per_frame = passi_massimi(fps)


## quando il calcolo della battaglia non ce la fa, Godot recupera più passi nello stesso fotogramma, che diventa ancora più
## lungo: con quattro ogni immagine restava ferma un decimo di secondo. Al più un passo di recupero, e il gioco rallenta
## invece di andare a scatti. La partita non cambia: i passi sono gli stessi, solo meno fitti
static func passi_massimi(a_ritmo: int) -> int:
	return 60 / a_ritmo + 1 if a_ritmo > 0 else 2


## ogni quanti fotogrammi, per chi a sessanta al secondo lavora uno ogni `a_sessanta`
static func ogni(a_sessanta: int) -> int:
	return a_sessanta if fps == 0 else maxi(1, a_sessanta * fps / 60)


## un fotogramma è durato `ms`
static func senti(ms: float) -> void:
	if fatica or ms <= 0.0 or ms > INTOPPO_MS:
		return
	_tempo += ms
	_quanti += 1
	if _tempo < GUARDA_MS:
		return
	_lenti = _lenti + 1 if _tempo / _quanti > FATICA * 1000.0 / (fps if fps > 0 else 30) else 0
	fatica = _lenti >= 2
	_tempo = 0.0
	_quanti = 0
