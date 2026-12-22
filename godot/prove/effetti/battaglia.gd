extends Node
## Foto degli effetti DENTRO la missione vera. Un pilota finto la gioca in fretta senza disegnare, per sapere quando succede la cosa
## chiesta; poi si rivede la registrazione e da lì si scattano pochi istanti in fila. È la prova che eventi veri e disegni si capiscono.
##   SCENA=res://prove/effetti/battaglia.tscn strumenti/effetti/scatta.sh --res 844x390 --profilo=mobile --missione=op3-m1 \
##       --cosa=ESPLOSIONE --foto=/tmp/b [--seme=7] [--quale=1] [--tempi=0,0.2,0.6,1.5] [--lontano=60] [--vista=gioco] [--mio]
## cosa = un tipo di Evento (SPARO, COLPO_AEREO, INCENDIO, SCHIANTO_MARE, SCOPPIO_BOMBA, SCOPPIO_FLAK…). Stampa anche quanti eventi di
## ogni tipo sono passati e, a ogni foto, le chiamate di disegno. Con --mio conta solo ciò che fa il giocatore.

const MASSIMO_PASSI: int = 60 * 420
const TEMPI: String = "0,0.15,0.5,1.2,2.5,4.5"
const PRIMA: float = 7.0                 ## secondi di volo disegnati prima della cosa: il fumo e i traccianti devono esserci già

var _opzioni: Dictionary[String, String] = {}
var _conto: Dictionary[String, int] = {}
var _trovato: Evento
var _passo_trovato: int = -1
var _dati: Dictionary = {}
var _registrata: Registrazione = Registrazione.new()
var _camera: Camera3D
var _mia: bool = true                    ## falso con --vista=gioco: si guarda dalla camera del giocatore
var _segui: int = -1


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_dati = Campagna.missione(StringName(_opzioni.get("missione", "op3-m1"))).duplicate(true)
	_gioca(int(_opzioni.get("seme", "7")))
	print("BATTAGLIA %s: %s a %.1f s · eventi fin lì: %s" % [_opzioni.get("missione", ""), "trovato" if _trovato != null else "NON TROVATO", _passo_trovato / 60.0, _conto])
	if _trovato == null:
		get_tree().quit(1)
		return
	var gioco: Principale = (load("res://avvio/principale.tscn") as PackedScene).instantiate() as Principale
	add_child(gioco)
	if gioco.scena != &"volo":
		await gioco.vai(&"volo")
	if not Sessione.rivedi(Battaglia.new(), _dati, _registrata):
		push_error("la partita registrata non si può rivedere")
		get_tree().quit(2)
		return
	Sessione.set_physics_process(false)
	Mondo.scorre = false
	var volo: ScenaVolo = gioco.attuale as ScenaVolo
	volo.regia.salta()
	volo.pezzi[&"interfaccia"].set(&"visible", _opzioni.has("strumenti"))
	var effetti: Effetti = volo.pezzi[&"effetti"] as Effetti
	while Sessione.partita.passo_n < _passo_trovato - roundi(PRIMA * 60.0):
		Sessione.un_passo()
		Mondo.tempo += 1.0 / 60.0
	effetti.svuota()
	while Sessione.partita.passo_n < _passo_trovato:
		_un_passo(volo, effetti)
	_camera = Camera3D.new()
	_camera.near = 0.3
	_camera.far = 60000.0
	_camera.fov = 60.0
	volo.add_child(_camera)
	_mia = _opzioni.get("vista", "") != "gioco"
	if _mia:
		_camera.current = true
		effetti.imposta_camera(_camera)
	var foto: Array[Image] = []
	var t: float = 0.0
	for s: String in _opzioni.get("tempi", TEMPI).split(","):
		while t < s.to_float() - 1e-6:
			_un_passo(volo, effetti)
			t += 1.0 / 60.0
		for i: int in 3:
			if _mia:
				_inquadra(volo)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im: Image = get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		foto.append(im)
		print("MISURA %.2f s: chiamate %d, triangoli %d, scoppi vivi %d, traccianti in volo %d, aerei che fumano %d" % [t,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			effetti.scoppi.vivi(), effetti.traccianti.in_volo(), effetti.aerei.quanti()])
	var via: String = "%s/%s-%s.jpg" % [_opzioni.get("foto", "/tmp"), _opzioni.get("cosa", "ESPLOSIONE").to_lower() + ("" if _mia else "-gioco"), _opzioni.get("profilo", "high")]
	print("FOTO ", via, " " if FoglioFoto.salva(foto, via, int(_opzioni.get("colonne", "3")), int(_opzioni.get("larga", "640"))) == OK else " NON SCRITTA")
	get_tree().quit()


