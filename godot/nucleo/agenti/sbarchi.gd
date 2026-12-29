class_name Sbarchi
extends RefCounted
## Gli sbarchi (voci «agenti» con `cosa: sbarco`, docs/godot/agenti/AGENTI.md). Una nave ferma al largo cala i mezzi; ognuno corre alla sua
## fetta di spiaggia, tocca terra, fa scendere un carro o una jeep delle squadre in `porta` e torna alla nave a prenderne un altro.
## Niente nave, niente mezzi: chi affonda il trasporto ferma lo sbarco, chi colpisce un mezzo toglie un carro alla battaglia.

const VELOCITA: float = 11.0            ## m/s [scelta di gioco: un Higgins vero ne faceva 4,6 carico]
const FRA_LORO: float = 60.0            ## m fra un mezzo e l'altro della stessa fila
const SCARICA_S: float = 7.0            ## s con la prua sulla sabbia
const RESTA_S: float = 50.0             ## s: senza più una nave a cui tornare resta sulla riva
const TENUTA: int = 1                   ## colpi da terra per affondarlo (Davide, 28/12: ogni tanto qualcuno va a fondo)
const GIA_IN_CORSA: float = 3.0         ## s dall'inizio della partita
const RIVA: float = 0.25                ## m di quota: da qui è spiaggia
const RAGGIO: float = 9.0               ## m
const VISTA_M: float = 1600.0           ## m: più vicino di così un mezzo si vede bene: non si cala e non si issa sotto gli occhi di chi gioca

var voci: Dictionary[StringName, Dictionary] = {}
var _ondata_a: Dictionary[StringName, float] = {}     ## voce → quando parte la prossima fila
var _ondate: Dictionary[StringName, int] = {}         ## voce → file già partite in questa sosta
var _nati: Dictionary[StringName, int] = {}
var _conto: Dictionary[StringName, int] = {}          ## voce → mezzi in giro adesso
var caso: Caso = Caso.new(1)
var affondati: int = 0                                ## dal fuoco da terra, non da chi gioca


func aggiungi(b: Battaglia, voce: Dictionary) -> void:
	var id: StringName = StringName(voce["id"])
	if voci.is_empty():
		caso = Caso.new((b.seme * 97 + 23) & Numeri.M32)
	voci[id] = voce
	_ondate[id] = 0
	_nati[id] = 0
	_ondata_a[id] = 0.0


## la nave ha finito il suo giro? Solo quando tutte le file sono partite e i mezzi sono tornati (o non torneranno)
func finito(nave: StringName, fermo_da: float) -> bool:
	for id: StringName in voci:
		if voci[id]["da"] == String(nave):
			return fermo_da > 10.0 and _ondate[id] >= int(voci[id].get("ondate", 3)) and _conto.get(id, 0) == 0
	return fermo_da > 60.0


func passo(b: Battaglia, t: float) -> void:
	for id: StringName in voci:
		var v: Dictionary = voci[id]
		_conto[id] = b.schiera.vivi(b, id)
		var nave: Nave = b.per_nave.get(StringName(v["da"]))
		if nave == null or not nave.vivo or nave.affonda or b.schiera.flotta.stato(nave.nome) != &"sbarca":
			_ondate[id] = 0
			_ondata_a[id] = t + (0.0 if t < GIA_IN_CORSA else 4.0)
			continue
		if (_conto[id] if v.get("fila_intera", false) else in_corsa(b, id)) == 0 and t >= _ondata_a[id] and _ondate[id] < int(v.get("ondate", 3)) \
				and (t < GIA_IN_CORSA or _non_visto(b, nave.pos)):
			_cala(b, id, v, nave)
			_ondate[id] += 1
			_ondata_a[id] = t + float(v.get("ogni_s", 20.0))


## quanti vanno ancora verso la spiaggia: la fila dopo parte quando questi hanno toccato terra, non quando sono tornati (con `fila_intera` sì)
func in_corsa(b: Battaglia, id: StringName) -> int:
	return b.schiera.veicoli.filter(func(x: Veicolo) -> bool: return x.squadra_agenti == id and x.vivo and x.fase == &"corre").size()


## Davide, 28/12: i bot distruggono al massimo un oggetto su tre
func puo_affondare() -> bool:
	var calati: int = 0
	for n: int in _nati.values():
		calati += n
	return (affondati + 1) * 3 <= calati


