extends Node
## Le foto del percorso (menu, briefing, debriefing, hangar) nei cinque formati, con l'area sicura dell'iPhone.
##   godot --path godot res://prove/interfaccia/foto_percorso.tscn -- [--formati=390x844,844x390] [--cartella=/tmp/foto-percorso]
## La carriera è usa e getta (user://foto_carriera): i salvataggi veri non si toccano.

## formato -> pixel per punto nella foto
const SCALE: Dictionary = {"375x667": 2.0, "667x375": 2.0, "390x844": 2.0, "844x390": 2.0, "820x1180": 1.0, "1180x820": 1.0, "1440x900": 1.0, "899x925": 1.0, "960x925": 1.0}

var _cartella: String = "/tmp/foto-percorso"
var _solo_modi: bool = false     ## --solo=modi: soltanto le schermate dei voli liberi


func _ready() -> void:
	var formati: PackedStringArray = PackedStringArray(SCALE.keys())
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--formati="):
			formati = a.get_slice("=", 1).split(",")
		elif a.begins_with("--cartella="):
			_cartella = a.get_slice("=", 1)
		elif a == "--solo=modi":
			_solo_modi = true
	DirAccess.make_dir_recursive_absolute(_cartella)
	Impostazioni.salva_su_disco = false
	preload("res://prove/interfaccia/comune_conto.gd").svuota("user://foto_carriera")
	Archivio.apri(ServizioLocale.new("user://foto_carriera"))
	for f: String in formati:
		await _formato(f)
	get_tree().quit()


func _formato(f: String) -> void:
	var k: float = SCALE[f]
	var v: SubViewport = SubViewport.new()
	v.size = Vector2i(Vector2(f.get_slice("x", 0).to_int(), f.get_slice("x", 1).to_int()) * k)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED   # si disegna solo lo scatto: senza GPU la voce non resta indietro
	add_child(v)
	KitMenu.punto_finto = k
	KitMenu.sicura_finta = AiutoMenu.FORMATI[f]
	var telefono: bool = k == 2.0

	_lingua("it")
	await _modi(v, f)
	if _solo_modi:
		v.queue_free()
		return
	var m: Node = await _apri(v, "menu", 2.5)
	await _scatta(v, f, "1-menu")
	(m as MenuPrincipale).apri_voce(&"campagna")
	await _scatta(v, f, "2-missioni", 0.6)
	_chiudi(m)

	var b: SchermataBriefing = await _apri(v, "briefing", 0.1, &"op3-m1") as SchermataBriefing
	await _scatta(v, f, "3-briefing-parla", 3.0)
	if telefono:
		b.mostra_scheda(&"ordini")
		await _scatta(v, f, "3-briefing-ordini", 0.4)
		b.mostra_scheda(&"testo")
	_chiudi(b)
	_lingua("de")
	b = await _apri(v, "briefing", 0.1, &"op3-m1") as SchermataBriefing
	b.salta()
	await _scatta(v, f, "3-briefing-testo-de", 1.5)
	_chiudi(b)
	_lingua("it")
	b = await _apri(v, "briefing", 0.1, &"op3-m3") as SchermataBriefing
	await _scatta(v, f, "3-briefing-muto", 1.5)
	_chiudi(b)

	var d: SchermataDebriefing = await _debriefing(v, &"vittoria", &"op3-m1")
	await _scatta(v, f, "5-vittoria-parla", 3.0)
	_chiudi(d)
	_lingua("de")
	d = await _debriefing(v, &"vittoria", &"op3-m1")
	d.salta()
	await _scatta(v, f, "5-vittoria-testo-de", 2.5)
	_chiudi(d)
	_lingua("it")
	d = await _debriefing(v, &"sconfitta", &"op3-m2")
	await _scatta(v, f, "6-sconfitta", 2.5)
	_chiudi(d)
	if f == "390x844":
		_lingua("ja")
		b = await _apri(v, "briefing", 0.1, &"op3-m1") as SchermataBriefing
		await _scatta(v, f, "3-briefing-ja", 3.0)
		_chiudi(b)
		d = await _debriefing(v, &"vittoria", &"op3-m2")
		await _scatta(v, f, "5-vittoria-ja", 2.5)
		_chiudi(d)
		_lingua("it")

	m = await _apri(v, "menu", 2.0)
	await _scatta(v, f, "7-menu-con-stelle")
	(m as MenuPrincipale).apri_voce(&"pilota")
	await _scatta(v, f, "8-pilota", 0.6)
	((m as MenuPrincipale).sopra.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer).scroll_vertical = int(230.0 * k)
	await _scatta(v, f, "8-pilota-squadriglia", 0.3)
	(m as MenuPrincipale).chiudi_sopra()
	var conto: ServizioConto = Archivio.conto()
	Archivio.apri(preload("res://prove/interfaccia/conto_finto.gd").new())
	(Archivio.conto() as Object).set(&"in_classifica", {"codice": 200, "mio": 9150, "righe": [{"nome": "Pilota di prova", "punti": 21400}, {"nome": "Altro pilota", "punti": 9150},
		{"nome": "Terzo", "punti": 8800}, {"nome": "Quarto", "punti": 7000}, {"nome": "Quinto", "punti": 6400}]})
	(m as MenuPrincipale).apri_voce(&"classifica")
	await _scatta(v, f, "8-classifica", 0.6)
	Archivio.apri(conto)
	_chiudi(m)
	var h: Node = await _apri(v, "hangar", 2.5)
	await _scatta(v, f, "9-hangar")
	_chiudi(h)
	v.queue_free()


