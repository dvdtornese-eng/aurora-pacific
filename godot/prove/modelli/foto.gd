extends Node3D
## Le foto dei modelli: il mezzo montato con la sua vista vera (VistaAereo, VistaNave), nel mondo vero, con comandi e carrello in
## una posizione scelta. Le pose stanno in prove/modelli/pose.json. Si usa con
##   SCENA=res://prove/modelli/foto.tscn strumenti/mondo/scatta.sh --res 1440x900 --profilo=high --tipo=f6f --pose=a,b --foto=CARTELLA
## Con --gioco si fotografa la partita vera (ScenaVolo, Battaglia, camera della Regia) ai secondi scelti, giocata da PilotaFinto:
##   … --gioco --missione=op3-m1 --secondi=20,60,120 --bravura=0.6 [--seme=1] [--tocco=2] [--lingua=it] [--vista=N] [--nome=…]
##   --mappa: con la mappa e gli strumenti ingranditi, come dopo un tocco sulla mappa
##   --missione=bombardieri --tipo=b25: anche i voli liberi (Modi)
##   --posto=coda [--dal=5]: dai tanti secondi chi gioca si mette a quella postazione (col dito: lo sparo è automatico)
##   --corre=20: quanti secondi si vedono scorrere prima di ogni foto (se no 2). Il fumo di navi e fabbriche ci mette un po' a salire
##   --scala=0.67 cambia la risoluzione del 3D a volo cominciato, come fa Risoluzione quando la scheda grafica non ce la fa
##   --guarda=hangar,comando[,flak,jeep…] [--da=200 --su=60 --giro=225]  invece della camera di gioco: i bersagli a terra, le navi e gli aerei di quella
##   missione, uno per foto, da quella distanza, altezza e direzione (gradi bussola, da dove si guarda)
##   --sotto-tiro: con --guarda, chi gioca sta fermo lì da dove si guarda e la nave gli spara; --scatti=6: sei foto di fila
## Altre opzioni: --livrea=… --solo=cielo (senza mare) --attesa=N fotogrammi.

const PEZZI: Array[StringName] = [&"cielo", &"oceano", &"nuvole"]

var _opzioni: Dictionary[String, String] = {}

@onready var _camera: Camera3D = $Camera
@onready var _palco: Node3D = $Palcoscenico


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var profilo: ProfiloGrafico = load("res://profili/%s.tres" % _opzioni.get("profilo", "high")) as ProfiloGrafico
	Mondo.scorre = false
	Risoluzione.viva = false                                                 # qui i fotogrammi sono lenti perché manca la scheda grafica
	ScenaVolo.applica_profilo(get_viewport(), profilo)
	if _opzioni.has("gioco"):
		await _in_gioco(profilo)
		get_tree().quit()
		return
	var solo: PackedStringArray = _opzioni.get("solo", "").split(",", false)
	for nome: StringName in PEZZI:
		if not solo.is_empty() and not solo.has(String(nome)):
			continue
		var n: Node = (load("res://%s/%s.tscn" % [nome, nome]) as PackedScene).instantiate()
		add_child(n)
		if n.has_method(&"imposta_profilo"):
			n.call(&"imposta_profilo", profilo)
		if n.has_method(&"imposta_camera"):
			n.call(&"imposta_camera", _camera)
	var pose: Array = JSON.parse_string(FileAccess.get_file_as_string("res://prove/modelli/pose.json"))
	var scelte: PackedStringArray = _opzioni.get("pose", "").split(",", false)
	for p: Dictionary in pose:
		if scelte.is_empty() or scelte.has(p["nome"]):
			await _posa(p, profilo)
	get_tree().quit()


