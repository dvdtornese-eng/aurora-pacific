class_name DirettoreAudio
extends Node3D
## Il direttore dell'audio in volo, montato da ScenaVolo. Ascolta gli eventi della simulazione e legge lo stato della
## partita; non decide nulla. Quale suono per quale cosa: audio/suoni.json.
##
## Le voci di battaglia passano tutte da CodaRadio, una per volta.
## Per gli altri pezzi (DirettoreAudio.attivo): radio(voce, sec) · voce(flusso) · silenzio(si) · interfaccia(nome).

const SUONO: float = 343.0              ## m/s
const RISERVATE: int = 5                ## voci fuori dal gruppo: musica (2 mentre cambia), voce, interfaccia (2)
const CODA_MASSIMA: int = 200

static var attivo: DirettoreAudio

var velocita_suono: float = SUONO:      ## cambiata solo dalle prove
	set(v):
		velocita_suono = v
		motori.velocita_suono = v
		raffiche.velocita_suono = v
var tab: TabellaSuoni
var voci: PoolVoci
var motori: MotoriAudio
var carrello: CarrelloAudio
var ambiente: AmbienteAudio
var raffiche: RafficheAudio
var musica: MusicaAudio
var regia_musica: RegiaMusica
var radio_am: RadioAM
var parlato: RadioAudio
var coda_radio: CodaRadio
var sistema: RadioSistema
var camera: Camera3D
var scena: ScenaVolo
var tetto: int = 56
var abbassamento: float = 0.0           ## dB tolti adesso al mondo perché qualcuno parla
var coda: Array[Dictionary] = []        ## suoni in viaggio: {chiavi, pos, quando, db, scala}

var _ora: float = 0.0                   ## secondi di simulazione sentiti
## sul telefono i suoni si aggiornano un fotogramma sì e uno no: trenta volte al secondo bastano all'orecchio, e nella Battaglia
## aperta sono millisecondi di processore risparmiati
var ogni: int = 1
var _fotogrammi: int = 0
var _saltato: float = 0.0
var _ascolto_prima: Vector3 = Vector3.INF
var _vel_ascolto: Vector3 = Vector3.ZERO
var _mondo_db: float = 0.0
var _musica_db: float = 0.0
var _musica_radio_db: float = 0.0      ## dB tolti alla musica mentre qualcuno parla: meno che al mondo, se no alla radio sparisce
var _spari_db: float = 0.0             ## dB tolti alla musica mentre spara chi gioca
var _motori_spari_db: float = 0.0
var _botta_s: float = 0.0               ## s per cui armi e motori restano giù sotto una conferma di colpo
var _botta_db: float = 0.0
var _tiene_giu: float = 0.0            ## s per cui il mondo resta basso dopo l'ultima voce
var _filmato: Filmato


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	BusAudio.prepara()
	tab = TabellaSuoni.unica()
	tab.carica()
	voci = PoolVoci.new()
	add_child(voci)
	motori = MotoriAudio.new(tab, voci)
	carrello = CarrelloAudio.new(tab, voci)
	ambiente = AmbienteAudio.new(tab, voci)
	raffiche = RafficheAudio.new(tab, voci)
	musica = MusicaAudio.new(tab, self)
	regia_musica = RegiaMusica.new(tab.grezza["musica"]["regia"])
	radio_am = RadioAM.new(tab, self)
	parlato = RadioAudio.new(tab, voci, self)
	coda_radio = CodaRadio.new(tab, parlato)
	sistema = RadioSistema.new(tab, coda_radio)
	_metti_tetto(&"mobile" if OS.has_feature("mobile") else &"")
	Sessione.partita_iniziata.connect(_partita_iniziata)
	Sessione.partita_chiusa.connect(azzera)
	Mondo.origine_spostata.connect(_origine_spostata)
	attivo = self


