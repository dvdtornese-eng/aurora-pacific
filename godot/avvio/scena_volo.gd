class_name ScenaVolo
extends Node3D
## Il volo: mette insieme mondo, mezzi, camera, effetti, audio e interfaccia attorno alla partita di Sessione.
## Ordine di un fotogramma, qui e in nessun altro posto: origine -> mezzi -> regia -> mondo (che segue la camera).
##
## Ogni pezzo è una cartella con una scena dello stesso nome e può offrire questi agganci (si chiamano solo se ci sono):
##   imposta_profilo(p: ProfiloGrafico)   imposta_camera(c: Camera3D)   imposta_scena(s: ScenaVolo)
##   evento(e: Evento)                    ogni evento della simulazione, in ordine
##   fotogramma(delta: float)             dopo mezzi e regia
##   stacco(p: Partita)                   il giocatore è saltato altrove (azione «salto»): via ciò che è rimasto in aria dell'altro posto

const PEZZI_MONDO: Array[StringName] = [&"cielo", &"isole", &"oceano", &"nuvole"]
const NERO_DEL_SALTO: float = 2.6       ## s: il tempo di leggere dove e quando, e di rifare cielo e nuvole senza che si veda
const PEZZI_ALTRI: Array[StringName] = [&"effetti", &"audio", &"interfaccia", &"personaggi"]

var profilo: ProfiloGrafico
var missione: Dictionary = {}        ## i dati della missione, da mettere prima di aggiungere la scena all'albero
var viste: Dictionary[int, VistaMezzo] = {}
var _rinnovi: int = 0
var pezzi: Dictionary[StringName, Node] = {}

var _scorreva: bool = true           ## se il mondo andava da solo prima della partita
var _prima: int = 0                  ## us: l'ultimo fotogramma, per sapere se il dispositivo regge (Ritmo.senti)
var _nero: Sipario = null            ## il sipario dei tagli dentro una missione: nasce quando serve

@onready var palcoscenico: Node3D = $Palcoscenico   ## tutto ciò che ha coordinate della simulazione
@onready var regia: Regia = $Regia


func _ready() -> void:
	profilo = Impostazioni.profilo_grafico()
	regia.viste = viste
	applica_profilo(get_viewport(), profilo)
	get_viewport().positional_shadow_atlas_size = 0
	add_child(Risoluzione.new(profilo))
	AmbienteMissione.applica(missione)
	for nome: StringName in PEZZI_MONDO + PEZZI_ALTRI:
		_monta(nome)
	Mondo.origine_spostata.connect(_origine_spostata)
	palcoscenico.position = -Mondo.origine
	Sessione.partita_iniziata.connect(_partita_iniziata)
	Sessione.passo_fatto.connect(_passo_fatto)
	Sessione.evento.connect(_evento)
	Sessione.partita_chiusa.connect(_svuota)
	if Sessione.partita != null:
		_partita_iniziata(Sessione.partita)


## una scena tolta non deve più ascoltare la partita nuova, anche se Godot la cancella solo a fine fotogramma
func _exit_tree() -> void:
	Mondo.origine_spostata.disconnect(_origine_spostata)
	Sessione.partita_iniziata.disconnect(_partita_iniziata)
	Sessione.passo_fatto.disconnect(_passo_fatto)
	Sessione.evento.disconnect(_evento)
	Sessione.partita_chiusa.disconnect(_svuota)
	Mondo.scorre = Mondo.scorre or _scorreva
	get_viewport().positional_shadow_atlas_size = ombre_dei_fari()


## In volo nessuna luce tranne il sole fa ombra: la tela delle ombre dei fari (32 MB sul Mac) serve solo nell'hangar e sul palco, e a terra
## torna com'è scritta nel progetto.
static func ombre_dei_fari() -> int:
	return ProjectSettings.get_setting_with_override(&"rendering/lights_and_shadows/positional_shadow/atlas_size")


func _origine_spostata(_salto: Vector3) -> void:
	palcoscenico.position = -Mondo.origine


static func applica_profilo(vp: Viewport, p: ProfiloGrafico) -> void:
	vp.mesh_lod_threshold = p.mezzi_errore_px
	# senza scheda grafica (foto nel cloud) il 2x non esiste e si spegne da solo: lì si usa il 4x, sui dispositivi veri non cambia niente
	# (4 = RenderingDevice.DEVICE_TYPE_CPU: scritto col numero perché nel browser quella classe non esiste e lo script non si compila)
	var doppio: Viewport.MSAA = Viewport.MSAA_4X if RenderingServer.get_video_adapter_type() == 4 else Viewport.MSAA_2X
	vp.msaa_3d = doppio if p.antialias == 2 else Viewport.MSAA_4X if p.antialias == 4 else Viewport.MSAA_DISABLED
	vp.anisotropic_filtering_level = p.anisotropia as Viewport.AnisotropicFiltering
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if p.antialias == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	Risoluzione.metti(vp, p, Risoluzione.tetto(p, vp.get_visible_rect().size if vp is not Window else (vp as Window).size))