## una fila di mezzi dal lato della nave che guarda la spiaggia
func _cala(b: Battaglia, id: StringName, v: Dictionary, nave: Nave) -> void:
	var meta: Vector3 = b.schiera.punto(b, v["punto"])
	var via: Vector3 = Vector3(meta.x - nave.pos.x, 0.0, meta.z - nave.pos.z).normalized()
	var lato: Vector3 = via.cross(Vector3.UP)
	var quanti: int = v["quanti"]
	for i: int in quanti:
		var s: float = (float(i) - 0.5 * (quanti - 1)) * FRA_LORO
		_nati[id] += 1
		var x: Veicolo = Veicolo.new()
		x.nome = StringName("%s#%d" % [id, _nati[id]])
		x.cosa = &"sbarco"
		x.agente = true
		x.squadra_agenti = id
		x.squadra = Mezzo.USA if v["parte"] == "usa" else Mezzo.GIAPPONE
		x.tipo = TipiAgenti.di(v)
		x.raggio = RAGGIO
		x.bombe_per_cadere = 1
		x.raffiche_per_cadere = 1
		x.brucia = &"piccolo"
		x.velocita = VELOCITA * caso.tra(0.92, 1.08)
		x.tenuta = TENUTA
		x.fase = &"corre"
		x.nave = nave.nome
		x.riva = _riva(b, meta + lato * s, via)
		x.pos = Vector3(nave.pos.x, 0.0, nave.pos.z) + via * (nave.larga() * 0.5 + 25.0 + caso.tra(0.0, 30.0)) + lato * s
		if b.secondi() < GIA_IN_CORSA:                # chi guarda per la prima volta li trova già a metà strada
			x.pos = x.pos.lerp(Vector3(x.riva.x, 0.0, x.riva.z), caso.tra(0.45, 0.6))
		x.verso = via
		Schiera.gira(x)
		b.arruola(x)
		b.schiera.veicoli.append(x)


## dove quella fetta di spiaggia tocca l'acqua, venendo dal mare
static func _riva(b: Battaglia, meta: Vector3, via: Vector3) -> Vector3:
	var p: Vector3 = meta - via * 900.0
	for i: int in 220:
		if b.mondo.quota_suolo(p.x, p.z) > RIVA:
			return p
		p += via * 6.0
	return meta


func muovi(b: Battaglia, x: Veicolo, dt: float, t: float) -> void:
	match x.fase:
		&"corre":
			if _va(b, x, x.riva, dt):
				x.fase = &"a_riva"
				x.fase_a = t
				_scende(b, x)
		&"a_riva":
			x.vel = Vector3.ZERO
			var nave: Nave = b.per_nave.get(x.nave)
			var c_e: bool = nave != null and nave.vivo and not nave.affonda and b.schiera.flotta.stato(x.nave) == &"sbarca"
			if c_e and t - x.fase_a > SCARICA_S:
				x.fase = &"torna"
			elif not c_e and t - x.fase_a > RESTA_S and Riserve.fuori_vista(b, x.pos):
				b.schiera.togli(b, x)
		&"torna":
			var nave: Nave = b.per_nave.get(x.nave)
			if nave == null or not nave.vivo or nave.affonda:
				x.fase = &"corre"                    # la nave non c'è più: di nuovo a riva
				return
			var via: Vector3 = Vector3(x.riva.x - nave.pos.x, 0.0, x.riva.z - nave.pos.z).normalized()
			if _va(b, x, Vector3(nave.pos.x, 0.0, nave.pos.z) + via * (nave.larga() * 0.5 + 12.0), dt) and _non_visto(b, x.pos):
				b.schiera.togli(b, x)                # lo issano a bordo


static func _non_visto(b: Battaglia, p: Vector3) -> bool:
	return Riserve.fuori_vista(b, p, VISTA_M, 200.0)


## un passo verso `meta` sull'acqua. Vero quando ci è arrivato
func _va(b: Battaglia, x: Veicolo, meta: Vector3, dt: float) -> bool:
	var d: Vector3 = Vector3(meta.x - x.pos.x, 0.0, meta.z - x.pos.z)
	if d.length_squared() < 36.0:
		x.vel = Vector3.ZERO
		return true
	x.verso = x.verso.lerp(d.normalized(), minf(1.2 * dt, 1.0)).normalized()
	x.vel = x.verso * x.velocita
	x.pos += x.vel * dt
	x.pos.y = maxf(0.0, b.mondo.quota_suolo(x.pos.x, x.pos.z)) + 0.12 * Numeri.sen(b.secondi() * 1.7 + float(x.id % 11))
	Schiera.gira(x)
	return false


## dalla rampa scende il primo che manca fra le squadre che porta
func _scende(b: Battaglia, x: Veicolo) -> void:
	for id: String in voci[x.squadra_agenti].get("porta", []):
		if b.schiera.mancano(b, StringName(id)):
			b.schiera.nasce_a(b, StringName(id), x.pos + x.verso * 22.0)
			return
