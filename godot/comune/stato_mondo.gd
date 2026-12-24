extends Node
## Lo stato del mondo, una sola fonte: ora, tempo, vento, sole. Tutti i componenti (mare, cielo, nuvole, isole, effetti)
## lo leggono da qui o dalle variabili globali degli shader, che scrive solo questo script. Niente stato nascosto: stessa
## ora, stesso livello e stesso tempo danno lo stesso mondo (serve al replay e alle prove con foto).

signal cambiato
## l'origine della scena si è spostata: chi tiene posizioni di SCENA (non figlie del Palcoscenico) toglie `salto`
signal origine_spostata(salto: Vector3)

## l'origine si muove a scatti di questa misura (m). Le onde e i rumori ripetuti devono avere un lato che la divide (2, 4 … 1024)
const SCATTO_ORIGINE: float = 1024.0

## livello del tempo: 0 sereno, 1 nuvoloso, 2 pioggia, 3 temporale (con le sfumature), come nel gioco attuale
const LIVELLI: Array[StringName] = [&"sereno", &"nuvoloso", &"pioggia", &"temporale"]
## la luna sta sempre nello stesso punto del cielo: la direzione del «sole» ci va quando fa buio
const LUNA := Vector3(0.62, 0.62, 0.48)
## direzione del sole ogni mezz'ora dalle 6 alle 18 (dal gioco attuale, sim/sole.js): +x est, -z nord
const TAVOLA_SOLE: Array[Vector3] = [
	Vector3(0.9335, 0.1478, -0.3267),
	Vector3(0.9323, 0.2085, -0.2956),
	Vector3(0.9121, 0.3184, -0.2581),
	Vector3(0.8514, 0.4808, -0.2098),
	Vector3(0.7568, 0.6349, -0.1556),
	Vector3(0.6338, 0.7670, -0.1003),
	Vector3(0.4975, 0.8661, -0.0497),
	Vector3(0.3662, 0.9305, -0.0089),
	Vector3(0.2533, 0.9672, 0.0210),
	Vector3(0.1638, 0.9856, 0.0415),
	Vector3(0.0959, 0.9938, 0.0559),
	Vector3(0.0438, 0.9967, 0.0679),
	Vector3(0.0000, 0.9967, 0.0810),
	Vector3(-0.0438, 0.9967, 0.0679),
	Vector3(-0.0959, 0.9938, 0.0559),
	Vector3(-0.1638, 0.9856, 0.0415),
	Vector3(-0.2533, 0.9672, 0.0210),
	Vector3(-0.3662, 0.9305, -0.0089),
	Vector3(-0.4975, 0.8661, -0.0497),
	Vector3(-0.6338, 0.7670, -0.1003),
	Vector3(-0.7568, 0.6349, -0.1556),
	Vector3(-0.8514, 0.4808, -0.2098),
	Vector3(-0.9121, 0.3184, -0.2581),
	Vector3(-0.9189, 0.2658, -0.2914),
	Vector3(-0.9337, 0.1480, -0.3262),
]

var ora: float = 11.0
var livello: float = 0.0
var foschia: float = 0.0
## azimut vero del sole (gradi da nord verso est) quando la missione dichiara data e luogo; NAN = quello della tavola. Senza, a
## dicembre il sole starebbe anche 40 gradi fuori posto. Si dà a `imposta`
var azimut: float = NAN
var vento: Vector2 = Vector2(-5.4, 7.2)
## «qui il tempo è diverso» (un rovescio attorno a chi guarda): quanto ci si è dentro, 0..1, e che tempo fa lì. Lo scrive `tempo_qui`
var qui: float = 0.0
var _livello_dentro: float = 2.0
var _foschia_dentro: float = 0.0
## secondi di mondo: lo fa avanzare la scena (o lo fissa la prova con le foto)
var tempo: float = 0.0
var scorre: bool = true
## dove sta, nella simulazione, il punto (0,0,0) della scena. Solo x e z, sempre multipli di SCATTO_ORIGINE
var origine: Vector3 = Vector3.ZERO


func _ready() -> void:
	# finché i componenti non mettono le loro mappe: mare aperto, nessuna scia, nessuna ombra di nuvola
	mare_aperto()
	mappa(&"scie_mappa", _tinta(Color(0.0, 0.0, 0.0, 0.0)))
	mappa(&"nuvole_ombra", _tinta(Color(1.0, 1.0, 1.0, 1.0)))
	aggiorna()


## fondale a -60 m ovunque: all'avvio, e quando si vola lontano da ogni isola
func mare_aperto() -> void:
	mappa(&"fondale_mappa", _tinta(Color(0.0, 1.0, 0.0, 0.0)))


## mette una texture in una variabile globale degli shader e la tiene viva (il server ne conserva solo il numero)
var _mappe: Dictionary[StringName, Texture] = {}
func mappa(nome: StringName, t: Texture) -> void:
	_mappe[nome] = t
	RenderingServer.global_shader_parameter_set(nome, t)


func _tinta(c: Color) -> ImageTexture:
	var i := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	i.fill(c)
	return ImageTexture.create_from_image(i)


func _process(delta: float) -> void:
	if scorre:
		segna(tempo + minf(delta, 0.05))
	else:
		segna(tempo)


## mette l'orologio del mondo. In volo lo comanda la partita (ScenaVolo): così le nuvole che si vedono sono quelle in cui
## la simulazione dice che ci si nasconde, e onde e fumi si fermano, rallentano e riprendono con lei
func segna(secondi: float) -> void:
	tempo = secondi
	RenderingServer.global_shader_parameter_set(&"tempo_mondo", tempo)


## 0 di giorno, 1 di notte
func buio() -> float:
	return smoothstep(18.0, 19.5, ora) if ora >= 12.0 else 1.0 - smoothstep(4.75, 6.0, ora)