func _monta(nome: StringName) -> void:
	var via: String = "res://%s/%s.tscn" % [nome, nome]
	if not ResourceLoader.exists(via):
		return
	var mappa: String = AmbienteMissione.mappa(missione)
	if nome == &"isole" and mappa == "":
		Mondo.mare_aperto()
		return
	var n: Node = (load(via) as PackedScene).instantiate()
	if nome == &"isole":
		n.call(&"imposta_mappa", mappa)
		n.call(&"imposta_contorno", AmbienteMissione.contorno(missione))
	add_child(n)
	pezzi[nome] = n
	_chiama(n, &"imposta_profilo", AmbienteMissione.per_le_piante(missione, profilo) if nome == &"isole" else profilo)
	_chiama(n, &"imposta_camera", regia.camera)
	_chiama(n, &"imposta_scena", self)


func _chiama(n: Node, metodo: StringName, valore: Variant) -> void:
	if n.has_method(metodo):
		n.call(metodo, valore)


func _partita_iniziata(p: Partita) -> void:
	_svuota()
	Ritmo.metti(Ritmo.per(p))
	p.fatica = Ritmo.formazioni_ridotte()
	_scorreva = Mondo.scorre
	Mondo.scorre = false
	_tempo_che_fa(p)
	_orologio(p, 0.0)
	if p.giocatore != null:
		Mondo.metti_origine(p.giocatore.pos)
	var isole := pezzi.get(&"isole") as Isole
	if isole != null:
		isole.lascia_liberi(ingombri(p))
	_allinea()
	if not Pacchetti.dopo.is_empty() and not has_node(^"Rifornimento"):     # chi è partito con la sagoma si completa volando
		var r: Rifornimento = Rifornimento.new(viste)
		r.name = "Rifornimento"
		add_child(r)
	if p.giocatore != null:
		regia.inquadra(viste[p.giocatore.id])
		Nitido.metti(viste[p.giocatore.id], Nitido.quanto(missione, profilo))   # l'aereo visto da dietro: per ora solo nella Battaglia aperta


## dove a terra la missione posa qualcosa (bersagli, contraerea): lì non crescono alberi. Cerchi (x, z, raggio)
static func ingombri(p: Partita) -> Array[Vector3]:
	var cerchi: Array[Vector3] = []
	# senza nominare Battaglia e le sue classi: questo script lo legge già la partenza, e si porterebbe dietro tutta la battaglia
	var installazioni: Variant = p.get("installazioni")
	if installazioni == null:
		return cerchi
	for x: Variant in (installazioni as Dictionary).values():
		cerchi.append(Vector3(x.pos.x, x.pos.z, x.raggio * 0.8 + 6.0))
	for x: Variant in p.get("batterie"):
		if x.a_bordo == null:
			cerchi.append(Vector3(x.pos.x, x.pos.z, 14.0))
	return cerchi


## l'ora del mondo è quella della partita: i mezzi si disegnano fra il penultimo e l'ultimo passo, e così anche il resto
func _orologio(p: Partita, fra_i_passi: float) -> void:
	Mondo.segna(maxf(p.passo_n - 1.0 + fra_i_passi, 0.0) * Partita.DT)


func _svuota() -> void:
	Ritmo.metti(0)
	Mondo.scorre = Mondo.scorre or _scorreva
	regia.soggetto = null
	for v: VistaMezzo in viste.values():
		v.queue_free()
	viste.clear()


## una vista per ogni mezzo della partita: nasce quando il mezzo compare, sparisce quando la simulazione lo toglie
func _allinea() -> void:
	var p: Partita = Sessione.partita
	var presenti: Dictionary[int, bool] = {}
	for m: Mezzo in _tutti(p):
		presenti[m.id] = true
		if not viste.has(m.id):
			var v: VistaMezzo = _vista_per(m)
			palcoscenico.add_child(v)
			v.prepara(m, profilo, AssiNemici.scritte(p, m.id))
			viste[m.id] = v
			if m is Ordigno:
				_parte_da_dove_era(m as Ordigno, v as VistaOrdigno)
	for id: int in viste.keys():
		if not presenti.has(id):
			viste[id].queue_free()
			viste.erase(id)


## una bomba dell'ala comincia a cadere dall'ala
func _parte_da_dove_era(o: Ordigno, v: VistaOrdigno) -> void:
	var da: VistaAereo = viste.get(o.padrone) as VistaAereo
	if da == null:
		return
	var posto: Vector3 = da.lascia()
	if posto.is_finite():
		v.si_stacca_da(posto - da.mezzo.assetto.inverse() * (o.pos - da.mezzo.pos))


static func _vista_per(m: Mezzo) -> VistaMezzo:
	if m is Aereo:
		return VistaAereo.new()
	if m is Nave:
		return VistaNave.new()
	if m is Ordigno:
		return VistaOrdigno.new()
	# carri e jeep degli agenti non hanno una scena loro. Qui non si nomina Veicolo: si porterebbe dietro la battaglia prima della barra
	if VistaParcheggio.ha(m.tipo):
		return VistaParcheggio.new()
	return VistaVeicolo.new() if m.tipo in TipiAgenti.LEGGERI else VistaTerra.new()