func _exit_tree() -> void:
	azzera()
	Sessione.partita_iniziata.disconnect(_partita_iniziata)
	Sessione.partita_chiusa.disconnect(azzera)
	Mondo.origine_spostata.disconnect(_origine_spostata)
	if attivo == self:
		attivo = null


# ---------------------------------------------------------------- agganci di ScenaVolo

func imposta_profilo(p: ProfiloGrafico) -> void:
	_metti_tetto(p.nome)
	ogni = 2 if Pacchetti.sul_telefono else 1


func _metti_tetto(profilo: StringName) -> void:
	var t: Dictionary = tab.grezza.get("tetto_voci", {})
	tetto = int(t.get(String(profilo), t.get("altri", 56)))
	voci.tetto = tetto - RISERVATE


func imposta_camera(c: Camera3D) -> void:
	camera = c


func imposta_scena(s: ScenaVolo) -> void:
	scena = s


## la radio sa in che missione si è e in che lingua rispondono i gregari
func _chi_vola(p: Partita) -> void:
	coda_radio.missione = p.missione
	if p.giocatore != null:
		coda_radio.squadra = p.giocatore.squadra


func evento(e: Evento) -> void:
	var p: Partita = Sessione.partita
	if p == null:
		return
	var io: Aereo = p.giocatore
	var mio: bool = io != null and e.chi == io.id
	_senti_combattimento(e, io, mio)
	_chi_vola(p)
	sistema.evento(e, p)
	var riga: Dictionary = tab.eventi.get(StringName(Evento.Tipo.keys()[e.tipo]), {})
	if riga.is_empty():
		return
	# l'ha colpito chi gioca: glielo dice un suono suo, subito e senza distanza, oltre a quello che arriva dal bersaglio
	if riga.has("da_me") and io != null and e.da == io.id and not mio:
		# l'aereo che esplode l'ha già detto l'abbattimento; un amico non è un bersaglio
		if not (e.tipo == Evento.Tipo.ESPLOSIONE and e.nome == &"aereo") and not _amico(e, p, io):
			_metti_in_coda(riga["da_me"], e, true)
	# chi cade ancora intero si vede scoppiare (effetti._abbattuto): lo si sente da lì. Chi è andato in pezzi ha già la sua
	if riga.has("scoppia") and not mio:
		var cade: Aereo = p.mezzo(e.chi) as Aereo
		if cade != null and not (cade.danni != null and (cade.danni as Danni).stato in [Danni.Stato.ESPLOSO, Danni.Stato.SCHIANTATO]):
			_metti_in_coda(riga["scoppia"], e, false)
	# le pallottole su un cannone, un carro o un mezzo da sbarco: il nucleo non dice chi è stato preso, lo si guarda qui
	if riga.has("da_me_su_bersaglio") and io != null and e.da == io.id and e.chi < 0 and _su_un_bersaglio(e, p, io):
		_metti_in_coda(riga["da_me_su_bersaglio"], e, true)
	match riga.get("speciale", ""):
		"raffica":
			var armi: Dictionary = tab.grezza.get("armi", {})
			var cannone: String = (armi.get("colpi_singoli", {}) as Dictionary).get(String(e.nome), "")
			if cannone != "":
				_metti_in_coda([cannone], e, mio, 0.0, 1.0, (armi.get("colpi_lontani", {}) as Dictionary).get(cannone, {}))
			else:
				var m: Mezzo = p.mezzo(e.chi)
				raffiche.sparo(e, mio, m.squadra if m != null else Mezzo.USA, _ora)
		"fase":
			radio_am.fase(p.missione, e.nome)
		"fine":
			radio_am.ferma()
			musica.chiudi_con(e.nome == &"vittoria")
			coda_radio.chiudi_missione()
		"radio":
			var chi: Mezzo = p.mezzo(e.chi)
			if chi == null or io == null or chi.squadra == io.squadra:
				coda_radio.chiama(e.nome)
		"strumento":
			if e.nome == &"radio":
				coda_radio.accendi_radio(e.forza > 0.0)
		"incendio":
			if e.forza > 0.0:
				ambiente.brucia[e.chi] = true
			else:
				ambiente.brucia.erase(e.chi)
		"motore_fermo":
			if not motori.fermi.has(e.chi):
				motori.fermi[e.chi] = true
				_metti_in_coda([&"motore_rotto_mio" if mio else &"motore_rotto"], e, mio)
		_:
			_dal_mondo(e, riga, mio)


