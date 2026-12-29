extends Node
## Una missione giocata col telefono in mano: due pollici che toccano lo schermo vero e guardano solo ciò che c'è disegnato (mano.gd).
## Scrive un diario (che cosa si vedeva, che cosa seguiva la mano, quando non sapeva dove andare) e scatta foto. Non dice se si vince: dice
## com'è giocarla. La mira di chi ci gioca davvero sarà migliore o peggiore: contano i buchi, le attese e ciò che non si legge.
##   SCENA=res://prove/giocate/gioca.tscn SCADE=900 strumenti/mondo/scatta.sh --renderer gl_compatibility --profilo=web --res 1266x585 \
##       --passo 30 --missione=op1-m1 --tocco=1.5 --foto=CARTELLA [--secondi=1,5,20] [--ogni=20] [--bravura=0.5] [--seme=1] [--fino=300]
##       [--pretendi=segno:20,primo:60] (soglie, misure.gd: se una salta esce con 1)
##       [--filmato=SECONDO] (da lì in poi disegna sempre: con «--uscita FILE.avi» di scatta.sh si registra la partita, suono compreso; il
##       diario dice da che fotogramma tagliare)
##       [--salta] (tocca per saltare l'apertura) [--fermo] (non tocca niente) [--computer] (schermo del Mac, senza pollici) [--sottotitoli] [--lingua=it]
##       un volo libero (--missione=dogfight, libera, sopravvivenza) vuole anche [--aereo=f4u] [--carico=bombe]; atollo [--oggi=2026-12-24]
##       [--raso=METRI] [--entro=METRI] (con le bombe che rimbalzano: a che quota si sta e da quanto vicino si molla; di partenza 30 e 430)
##       [--posto=BOMB_SIGHT|TOP_GUN] (sui grandi aerei: si sta lì e l'aereo lo porta il copilota)
##       [--rapporto] (dopo la fine aspetta che compaia il rapporto e lo fotografa; senza rapporto esce con 1)

const Mano := preload("res://prove/giocate/mano.gd")
const Segni := preload("res://interfaccia/hud/segni.gd")
const Misure := preload("res://prove/giocate/misure.gd")
const Testimone := preload("res://prove/giocate/testimone.gd")
const NOTI: Array[Evento.Tipo] = [Evento.Tipo.ABBATTUTO, Evento.Tipo.OBIETTIVO, Evento.Tipo.RADIO, Evento.Tipo.FINE, Evento.Tipo.SCOPPIO_BOMBA, Evento.Tipo.SGANCIO,
	Evento.Tipo.NAVE_COLPITA, Evento.Tipo.NAVE_AFFONDA, Evento.Tipo.SILURO_IN_ACQUA, Evento.Tipo.SILURO_A_SEGNO, Evento.Tipo.RIMBALZO, Evento.Tipo.COLLISIONE, Evento.Tipo.STRUMENTO, Evento.Tipo.ORDINE]

const VUOTO_M: float = 2500.0             ## un nemico più lontano di così, chi gioca non lo vede
const LAMPO_S: float = 3.0                ## un obiettivo riuscito prima di così non l'ha giocato nessuno

var _opzioni: Dictionary[String, String] = {}
var _principale: Principale
var _mano: Mano
var _misure: Misure = Misure.new()
var _testimone: Testimone = Testimone.new()
var _da_scattare: PackedFloat32Array = []
var _scatta_ora: StringName = &""
var _occupato: bool = false
var _righe: PackedStringArray = []
var _conto: Dictionary[StringName, float] = {}   ## secondi per ogni guida
var _guida: StringName = &""
var _guida_da: float = 0.0
var _colpi: int = 0
var _presi: int = 0
var _urti: int = 0
var _scarti: PackedFloat32Array = []   ## punti fra mirino e pallino, a tiro
var _urto: float = -99.0
var _primo: Dictionary[String, float] = {}
var _al_posto: int = 0                 ## il posto di chi gioca sui grandi aerei, per scrivere quando cambia
var _tetto: float = 420.0
var _dopo: float = 0.0
var _ultima: Battaglia = null          ## la battaglia di questa partita: a missione finita la scena passa da sola alla ripresa e al rapporto
var _stato_a: float = 15.0
var _vuoto_da: float = -1.0               ## da quando non c'è nessun nemico entro VUOTO_M
var _vuoti: Array[Vector2] = []           ## (inizio, durata) dei tratti vuoti di almeno 15 s
var _aperti: Dictionary[String, float] = {}   ## obiettivi comparsi, e quando
var _lampi: PackedStringArray = []        ## quelli riusciti appena comparsi: chi gioca non li ha giocati
var _salute: PackedFloat32Array = []      ## la salute a ogni passo, per sapere quanto ci si è messo a morire
var _botte: PackedFloat32Array = []       ## quando sono arrivati i colpi
var _morto: bool = false