## 0 mare calmo, 1 temporale
func tempesta() -> float:
	return smoothstep(1.0, 3.0, livello)


## quanta parte del cielo è coperta dalle nuvole (0..1)
func copertura() -> float:
	# quando piove il cielo si chiude del tutto: senza le nuvole vicine è lui a dire che il tempo è brutto
	return clampf(0.30 + 0.25 * minf(livello, 1.0) + 0.20 * maxf(livello - 1.0, 0.0) + 0.20 * smoothstep(1.35, 2.0, livello), 0.0, 1.0)


## Qui, attorno a chi guarda, il tempo è un altro: `quanto` 0 fuori e 1 nel cuore del rovescio, con che livello e quanta foschia
## in più. Cambiano solo l'aria, la luce, la pioggia e il cielo che si vedono da qui; nuvole, mare e simulazione restano quelli
## veri (`livello`, `foschia`), e nessuno viene avvisato perché si chiama a ogni fotogramma. Con 0 torna tutto come prima
func tempo_qui(quanto: float, livello_dentro: float = 2.0, foschia_dentro: float = 0.0) -> void:
	quanto = clampf(quanto, 0.0, 1.0)
	if quanto == qui and (quanto == 0.0 or (livello_dentro == _livello_dentro and foschia_dentro == _foschia_dentro)):
		return
	qui = quanto
	_livello_dentro = livello_dentro
	_foschia_dentro = foschia_dentro
	_aria()


func livello_qui() -> float:
	return lerpf(livello, maxf(livello, _livello_dentro), qui)


func foschia_qui() -> float:
	return foschia + _foschia_dentro * qui


func tempesta_qui() -> float:
	return smoothstep(1.0, 3.0, livello_qui())


## sotto la nuvola del rovescio il cielo è tutto grigio, qualunque sia il livello
func copertura_qui() -> float:
	return lerpf(copertura(), 1.0, qui)


func nebbia_qui() -> float:
	return 1.0 + 0.45 * livello_qui() + 3.0 * foschia_qui()


## da che parte sta il sole vero sul piano (x, z), anche quando è sotto l'orizzonte: versore
func verso_sole() -> Vector2:
	if not is_nan(azimut):
		return Vector2(sin(deg_to_rad(azimut)), -cos(deg_to_rad(azimut)))
	var d: Vector3 = TAVOLA_SOLE[0 if ora < 12.0 else TAVOLA_SOLE.size() - 1]
	return Vector2(d.x, d.z).normalized()


## direzione VERSO il sole (di notte verso la luna), vettore unitario
func direzione_sole() -> Vector3:
	var f: float = (clampf(ora, 6.0, 18.0) - 6.0) * 2.0
	var i: int = mini(TAVOLA_SOLE.size() - 2, int(f))
	var d: Vector3 = TAVOLA_SOLE[i].lerp(TAVOLA_SOLE[i + 1], f - float(i)).normalized()
	if not is_nan(azimut):
		var v: Vector2 = verso_sole()
		var piano: float = Vector2(d.x, d.z).length()
		d = Vector3(v.x * piano, d.y, v.y * piano)
	var b: float = buio()
	if b > 0.0:
		d = d.lerp(LUNA.normalized(), smoothstep(0.0, 1.0, b)).normalized()
	return d


func imposta(nuova_ora: float, nuovo_livello: float, nuova_foschia: float = 0.0, nuovo_azimut: float = NAN) -> void:
	ora = nuova_ora
	azimut = nuovo_azimut
	livello = nuovo_livello
	foschia = nuova_foschia
	aggiorna()


## scrive le variabili globali degli shader e avvisa chi deve rifare i conti. `sole_colore` lo scrive il cielo (Cielo),
## perché dipende dall'atmosfera attraversata.
func aggiorna() -> void:
	RenderingServer.global_shader_parameter_set(&"sole_dir", direzione_sole())
	RenderingServer.global_shader_parameter_set(&"sole_verso", verso_sole())
	RenderingServer.global_shader_parameter_set(&"ora_giorno", ora)
	RenderingServer.global_shader_parameter_set(&"buio", buio())
	RenderingServer.global_shader_parameter_set(&"tempesta", tempesta())
	RenderingServer.global_shader_parameter_set(&"vento", vento)
	_aria()
	cambiato.emit()


func _aria() -> void:
	RenderingServer.global_shader_parameter_set(&"copertura", copertura_qui())
	RenderingServer.global_shader_parameter_set(&"nebbia_densita", nebbia_qui())


## da coordinate della simulazione a coordinate della scena, e ritorno. I float della scena tremano già a 2 km dall'origine:
## tutto ciò che si disegna passa di qui (o è figlio del Palcoscenico, che è già spostato)
func in_scena(p: Vector3) -> Vector3:
	return p - origine


func in_simulazione(p: Vector3) -> Vector3:
	return p + origine


## tiene la scena vicina al punto guardato. La chiama solo ScenaVolo, una volta per fotogramma, prima di muovere i nodi
func segui(p_sim: Vector3) -> void:
	var d: Vector3 = p_sim - origine
	if absf(d.x) < SCATTO_ORIGINE and absf(d.z) < SCATTO_ORIGINE:
		return
	metti_origine(p_sim)


func metti_origine(p_sim: Vector3) -> void:
	var nuova: Vector3 = Vector3(roundf(p_sim.x / SCATTO_ORIGINE), 0.0, roundf(p_sim.z / SCATTO_ORIGINE)) * SCATTO_ORIGINE
	var salto: Vector3 = nuova - origine
	if salto == Vector3.ZERO:
		return
	origine = nuova
	RenderingServer.global_shader_parameter_set(&"origine", origine)
	origine_spostata.emit(salto)