func _un_passo(volo: ScenaVolo, effetti: Effetti) -> void:
	Mondo.tempo += 1.0 / 60.0
	Sessione.un_passo()
	if Sessione.partita.giocatore != null:
		Mondo.segui(Sessione.partita.giocatore.pos)
	for v: VistaMezzo in volo.viste.values():
		v.disegna(1.0, 1.0 / 60.0)
	volo.regia.aggiorna(1.0 / 60.0)
	effetti.fotogramma(1.0 / 60.0)


# gioca la missione senza scena e registra i comandi: dice a che passo succede la cosa chiesta
func _gioca(seme: int) -> void:
	_registrata.missione = StringName(_dati.get("id", ""))
	_registrata.seme = seme
	var b: Battaglia = Battaglia.new()
	b.seme = seme
	b.missione = _registrata.missione
	b.prepara(_dati, seme)
	var chi := PilotaFinto.new()
	var quale: int = int(_opzioni.get("quale", "1"))
	var ultimi: float = float(_opzioni.get("tempi", TEMPI).get_slice(",", _opzioni.get("tempi", TEMPI).get_slice_count(",") - 1)) + 1.0
	while b.passo_n < MASSIMO_PASSI and not b.finita and (_trovato == null or b.passo_n < _passo_trovato + roundi(ultimi * 60.0)):
		b.eventi.clear()
		var c: ComandiVolo = chi.decidi(b)
		_registrata.aggiungi(c)
		b.passo(c)
		b.passo_n += 1
		for e: Evento in b.eventi:
			if _trovato != null:
				break
			var nome: String = Evento.Tipo.find_key(e.tipo)
			_conto[nome] = _conto.get(nome, 0) + 1
			if nome == _opzioni.get("cosa", "ESPLOSIONE") and (not _opzioni.has("mio") or e.da == b.giocatore.id or e.chi == b.giocatore.id):
				quale -= 1
				if quale <= 0:
					_trovato = e
					_segui = e.chi
					_passo_trovato = b.passo_n


# di fianco e un po' sopra a dove succede; se chi lo fa vola ancora, la camera gli va dietro
func _inquadra(volo: ScenaVolo) -> void:
	var dove: Vector3 = _trovato.pos
	var verso: Vector3 = _trovato.vel
	if volo.viste.has(_segui) and volo.viste[_segui] is VistaAereo:
		dove = volo.viste[_segui].mezzo.pos
		verso = volo.viste[_segui].mezzo.vel
	verso.y = 0.0
	verso = verso.normalized() if verso.length_squared() > 1.0 else Vector3.FORWARD
	var lontano: float = float(_opzioni.get("lontano", "60"))
	var occhio: Vector3 = dove + (verso.cross(Vector3.UP) * 0.8 - verso * 0.55 + Vector3.UP * 0.22) * lontano
	occhio.y = maxf(occhio.y, 6.0)
	_camera.look_at_from_position(Mondo.in_scena(occhio), Mondo.in_scena(dove - verso * lontano * 0.15 + Vector3.UP * lontano * 0.08), Vector3.UP)