## la scelta del volo, la prima schermata con un volo libero, e come finisce una sopravvivenza
func _modi(v: SubViewport, f: String) -> void:
	var m: MenuPrincipale = await _apri(v, "menu", 2.5) as MenuPrincipale
	m.apri_voce(&"volo")
	await _scatta(v, f, "0-voli", 0.6)
	m._scegli_volo(&"sopravvivenza")
	await _scatta(v, f, "0-menu-sopravvivenza", 0.6)
	m._scegli_volo(&"atollo")
	await _scatta(v, f, "0-menu-atollo", 0.6)
	_chiudi(m)
	SceltaVolo.scegli(&"campagna")
	for id: StringName in [&"atollo", &"sopravvivenza", &"dogfight"]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Modi.missione(id, {"aereo": "f6f", "seme": 5}), 5)
		b.passo_n = 60 * 372
		for n: int in 7:
			b.storia.scattati["fine%d" % (n + 1)] = 40.0
		b.finita = true
		b.esito = &"sconfitta" if id == &"sopravvivenza" else &"vittoria"
		if b.infinita != null:
			b.infinita.punti = 48250
			b.infinita.fatti = 9
		var d: SchermataDebriefing = await _apri(v, "debriefing", 0.1) as SchermataDebriefing
		d.imposta_missione(Campagna.missione(id))
		d.imposta_esito(b)
		if id == &"dogfight":                              # come nel browser, quando c'è il video della giocata migliore
			d.tasto_video.visible = true
			d.impagina()
		await _scatta(v, f, "0-fine-%s" % id, 2.5)
		_chiudi(d)
	for l: String in ["it", "de"] if f.length() < 8 else []:
		_lingua(l)
		var c: SchermataDebriefing = await _debriefing(v, &"vittoria", &"op3-m1")
		c.tasto_video.visible = true
		c.impagina()
		await _scatta(v, f, "0-video-" + l, 2.0)
		_chiudi(c)
	_lingua("it")


func _lingua(l: String) -> void:
	Impostazioni.scrivi("gioco/lingua", l)


func _apri(v: SubViewport, quale: String, attesa: float, missione: StringName = &"") -> Node:
	var s: Node = (load("res://interfaccia/%s.tscn" % quale) as PackedScene).instantiate()
	v.add_child(s)
	if missione != &"":
		s.call(&"imposta_missione", Campagna.missione(missione))
	await get_tree().create_timer(attesa).timeout
	return s


func _debriefing(v: SubViewport, esito: StringName, missione: StringName) -> SchermataDebriefing:
	var d: SchermataDebriefing = await _apri(v, "debriefing", 0.1, missione) as SchermataDebriefing
	d.imposta_esito(PartitaPercorso.finita_cosi(esito))
	return d


func _chiudi(n: Node) -> void:
	n.get_parent().remove_child(n)
	n.queue_free()


func _scatta(v: SubViewport, formato: String, nome: String, attesa: float = 0.0) -> void:
	if attesa > 0.0:
		await get_tree().create_timer(attesa).timeout
	for i: int in 2:
		v.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png("%s/%s_%s.png" % [_cartella, nome, formato])
	print("foto ", nome, " ", formato)
