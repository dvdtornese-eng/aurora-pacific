class_name PoolVoci
extends Node3D
## Tutte le voci del volo passano di qui: un tetto unico con le priorità. Le voci nel mondo tengono la posizione vera e
## si rimettono in scena a ogni fotogramma (e allo scatto dell'origine).

const DA_VICINO_DB: float = 3.0
## una scheda «sempre» oltre la sua distanza di riferimento: tanto in meno a ogni raddoppio, e mai più di tanto
const LONTANO_RADDOPPIO_DB: float = 3.5
const LONTANO_MAX_DB: float = 8.0
## Un anello (raffica, incendio) già acceso lo spegne solo una sorgente uguale nettamente più vicina: con distanze che
## cambiano di poco si rubavano la voce a ogni fotogramma, e il suono ripartiva da capo di continuo.
const ANELLO_SCARTO: float = 0.35

var tetto: int = 51
var rubate: int = 0
var rifiutate: int = 0
var rallentatore: float = 1.0     ## altezza dei suoni del mondo nel rallentatore
var nell_abitacolo: bool = false
var ascolto: Vector3 = Vector3.ZERO
var voci: Array[VoceAudio] = []

var _liberi: Array[AudioStreamPlayer] = []
var _liberi_3d: Array[AudioStreamPlayer3D] = []
var _ultima: Dictionary[StringName, float] = {}     ## quando un suono è partito l'ultima volta, col suo ritardo a caso
var _variante: Dictionary[StringName, int] = {}     ## quale dei suoi file: due volte di fila lo stesso si riconosce
var _tempo: float = 0.0
var _caso: RandomNumberGenerator = RandomNumberGenerator.new()


func tempo() -> float:
	return _tempo


## un suono nuovo, o null se non c'è posto per lui
func avvia(s: SchedaSuono, db: float, tono: float, posizionale: bool = false, pos: Vector3 = Vector3.ZERO, priorita: int = -1) -> VoceAudio:
	if s == null or s.flussi.is_empty():
		return null
	_pulisci()
	var p: int = s.priorita if priorita < 0 else priorita
	var distanza: float = pos.distance_to(ascolto) if posizionale else 0.0
	if posizionale and distanza > s.max_m and not s.sempre:
		return null
	if s.pausa > 0.0 and _tempo - _ultima.get(s.chiave, -100.0) < s.pausa:
		return null
	var uguali: Array[VoceAudio] = voci.filter(func(v: VoceAudio) -> bool: return v.scheda == s)
	var vittime: Array[VoceAudio] = uguali if uguali.size() >= s.insieme else (voci if voci.size() >= tetto else ([] as Array[VoceAudio]))
	if not vittime.is_empty():
		var debole: VoceAudio = vittime[0]
		for v: VoceAudio in vittime:
			if _punti(v) < _punti(debole):
				debole = v
		var soglia: float = _punti(debole)
		if s.anello and debole.posizionale:
			soglia += debole.pos.distance_to(ascolto) * ANELLO_SCARTO
		if p * 10000.0 - distanza <= soglia:
			rifiutate += 1
			return null
		ferma(debole)
		rubate += 1
	var v: VoceAudio = VoceAudio.new()
	v.scheda = s
	v.posizionale = posizionale
	v.pos = pos
	v.priorita = p
	v.db = db + _caso.randf_range(-s.db_var, s.db_var) * 0.5
	v.tono = tono * s.tono * (1.0 + _caso.randf_range(-s.tono_var, s.tono_var))
	v.lettore = _lettore(posizionale)
	v.lettore.set(&"bus", s.bus)
	v.lettore.set(&"stream", s.flussi[_scegli(s)])
	if posizionale:
		var l: AudioStreamPlayer3D = v.lettore as AudioStreamPlayer3D
		l.unit_size = s.unit
		l.max_distance = 0.0 if s.sempre else s.max_m
	voci.append(v)
	_ultima[s.chiave] = _tempo + _caso.randf() * s.pausa_var
	applica(v)
	v.lettore.call(&"play")
	return v