func _amico(e: Evento, p: Partita, io: Aereo) -> bool:
	var m: Mezzo = p.mezzo(e.chi) if e.chi >= 0 else null
	if m != null:
		return m.squadra == io.squadra
	for x: Installazione in _installazioni(p):     # i cannoni di una missione non stanno fra i mezzi
		if x.pos == e.pos:
			return x.squadra == io.squadra
	return false


func _installazioni(p: Partita) -> Array:
	var tutte: Variant = p.get(&"installazioni")     # le ha la Battaglia, non ogni partita
	return (tutte as Dictionary).values() if tutte is Dictionary else []


## il colpo cade dove il nucleo conta la mitragliata (battaglia.gd, _mitragliata): in mare valgono solo i mezzi
func _su_un_bersaglio(e: Evento, p: Partita, io: Aereo) -> bool:
	for x: Installazione in _installazioni(p):
		if x.vivo and x.squadra != io.squadra and x.raffiche_per_cadere > 0 and Compiti.piano(x.pos, e.pos) <= x.raggio \
				and (e.tipo != Evento.Tipo.COLPO_MARE or x is Veicolo):
			return true
	return false


func _dal_mondo(e: Evento, riga: Dictionary, mio: bool) -> void:
	var chiavi: Array = riga.get("suoni", [])
	var per_nome: Dictionary = riga.get("per_nome", {})
	if per_nome.has(String(e.nome)):
		chiavi = per_nome[String(e.nome)]
	var su_di_me: bool = mio and riga.has("su_di_me")
	if su_di_me:
		chiavi = (riga.get("su_di_me_per_nome", {}) as Dictionary).get(String(e.nome), riga["su_di_me"])
	# l'attacco è su una nave o una base dei tuoi: un allarme suo, che si sente a ogni distanza e ha la sua pausa
	if riga.has("ai_miei") and _dei_miei(e.chi):
		chiavi = (riga.get("ai_miei_per_nome", {}) as Dictionary).get(String(e.nome), riga["ai_miei"])
	var db: float = 0.0
	var scala: float = 1.0
	# un siluro che non trova niente affonda in silenzio; uno difettoso batte sullo scafo e basta
	if e.tipo == Evento.Tipo.SCOPPIO_BOMBA and e.nome == &"mare" and e.forza <= 0.0:
		return
	if e.tipo == Evento.Tipo.SILURO_A_SEGNO and e.forza <= 0.0:
		chiavi = riga["a_vuoto"]
		riga = {}
	match e.tipo:
		Evento.Tipo.ESPLOSIONE:
			scala = clampf(e.forza, 0.4, 4.0)
			db = clampf(linear_to_db(scala) * 0.4, -3.0, 4.0)
		Evento.Tipo.TOCCO:
			db = clampf(e.forza - 3.0, -4.0, 4.0)
	_metti_in_coda(chiavi, e, su_di_me, db, scala, riga if not su_di_me else {})


func _dei_miei(id: int) -> bool:
	var p: Partita = Sessione.partita
	var m: Mezzo = p.mezzo(id) if id >= 0 else null
	return m != null and p.giocatore != null and m.squadra == p.giocatore.squadra


func _metti_in_coda(chiavi: Array, e: Evento, subito: bool, db: float = 0.0, scala: float = 1.0, riga: Dictionary = {}) -> void:
	var voce_in_coda: Dictionary = {"chiavi": chiavi, "nome": String(e.nome), "pos": e.pos, "quando": _ora, "db": db, "scala": scala, "riga": riga}
	if subito:
		_suona(voce_in_coda, false, 0.0)
	elif riga.get("subito", false):
		_suona(voce_in_coda, true, 0.0)     # un allarme si sente subito, da dove viene
	elif coda.size() < CODA_MASSIMA:
		coda.append(voce_in_coda)


