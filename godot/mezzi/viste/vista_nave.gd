class_name VistaNave
extends VistaMezzo
## Una nave in scena. La posa (onda compresa) arriva dalla simulazione: il mare le si disegna attorno.
## Un idrovolante che naviga sul galleggiante (il Kingfisher del salvataggio) è una nave anche lui: in più ha l'elica che gira e
## l'equipaggio seduto ai suoi posti, come sugli aerei: i punti «occhi» (chi guida), «equipaggio» (guarda
## avanti) e «mitragliere» (guarda verso la coda).

const MINIMO: float = 0.26                ## parte di GIRI_MAX col motore al minimo, a scafo fermo
const PER_NODO: float = 0.012             ## quanto sale per ogni nodo di velocità

var _a_bordo: Array[PilotaInCabina] = []
var _posto: Aereo                         ## chi siede in cabina guarda un aereo: qui uno finto, fermo dove sta la nave
var _giri: float = MINIMO


func categoria() -> StringName:
	return &"nave"


func _montato() -> void:
	_monta_eliche()
	if _eliche.is_empty() or not scheda.punti.has(&"occhi"):      # sulle navi vere «occhi» è il ponte di comando, non un sedile
		return
	_posto = Aereo.new()
	_posto.tipo = mezzo.tipo
	_posto.id = mezzo.id
	_posto.squadra = mezzo.squadra
	for nome_punto: StringName in [&"occhi", &"equipaggio", &"mitragliere"]:
		for occhi: Vector3 in scheda.punti.get(nome_punto, []):
			var p: PilotaInCabina = PilotaInCabina.per_squadra(mezzo.squadra)
			add_child(p)
			p.siedi(occhi, Vestito.stacco_di(scheda, profilo))
			p.rotation.y = PI if nome_punto == &"mitragliere" else 0.0
			_a_bordo.append(p)


## chi siede a bordo: vuoto sulle navi vere, che non hanno una cabina
func a_bordo() -> Array[PilotaInCabina]:
	return _a_bordo


func _anima(delta: float) -> void:
	if not _eliche.is_empty():
		var n: Nave = mezzo as Nave
		var voluti: float = 0.0 if n.affonda else MINIMO + absf(n.nodi) * PER_NODO
		_giri = lerpf(_giri, voluti, 1.0 - exp(-1.5 * delta))
		_gira_eliche(_giri * GIRI_MAX, delta)
	if _posto != null:
		_posto.pos = mezzo.pos
		_posto.assetto = mezzo.assetto
		_posto.vivo = mezzo.vivo
		for p: PilotaInCabina in _a_bordo:
			p.segui(_posto, delta)
