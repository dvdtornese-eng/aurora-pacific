class_name AmbienteAudio
extends RefCounted
## L'aria e il mare attorno al proprio aereo: vento con la velocità, vibrazione in stallo, picchiata, mare a bassa
## quota, rumori dell'abitacolo, fuoco a bordo e sugli altri mezzi.

var tab: TabellaSuoni
var pool: PoolVoci
var strati: Dictionary[StringName, StratoAudio] = {}
var brucia: Dictionary[int, bool] = {}      ## mezzi che stanno bruciando
var _fuochi: Dictionary[int, StratoAudio] = {}


func _init(t: TabellaSuoni, p: PoolVoci) -> void:
	tab = t
	pool = p
	for nome: StringName in [&"vento", &"mare", &"vibrazione", &"picchiata", &"cabina", &"fuoco_mio"]:
		strati[nome] = StratoAudio.new(t.scheda(nome))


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
	for id: int in brucia.keys() + _fuochi.keys():
		var m: Mezzo = partita.mezzo(id)
		var si: bool = m != null and brucia.has(id) and m != a
		if si and not _fuochi.has(id):
			_fuochi[id] = StratoAudio.new(tab.scheda(&"fuoco"), true)
		if _fuochi.has(id):
			_fuochi[id].regola(pool, 1.0 if si else 0.0, 1.0, m.pos if m != null else Vector3.ZERO)
			if not si:
				_fuochi.erase(id)


func ferma() -> void:
	for s: StratoAudio in strati.values() + _fuochi.values():
		s.ferma(pool)
	_fuochi.clear()
	brucia.clear()
