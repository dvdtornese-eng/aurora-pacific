class_name AmbienteAudio
extends RefCounted
## L'aria e il mare attorno al proprio aereo: vento con la velocità, vibrazione in stallo, picchiata, mare a bassa
## quota, rumori dell'abitacolo, fuoco a bordo e sugli altri mezzi, macchine e onda di prua della nave più vicina.

const NAVI_SENTITE: float = 700.0    ## m

var tab: TabellaSuoni
var pool: PoolVoci
var strati: Dictionary[StringName, StratoAudio] = {}
var brucia: Dictionary[int, bool] = {}      ## mezzi che stanno bruciando
var _fuochi: Dictionary[int, StratoAudio] = {}
var _macchine: StratoAudio
var _prua: StratoAudio


func _init(t: TabellaSuoni, p: PoolVoci) -> void:
	tab = t
	pool = p
	for nome: StringName in [&"vento", &"mare", &"vibrazione", &"picchiata", &"cabina", &"fuoco_mio"]:
		strati[nome] = StratoAudio.new(t.scheda(nome))
	_macchine = StratoAudio.new(t.scheda(&"sala_macchine"), true)
	_prua = StratoAudio.new(t.scheda(&"onda_prua"), true)


func aggiorna(partita: Partita, ascolto: Vector3, dentro: float) -> void:
	var a: Aereo = partita.giocatore
	if a != null:
		var v: float = a.tas
		strati[&"vento"].regola(pool, clampf((v - 30.0) / 150.0, 0.0, 1.0), 0.75 + v / 350.0, Vector3.ZERO, -5.0 * dentro)
		strati[&"vibrazione"].regola(pool, a.stallo if a.vivo and not a.a_terra else 0.0)
		var picco: float = clampf((-a.vel.y - 25.0) / 55.0, 0.0, 1.0) * clampf((v - 100.0) / 60.0, 0.0, 1.0)
		strati[&"picchiata"].regola(pool, picco, 0.85 + 0.45 * picco)
		strati[&"cabina"].regola(pool, dentro)
		strati[&"fuoco_mio"].regola(pool, 1.0 if brucia.has(a.id) else 0.0)
	var quota: float = ascolto.y - partita.mondo.quota_suolo(ascolto.x, ascolto.z)
	strati[&"mare"].regola(pool, clampf(1.0 - quota / 180.0, 0.0, 1.0))
	_nave(partita.navi, ascolto)
	var accesi: Array = brucia.keys()
	for id: int in _fuochi.keys():
		if not brucia.has(id):          # chi brucia ancora è già in elenco: una volta sola
			accesi.append(id)
	var per_id: Dictionary[int, Mezzo] = {}
	if not accesi.is_empty():
		per_id = partita.per_id()
	for id: int in accesi:
		var m: Mezzo = per_id.get(id)
		var si: bool = m != null and brucia.has(id) and m != a
		if si and not _fuochi.has(id):
			_fuochi[id] = StratoAudio.new(tab.scheda(&"fuoco"), true)
		if _fuochi.has(id):
			_fuochi[id].regola(pool, 1.0 if si else 0.0, 1.0, m.pos if m != null else Vector3.ZERO)
			if not si:
				_fuochi.erase(id)


## la nave più vicina: le macchine a mezza nave, l'acqua che si apre a prua (più forte più va veloce)
func _nave(navi: Array[Nave], ascolto: Vector3) -> void:
	var vicina: Nave = null
	var meglio: float = NAVI_SENTITE
	for n: Nave in navi:
		var d: float = n.pos.distance_to(ascolto)
		if not n.affonda and d < meglio:
			vicina = n
			meglio = d
	if vicina == null:
		_macchine.ferma(pool)
		_prua.ferma(pool)
		return
	_macchine.regola(pool, 1.0, 1.0, vicina.pos)
	_prua.regola(pool, clampf(vicina.nodi / 25.0, 0.0, 1.0), 1.0, vicina.pos + vicina.avanti() * vicina.lunga() * 0.45)


func ferma() -> void:
	for s: StratoAudio in strati.values() + _fuochi.values() + [_macchine, _prua]:
		s.ferma(pool)
	_fuochi.clear()
	brucia.clear()