static func _tutti(p: Partita) -> Array[Mezzo]:
	var t: Array[Mezzo] = []
	t.append_array(p.aerei)
	t.append_array(p.navi)
	t.append_array(p.altri)
	return t


func _passo_fatto() -> void:
	var p: Partita = Sessione.partita
	# uno che esce e uno che entra nello stesso passo lasciano il conto uguale: c'è anche il numero dei rinnovi
	if viste.size() != p.aerei.size() + p.navi.size() + p.altri.size() or _rinnovi != p.rinnovi:
		_rinnovi = p.rinnovi
		_allinea()
	for v: VistaMezzo in viste.values():
		v.passo_fatto()


## ora, tempo e sole della partita: dopo un salto, o riprendendo da un punto dopo il salto, non sono più quelli della partenza
func _tempo_che_fa(p: Partita) -> void:
	if not p.ambiente.is_empty():
		AmbienteMissione.applica({"ambiente": p.ambiente})


## Il taglio dentro una missione: nero con la scritta che dice dove e quando, poi si riapre dall'altra parte. La simulazione non si ferma:
## annuncia il salto, lo fa quando qui è già buio, e fino alla riapertura l'aereo vola dritto da solo.
func _taglio(e: Evento) -> void:
	if _nero == null:
		_nero = Sipario.new()
		_nero.layer = 90                      # sopra strumenti e comandi, sotto il sipario fra una schermata e l'altra
		_nero.lascia_passare = true           # il pollice appoggiato nel buio è già sullo stick quando si riapre
		add_child(_nero)
	var ponte: bool = e.nome == &"ponte"  # solo rimesso in cima al ponte: un velo breve, senza scritta, e i comandi restano in mano
	if e.forza < 0.5:
		regia.salta()
		if not ponte:
			Sessione.comandi_fermi = true
		_nero.chiudi("" if ponte else TestiMissione.testo(e.nome))
		return
	var p: Partita = Sessione.partita
	regia.salta()
	if ponte:
		_nero.copri()
		viste[p.giocatore.id].stacca()    # disegnato lassù, non a metà strada; la camera riparte già al suo posto
		regia.inquadra(viste[p.giocatore.id])
		_nero.apri()
		return
	Sessione.comandi_fermi = true
	_nero.copri()
	_tempo_che_fa(p)
	Mondo.metti_origine(p.giocatore.pos)
	for v: VistaMezzo in viste.values():
		v.stacca()
	regia.inquadra(viste[p.giocatore.id])
	for n: Node in pezzi.values():
		_chiama(n, &"stacco", p)
	await get_tree().create_timer(NERO_DEL_SALTO, false).timeout
	if not is_inside_tree() or Sessione.partita != p:      # intanto si è usciti: i comandi li ha già ridati Sessione
		return
	Sessione.comandi_fermi = false
	_nero.apri()


## la partita è andata avanti senza che la scena lo sapesse (la corsa al buio di una ripresa): tutto al suo posto, niente scie da là a qua
func riallinea() -> void:
	var p: Partita = Sessione.partita
	Mondo.metti_origine(p.giocatore.pos)
	_allinea()
	for v: VistaMezzo in viste.values():
		v.passo_fatto()
		v.stacca()
	regia.inquadra(viste[p.giocatore.id])
	for n: Node in pezzi.values():
		_chiama(n, &"stacco", p)


func _evento(e: Evento) -> void:
	if e.tipo == Evento.Tipo.RADIO and Sessione.in_ripresa():
		return                                 # l'ha già sentita
	regia.evento(e)
	if e.tipo == Evento.Tipo.SALTO:
		_taglio(e)
	for n: Node in pezzi.values():
		_chiama(n, &"evento", e)


func _process(delta: float) -> void:
	var p: Partita = Sessione.partita
	var ora: int = Time.get_ticks_usec()
	Ritmo.senti((ora - _prima) / 1000.0)
	_prima = ora
	if p != null:
		p.fatica = Ritmo.formazioni_ridotte()
		if p.giocatore != null:
			Mondo.segui(p.giocatore.pos)
		var f: float = clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
		_orologio(p, f)
		for v: VistaMezzo in viste.values():
			v.disegna(f, delta)
		regia.aggiorna(delta)
		_ingrandisci_i_lontani(p)
		if Engine.get_process_frames() % Ritmo.ogni(Quadro.OGNI) == 0:
			Quadro.scegli(viste.values(), p.giocatore, regia.camera)
	for n: Node in pezzi.values():
		_chiama(n, &"fotogramma", delta)


## gli aerei lontani, a camera ferma al suo posto, si disegnano un po' più grandi (`VistaAereo.da_lontano`)
func _ingrandisci_i_lontani(p: Partita) -> void:
	var occhio: Vector3 = regia.camera.global_position
	var altri: Array[VistaAereo] = []
	for v: VistaMezzo in viste.values():
		if v is VistaAereo and v.mezzo != p.giocatore:
			(v as VistaAereo).da_lontano(occhio.distance_to(v.global_position))
			altri.append(v as VistaAereo)
	VistaAereo.scegli_interi(altri, occhio)
