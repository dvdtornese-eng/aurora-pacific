extends RefCounted
## Le situazioni di volo su cui si misura e si fotografa l'HUD (per `misura_hud.gd`): una partita finta, l'interfaccia vera.

const Banco := preload("res://prove/interfaccia/banco_volo.gd")

const MISURATE: Array[String] = ["volo", "pieno", "radio", "bomba", "siluro", "aperta"]
const COL_TETTO: Array[String] = ["volo", "pieno", "radio", "bomba", "siluro", "aperta"]
const FOTOGRAFATE: Array[String] = ["volo", "pieno", "radio", "bassa", "rotto", "ingrandita", "premuti", "bomba", "bomba_piano", "siluro", "aperta", "aperta_stallo", "mappa"]
const FRASE: String = "Bomb run, Leader: stay low and level, tap BOMB as the target passes under you."


## un aereo che dice anche salute, munizioni e carico
class Ricco extends Aereo:
	func _init() -> void:
		super()
		salute = 0.6
		munizioni = 0.2
		carico_rimasto = 2


class Semplice extends "res://prove/interfaccia/finta_volo.gd":
	var quota_mia: float = 1200.0
	var ricco: bool = false
	var folla: bool = false
	var tipo_mio: StringName = &"f4f"

	func prepara(dati: Dictionary, s: int) -> void:
		quota_partenza = quota_mia
		if folla:
			for i: int in 34:
				zeri.append(Vector3((i % 9) * 150.0 - 600.0, (i % 5) * 60.0 - 120.0, (i % 7) * 520.0 - 500.0))
		super.prepara(dati, s)
		if ricco:
			var r: Ricco = Ricco.new()
			r.id = giocatore.id
			r.tipo = tipo_mio
			r.squadra = giocatore.squadra
			r.giocatore = true
			r.metti(giocatore.pos, Vector3(0, 0, -1), 120.0)
			aerei[0] = r
			giocatore = r
		if folla:
			# cose che stanno in `altri`: bombe in caduta (mai segnate) e una installazione
			for i: int in 4:
				var o: Ordigno = Ordigno.new()
				o.id = 200 + i
				o.squadra = Mezzo.GIAPPONE
				o.tipo = &"bomba_250"
				o.pos = giocatore.pos + Vector3(-200.0 + i * 130.0, -80.0, -700.0)
				altri.append(o)
			var x: Installazione = Installazione.new()
			x.id = 300
			x.squadra = Mezzo.GIAPPONE
			x.pos = giocatore.pos + Vector3(350.0, -400.0, -1400.0)
			altri.append(x)


var banco: Banco
var nome: String
var radice: Node


func _init(r: Node, formato: String, scena: String) -> void:
	radice = r
	nome = scena
	var p: Semplice = Semplice.new()
	match scena:
		"pieno", "radio", "aperta", "mappa":
			p.folla = true
			p.ricco = true
			p.quota_mia = 250.0
		"bassa":
			p.ricco = true
			p.quota_mia = 45.0
		"premuti":
			p.ricco = true
			p.tipo_mio = &"sbd"
			p.quota_mia = 200.0
		"bomba", "bomba_piano", "siluro":
			p.ricco = true
			p.tipo_mio = &"tbd" if scena == "siluro" else &"sbd"
			p.quota_mia = {"bomba": 900.0, "bomba_piano": 600.0, "siluro": 40.0}[scena]
	Impostazioni.scrivi("accesso/sottotitoli", scena == "radio")
	HudVolo.aperta_prova = 1 if scena.begins_with("aperta") or scena == "mappa" else 0      # la Battaglia aperta: nodi, piedi, barre grandi
	banco = Banco.new(r, formato, p)
	if HudVolo.aperta_prova == 1:
		p.mondo.apri("midway")
		p.mondo.mappa["contorno"] = "midway_isole"
		p.navi[0].pos = p.giocatore.pos * Vector3(1, 0, 1) + Vector3(-700, 0, -3200)
		p.navi[0].integrita = 0.55
		for i: int in 14:
			var x: Installazione = Installazione.new()
			x.id = 400 + i
			x.squadra = Mezzo.GIAPPONE if i % 3 else Mezzo.USA
			x.pos = p.giocatore.pos * Vector3(1, 0, 1) + Vector3(-500.0 + (i % 5) * 240.0, 0.0, -900.0 - (i / 5) * 330.0)
			p.altri.append(x)