func _suona(v: Dictionary, nel_mondo: bool, distanza: float) -> void:
	var riga: Dictionary = v["riga"]
	var chiavi: Array = v["chiavi"]
	if riga.has("lontano") and distanza > float(riga["da_metri"]):
		# uno schizzo lontano non è uno scoppio: per certi nomi il suono da lontano è un altro, o nessuno
		chiavi = (riga.get("lontano_per_nome", {}) as Dictionary).get(v.get("nome", ""), riga["lontano"])
	for chiave: String in chiavi:
		var s: SchedaSuono = tab.scheda(StringName(chiave))
		if s == null:
			continue
		var voce_nuova: VoceAudio = voci.avvia(s, s.db + float(v["db"]), 1.0, nel_mondo, v["pos"])
		if voce_nuova != null and nel_mondo and v["scala"] != 1.0:
			(voce_nuova.lettore as AudioStreamPlayer3D).unit_size = s.unit * float(v["scala"])
		# una conferma di colpo si fa largo: per un attimo armi e motori scendono
		var conferme: Dictionary = tab.grezza.get("conferme", {})
		if voce_nuova != null and conferme.has(chiave):
			_botta_s = maxf(_botta_s, float(conferme[chiave]))
			# la radio abbassa il mondo di 16 dB: l'abbattimento scende molto meno
			var ridato: float = float((conferme.get("radio_db", {}) as Dictionary).get(chiave, -INF)) - abbassamento
			if ridato > 0.0 and abbassamento < 0.0:
				voce_nuova.db += ridato
				voci.applica(voce_nuova)


func _senti_combattimento(e: Evento, io: Aereo, mio: bool) -> void:
	if io == null:
		return
	var vicino: bool = e.pos.distance_to(io.pos) < 800.0
	if e.tipo == Evento.Tipo.SPARO and (mio or vicino) \
			or e.tipo == Evento.Tipo.COLPO_AEREO and (mio or e.da == io.id) \
			or e.tipo == Evento.Tipo.SCOPPIO_FLAK and vicino:
		regia_musica.colpi(_ora)
	elif e.tipo == Evento.Tipo.ABBATTUTO:
		var m: Mezzo = Sessione.partita.mezzo(e.chi)
		if m != null and m.squadra != io.squadra:
			regia_musica.caduto(_ora, m.pos.distance_to(io.pos))


func fotogramma(delta: float) -> void:
	var p: Partita = Sessione.partita
	if p == null:
		return
	_saltato += delta
	_fotogrammi += 1
	if _fotogrammi % Ritmo.ogni(ogni) != 0:
		return
	delta = _saltato
	_saltato = 0.0
	_ora += delta
	var vero: float = delta / maxf(Engine.time_scale, 0.05)
	var io: Aereo = p.giocatore
	var qui: Vector3 = ascolto()
	_muovi_ascolto(qui, io, delta)
	var in_cabina: bool = scena != null and scena.regia.vista == Regia.Vista.CABINA
	# nel rallentatore i suoni scendono di tono, ma solo a metà strada
	voci.rallentatore = clampf(lerpf(1.0, Engine.time_scale, 0.5), 0.55, 1.0)
	voci.nell_abitacolo = in_cabina
	voci.ascolto = qui
	if in_cabina != BusAudio.acceso(&"Ambiente", "tettuccio"):
		BusAudio.tettuccio(in_cabina)
	voci.aggiorna(delta)
	if io != null:
		motori.proprio(io, in_cabina, delta)
		carrello.aggiorna(io, delta)
	motori.altri(p.aerei, io, qui, _vel_ascolto, 6 if tetto <= 32 else 12)
	ambiente.aggiorna(p, qui, motori.dentro)
	raffiche.aggiorna(_ora, qui, p)
	_consegna(qui)
	_segui_il_filmato()
	_chi_vola(p)
	sistema.aggiorna(p)
	coda_radio.aggiorna(vero)
	parlato.aggiorna(vero)
	_musica(p, vero)
	_abbassa(vero)