## la partita vera, giocata da un pilota automatico: si corre senza disegnare fino a un attimo prima di ogni foto
func _in_gioco(profilo: ProfiloGrafico) -> void:
	_camera.queue_free()
	Impostazioni.salva_su_disco = false
	Impostazioni.scrivi("grafica/profilo", String(profilo.nome))
	if _opzioni.has("lingua"):
		Impostazioni.scrivi("gioco/lingua", _opzioni["lingua"])
	if _opzioni.has("tocco"):                                              # come sul telefono: pulsanti a tocco, N pixel per punto
		HudVolo.tocco_prova = 1
		var punti: Vector2 = Vector2(DisplayServer.window_get_size()) / float(_opzioni["tocco"])
		HudVolo.punto_prova = 1.0 / minf(punti.x / 1280.0, punti.y / 720.0)
	var id: StringName = StringName(_opzioni.get("missione", ""))
	var dati: Dictionary = VoloLibero.dati({"aereo": _opzioni.get("tipo", "f6f")})
	if Modi.ha(id):                                                      # un volo libero, con l'aereo di --tipo
		dati = Modi.missione(id, {"aereo": _opzioni.get("tipo", "f6f"), "seme": int(_opzioni.get("seme", "1"))})
	elif id != &"":
		dati = Campagna.missione(id)
	var scena: ScenaVolo = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	scena.missione = dati
	add_child(scena)
	var battaglia: Battaglia = Battaglia.new()
	var chi: MandaPilota = MandaPilota.new()
	chi.battaglia = battaglia
	chi.pilota = PilotaMissione.per(StringName(dati.get("id", "")))
	chi.pilota.bravura = float(_opzioni.get("bravura", "0.6"))
	chi.pilota.preferiti.assign(Array(_opzioni.get("prima", "").split(",", false)).map(func(x: String) -> StringName: return StringName(x)))
	chi.posto = StringName(_opzioni.get("posto", ""))
	chi.dal = float(_opzioni.get("dal", "0"))
	Sessione.inizia(battaglia, dati, int(_opzioni.get("seme", "1")), chi)
	if _opzioni.has("vista"):
		scena.regia.metti_vista(int(_opzioni["vista"]) as Regia.Vista)
	if _opzioni.has("mappa"):
		(scena.pezzi[&"interfaccia"] as InterfacciaVolo).hud.ingrandisci()
	if _opzioni.has("scala"):
		await get_tree().process_frame
		Risoluzione.metti(get_viewport(), profilo, float(_opzioni["scala"]))
	for quando: String in _opzioni.get("secondi", "20").split(","):
		Sessione.set_block_signals(true)
		var costo: int = Time.get_ticks_usec()
		var passi: int = battaglia.passo_n
		while battaglia.secondi() < float(quando) - float(_opzioni.get("corre", "2")):
			Sessione.un_passo()
		costo = (Time.get_ticks_usec() - costo) / maxi(1, battaglia.passo_n - passi)
		Sessione.set_block_signals(false)
		scena._tempo_che_fa(Sessione.partita)                              # se intanto ha saltato altrove, ora e tempo sono altri
		for n: Node in scena.pezzi.values():
			scena._chiama(n, &"stacco", Sessione.partita)
		Mondo.metti_origine(battaglia.giocatore.pos)
		scena._allinea()
		for v: VistaMezzo in scena.viste.values():
			v.passo_fatto()
			v.passo_fatto()
		scena.regia.inquadra(scena.viste[battaglia.giocatore.id])
		RenderingServer.render_loop_enabled = not (_opzioni.has("guarda") or _opzioni.has("raso"))
		while battaglia.secondi() < float(quando):
			await get_tree().process_frame
		if _opzioni.has("guarda"):
			await _guarda(scena, battaglia, quando)
			continue
		if _opzioni.has("raso"):
			await _vola_raso(battaglia)
		await RenderingServer.frame_post_draw
		var via: String = _opzioni.get("foto", "user://").path_join("gioco-%s-%s.png" % [_opzioni.get("nome", profilo.nome), quando])
		get_viewport().get_texture().get_image().save_png(via)
		var conti: String = ""
		for genere: int in [Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_TYPE_CANVAS]:
			conti += " %s %d/%dk" % [["scena", "ombre", "schermo"][genere], get_viewport().get_render_info(genere, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
				get_viewport().get_render_info(genere, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000]
		print("FOTO %s · chiamate/triangoli%s · aerei %d · colpi %d · %.2f ms a passo" % [via, conti, battaglia.aerei.size(), battaglia.colpi.quanti, costo * 0.001])


## --raso=x,z,quota,velocità,rotta: chi gioca passa lì, a quei metri dalla superficie, visto dalla camera di sempre
func _vola_raso(b: Battaglia) -> void:
	var r: PackedFloat64Array = _opzioni["raso"].split_floats(",")
	var via: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, -deg_to_rad(r[4]))
	var qui := Vector3(r[0], 0.0, r[1])
	var fine: float = Mondo.tempo + 3.0
	RenderingServer.render_loop_enabled = false
	while Mondo.tempo < fine:
		var dove: Vector3 = qui + via * r[3] * (Mondo.tempo - fine)
		dove.y = maxf(b.mondo.quota_suolo(dove.x, dove.z), 0.0) + r[2]
		b.giocatore.metti(dove, via, r[3])
		if b.giocatore.modello is VoloArcade:
			(b.giocatore.modello as VoloArcade).inizia(b.giocatore)
		if fine - Mondo.tempo < 0.1:
			RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true


func _guarda(scena: ScenaVolo, b: Battaglia, quando: String) -> void:
	for strumenti: Node in scena.find_children("*", "CanvasLayer", true, false):
		(strumenti as CanvasLayer).hide()
	var ferma: Ferma = Ferma.new()
	ferma.da = Vector3.FORWARD.rotated(Vector3.UP, -deg_to_rad(float(_opzioni.get("giro", "225")))) * float(_opzioni.get("da", "200"))
	ferma.da.y = float(_opzioni.get("su", "60"))
	for id: String in _opzioni["guarda"].split(","):
		var in_marcia: Array[Mezzo] = b.altri.filter(func(m: Mezzo) -> bool: return m.vivo and m.tipo == StringName(id) and m.vel.length() > 2.0)
		var pezzi: Array[Batteria] = b.batterie.filter(func(x: Batteria) -> bool: return x.vivo and x.a_bordo == null and x.arma == StringName(id) and x.squadra != b.giocatore.squadra)
		var in_volo: Array[Aereo] = b.aerei.filter(func(x: Aereo) -> bool: return x.vivo and x != b.giocatore and x.tipo in id.split("+"))
		if not in_volo.is_empty():                         # il nome di un aereo (b17+b29: uno di questi): il primo in volo, e la camera gli sta accanto
			ferma.dove = in_volo[0].pos
		elif not pezzi.is_empty():                           # il nome di un'arma di terra: la prima postazione nemica che ce l'ha
			ferma.dove = pezzi[0].pos
		elif not in_marcia.is_empty():                     # il nome di un tipo di mezzo a terra: il primo che si muove
			ferma.dove = in_marcia[0].pos
		else:
			ferma.dove = (b.per_nave[StringName(id)] if b.per_nave.has(StringName(id)) else b.installazioni[StringName(id)]).pos
		scena.regia.proietta(ferma)
		for scatto: int in int(_opzioni.get("scatti", "1")):
			for i: int in int(_opzioni.get("attesa", "12")):
				if not in_volo.is_empty():
					ferma.dove = in_volo[0].pos
				if _opzioni.has("sotto-tiro"):            # chi gioca sta poco sotto la camera: il fuoco viene verso chi guarda
					b.giocatore.metti(ferma.dove + ferma.da * 0.98 + Vector3.DOWN * 12.0, -Vector3(ferma.da.x, ferma.da.y if _opzioni.has("picchiata") else 0.0, ferma.da.z), 110.0)      # --picchiata: scende verso ciò che si guarda
					if b.giocatore.modello is VoloArcade:
						(b.giocatore.modello as VoloArcade).inizia(b.giocatore)
				RenderingServer.render_loop_enabled = i >= int(_opzioni.get("attesa", "12")) - 4       # si disegna solo ciò che si fotografa
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var via: String = _opzioni.get("foto", "user://").path_join("%s-%s-%s%s.png" % [_opzioni.get("nome", "guarda"), id, quando, "" if scatto == 0 else "-%d" % scatto])
			get_viewport().get_texture().get_image().save_png(via)
			print("FOTO ", via)


## la camera della Regia tenuta ferma su un punto del mondo
class Ferma:
	extends Filmato
	var dove: Vector3
	var da: Vector3

	func aggiorna(_delta: float, camera: Camera3D) -> bool:
		camera.fov = 50.0
		camera.look_at_from_position(Mondo.in_scena(dove) + da, Mondo.in_scena(dove) + Vector3.UP * 5.0)
		return true


## è una sorgente da giocatore, così gli strumenti mostrano leva e pulsanti come a chi gioca davvero
class MandaPilota:
	extends ComandiGiocatore
	var battaglia: Battaglia
	var pilota: PilotaFinto = PilotaFinto.new()
	var posto: StringName = &""
	var dal: float = 0.0

	func leggi(c: ComandiVolo, _passo: int) -> void:
		if posto != &"" and battaglia.secondi() >= dal:                  # al posto chiesto: l'aereo lo porta il copilota, lo sparo è automatico
			c.azzera()
			for i: int in battaglia.postazioni.posti.size():
				if battaglia.postazioni.posti[i].nome == posto:
					c.postazione = i + 1
			c.automatico = true
			c.fuoco_automatico = true
			return
		var d: ComandiVolo = pilota.decidi(battaglia)
		c.rollio = d.rollio
		c.beccheggio = d.beccheggio
		c.imbardata = d.imbardata
		c.manetta = d.manetta
		c.flap = d.flap
		c.carrello = d.carrello
		c.ordine = d.ordine
		c.emergenza = d.emergenza
		c.freno = d.freno
		c.fuoco = d.fuoco
		c.fuoco_cannone = d.fuoco
		c.sgancio = d.sgancio
		c.freni_picchiata = d.freni_picchiata
		c.postazione = 0


func _posa(p: Dictionary, profilo: ProfiloGrafico) -> void:
	var tipo: StringName = StringName(_opzioni.get("tipo", "f6f"))
	var a: Aereo = Aereo.new()
	a.id = 1
	a.tipo = tipo
	a.livrea = StringName(_opzioni.get("livrea", ""))
	a.squadra = Mezzo.GIAPPONE if _opzioni.has("giappone") else Mezzo.USA
	a.metti(Vector3(4000.0, p.get("quota", 420.0), -3000.0), Vector3(0.35, 0.0, -1.0), p.get("vel", 110.0))
	a.assetto = a.assetto * Quaternion.from_euler(_v(p.get("assetto", [0, 0, 0])) * (PI / 180.0))
	a.giri = p.get("giri", 0.8)
	var c: Array = p.get("comandi", [0, 0, 0, 0, 0])      # rollio, beccheggio, imbardata, flap, carrello, freni in picchiata
	a.comandi.rollio = c[0]
	a.comandi.beccheggio = c[1]
	a.comandi.imbardata = c[2]
	a.comandi.flap = c[3]
	a.comandi.carrello = c[4] > 0.5
	a.comandi.freni_picchiata = c.size() > 5 and c[5] > 0.5
	Mondo.metti_origine(a.pos)
	Mondo.tempo = p.get("tempo", 30.0)
	Mondo.imposta(p.get("ora", 9.5), p.get("livello", 0.0), p.get("foschia", 0.0))
	_palco.position = -Mondo.origine
	var v: VistaAereo = VistaAereo.new()
	_palco.add_child(v)
	v.prepara(a, profilo)
	for i: int in 90:                                      # superfici e pilota arrivano dove devono
		v.disegna(1.0, 1.0 / 30.0)
	var riferimento: Transform3D = Transform3D(Basis(a.assetto) if p.get("con_aereo", true) else Basis.IDENTITY, Mondo.in_scena(a.pos))
	_camera.fov = p.get("fov", 45.0)
	_camera.look_at_from_position(riferimento * _v(p["da"]), riferimento * _v(p["guarda"]), riferimento.basis.y if p.get("con_aereo", true) else Vector3.UP)
	for i: int in int(_opzioni.get("attesa", "6")):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var via: String = _opzioni.get("foto", "user://").path_join("%s-%s-%s.png" % [tipo, p["nome"], profilo.nome])
	get_viewport().get_texture().get_image().save_png(via)
	print("FOTO ", via)
	v.queue_free()
	await get_tree().process_frame


func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])
