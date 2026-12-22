class_name RadioSistema
extends RefCounted
## Le frasi che la radio dice da sé in ogni missione, già registrate (voci «radio_*»): dietro di te, tira su,
## l'hai preso… Guarda eventi e stato e chiede alla coda; non tocca la partita. Numeri in suoni.json, «radio».

const BOMBARDIERI: Array[StringName] = [&"bombardiere", &"silurante", &"picchiatore"]

var coda: CodaRadio
var _cfg: Dictionary
var _chieste: Dictionary[String, float] = {}   ## frase -> quando è stata chiesta l'ultima volta
var _caccia_abbattuti: int = 0


func _init(t: TabellaSuoni, c: CodaRadio) -> void:
	_cfg = t.grezza["radio"]["sistema"]
	coda = c


func evento(e: Evento, p: Partita) -> void:
	var io: Aereo = p.giocatore
	if io == null:
		return
	match e.tipo:
		Evento.Tipo.ABBATTUTO:
			var m: Aereo = p.mezzo(e.chi) as Aereo
			if e.chi == io.id:
				_di("disperso")
			elif m != null and m.squadra != io.squadra:
				if m.ruolo in BOMBARDIERI:
					_di("bombardiere_giu", io, p)
				elif e.da == io.id:
					if _caccia_abbattuti % int(_cfg["abbattuto"]["ogni"]) == 0:
						_di("abbattuto", io, p)
					_caccia_abbattuti += 1
		Evento.Tipo.COLPO_AEREO:
			var chi: Aereo = p.mezzo(e.da) as Aereo
			if e.chi == io.id and chi != null and chi.squadra != io.squadra:
				var verso: Vector3 = chi.pos - io.pos
				if verso.length() < float(_cfg["in_coda"]["entro_m"]) and io.avanti().dot(verso.normalized()) < -0.5:
					_di("in_coda", io, p)
		Evento.Tipo.FUMO:
			var d: Dictionary = _cfg["fumo"]
			if e.chi == io.id and String(e.nome) in d["fumi"] and e.forza >= float(d["da_forza"]):
				_di("fumo", io, p)


## ciò che non è un evento: il mare che arriva e i colpi che finiscono
func aggiorna(p: Partita) -> void:
	var io: Aereo = p.giocatore
	if io == null or not io.vivo or p.finita:
		return
	var q: Dictionary = _cfg["quota"]
	if not io.a_terra and not io.comandi.carrello and io.vel.y < -float(q["scende_ms"]):
		if (io.pos.y - p.mondo.quota_suolo(io.pos.x, io.pos.z)) / -io.vel.y < float(q["entro_s"]):
			_di("quota", io, p)
	var colpi: float = HudVolo.opzionale(io, &"munizioni")
	if colpi >= 0.0 and colpi < float(_cfg["munizioni"]["sotto"]):
		_di("munizioni", io, p)


## chiede la frase, se è passato abbastanza dall'ultima volta. Con `io`: la dice un gregario, che deve esserci
func _di(nome: String, io: Aereo = null, p: Partita = null) -> void:
	var d: Dictionary = _cfg[nome]
	if coda.ora - _chieste.get(nome, -1000.0) < float(d["pausa_s"]):
		return
	if io != null and not p.aerei.any(func(a: Aereo) -> bool: return a != io and a.vivo and a.squadra == io.squadra):
		return
	if coda.chiama(StringName("radio_" + nome), false, true):
		_chieste[nome] = coda.ora


func azzera() -> void:
	_chieste.clear()
	_caccia_abbattuti = 0