## con qualcosa appeso e una nave da colpire: in picchiata (a segno), in piano (il punto è sotto il muso), basso col siluro (fuori di poco)
func _da_sganciare() -> void:
	var io: Aereo = banco.partita.giocatore
	var n: Nave = banco.partita.navi[0]
	n.classe = &"incrociatore"
	banco.hud._sagome = PackedByteArray([2] if nome == "siluro" else [0, 1])
	io.appeso = &"siluro_mk13" if nome == "siluro" else &"bomba_500"
	io.carico_rimasto = 1 if nome == "siluro" else 2
	if nome == "siluro":
		io.vel = Vector3(0, 0, -75)
		n.pos = Vector3(-260, 0, -1300)
		n.vel = Vector3(6, 0, 0)
		n.assetto = Quaternion(Vector3.UP, -PI / 2.0)
	elif nome == "bomba":
		var giu: Vector3 = Vector3(0.0, -0.85, -0.53)
		io.metti(Vector3(io.pos.x, 900.0, io.pos.z), giu, 130.0)
		banco.camera.global_basis = Basis.looking_at(giu, Vector3.UP)
		n.pos = Vector3(io.pos.x + 4.0, 0.0, io.pos.z - 130.0 * 0.53 * Ordigno.tempo_di_caduta(894.0, -110.0))
	else:
		n.pos = Vector3(io.pos.x, 0.0, io.pos.z - 2600.0)


func _evento(tipo: Evento.Tipo, chiave: StringName, forza: float = 1.0, chi: int = -1) -> void:
	var e: Evento = Evento.new(tipo)
	e.nome = chiave
	e.forza = forza
	e.chi = chi
	banco.ui.evento(e)


func accendi() -> void:
	var io: Aereo = banco.partita.giocatore
	match nome:
		"pieno", "radio":
			io.menomazioni.portanza_dx = 0.4
			io.menomazioni.spinta = 0.7
			_evento(Evento.Tipo.OBIETTIVO, &"difendi", 1.0)
			_evento(Evento.Tipo.OBIETTIVO, &"salva_tre", 0.0, 7)
			if nome == "radio":
				_evento(Evento.Tipo.RADIO, &"Zeros diving out of the sun! Break left!")
				_evento(Evento.Tipo.RADIO, StringName(FRASE))
		"bassa":
			io.stallo = 0.6
		"rotto":
			io.menomazioni.portanza_sx = 0.2
			io.menomazioni.pilota = 0.8
			for s: StringName in HudVolo.STRUMENTI:
				_evento(Evento.Tipo.STRUMENTO, s, 0.0)
		"ingrandita":
			banco.hud.ingrandisci()
			for i: int in 20:
				fotogramma()
			banco.hud.segni.a_segno(true)
		"aperta_stallo":
			io.stallo = 0.6
		"mappa":
			for i: int in 40:
				passo()
				fotogramma()
			banco.hud.obiettivi.fronti.assign([{"id": "a", "lettera": "A", "pos": Vector3(-5200, 0, -6100), "nemico": true, "dist": 900.0},
				{"id": "b", "lettera": "B", "pos": Vector3(3000, 0, 1500), "nemico": false, "dist": 900.0}])
			banco.hud.segni.fronte = "a"
			banco.ui.apri_mappa()
			banco.ui.mappa._process(1.0)
		"premuti":
			banco.comandi.freni_aperti = true
			banco.comandi.carrello = true
	passo()
	fotogramma()
	if nome == "premuti":
		for b: StringName in [&"fuoco", &"turbo"]:
			banco.hud.pulsanti[b].premuto = true
		banco.hud.stick.visible = true
		var punti: Vector2 = Vector2(Banco.FORMATI["iphone-di-lato"][0] as Vector2i)
		banco.hud.stick.position = Vector2(punti.x * 0.2, punti.y * 0.35) * banco.hud.k
		banco.hud.stick.pomello = Vector2(20, -14)
		banco.hud.stick.queue_redraw()


func passo() -> void:
	Sessione.un_passo()
	banco.inquadra()


func fotogramma() -> void:
	var io: Aereo = banco.partita.giocatore
	if nome in ["bomba", "bomba_piano", "siluro"]:
		_da_sganciare()
	if nome == "bassa":
		io.stallo = 0.6
	banco.ui.fotogramma(1.0 / 60.0)


## cielo e mare sotto l'HUD, per giudicare se si legge
func sfondo() -> void:
	var strato: CanvasLayer = CanvasLayer.new()
	strato.layer = -1
	banco.ui.add_child(strato)
	var g: Gradient = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.48, 0.52, 1.0])
	g.colors = PackedColorArray([Color("5f8fc4"), Color("dbe4e4"), Color("4f7f8c"), Color("123744")])
	var t: GradientTexture2D = GradientTexture2D.new()
	t.gradient = g
	t.fill_to = Vector2(0, 1)
	var r: TextureRect = TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	strato.add_child(r)


## guasto voluto: un pezzo che torna a disegnare a poligoni, uno per uno
func guasta() -> void:
	var c: Control = Control.new()
	c.draw.connect(func() -> void:
		for i: int in 60:
			c.draw_circle(Vector2(200.0 + i * 8.0, 200.0), 3.0, Color.WHITE, true, -1.0, true))
	banco.hud.add_child(c)


func smonta() -> void:
	Impostazioni.scrivi("accesso/sottotitoli", false)
	HudVolo.aperta_prova = -1
	banco.ui.chiudi_mappa()
	banco.smonta()
