extends Node
## Foto del modo foto, dalla pausa all'anteprima, in una partita vera:
##   SCENA=res://prove/foto/vedi.tscn strumenti/mondo/scatta.sh --renderer gl_compatibility --profilo=web --res 1266x585 --passo 30 \
##     --tocco=1.5 --foto=CARTELLA [--missione=dogfight] [--giorno=2026-12-22] [--aereo=f4u] [--seme=3] [--secondi=12] [--lingua=it] [--filtri=0,2,5]
## Con --razzi=METRI (missione libera) si parte in picchiata a tanti metri dalla loro portaerei, e i razzi partono a uno, due e tre secondi.
## Con --pulita niente strumenti: solo la scena, per le figure del menu.
## Con --ripresa gioca la missione fino in fondo e fotografa la giocata migliore, una foto ogni 4 fotogrammi (bastano 10 al secondo: --passo 10).

var _opzioni: Dictionary[String, String] = {}


class Manda:
	extends ComandiGiocatore
	var pilota: PilotaFinto
	var b: Battaglia
	var razzi: float = 0.0
	var _via: Vector3 = Vector3.ZERO

	func leggi(c: ComandiVolo, passo: int) -> void:
		if razzi > 0.0:
			var nave: Vector3 = b.luogo(StringName(ModoLibera.LORO))
			if _via == Vector3.ZERO:
				_via = Vector3(0.7, -0.3, 0.7).normalized()
				b.giocatore.metti(nave - _via * razzi, _via, 130.0)
			c.azzera()
			c.sgancio = passo >= 60 and passo % 60 < 10
			return
		var d: ComandiVolo = pilota.decidi(b)
		for p: Dictionary in d.get_property_list():
			if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				c.set(p["name"], d.get(p["name"]))


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		_opzioni[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	Impostazioni.salva_su_disco = false
	Impostazioni.scrivi("grafica/profilo", _opzioni.get("profilo", "web"))
	Impostazioni.scrivi("gioco/lingua", _opzioni.get("lingua", "it"))
	Risoluzione.viva = false
	var pixel: float = float(_opzioni.get("tocco", "1.5"))
	HudVolo.tocco_prova = 1
	var punti: Vector2 = Vector2(DisplayServer.window_get_size()) / pixel
	HudVolo.punto_prova = 1.0 / minf(punti.x / 1280.0, punti.y / 720.0)
	KitMenu.punto_finto = HudVolo.punto_prova
	var id: StringName = StringName(_opzioni.get("missione", "dogfight"))
	var scelte: Dictionary = {"aereo": _opzioni.get("aereo", "f4u"), "seme": int(_opzioni.get("seme", "3")), "carico": "si" if _opzioni.has("razzi") or _opzioni.has("carico") else "pulito"}
	if _opzioni.has("giorno"):
		scelte["giorno"] = _opzioni["giorno"]
	var dati: Dictionary = Modi.missione(id, scelte) if Modi.ha(id) else Campagna.missione(id)
	var s: ScenaVolo = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	s.missione = dati
	s.process_mode = Node.PROCESS_MODE_PAUSABLE       # questa scena gira anche in pausa, il volo no: come nel gioco
	var b: Battaglia = Battaglia.new()
	var chi: Manda = Manda.new()
	chi.b = b
	chi.pilota = PilotaMissione.per(id)
	chi.pilota.bravura = 0.8
	chi.razzi = float(_opzioni.get("razzi", "0"))
	if _opzioni.has("ripresa"):
		await _ripresa(s, b, dati, chi)
		get_tree().quit()
		return
	add_child(s)
	Sessione.inizia(b, dati, int(scelte["seme"]), chi)
	if dati.has("scuola"):
		s.add_child(SegniScuola.new(s))
	s.pezzi[&"interfaccia"].set(&"visible", not _opzioni.has("pulita"))
	for quando: String in _opzioni.get("secondi", "12").split(","):
		# si corre senza disegnare fino a un attimo prima (come prove/modelli/foto.gd)
		Sessione.set_block_signals(true)
		while b.secondi() < float(quando) - 1.0:
			Sessione.un_passo()
		Sessione.set_block_signals(false)
		for n: Node in s.pezzi.values():
			s._chiama(n, &"stacco", b)
		Mondo.metti_origine(b.giocatore.pos)
		s._allinea()
		for v: VistaMezzo in s.viste.values():
			v.passo_fatto()
			v.passo_fatto()
		s.regia.inquadra(s.viste[b.giocatore.id])
		while b.secondi() < float(quando):
			await get_tree().process_frame
		await _foto("volo-" + quando)
	if _opzioni.has("filtri") or not _opzioni.has("solo_volo"):
		await _modo_foto(s)
	get_tree().quit()


func _ripresa(s: ScenaVolo, b: Battaglia, dati: Dictionary, chi: Manda) -> void:
	var r: RipresaFinale = RipresaFinale.new()
	add_child(r)
	chi.pilota.bravura = 1.0
	Sessione.inizia(b, dati, dati["seme"] if dati.has("seme") else 1, chi)
	while not b.finita and b.secondi() < 600.0:
		Sessione.un_passo()
		r._physics_process(0.0)
	print("ESITO ", b.esito, " a ", b.secondi(), " pronta ", r.pronta())
	if r.migliore == null:
		return
	print("GIOCATA ", r.migliore.preda, " a ", r.migliore.passo / 60.0, " vale ", r.migliore.valore, " nave ", r.migliore.lunga, " da rifare ", r.migliore.passo - r.migliore.ritratto.passo_n)
	for i: int in 200:                               # quelli che servono dopo il colpo, se la missione è finita subito
		Sessione.un_passo()
	add_child(s)
	var sipario: Sipario = Sipario.new()
	add_child(sipario)
	r.mostra(s, sipario)
	var n: int = 0
	while s.regia.filmato == null:
		await get_tree().process_frame
	while s.regia.filmato != null:
		if n % 4 == 0:
			await _foto("ripresa-%03d" % n)
		n += 1
		await get_tree().process_frame


func _modo_foto(s: ScenaVolo) -> void:
	var i: InterfacciaVolo = s.pezzi[&"interfaccia"]
	i.apri_pausa()
	await _aspetta(3)
	await _foto("pausa")
	i.pausa.apri_foto()
	var f: ModoFoto = i.pausa._foto
	await _aspetta(4)
	for n: String in _opzioni.get("filtri", "0,2,5").split(","):
		f.metti_filtro(int(n))
		await _aspetta(2)
		await _foto("filtro-" + n)
	f.gira(Vector2(2.2, 0.35))
	f.avvicina(0.75)
	await _aspetta(30)
	await _foto("girata")
	await f.scatta()
	await _aspetta(20)
	await _foto("anteprima")
	if not f.foto.is_empty():
		var a: FileAccess = FileAccess.open(_opzioni.get("foto", "user://").path_join("scattata.jpg"), FileAccess.WRITE)
		a.store_buffer(f.foto)
		a.close()


func _aspetta(n: int) -> void:
	for x: int in n:
		await get_tree().process_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_opzioni.get("foto", "user://").path_join(nome + ".jpg"), 0.9)
	print("FOTO ", nome)