## i suoni che il fronte d'onda ha portato fin qui
func _consegna(qui: Vector3) -> void:
	var i: int = 0
	while i < coda.size():
		var v: Dictionary = coda[i]
		if _ora < float(v.get("guarda", 0.0)):     # ancora lontano dall'arrivare: nella Battaglia aperta in coda ce ne sono centinaia
			i += 1
			continue
		var d: float = qui.distance_to(v["pos"])
		var manca: float = d / velocita_suono - (_ora - float(v["quando"]))
		if manca <= 0.0:
			coda.remove_at(i)
			_suona(v, true, d)
		else:
			v["guarda"] = _ora + manca * 0.5       # chi ascolta non va tanto veloce da dimezzare il tempo che manca
			i += 1


func _musica(p: Partita, delta: float) -> void:
	radio_am.aggiorna(delta)
	musica.coperta = radio_am.copre_la_musica()
	musica.chiedi(regia_musica.scegli(_ora, p, musica.silenzio))
	musica.aggiorna(delta)


## le battute scritte in un filmato. Se chi guarda lo salta, se ne vanno con lui
func _segui_il_filmato() -> void:
	var f: Filmato = scena.regia.filmato if scena != null else null
	if f == _filmato:
		return
	if _filmato != null:
		_filmato.battuta.disconnect(_dal_filmato)
		if _filmato._totale < _filmato.durata() - 0.05:
			coda_radio.scarta_filmato()
	_filmato = f
	if f != null:
		f.battuta.connect(_dal_filmato)
		for i: int in f._detta:   # quelle già passate nel primo fotogramma, prima che ci collegassimo
			_dal_filmato(StringName(f.battute[i]["frase"]))


func _dal_filmato(frase: StringName) -> void:
	coda_radio.chiama(frase, true)


## quando parlano le Voci il mondo scende in fretta e risale piano; fra due battute attaccate resta giù, per non
## pompare; la kill cam abbassa i rumori
func _abbassa(delta: float) -> void:
	if parlato.attiva() or coda_radio.in_corso != null:
		_tiene_giu = float(tab.grezza["radio"]["abbassa_ancora_s"])
	else:
		_tiene_giu -= delta
	var radio_db: float = float(tab.grezza.get("radio_abbassa_db", -10.0)) if _tiene_giu > 0.0 else 0.0
	abbassamento = move_toward(abbassamento, radio_db, delta * (120.0 if radio_db < abbassamento else 25.0))
	var kill_db: float = float(tab.grezza.get("kill_cam_mondo_db", -9.0)) if musica.silenzio else 0.0
	_mondo_db = move_toward(_mondo_db, kill_db, delta * 30.0)
	# sotto i propri spari la musica si fa da parte in fretta e torna piano: davanti ci stanno le armi
	var spari_db: float = float(tab.grezza["musica"].get("sotto_i_miei_spari_db", 0.0)) if raffiche.sparo_io() else 0.0
	_spari_db = move_toward(_spari_db, spari_db, delta * (60.0 if spari_db < _spari_db else 6.0))
	var musica_radio: float = float(tab.grezza["musica"].get("radio_abbassa_db", -6.0)) if _tiene_giu > 0.0 else 0.0
	_musica_radio_db = move_toward(_musica_radio_db, musica_radio, delta * (60.0 if musica_radio < _musica_radio_db else 12.0))
	_musica_db = _musica_radio_db + _spari_db
	# il motore sotto le voci scende meno del mondo: il suo rombo resta (Davide, 23/12)
	# e mentre si spara si fa indietro di poco, così ogni colpo si stacca
	var motori_spari: float = float(tab.grezza.get("motori_sotto_i_miei_spari_db", 0.0)) if raffiche.sparo_io() else 0.0
	_motori_spari_db = move_toward(_motori_spari_db, motori_spari, delta * (60.0 if motori_spari < _motori_spari_db else 12.0))
	var motori_db: float = maxf(abbassamento, float(tab.grezza.get("radio_motori_db", -10.0))) + _motori_spari_db
	# giù di colpo, su in un decimo di secondo
	var botta: float = float(tab.grezza.get("conferme", {}).get("db", 0.0)) if _botta_s > 0.0 else 0.0
	_botta_s = maxf(_botta_s - delta, 0.0)
	_botta_db = botta if botta < _botta_db else move_toward(_botta_db, botta, delta * 90.0)
	BusAudio.abbassa(minf(abbassamento, _mondo_db), _musica_db, minf(motori_db, _mondo_db), _botta_db)