func _scegli(s: SchedaSuono) -> int:
	var quanti: int = s.flussi.size()
	var i: int = _caso.randi_range(0, quanti - 1)
	if quanti > 1 and i == _variante.get(s.chiave, -1):
		i = (i + _caso.randi_range(1, quanti - 1)) % quanti
	_variante[s.chiave] = i
	return i


func _punti(v: VoceAudio) -> float:
	return v.priorita * 10000.0 - (v.pos.distance_to(ascolto) if v.posizionale else 0.0)


func _lettore(posizionale: bool) -> Node:
	if posizionale:
		if not _liberi_3d.is_empty():
			return _liberi_3d.pop_back()
		var tre: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		tre.area_mask = 0
		BusAudio.adatta(tre)
		add_child(tre)
		return tre
	if not _liberi.is_empty():
		return _liberi.pop_back()
	var due: AudioStreamPlayer = AudioStreamPlayer.new()
	BusAudio.adatta(due)
	add_child(due)
	return due


## porta volume, altezza e posto di una voce sul suo lettore
func applica(v: VoceAudio) -> void:
	var mondo: bool = v.scheda.bus != &"Voci" and v.scheda.bus != &"Interfaccia"
	var altezza: float = v.tono * (rallentatore if mondo else 1.0)
	if not v.posizionale:
		var due: AudioStreamPlayer = v.lettore as AudioStreamPlayer
		due.volume_db = v.db
		due.pitch_scale = altezza
		return
	var l: AudioStreamPlayer3D = v.lettore as AudioStreamPlayer3D
	var d: float = v.pos.distance_to(ascolto)
	# da dentro, il mondo arriva più piano e più scuro; lontano, l'aria si mangia gli acuti
	var db: float = v.db - (5.0 if nell_abitacolo else 0.0)
	var dove: Vector3 = v.pos
	# l'attenuazione del motore di gioco a 8-16 km lo azzererebbe: il suono sta alla sua distanza di riferimento, sulla
	# stessa direzione, e la distanza vera la dice solo il volume
	if v.scheda.sempre and d > v.scheda.unit:
		dove = ascolto + (v.pos - ascolto) * (v.scheda.unit / d)
		db -= minf(log(d / v.scheda.unit) / log(2.0) * LONTANO_RADDOPPIO_DB, LONTANO_MAX_DB)
	l.position = Mondo.in_scena(dove)
	l.volume_db = db
	# più vicino di `unit` cresce ancora un poco e basta: senza, uno scoppio a 20 metri usciva a tutto volume qualunque
	# fosse il suo db, e copriva motore e spari
	l.max_db = minf(l.volume_db + DA_VICINO_DB, 0.0)
	l.pitch_scale = altezza
	l.attenuation_filter_cutoff_hz = (650.0 + 15000.0 * exp(-d / 700.0)) * (0.35 if nell_abitacolo else 1.0)
	l.attenuation_filter_db = 0.0 if v.scheda.chiaro else -30.0


## una volta per fotogramma
func aggiorna(delta: float) -> void:
	_tempo += delta
	_pulisci()
	for v: VoceAudio in voci:
		applica(v)


func riposiziona() -> void:
	for v: VoceAudio in voci:
		if v.posizionale:
			applica(v)


func ferma(v: VoceAudio) -> void:
	if not v.viva:
		return
	v.viva = false
	v.lettore.call(&"stop")
	voci.erase(v)
	if v.posizionale:
		_liberi_3d.append(v.lettore as AudioStreamPlayer3D)
	else:
		_liberi.append(v.lettore as AudioStreamPlayer)


func ferma_tutto() -> void:
	for v: VoceAudio in voci.duplicate():
		ferma(v)
	_ultima.clear()


## le voci finite da sole tornano libere (in pausa il lettore risulta fermo, ma non è finito)
func _pulisci() -> void:
	for v: VoceAudio in voci.duplicate():
		if not v.lettore.get(&"playing") and not v.lettore.get(&"stream_paused"):
			ferma(v)