func _ready() -> void:
	process_priority = 1000                 # dopo HUD, regia e tutto il resto
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a: String in OS.get_cmdline_user_args():
		_opzioni[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	Impostazioni.salva_su_disco = false
	Risoluzione.viva = false
	Impostazioni.scrivi("grafica/profilo", _opzioni.get("profilo", "web"))
	Impostazioni.scrivi("gioco/lingua", _opzioni.get("lingua", "it"))
	if _opzioni.has("sottotitoli"):
		Impostazioni.scrivi("accesso/sottotitoli", true)
	if DisplayServer.get_name() == "headless":        # senza schermo la finestra non ha misura: --misura la decide
		var m: PackedStringArray = _opzioni.get("misura", "1266x585").split("x")
		get_window().size = Vector2i(m[0].to_int(), m[1].to_int())
	get_window().content_scale_size = Vector2i(1280, 720)      # per registrare, scatta.sh cambia la misura del progetto: senza questo i comandi escono più grandi del vero
	var punti: Vector2 = Vector2(get_window().size) / _opzioni.get("tocco", "1.5").to_float()
	var computer: bool = _opzioni.has("computer")
	HudVolo.tocco_prova = 0 if computer else 1
	HudVolo.punto_prova = 1.0 / minf(punti.x / 1280.0, punti.y / 720.0)
	# la tacca di un iPhone: di lato 59 punti per parte e 21 sotto, in piedi 59 sopra e 34 sotto
	HudVolo.sicura_prova.assign([0.0, 0.0, 0.0, 0.0] if computer else ([0.0, 59.0, 21.0, 59.0] if punti.x > punti.y else [59.0, 0.0, 34.0, 0.0]))
	_tetto = _opzioni.get("fino", "420").to_float()
	for s: String in _opzioni.get("secondi", "").split(",", false):
		_da_scattare.append(s.to_float())
	if _opzioni.has("ogni"):
		var ogni: float = _opzioni["ogni"].to_float()
		var t: float = ogni
		while t < _tetto:
			_da_scattare.append(t)
			t += ogni
	_da_scattare.sort()
	_principale = (load("res://avvio/principale.tscn") as PackedScene).instantiate() as Principale
	_principale.process_mode = Node.PROCESS_MODE_PAUSABLE     # come nel gioco: se no, fermata la partita per la foto, la camera continua e l'aereo esce 3 m più vicino del vero
	add_child(_principale)
	_principale.seme = _opzioni.get("seme", "1").to_int()
	_mano = Mano.new(_principale.seme)
	_mano.bravura = _opzioni.get("bravura", "0.5").to_float()
	# chi ha le bombe che rimbalzano ha sentito il briefing: quasi sull'acqua, e si molla a quattrocento metri. --raso=0 vola come viene
	var io: Dictionary = Campagna.missione(StringName(_opzioni.get("missione", "op1-m1"))).get("giocatore", {})
	var salta: bool = Ordigno.RITARDATI.has(StringName(io.get("carico", "")))
	_mano.raso = _opzioni.get("raso", "30" if salta else "0").to_float()
	_mano.entro = _opzioni.get("entro", "430" if salta else "100000").to_float()
	# dove non ci si deve posare, una nostra nave si passa alta: il rapporto si lascia sorvolandola, senza puntare il ponte fin contro l'isola
	var passi: String = JSON.stringify(Campagna.missione(StringName(_opzioni.get("missione", "op1-m1"))))
	_mano.sorvola = 0.0 if passi.contains("appontaggio") or passi.contains("a_bordo") or passi.contains("sentiero") else 70.0
	_mano.posto_voluto = _opzioni.get("posto", "").replace("_", " ")
	Sessione.evento.connect(_evento)
	Sessione.passo_fatto.connect(func() -> void: _misure.passo(Sessione.partita as Battaglia))
	await get_tree().process_frame
	if _opzioni.has("oggi"):                     # la battaglia aperta di quel giorno: --oggi=2026-12-24 è Natale, --oggi=2026-06-04 Midway
		ModoAtollo.giorno = _opzioni["oggi"]
	if _principale.scena != &"volo":
		_principale.scegli(StringName(_opzioni.get("missione", "op1-m1")), {"aereo": _opzioni.get("aereo", "f6f"), "carico": _opzioni.get("carico", "pulito"),
			"seme": _principale.seme, "difficolta": Impostazioni.leggi("gioco/difficolta")})
		await _principale.vai(&"volo")
	_disegna(false)


func _disegna(si: bool) -> void:
	RenderingServer.viewport_set_active(get_viewport().get_viewport_rid(), si)


func _t() -> float:
	var b: Battaglia = _ultima if _ultima != null else Sessione.partita as Battaglia
	return b.secondi() if b != null else -1.0


func _process(delta: float) -> void:
	if _occupato:
		return
	if _ultima != null and _ultima.finita and (Sessione.partita != _ultima or _principale.scena != &"volo"):
		_chiudi(_ultima)
		return
	var b: Battaglia = Sessione.partita as Battaglia
	if b == null or _principale.scena != &"volo":
		return
	_ultima = b
	if _opzioni.has("filmato") and _t() >= _opzioni["filmato"].to_float():
		_opzioni.erase("filmato")
		_dice("filmato", "dal fotogramma %d" % Engine.get_process_frames())
		_disegna(true)
	var volo: ScenaVolo = _principale.attuale as ScenaVolo
	var ui: InterfacciaVolo = volo.pezzi[&"interfaccia"] as InterfacciaVolo
	_mano.hud = ui.hud
	if _opzioni.has("salta") and ui.in_filmato() and _t() > 1.5 and Sessione.comandi_fermi:
		volo.regia.salta()
	if not _opzioni.has("fermo") and not _opzioni.has("computer") and not b.finita:
		_mano.muovi(delta)
	if not ui.hud.filmato and not b.finita:
		_misure.schermo(ui.hud)
	_annota(b, delta)
	if _opzioni.has("brucia") and _t() >= _opzioni["brucia"].to_float():      # per provare: a quel secondo si accende un serbatoio
		_opzioni.erase("brucia")
		var dn: Danni = b.giocatore.danni as Danni
		dn.colpi_presi += 1
		dn._accendi(b.giocatore, dn.sagoma.trova(Sagome.Parte.SERBATOIO, 1), 0.3, b._ev)
	if _t() >= _stato_a:
		_stato_a += 5.0
		var io: Aereo = b.giocatore
		_dice("stato", "quota %d m · %d km/h · ali %d° · salute %.2f · %s · nemico a %d m · ruote %.1f · %s%s" % [roundi(io.pos.y), roundi(io.tas * 3.6), roundi(rad_to_deg(io.bancata)), io.salute, _mano.guida,
			roundi(minf(99999.0, _nemico_vicino(b))), io.carrello, Secondo.Fase.keys()[b.secondo.fase], " · strada x%.1f" % b.strada.quanto if b.strada.quanto > 1.0 else ""])
		if b.infinita != null:                     # che cosa si chiede adesso, e quanto è lontano
			_dice("aperti", " · ".join(b.infinita.aperti.values().map(func(id: String) -> String: return "%s a %d m" % [id, roundi(minf(99999.0, b.infinita._lontano(b, b.infinita.episodio(id))))])))
		for a: Aereo in (b.gruppi[StringName(_opzioni["traccia"])] as GruppoMissione).membri if b.gruppi.has(StringName(_opzioni.get("traccia", ""))) else []:      # --traccia=gruppo: dov'è e che cosa fa
			_dice("traccia", "%d · quota %d m · %d km/h · a %d m da me · di mira %d · %s%s" % [a.id, roundi(a.pos.y), roundi(a.tas * 3.6), roundi(a.pos.distance_to(io.pos)), a.intento.bersaglio, a.intento.nota, "" if a.vivo else " · caduto"])
		var chi: Mezzo = b.mezzo(_mano.segue)
		if chi is Aereo and chi != io:             # chi sta seguendo la mano, e che cosa sta facendo lui: un inseguimento senza fine si capisce da qui
			var suo: GruppoMissione = b.gruppi.get(b.gruppo_di(chi.id))
			_dice("segue", "%d di %s · quota %d m · %d km/h · a %d m · %s%s" % [chi.id, suo.nome if suo != null else &"?", roundi(chi.pos.y), roundi((chi as Aereo).tas * 3.6),
				roundi(chi.pos.distance_to(io.pos)), (chi as Aereo).intento.nota, " · via" if suo != null and (suo.via or suo.finito.has(chi.id)) else ""])
	if b.finita:
		if _dopo == 0.0:
			_scatta_ora = &"fine"
			_mano.lascia()
		_dopo += delta
	if not _da_scattare.is_empty() and _t() >= _da_scattare[0]:
		_da_scattare.remove_at(0)
		_scatta(&"")
	elif _scatta_ora != &"":
		_scatta(_scatta_ora)
		_scatta_ora = &""
	if _dopo > 2.0 or _t() > _tetto:
		_chiudi(b)


func _annota(b: Battaglia, delta: float) -> void:
	for riga: String in _testimone.guarda(b) if b.infinita != null else PackedStringArray():
		_dice("SCOPERTA", riga)
	var g: StringName = _mano.guida
	_conto[g] = _conto.get(g, 0.0) + delta
	if g != _guida:
		if _t() - _guida_da > 1.0 or g == &"niente":
			_dice("guarda", "%s (era %s da %.1f s) · id %d a %d m" % [g, _guida, _t() - _guida_da, _mano.segue, roundi(_mano.distanza)])
		_guida = g
		_guida_da = _t()
	if b.storia.esito == &"":              # a battaglia decisa si può anche solo guardare il mare
		_misure.guida(&"a terra" if b.secondo.fase in [Secondo.Fase.A_TERRA, Secondo.Fase.CORSA] else g, _t())      # al rifornimento non c'è niente da seguire
	_guarda_vuoto(b, g == &"filmato")
	if b.postazioni.attivo != _al_posto:
		_al_posto = b.postazioni.attivo
		var p: Postazioni.Posto = b.postazioni.posto()
		_dice("POSTO", "%s · quota %d m · %d km/h" % [p.nome if p != null else &"pilota", roundi(b.giocatore.pos.y), roundi(b.giocatore.tas * 3.6)])
	_guarda_morte(b)
	if g in [&"anticipo", &"riquadro"]:
		_prima("bersaglio a tiro d'occhio")
	if g == &"anticipo" and _mano.distanza > 0.0 and _mano.distanza < 550.0:
		_scarti.append(_mano.errore)
	if _mano.errore >= 0.0 and _mano.errore < 26.0 and _mano.distanza > 0.0 and _mano.distanza < 550.0:
		_prima("si spara")


## quanto a lungo si vola senza avere niente vicino: né un nemico da combattere né uno da temere
func _guarda_vuoto(b: Battaglia, filmato: bool) -> void:
	var vicino: float = _nemico_vicino(b)
	if vicino > VUOTO_M and not filmato and not b.finita:
		if _vuoto_da < 0.0:
			_vuoto_da = _t()
	elif _vuoto_da >= 0.0:
		if _t() - _vuoto_da >= 15.0:
			_vuoti.append(Vector2(_vuoto_da, _t() - _vuoto_da))
			_dice("VUOTO", "%.0f s senza nemici entro %d m" % [_t() - _vuoto_da, roundi(VUOTO_M)])
		_vuoto_da = -1.0


## morire si può, ma ci si deve accorgere che sta succedendo: da quanto si era sotto tiro, com'era l'aereo prima, che cosa ha ceduto
func _guarda_morte(b: Battaglia) -> void:
	_salute.append(b.giocatore.salute)
	if _morto or b.giocatore.vivo and b.giocatore.salute > 0.0:
		return
	_morto = true
	var prima: PackedStringArray = []
	for s: int in [2, 4, 6, 10]:
		prima.append("%.2f" % _salute[maxi(0, _salute.size() - 1 - s * Engine.physics_ticks_per_second / 2)])
	var raffica: float = _t()                  # l'inizio dell'ultimo attacco: i colpi separati da meno di 5 s
	var colpi: int = 0
	for i: int in range(_botte.size() - 1, -1, -1):
		if raffica - _botte[i] > 5.0:
			break
		raffica = _botte[i]
		colpi += 1
	var dn: Danni = b.giocatore.danni as Danni
	var perse: PackedStringArray = []
	for i: int in dn.sagoma.quante:
		if dn.integ[i] <= 0.0:
			perse.append(Sagome.NOMI_PARTI[dn.sagoma.parte[i]])
	_dice("MORTE", "%s · salute 2, 4, 6, 10 s prima: %s · sotto tiro da %.1f s con %d colpi · pilota %.2f · fuoco %.2f · benzina %.2f · calore %.2f · perse: %s · da %s" % [
		Danni.Stato.keys()[dn.stato], " ".join(prima), _t() - raffica, colpi, dn.salute_pilota, dn.fuoco, dn.carburante, dn.calore_massimo(), ", ".join(perse), String(b.gruppo_di(dn.ultimo_attaccante))])


func _nemico_vicino(b: Battaglia) -> float:
	var d: float = INF
	for a: Aereo in b.aerei:
		if a.vivo and a.squadra != b.giocatore.squadra:
			d = minf(d, a.pos.distance_to(b.giocatore.pos))
	for n: Nave in b.navi:
		if n.vivo and n.squadra != b.giocatore.squadra:
			d = minf(d, n.pos.distance_to(b.giocatore.pos))
	return d


func _prima(che: String) -> void:
	if not _primo.has(che):
		_primo[che] = _t()
		_dice("PRIMA", che)
		if _opzioni.has("momenti"):
			_scatta_ora = StringName("prima-" + che.get_slice(" ", 0))


func _dice(che: String, cosa: String) -> void:
	var r: String = "%6.1f  %-9s %s" % [_t(), che, cosa]
	_righe.append(r)
	print(r)


func _evento(e: Evento) -> void:
	var b: Battaglia = Sessione.partita as Battaglia
	var io: int = b.giocatore.id
	_misure.evento(e, b)
	if e.tipo in [Evento.Tipo.COLPO_AEREO, Evento.Tipo.COLPO_NAVE]:
		if e.da == io:
			_colpi += 1
			_prima("primo colpo a segno")
		elif e.chi == io:
			_presi += 1
			_botte.append(_t())
			_prima("mi colpiscono")
	if not e.tipo in NOTI:
		return
	var nome: String = String(e.nome)
	match e.tipo:
		Evento.Tipo.RADIO:
			_dice("radio", "%s: «%s»" % [nome, TestiMissione.testo(nome) if nome.contains(".") else nome])
		Evento.Tipo.OBIETTIVO:
			if e.forza == 0.0:
				_aperti[nome] = _t()
			elif e.forza > 0.0 and _t() - _aperti.get(nome, -99.0) < LAMPO_S:
				_lampi.append(nome.get_slice(".", 2))
			_dice("OBIETTIVO", "%s %s: %s" % [nome, "nuovo" if e.forza == 0.0 else ("riuscito" if e.forza > 0.0 else "FALLITO"), TestiMissione.testo(nome) if nome.contains(".") else ""])
		Evento.Tipo.ABBATTUTO:
			var mio: bool = e.da == io
			if mio:
				_prima("primo abbattimento")
			_dice("ABBATTUTO", "%s da %s" % ["IO" if e.chi == io else String(b.gruppo_di(e.chi)), "ME" if mio else String(b.gruppo_di(e.da))])
		Evento.Tipo.COLLISIONE:
			_urti += 1
			if _t() - _urto > 5.0:             # dopo un urto il nucleo può ripeterlo a ogni passo: qui basta il primo
				_dice("COLLISIONE", "%s con %s" % ["IO" if e.chi == io else String(b.gruppo_di(e.chi)), "ME" if e.da == io else String(b.gruppo_di(e.da))])
			_urto = _t()
		_:
			if e.tipo != Evento.Tipo.SCOPPIO_BOMBA or e.da == io:
				_dice(Evento.Tipo.keys()[e.tipo], "%s chi %s da %s %.2f" % [nome, "IO" if e.chi == io else String(b.gruppo_di(e.chi)), "ME" if e.da == io else String(b.gruppo_di(e.da)), e.forza])


## accende il disegno per tre fotogrammi, scatta e torna a correre
## la partita si chiude col rapporto: si aspetta che compaia davvero (al più 40 s di gioco), si fotografa
func _al_rapporto() -> bool:
	_mano.lascia()
	get_tree().paused = false
	_disegna(true)
	for i: int in 1200:
		if _principale.scena == &"debriefing":
			break
		await get_tree().process_frame
	if _principale.scena != &"debriefing":
		return false
	for i: int in 45:
		await get_tree().process_frame
	_dice("RAPPORTO", "compare")
	_occupato = false
	await _scatta(&"rapporto")
	_occupato = true
	return true


func _scatta(perche: StringName) -> void:
	if not _opzioni.has("foto") or DisplayServer.get_name() == "headless":
		return
	_occupato = true
	get_tree().paused = true                # il tempo della partita non passa mentre si disegna
	_disegna(true)
	for i: int in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var via: String = _opzioni["foto"].path_join("%s-%05.1f%s.jpg" % [_opzioni.get("nome", _opzioni.get("missione", "volo")), _t(), "-" + perche if perche != &"" else ""])
	get_viewport().get_texture().get_image().save_jpg(via, 0.86)
	_dice("FOTO", "%s · disegni %d · triangoli %dk" % [via.get_file(), get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000])
	_disegna(false)
	get_tree().paused = false
	_occupato = false


func _chiudi(b: Battaglia) -> void:
	_occupato = true
	var r: Dictionary = b.resoconto()
	_dice("FINE", "esito %s · salute %.2f · abbattuti %d · colpi a segno %d · presi %d" % [b.storia.esito, b.giocatore.salute, r.get("abbattuti", 0), _colpi, _presi])
	var tot: float = 0.0
	for g: StringName in _conto:
		tot += _conto[g]
	var parti: PackedStringArray = []
	for g: StringName in _conto:
		parti.append("%s %d%%" % [g, roundi(_conto[g] / tot * 100.0)])
	_dice("TEMPO", " · ".join(parti))
	_dice("PRIMI", str(_primo))
	if _vuoto_da >= 0.0 and _t() - _vuoto_da >= 15.0:      # quello in cui si era ancora
		_vuoti.append(Vector2(_vuoto_da, _t() - _vuoto_da))
	_misure.vuoto = _vuoti.reduce(func(m: float, v: Vector2) -> float: return maxf(m, v.y), 0.0)
	_dice("VUOTI", "%s · il più lungo %.0f s" % [str(_vuoti), _misure.vuoto])
	_dice("LAMPI", " ".join(_lampi))
	if not _scarti.is_empty():
		_scarti.sort()
		_dice("MANO", "col bersaglio a tiro %d s · scarto dal pallino: metà del tempo sotto %d punti, un quarto sotto %d" % [roundi(_scarti.size() / 30.0), _scarti[_scarti.size() / 2], _scarti[_scarti.size() / 4]])
	_dice("URTI", str(_urti))
	var detto: Dictionary[String, String] = _misure.racconta()
	for che: String in detto:
		_dice(che, detto[che])
	var male: PackedStringArray = _misure.mancate(_opzioni.get("pretendi", ""), _t())
	for r2: String in male:
		_dice("SOGLIA", r2)
	if _opzioni.has("rapporto") and not await _al_rapporto():
		male.append("il rapporto non compare")
		_dice("SOGLIA", male[-1])
	if _opzioni.has("foto"):
		var f: FileAccess = FileAccess.open(_opzioni["foto"].path_join("%s-diario.txt" % _opzioni.get("nome", _opzioni.get("missione", "volo"))), FileAccess.WRITE)
		f.store_string("\n".join(_righe) + "\n")
		f.close()
	get_tree().quit(0 if male.is_empty() else 1)
