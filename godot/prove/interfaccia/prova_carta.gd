extends Prova
## La carta di volo col terreno (Davide, 23/12: «si devono vedere le mappe con le isole e qualche minimo dettaglio del terreno»):
## ogni mappa dà alla carta le sue isole e le sue piste, ingrandita guarda più lontano, il mondo gira dalla parte giusta.

const Banco := preload("res://prove/interfaccia/banco_volo.gd")
const Minimappa := preload("res://interfaccia/hud/minimappa.gd")


func _banco(mappa: String, formato: String = "iphone-di-lato") -> Banco:
	var b: Banco = Banco.new(radice, formato)
	if mappa != "":
		b.partita.mondo.apri(mappa)
	b.passi(40)
	return b


func prova_le_isole_sotto_la_carta() -> void:
	for formato: String in Banco.FORMATI:
		var b: Banco = _banco("midway", formato)
		var c: Minimappa = b.hud.carta
		verifica(c.con_mappa() and c.terra.visible, "%s: a Midway la carta ha il terreno" % formato)
		var m: ShaderMaterial = c.terra.material as ShaderMaterial
		verifica(m.get_shader_parameter(&"quote") is Texture2D, "%s: le quote della mappa" % formato)
		uguale(c.piste.size(), (b.partita.mondo.mappa["piste"] as Array).size(), "%s: le piste" % formato)
		var r: Rect2 = Rect2(c.terra.position, c.terra.size)
		vicino(r.get_center().distance_to(c.size / 2.0), 0.0, 1.0, "%s: il terreno sta nel tondo" % formato)
		verifica(r.size.x > c.size.x * 0.85 and r.size.x <= c.size.x, "%s: e lo riempie, %s in %s" % [formato, r.size, c.size])
		uguale(c.portata, Minimappa.PORTATA, "%s: piccola" % formato)
		b.hud.ingrandisci()
		b.passi(4)
		uguale(c.portata, Minimappa.PORTATA_GRANDE, "%s: ingrandita guarda più lontano" % formato)
		vicino(float(m.get_shader_parameter(&"raggio")), Minimappa.PORTATA_GRANDE, 0.1, "%s: anche il terreno" % formato)
		vicino(Rect2(c.terra.position, c.terra.size).get_center().distance_to(c.size / 2.0), 0.0, 1.0, "%s: ingrandita resta nel tondo" % formato)
		b.hud.ingrandisci()
		b.passi(4)
		uguale(c.portata, Minimappa.PORTATA, "%s: tornata piccola" % formato)
		b.smonta()


func prova_ogni_mappa_ha_il_suo_terreno() -> void:
	var viste: int = 0
	for file: String in DirAccess.get_files_at("res://dati/mappe"):
		if not file.ends_with(".json") or file == "RISORSE.json":   # i crediti delle mappe non sono una mappa
			continue
		var b: Banco = _banco(file.get_basename())
		verifica(b.hud.carta.con_mappa() and b.hud.carta.terra.visible, "%s: il terreno c'è" % file)
		b.smonta()
		viste += 1
	verifica(viste >= 20, "tutte le mappe guardate (%d)" % viste)


func prova_mare_aperto_e_schermo_rotto() -> void:
	var b: Banco = _banco("")
	verifica(not b.hud.carta.con_mappa() and not b.hud.carta.terra.visible, "in mare aperto niente terreno")
	b.smonta()
	b = _banco("midway")
	b.hud.carta.rompi(true)
	for i: int in 90:
		b.hud.carta.invecchia(1.0 / 60.0)
	verifica(not b.hud.carta.terra.visible, "schermo rotto: si spegne anche il terreno")
	b.hud.carta.rompi(false)
	verifica(b.hud.carta.terra.visible, "riparato: torna")
	b.smonta()


## il muso in su: ciò che sta davanti sale, ciò che sta a destra va a destra, comunque si voli
func prova_il_mondo_gira_dalla_parte_giusta() -> void:
	var b: Banco = _banco("midway")
	var c: Minimappa = b.hud.carta
	var mezzo: Vector2 = c.dim() / 2.0
	for verso: Vector2 in [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-0.6, 0.8)]:
		var qui: Vector2 = Vector2(100, 200)
		c.metti_posizione(qui, verso)
		var avanti: Vector2 = c.sulla_carta(qui + verso * 1000.0) - mezzo
		var destra: Vector2 = c.sulla_carta(qui + Vector2(-verso.y, verso.x) * 1000.0) - mezzo
		verifica(avanti.y < -1.0 and absf(avanti.x) < 0.1, "volando verso %s, davanti sta in alto" % verso)
		verifica(destra.x > 1.0 and absf(destra.y) < 0.1, "volando verso %s, la destra sta a destra" % verso)
	b.smonta()


## la Battaglia aperta: le lettere A-D stanno anche sulla carta, dalla parte giusta e col colore di chi è
func prova_gli_obiettivi_sulla_carta() -> void:
	var b: Banco = _banco("midway", "iphone-in-piedi")
	var io: Aereo = b.partita.giocatore
	io.metti(io.pos, Vector3(0, 0, -1), 100.0)
	var fronti: Array[Dictionary] = [{"id": "a", "lettera": "A", "pos": io.pos + Vector3(0, 0, -2000), "nemico": true, "dist": 2000.0},
			{"id": "c", "lettera": "C", "pos": io.pos + Vector3(30000, 0, 0), "nemico": false, "dist": 30000.0}]
	b.hud.obiettivi.fronti = fronti
	b.hud._carta_nautica(b.partita, io)
	var l: PackedVector3Array = b.hud.carta.lettere
	uguale(l.size(), 2, "una lettera per obiettivo")
	verifica(l.size() == 2 and l[0].y > 0.4 and absf(l[0].x) < 0.01, "quello davanti sta in alto")
	verifica(l.size() == 2 and int(l[0].z) == 8 and int(l[1].z) == 2, "A nemico, C amico")
	verifica(l.size() == 2 and l[1].x > 1.0, "quello lontano sta a destra (sul bordo lo ferma il disegno)")
	b.smonta()