# ---------------------------------------------------------------- per gli altri pezzi

## un flusso alla radio, in coda con gli altri. Senza file (voce null) restano squelch e fruscio per `sec` secondi
func radio(voce_radio: AudioStream = null, sec: float = 0.0) -> void:
	coda_radio.chiama_flusso(voce_radio, sec)


## la voce asciutta, di un personaggio che è in scena
func voce(flusso: AudioStream) -> void:
	coda_radio.interrompi()
	parlato.asciutta(flusso)


func interfaccia(nome: StringName = &"clic") -> void:
	SuoniUI.suona(nome)


## la kill cam: la musica tace e i rumori si allontanano
func silenzio(si: bool) -> void:
	musica.silenzio = si


# ---------------------------------------------------------------- ascolto, origine, fine

## il punto d'ascolto in coordinate vere
func ascolto() -> Vector3:
	if camera != null and camera.is_inside_tree():
		return Mondo.in_simulazione(camera.global_position)
	var p: Partita = Sessione.partita
	return p.giocatore.pos if p != null and p.giocatore != null else Mondo.origine


## la velocità di chi ascolta, per il Doppler: quella del proprio aereo se la camera gli sta addosso
func _muovi_ascolto(qui: Vector3, io: Aereo, delta: float) -> void:
	if io != null and qui.distance_to(io.pos) < 80.0:
		_vel_ascolto = io.vel
	elif _ascolto_prima.is_finite() and delta > 0.0:
		var v: Vector3 = (qui - _ascolto_prima) / delta
		# uno stacco di camera non è un movimento
		_vel_ascolto = _vel_ascolto.lerp(v, 0.3) if v.length() < 600.0 else Vector3.ZERO
	_ascolto_prima = qui


func _origine_spostata(_salto: Vector3) -> void:
	voci.riposiziona()


func _partita_iniziata(_p: Partita) -> void:
	azzera()


## niente resta appeso fra una partita e l'altra
func azzera() -> void:
	coda.clear()
	raffiche.ferma()
	motori.ferma()
	carrello.ferma()
	ambiente.ferma()
	coda_radio.ferma()
	sistema.azzera()
	_tiene_giu = 0.0
	radio_am.azzera()
	musica.ferma()
	voci.ferma_tutto()
	regia_musica.azzera()
	_ora = 0.0
	_ascolto_prima = Vector3.INF
	_vel_ascolto = Vector3.ZERO
	abbassamento = 0.0
	_mondo_db = 0.0
	_musica_db = 0.0
	_musica_radio_db = 0.0
	_spari_db = 0.0
	_botta_s = 0.0
	_botta_db = 0.0
	BusAudio.tettuccio(false)
	BusAudio.abbassa(0.0, 0.0)


## quanti lettori stanno suonando adesso, contati sull'albero e non sui registri del direttore
func voci_attive() -> int:
	var n: int = 0
	for l: Node in find_children("*", "AudioStreamPlayer", true, false) + find_children("*", "AudioStreamPlayer3D", true, false):
		if l.get(&"playing"):
			n += 1
	return n
