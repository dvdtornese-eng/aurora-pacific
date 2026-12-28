extends Prova
## Gli strumenti e i comandi delle missioni di Midway: strumenti che si rompono, carico, picchiata, obiettivi, leva e carta.

const Banco := preload("res://prove/interfaccia/banco_volo.gd")
const Segni := preload("res://interfaccia/hud/segni.gd")
const Pulsante := preload("res://interfaccia/hud/pulsante.gd")
const Obiettivi := preload("res://interfaccia/hud/obiettivi.gd")
const Caduta := preload("res://interfaccia/hud/caduta.gd")
## chi apre in formazione dietro al capo, prima che la radio dica dove andare: mezzo minuto senza un obiettivo da mostrare
const SI_ASPETTA: Array[StringName] = [&"op1-s2", &"op3-s2", &"op7-m1", &"op7-m2"]


## un nucleo che dice anche di che gruppo è un aereo
class DiGruppo extends Aereo:
	var gruppo: StringName = &""


class Missione extends "res://prove/interfaccia/finta_volo.gd":
	var aereo: StringName = &"sbd"
	var dove: Vector3 = Vector3(0, 0, 42000)

	func prepara(dati: Dictionary, s: int) -> void:
		con_nave = false
		super.prepara(dati, s)
		var c: Aereo = Aereo.new()
		c.carico_rimasto = 3
		c.id = giocatore.id
		c.tipo = aereo
		c.giocatore = true
		c.metti(giocatore.pos, Vector3(0, 0, -1), 120.0)
		aerei[0] = c
		giocatore = c

	func nave(tipo: StringName, p: Vector3, id: int = 100) -> Nave:
		var n: Nave = Nave.new()
		n.id = id
		n.squadra = Mezzo.GIAPPONE
		n.tipo = tipo
		n.pos = p
		navi.append(n)
		return n

	## come Battaglia: le navi e i gruppi coi nomi della missione
	func mezzi_di(nome: StringName) -> Array[Mezzo]:
		var v: Array[Mezzo] = []
		for n: Nave in navi:
			if n.tipo == nome:
				v.append(n)
		for a: Aereo in aerei:
			if a is DiGruppo and (a as DiGruppo).gruppo == nome:
				v.append(a)
		return v

	func luogo(_nome: StringName) -> Vector3:
		return giocatore.pos + dove

	func gruppo(nome: StringName, tipo_aereo: StringName, ruolo_aereo: StringName, quanti: int, squadra: int = Mezzo.GIAPPONE) -> void:
		for i: int in quanti:
			var a: DiGruppo = DiGruppo.new()
			a.id = 400 + aerei.size()
			a.tipo = tipo_aereo
			a.ruolo = ruolo_aereo
			a.squadra = squadra
			a.gruppo = nome
			a.metti(giocatore.pos + Vector3(i * 40.0, 0, -900), Vector3(0, 0, 1), 90.0)
			aerei.append(a)


## un banco con la partita di una missione (vuota = volo libero)
func _banco(missione: String, p: Missione = null, formato: String = "iphone-di-lato") -> Banco:
	var partita: Missione = p if p != null else Missione.new()
	var b: Banco = Banco.new(radice, formato)
	b.partita = partita   # preparata una volta sola, con la sua missione
	Sessione.inizia(partita, { "id": missione }, 1, b.comandi)
	b.inquadra()
	b.passi()
	b.ui.chiudi_taccuino()     # chi gioca lo chiude con un tocco
	return b


func _evento(b: Banco, tipo: Evento.Tipo, nome: StringName, forza: float = 1.0, chi: int = -1, da: int = -1) -> void:
	var e: Evento = Evento.new(tipo)
	e.nome = nome
	e.forza = forza
	e.chi = chi
	e.da = da
	b.ui.evento(e)


func _quanti(b: Banco, specie: int, id: int = -2) -> int:
	var n: int = 0
	for i: int in b.hud.segni.quanti:
		var s: RefCounted = b.hud.segni.segni[i]
		n += 1 if s.specie == specie and (id == -2 or s.id == id) else 0
	return n


func prova_strumenti_che_si_rompono() -> void:
	var b: Banco = _banco("op3-m2")
	b.passi(5)
	verifica(_quanti(b, Segni.Specie.FRECCIA) > 0, "di partenza c'è la freccia per lo Zero alle spalle")
	# guasto voluto: con la sola carta spenta le frecce restano
	_evento(b, Evento.Tipo.STRUMENTO, &"mappa", 0.0)
	b.passi(5)
	verifica(b.hud.carta.guasto >= 0.0 and b.hud.carta.ago < 0.0, "carta spenta, bussola ancora buona")
	verifica(_quanti(b, Segni.Specie.FRECCIA) > 0, "con una sola delle due le frecce restano")
	_evento(b, Evento.Tipo.STRUMENTO, &"bussola", 0.0)
	b.passi(5)
	var nord: float = b.hud.carta.nord
	var contatti: PackedVector3Array = b.hud.carta.contatti.duplicate()
	var io: Aereo = b.partita.giocatore
	io.metti(io.pos, Vector3(1, 0, 0), 60.0)
	b.inquadra()
	b.passi(9)
	uguale(b.hud.carta.nord, nord, "l'ago è fermo anche se l'aereo vira")
	uguale(b.hud.carta.contatti, contatti, "la carta spenta non si aggiorna")
	uguale(_quanti(b, Segni.Specie.FRECCIA), 0, "senza bussola e carta niente frecce")
	io.metti(io.pos, Vector3(0, 0, -1), 120.0)
	b.inquadra()
	b.passi(5)
	verifica(_quanti(b, Segni.Specie.RIQUADRO) > 0, "i segni sui nemici in vista restano")
	# velocità e quota: lancette ferme
	var kmh: int = b.hud.kmh.valore
	_evento(b, Evento.Tipo.STRUMENTO, &"velocita", 0.0)
	_evento(b, Evento.Tipo.STRUMENTO, &"quota", 0.0)
	io.tas = 60.0
	io.pos.y += 500.0
	b.passi(3)
	uguale(b.hud.kmh.valore, kmh, "anemometro fermo")
	uguale(b.hud.quota.valore, 1200, "altimetro fermo")
	verifica(b.hud.motore.guasto < 0.0, "il motore non è fra gli strumenti che si rompono")
	# radio: la striscia tace e al suo posto c'è l'altoparlante rotto
	Impostazioni.scrivi("accesso/sottotitoli", true)
	_evento(b, Evento.Tipo.RADIO, &"Zeros diving out of the sun! Break left!")
	verifica(b.hud.radio.visible, "a radio sana la striscia c'è")
	_evento(b, Evento.Tipo.STRUMENTO, &"radio", 0.0)
	_evento(b, Evento.Tipo.RADIO, &"Zeros diving out of the sun! Break left!")
	b.passi()
	verifica(not b.hud.radio.visible and b.hud.radio_rotta.visible, "radio rotta: niente scritte, altoparlante incrinato")
	await fotogrammi(2)
	# lo sfarfallio è breve: poi i pezzi stanno fermi
	b.passi(60)
	var t: float = b.hud.carta.guasto
	verifica(t >= b.hud.carta.SFARFALLIO and not b.hud.carta.lampo(), "lo sfarfallio finisce")
	b.passi(30)
	uguale(b.hud.carta.guasto, t, "e non si ridisegna più")
	# riaccensione
	for nome: StringName in HudVolo.STRUMENTI:
		_evento(b, Evento.Tipo.STRUMENTO, nome, 1.0)
	io.tas = 60.0
	b.passi(5)
	uguale(b.hud.kmh.valore, 216, "riacceso, l'anemometro segue")
	verifica(b.hud.quota.valore > 1600 and b.hud.carta.guasto < 0.0 and b.hud.carta.ago < 0.0 and not b.hud.radio_rotta.visible, "tutto torna sano")
	# al riavvio della missione
	for nome: StringName in HudVolo.STRUMENTI:
		_evento(b, Evento.Tipo.STRUMENTO, nome, 0.0)
	Sessione.inizia(Missione.new(), { "id": "op3-m2" }, 2, b.comandi)
	b.passi()
	b.ui.chiudi_taccuino()
	b.passi()
	for pezzo: Control in [b.hud.carta, b.hud.kmh, b.hud.quota, b.hud.radio_rotta]:
		verifica(pezzo.guasto < 0.0, "missione ricominciata: %s sano" % pezzo.name)
	verifica(b.hud.carta.ago < 0.0 and not b.hud.radio_rotta.visible, "e la bussola pure")
	b.smonta()


## chi scende a riarmare con un siluro e riparte con le bombe deve vedere le bombe sul tasto (op4-m4)
func prova_carico_nuovo_dopo_il_riarmo() -> void:
	var dati: Dictionary = Campagna.missione(&"op4-m4")
	uguale(HudVolo.carico_adesso(dati, {}), "siluro_mk13", "si parte con il siluro")
	uguale(HudVolo.carico_adesso(dati, {"via": 0.0, "carica": 240.0}), "bombe_500_100_100", "dopo il primo riarmo le bombe")
	uguale(HudVolo.carico_adesso(dati, {"carica_ancora": 560.0, "carica": 240.0}), "siluro_mk13", "dopo il secondo di nuovo un siluro")
	uguale(HudVolo.carico_adesso({}, {}), "", "volo libero: niente di scritto")


func prova_carico_senza_parole() -> void:
	uguale(HudVolo.sagome_del_carico("siluro_mk13"), PackedByteArray([Pulsante.SILURO]), "un siluro")
	uguale(HudVolo.sagome_del_carico("bombe_500_100_100"), PackedByteArray([Pulsante.GRANDE, Pulsante.PICCOLA, Pulsante.PICCOLA]), "una grande e due piccole")
	uguale(HudVolo.sagome_del_carico("bomba_1000"), PackedByteArray([Pulsante.GRANDE]), "una bomba")
	uguale(HudVolo.sagome_del_carico("parafrag_x35"), PackedByteArray([Pulsante.PICCOLA, Pulsante.PICCOLA, Pulsante.PICCOLA, Pulsante.PICCOLA]), "bombe a file: una sagoma per tocco")
	uguale(HudVolo.sagome_del_carico(""), PackedByteArray(), "senza carico")
	for quattro: String in ["bombe_500_x4", "bombe_500_rit_x4"]:       # ne mostrava due o tre: leggeva il nome del carico, non che cosa c'è dentro
		uguale(HudVolo.sagome_del_carico(quattro), PackedByteArray([0, 0, 0, 0]), "%s: quattro bombe grandi" % quattro)
	uguale(HudVolo.sagome_del_carico("razzi_x8"), PackedByteArray([3, 3, 3, 3]), "otto razzi, quattro coppie")
	uguale(HudVolo.sagome_del_carico("razzi_x6"), PackedByteArray([3, 3, 3]), "sei razzi, tre coppie")
	for carico: StringName in Ordigno.CARICHI:
		verifica(not HudVolo.sagome_del_carico(carico).is_empty(), "%s ha la sua sagoma" % carico)
	# le tre missioni leggono il carico dai loro dati
	for caso: Array in [["op3-m2", 1, [Pulsante.SILURO]], ["op3-m3", 3, [Pulsante.GRANDE, Pulsante.PICCOLA, Pulsante.PICCOLA]]]:
		var p: Missione = Missione.new()
		var b: Banco = _banco(caso[0], p)
		p.giocatore.carico_rimasto = caso[1]
		b.passi()
		var tasto: Pulsante = b.hud.pulsanti[&"sgancio"]
		verifica(tasto.visible and tasto.testo == "", "%s: il tasto c'è, senza scritte" % caso[0])
		uguale(tasto.sagome, PackedByteArray(caso[2]), "%s: le sagome del carico" % caso[0])
		# un tocco, una bomba
		b.dito(0, b.centro(tasto), true)
		verifica(b.passi().sgancio, "%s: il tocco sgancia" % caso[0])
		verifica(not b.passi().sgancio, "%s: una volta sola, anche tenendo" % caso[0])
		b.dito(0, b.centro(tasto), false)
		for r: int in [caso[1] - 1, 0]:
			p.giocatore.carico_rimasto = r
			b.passi()
			uguale(tasto.restano, r, "%s: quante ne restano" % caso[0])
		verifica(tasto.visible and tasto.spento, "%s: vuoto, il tasto resta lì spento" % caso[0])
		await fotogrammi(2)
		b.dito(0, b.centro(tasto), true)
		verifica(not b.passi().sgancio and not b.hud.stick.visible, "%s: spento non sgancia e non fa nascere la leva" % caso[0])
		b.dito(0, b.centro(tasto), false)
		b.smonta()
	# guasto voluto: in op3-m1 il carico non c'è, anche se il nucleo dicesse un numero
	var m1: Banco = _banco("op3-m1")
	verifica(not m1.hud.pulsanti[&"sgancio"].visible, "op3-m1: nessun tasto di sgancio")
	m1.smonta()
	var duello: Banco = Banco.new(radice)
	duello.passi()
	verifica(not duello.hud.pulsanti[&"sgancio"].visible, "duello senza carico: nessun tasto")
	duello.smonta()


func prova_freni_solo_sull_sbd() -> void:
	var b: Banco = _banco("op3-m3")
	verifica(b.hud.pulsanti[&"freno"].visible, "col tocco il freno c'è (Davide, 24/12)")
	b.smonta()
	var p: Missione = Missione.new()
	p.aereo = &"tbf"
	b = _banco("op3-m2", p, "mac")
	verifica(not b.hud.pulsanti[&"freno"].visible, "sugli altri aerei niente spia")
	b.smonta()
	b = _banco("op3-m3", null, "mac")
	verifica(b.hud.pulsanti[&"freno"].visible and b.hud.pulsanti[&"sgancio"].visible and not b.hud.pulsanti[&"fuoco"].visible,
			"sul Mac freni e carico si vedono, il resto dei tasti no")
	b.tasto(KEY_Q, true)
	b.tasto(KEY_Q, false)
	b.passi()
	verifica(b.hud.pulsanti[&"freno"].acceso, "tasto Q: aperti")
	b.smonta()


## l'assetto in picchiata: `giu` gradi sotto l'orizzonte, `rovescio` = a testa in giù
func _picchia(b: Banco, giu: float, rovescio: bool, quota: float) -> void:
	var io: Aereo = b.partita.giocatore
	var a: float = deg_to_rad(giu)
	io.metti(Vector3(io.pos.x, quota, io.pos.z), Vector3(0, -sin(a), -cos(a)), 120.0)
	if rovescio:
		io.assetto = io.assetto * Quaternion(Vector3.FORWARD, PI)
	b.inquadra()


func prova_quota_in_picchiata() -> void:
	for formato: String in Banco.FORMATI:
		var b: Banco = _banco("op3-m3", null, formato)
		verifica(not b.hud.quota.grande, "%s: in volo dritto il numero è quello di sempre" % formato)
		var piccolo: float = b.hud.quota.riquadro_numero().size.y
		for rovescio: bool in [false, true]:
			_picchia(b, 70.0, rovescio, 4200.0)
			b.passi(2)
			var q: Control = b.hud.quota
			var n: Rect2 = q.riquadro_numero()
			verifica(q.grande and n.size.y > piccolo * 1.3, "%s: in picchiata il numero cresce" % formato)
			verifica(q.rotation == 0.0 and Rect2(Vector2.ZERO, q.dim()).encloses(n), "%s: dritto e dentro lo strumento: %s in %s" % [formato, n, q.dim()])
			verifica(b.hud.area.encloses(Rect2(q.position / b.hud.k + n.position, n.size)), "%s: dentro l'area sicura" % formato)
			verifica(not q.pericolo and b.hud.spia.allarme == "", "%s: in alto nessun pericolo" % formato)
		_picchia(b, 70.0, true, 400.0)
		b.passi(2)
		verifica(b.hud.quota.pericolo and b.hud.spia.allarme == "PULL UP" and b.hud.spia.visible, "%s: bassi e veloci, il segno si accende" % formato)
		await fotogrammi(2)
		# guasto voluto: con l'altimetro spinto fuori dallo schermo il controllo di sopra se ne accorge
		var fuori: Control = b.hud.quota
		fuori.position.x = b.hud.size.x
		var fuori_n: Rect2 = b.hud.quota.riquadro_numero()
		verifica(not b.hud.area.encloses(Rect2(fuori.position / b.hud.k + fuori_n.position, fuori_n.size)), "%s: un numero fuori schermo si nota" % formato)
		b.smonta()
	verifica(HudVolo.pericolo(500.0, -110.0, false), "110 m/s giù a 500 m è pericolo")
	verifica(not HudVolo.pericolo(600.0, -110.0, false), "a 600 m ancora no: lì si sgancia")
	verifica(not HudVolo.pericolo(30.0, 1.0, false), "in salita no")
	verifica(not HudVolo.pericolo(30.0, -8.0, true), "col carrello giù si atterra")


func prova_obiettivi() -> void:
	var p: Missione = Missione.new()
	var b: Banco = _banco("op3-m3", p)
	var kaga: Nave = p.nave(&"kaga", p.giocatore.pos + Vector3(100, -1200, -4000))
	p.nave(&"akagi", p.giocatore.pos + Vector3(-900, -1200, -5000), 101)
	b.passi()
	uguale(_quanti(b, Segni.Specie.OBIETTIVO), 0, "senza eventi nessun segno")
	_evento(b, Evento.Tipo.OBIETTIVO, &"bomba", 0.0)
	b.passi()
	uguale(_quanti(b, Segni.Specie.OBIETTIVO), 1, "un segno solo")
	uguale(_quanti(b, Segni.Specie.OBIETTIVO, kaga.id), 1, "sulla Kaga, non sulla Akagi")
	uguale(b.hud.contatori.obiettivi, PackedInt32Array([0]), "un obiettivo aperto nel conteggio")
	await fotogrammi(2)
	# fuori vista: freccia ambra; con bussola e carta rotte nemmeno quella
	var prima: Vector3 = kaga.pos
	kaga.pos = p.giocatore.pos + Vector3(0, -1200, 4000)
	b.passi()
	uguale(_quanti(b, Segni.Specie.OBIETTIVO_FUORI, kaga.id), 1, "bersaglio alle spalle: freccia")
	await fotogrammi(2)
	for nome: StringName in [&"bussola", &"mappa"]:
		_evento(b, Evento.Tipo.STRUMENTO, nome, 0.0)
	b.passi(2)
	uguale(_quanti(b, Segni.Specie.OBIETTIVO_FUORI), 0, "strumenti rotti: nessuna freccia verso l'obiettivo")
	for nome: StringName in [&"bussola", &"mappa"]:
		_evento(b, Evento.Tipo.STRUMENTO, nome, 1.0)
	kaga.pos = prima
	# presa, ma non basta ancora: finché l'obiettivo è aperto e c'è qualcosa da sganciare il segno resta su di lei
	_evento(b, Evento.Tipo.NAVE_COLPITA, &"", 0.6, kaga.id, p.giocatore.id)
	b.passi()
	uguale(_quanti(b, Segni.Specie.OBIETTIVO, kaga.id), 1, "presa ma non affondata: il segno resta")
	_evento(b, Evento.Tipo.OBIETTIVO, &"bomba", 1.0)
	_evento(b, Evento.Tipo.OBIETTIVO, &"op3-m3.obiettivo.davanti", 0.0)
	b.passi()
	uguale(b.hud.contatori.obiettivi, PackedInt32Array([1, 0]), "riuscito il primo, aperto il secondo")
	# guasto voluto: tre gruppi di Zero e il nucleo non dice quale: non si tira a indovinare
	uguale(_quanti(b, Segni.Specie.OBIETTIVO), 0, "gruppo non riconoscibile: nessun segno")
	var z: DiGruppo = DiGruppo.new()
	z.id = 60
	z.tipo = &"a6m"
	z.squadra = Mezzo.GIAPPONE
	z.gruppo = &"zero_fronte"
	z.metti(p.giocatore.pos + Vector3(0, 0, -700), Vector3(0, 0, 1), 100.0)
	p.aerei.append(z)
	b.passi()
	uguale(_quanti(b, Segni.Specie.OBIETTIVO, z.id), 1, "con il gruppo detto dal nucleo si segna quello")
	uguale(_quanti(b, Segni.Specie.OBIETTIVO), 1, "e non gli altri Zero")
	_evento(b, Evento.Tipo.OBIETTIVO, &"davanti", -1.0)
	b.passi()
	uguale(_quanti(b, Segni.Specie.OBIETTIVO), 0, "fallito: via il segno")
	uguale(b.hud.contatori.obiettivi, PackedInt32Array([1, -1]), "conteggio")
	await fotogrammi(2)
	b.smonta()
	# il siluro si segna sulla Hiryu finché c'è il siluro; l'evento può indicare il mezzo da sé
	p = Missione.new()
	p.aereo = &"tbf"
	b = _banco("op3-m2", p)
	p.giocatore.carico_rimasto = 1
	var hiryu: Nave = p.nave(&"hiryu", p.giocatore.pos + Vector3(0, -1200, -4000))
	var altra: Nave = p.nave(&"nagara", p.giocatore.pos + Vector3(300, -1200, -2000), 101)
	_evento(b, Evento.Tipo.OBIETTIVO, &"siluro", 0.0)
	b.passi()
	uguale(_quanti(b, Segni.Specie.OBIETTIVO, hiryu.id), 1, "siluro: la Hiryu")
	_evento(b, Evento.Tipo.OBIETTIVO, &"incrociatore", 0.0)
	b.passi()
	uguale(_quanti(b, Segni.Specie.OBIETTIVO, altra.id), 1, "«la nave più vicina»")
	p.giocatore.carico_rimasto = 0
	b.passi()
	uguale(_quanti(b, Segni.Specie.OBIETTIVO), 0, "sganciato: le navi non si segnano più")
	_evento(b, Evento.Tipo.OBIETTIVO, &"copri_sei", 0.0, 4)
	b.passi()
	uguale(_quanti(b, Segni.Specie.OBIETTIVO, 4), 1, "`chi` nell'evento vale più della tabella")
	b.smonta()


## una missione di carta: un obiettivo solo, con quello che la missione dice di segnare
func _dati(obiettivo: Dictionary, segna: Array = []) -> Dictionary:
	obiettivo.merge({ "id": "vai", "genere": "principale", "riesce": {} })
	return { "obiettivi": [obiettivo], "segna": segna, "punti": { "isola": [0, 42000] } }


## op7-g1 (22/12, regole 23): seguendo il capo si passa davanti alla nave di guardia. Lì il mirino del siluro non si accende: l'unico siluro
## serve per l'incrociatore, e chi obbediva al segno perdeva la missione dopo un minuto. Dato l'ordine («larga»), il mirino c'è
func prova_il_mirino_di_caduta_aspetta_l_ordine() -> void:
	var b: Battaglia = Battaglia.new()
	b.missione = &"op7-g1"
	b.prepara(Campagna.missione(&"op7-g1"), 1)
	b.passo(ComandiVolo.new())
	var dati: Dictionary = Campagna.missione(&"op7-g1")
	var o: Obiettivi = Obiettivi.new()
	o.aggiorna(b)
	verifica(o.trattieni(b, dati), "prima dell'ordine il mirino di caduta aspetta")
	b.storia.scattati[&"larga"] = b.secondi()
	verifica(not o.trattieni(b, dati), "dato l'ordine, il mirino si accende")
	verifica(not o.trattieni(b, _dati({"segna": [{"cosa": "incrociatore", "col_carico": true}]})), "un bersaglio segnato da subito non fa aspettare")
	verifica(not o.trattieni(b, _dati({"segna": ["incrociatore"]})), "senza un bersaglio per il carico non si aspetta niente")
	var c: Caduta = Caduta.new()
	c.trattieni = true
	var camera: Camera3D = Camera3D.new()
	c.aggiorna(b, camera, Rect2(0.0, 0.0, 844.0, 390.0))
	verifica(c.ora == null and not c.a_segno, "trattenuto, non si disegna")
	camera.free()
	c.free()
	var banco: Banco = _banco("")
	Sessione.inizia(Battaglia.new(), Campagna.missione(&"op7-g1"), 1, banco.comandi)
	banco.passi(2)
	banco.ui.chiudi_taccuino()
	banco.passi()
	verifica(banco.hud.caduta.trattieni, "e in volo l'HUD lo dice al mirino")
	banco.smonta()


## un posto dove andare: un anello ambra se si vede, una freccia al bordo se è alle spalle, e in alto quanto manca
func prova_segno_sul_posto() -> void:
	var p: Missione = Missione.new()
	var b: Banco = _banco("op3-m3", p)
	b.hud._dati = _dati({ "segna": [{ "cosa": "isola", "casa": true }] })
	b.passi()
	uguale(_quanti(b, Segni.Specie.OBIETTIVO_FUORI), 0, "obiettivo non ancora dato: niente")
	_evento(b, Evento.Tipo.OBIETTIVO, &"vai", 0.0)
	b.passi()
	uguale(_quanti(b, Segni.Specie.OBIETTIVO_FUORI), 1, "l'isola è alle spalle: la freccia")
	uguale(_quanti(b, Segni.Specie.LUOGO), 0, "e nessun anello in mezzo al cielo")
	uguale(_quadro(b), ["BASE", "42.0 KM", true], "in alto quanto manca a casa")
	await fotogrammi(2)
	p.dove = Vector3(0, -300, -9000)
	for a: Aereo in p.aerei:
		a.vivo = a == p.giocatore          # i riquadri vicini scrivono la loro distanza, e qui si guarda quella dell'anello
	b.passi()
	uguale(_quanti(b, Segni.Specie.LUOGO), 1, "davanti: l'anello")
	uguale(_quanti(b, Segni.Specie.OBIETTIVO_FUORI), 0, "e via la freccia")
	await fotogrammi(2)
	var anello: RefCounted = null
	for i: int in b.hud.segni.quanti:
		if b.hud.segni.segni[i].specie == Segni.Specie.LUOGO:
			anello = b.hud.segni.segni[i]
	verifica(absf(anello.dist - 9005.0) < 60.0 and anello.scritta, "con la distanza scritta accanto")
	_evento(b, Evento.Tipo.OBIETTIVO, &"vai", 1.0)
	b.passi()
	uguale(_quanti(b, Segni.Specie.LUOGO), 0, "arrivati: via l'anello")
	b.smonta()


## quando vale ogni voce di `segna`: gli inneschi, il carico, chi è ancora nascosto, e `poi`
func prova_quando_si_segna() -> void:
	var b: Battaglia = Battaglia.new()
	b.missione = &"op7-m1"
	b.prepara(Campagna.missione(&"op7-m1"), 1)
	b.passo(ComandiVolo.new())
	var linea: Mezzo = b.mezzi_di(&"linea")[0]
	var capo: Mezzo = b.mezzi_di(&"capo")[0]
	verifica(linea.visto_come != &"", "al buio la linea non si riconosce")
	var o: Obiettivi = Obiettivi.new()
	o.stati["vai"] = 0
	var quanti: Callable = func(voce: Variant, senza_carico: bool = false) -> Array:
		var d: Dictionary = _dati({ "segna": [voce] })
		return [o.segnati(b, d, senza_carico).size(), o.luoghi(b, d, senza_carico).size()]
	uguale(quanti.call("capo"), [1, 0], "un nome solo")
	uguale(quanti.call("linea")[0], 0, "chi è nascosto non si segna")
	uguale(quanti.call({ "cosa": "linea", "nascosto": true }), [0, 1], "nascosto: il posto, non gli aerei")
	uguale(quanti.call({ "cosa": "capo", "dopo": "via" }), [1, 0], "dopo un innesco scattato")
	uguale(quanti.call({ "cosa": "capo", "dopo": "giu" }), [0, 0], "dopo un innesco che deve ancora scattare")
	uguale(quanti.call({ "cosa": "capo", "dopo": "via", "attesa_s": 30 }), [0, 0], "prima lo si lascia cercare")
	uguale(quanti.call({ "cosa": "capo", "fino": "via" }), [0, 0], "fino a un innesco già scattato")
	uguale(quanti.call({ "cosa": "capo", "col_carico": true }, true), [0, 0], "niente più da sganciare")
	var d: Dictionary = _dati({ "segna": ["avenger"], "poi": ["capo"] })
	uguale(Array(o.segnati(b, d, false)), b.mezzi_di(&"avenger").map(func(m: Mezzo) -> int: return m.id), "prima il primo")
	for m: Mezzo in b.mezzi_di(&"avenger"):
		m.vivo = false
	uguale(Array(o.segnati(b, d, false)), [capo.id], "non c'è più: si passa a `poi`")
	uguale(Array(o.segnati(b, _dati({ "segna": [] }, ["capo"]), false)), [capo.id], "quello che vale tutta la missione")
	for m: Mezzo in b.mezzi_di(&"linea"):
		m.visto_come = &""
	uguale(quanti.call({ "cosa": "linea", "nascosto": true })[1], 0, "riconosciuto: il segno passa sull'aereo")


## la nave si chiama col nome che le dà la missione, non col tipo della gemella che le presta il modello (op8-m4: LEXINGTON, non ESSEX)
func prova_la_nave_ha_il_suo_nome() -> void:
	var b: Battaglia = Battaglia.new()
	b.missione = &"op8-m4"
	var d: Dictionary = Campagna.missione(&"op8-m4")
	b.prepara(d, 1)
	b.passo(ComandiVolo.new())
	for id: StringName in [&"via", &"ritorno", &"occupato"]:
		b.storia.scattati[id] = 0
	var o: Obiettivi = Obiettivi.new()
	o.stati["casa"] = 0
	uguale(o.quadro(b, d, true)[0], "LEXINGTON", "la Lexington si legge col suo nome")
	b.per_nave[&"lexington"].insegna = ""
	uguale(o.quadro(b, d, true)[0], "ESSEX", "senza un nome suo resta quello del tipo")


## chi si scorta è segnato finché nessuno gli sta addosso, poi il segno passa a chi lo attacca (op1-g1: i bombardieri e i P-40)
func prova_scorta_si_segna_chi_attacca() -> void:
	var b: Battaglia = Battaglia.new()
	b.missione = &"op1-g1"
	var d: Dictionary = Campagna.missione(&"op1-g1")
	b.prepara(d, 1)
	b.passo(ComandiVolo.new())
	var o: Obiettivi = Obiettivi.new()
	o.stati["scorta"] = 0
	var nostri: Array = b.mezzi_di(&"nell").map(func(m: Mezzo) -> int: return m.id)
	var cattivo: Aereo = null
	for a: Aereo in b.aerei:
		if a.squadra != b.giocatore.squadra:
			cattivo = a if cattivo == null else cattivo
			a.vivo = a == cattivo
	if cattivo == null:                                     # i P-40 devono ancora entrare: ne basta uno finto
		cattivo = Aereo.new()
		cattivo.id = 9001
		cattivo.squadra = Mezzo.USA if b.giocatore.squadra == Mezzo.GIAPPONE else Mezzo.GIAPPONE
		b.aerei.append(cattivo)
	var preda: Aereo = b.mezzi_di(&"nell")[0] as Aereo
	cattivo.vivo = true
	cattivo.visto_come = &""
	cattivo.intento.bersaglio = -1
	cattivo.pos = preda.pos + Vector3(0, 0, 9000)
	uguale(Array(o.segnati(b, d, false)), nostri, "nessuno li attacca: il segno è su chi si scorta")
	cattivo.pos = preda.pos + Vector3(0, 0, 2000)
	cattivo.intento.bersaglio = preda.id
	b.passo_n += 60
	uguale(Array(o.segnati(b, d, false)), [cattivo.id], "uno gli sta addosso: il segno passa a lui")
	cattivo.intento.bersaglio = -1
	cattivo.pos = preda.pos + Vector3(0, 0, 4000)
	b.passo_n += 60
	uguale(Array(o.segnati(b, d, false)), [cattivo.id], "si è appena girato: il segno non salta")
	b.passo_n += 60 * 4
	uguale(Array(o.segnati(b, d, false)), nostri, "se n'è andato: si torna sui nostri")
	cattivo.intento.bersaglio = preda.id
	cattivo.pos = preda.pos + Vector3(0, 0, 1000)
	b.giocatore.ruolo = &"bombardiere"
	b.passo_n += 60
	uguale(Array(o.segnati(b, d, false)), nostri, "chi non è un caccia resta in formazione")


## un nemico che se ne va e passa accanto ai compagni non si tiene il segno: in op3-g1 lo aveva per mezzo minuto, chi gioca gli andava dietro
## e la guida cadeva (22/12, seconda serie di partite)
func prova_chi_se_ne_va_non_ruba_il_segno_alla_scorta() -> void:
	var b: Battaglia = Battaglia.new()
	b.missione = &"op3-g1"
	var d: Dictionary = Campagna.missione(&"op3-g1")
	b.prepara(d, 1)
	b.passo(ComandiVolo.new())
	var o: Obiettivi = Obiettivi.new()
	o.stati["scorta"] = 0
	b.storia.scattati[&"fumo"] = 0.0                        # i primi non sono più fra i segnati della missione
	var kate: Aereo = b.mezzi_di(&"kate")[0] as Aereo
	for a: Aereo in b.aerei:
		if a.squadra != b.giocatore.squadra:
			a.pos = kate.pos + Vector3(0, 0, 300)
	var g: GruppoMissione = b.gruppi[&"primi"]
	var guida: int = (b.mezzi_di(&"guida")[0] as Mezzo).id
	verifica(not o.segnati(b, d, false).has(guida), "li attaccano: il segno è su chi attacca")
	g.via = true
	b.passo_n += 60
	uguale(Array(o.segnati(b, d, false)), [guida], "se ne vanno, anche se passano lì accanto: il segno torna sulla guida")


## chi ha finito i colpi e torna a casa non tira più via chi gioca: niente cerchio dell'anticipo oltre 450 m (op3-m2, 22/12)
func prova_chi_se_ne_va_si_lascia_andare() -> void:
	var b: Battaglia = Battaglia.new()
	b.missione = &"op3-m2"
	b.prepara(Campagna.missione(&"op3-m2"), 1)
	b.passo(ComandiVolo.new())
	var g: GruppoMissione = b.gruppi[&"zero_coda"]
	var zero: Aereo = g.membri[0]
	var io: Aereo = b.giocatore
	b.navi.clear()
	b.aerei.assign([io, zero])
	zero.vivo = true
	zero.visto_come = &""
	var banco: Banco = _banco("")
	var s: Node = banco.hud.segni
	var camera: Camera3D = banco.camera
	for caso: Array in [[700.0, false, true], [700.0, true, false], [300.0, true, true]]:
		zero.pos = io.pos + io.avanti() * float(caso[0])
		g.via = caso[1]
		s.obiettivi = PackedInt32Array()
		var qui: Vector3 = s._in_scena(io, null)
		camera.look_at_from_position(qui - io.avanti() * 15.0, qui + io.avanti() * 100.0)
		s.aggiorna(b, camera, null, banco.hud.area, 1.0 / 60.0)
		uguale(s.bersaglio == zero.id, caso[2], "a %.0f m, %s: %s" % [caso[0], "se ne va" if caso[1] else "combatte", "è il bersaglio" if caso[2] else "non lo è"])
	banco.smonta()


## chi ha sganciato e scappa non è più l'obiettivo, anche se il suo gruppo attacca ancora: in op3-g2 un bimotore più veloce portava chi
## lo seguiva fuori dalla zona, e la missione era persa (22/12). A tiro si può ancora finire
func prova_chi_ha_sganciato_non_e_piu_l_obiettivo() -> void:
	var b: Battaglia = Battaglia.new()
	b.missione = &"op3-g2"
	b.prepara(Campagna.missione(&"op3-g2"), 1)
	b.passo(ComandiVolo.new())
	var g: GruppoMissione = b.gruppi[&"bimotori"]
	var o: Obiettivi = Obiettivi.new()
	var d: Dictionary = { "segna": ["bimotori"] }
	var uno: Aereo = g.membri[0]
	var due: Aereo = g.membri[1]
	for a: Aereo in g.membri:
		a.pos = b.giocatore.pos + Vector3(0, 0, 900)
	uguale(Array(o.segnati(b, d, false)), [uno.id, due.id], "attaccano: segnati tutti e due")
	g.finito[uno.id] = true
	b.passo_n += 60
	uguale(Array(o.segnati(b, d, false)), [due.id], "uno ha sganciato: resta segnato l'altro")
	g.finito[due.id] = true
	b.passo_n += 60
	uguale(Array(o.segnati(b, d, false)), [], "hanno sganciato tutti e due e sono lontani: si lasciano andare")
	uno.pos = b.giocatore.pos + Vector3(0, 0, 300)
	b.passo_n += 60
	uguale(Array(o.segnati(b, d, false)), [uno.id], "è a tiro: lo si può finire")


## chi ha sganciato e poi riceve l'ordine di attaccare non se ne sta andando: in op8-s1 i due Zero tornavano addosso senza segno (22/12)
func prova_chi_ha_sganciato_e_torna_ad_attaccare_non_se_ne_va() -> void:
	var b: Battaglia = Battaglia.new()
	b.missione = &"op3-g2"
	b.prepara(Campagna.missione(&"op3-g2"), 1)
	b.passo(ComandiVolo.new())
	var g: GruppoMissione = b.gruppi[&"bimotori"]
	var uno: Aereo = g.membri[0]
	g.via = false
	g.compito = { "tipo": "rotta" }
	g.finito[uno.id] = true
	verifica(Segni.se_ne_va(b, uno), "ha sganciato e torna a casa: se ne va")
	g.compito = { "tipo": "attacca" }
	verifica(not Segni.se_ne_va(b, uno), "ha sganciato e ora attacca: resta un bersaglio")


func _quadro(b: Banco) -> Array:
	b.passi()
	return [b.hud.contatori.chiave, b.hud.contatori.valore, b.hud.contatori.amico]


## il riquadro in alto parla dell'obiettivo principale: gli Zero in volo non c'entrano, se l'obiettivo non sono loro
func prova_riquadro_in_alto() -> void:
	var p: Missione = Missione.new()
	p.aereo = &"tbf"
	var b: Banco = _banco("op3-m2", p)
	p.giocatore.carico_rimasto = 1
	uguale(_quadro(b), ["ENEMY", "4", false], "prima degli ordini: i nemici in volo")
	var hiryu: Nave = p.nave(&"hiryu", p.giocatore.pos + Vector3(0, 0, -4200))
	_evento(b, Evento.Tipo.OBIETTIVO, &"siluro", 0.0)
	uguale(_quadro(b), ["HIRYU", "4.2 KM", false], "siluro a bordo: la nave e quanto è lontana")
	await fotogrammi(2)
	p.giocatore.carico_rimasto = 0
	uguale(_quadro(b), ["BASE", "42.0 KM", true], "sganciato: la strada di casa")
	_evento(b, Evento.Tipo.OBIETTIVO, &"siluro", 1.0)
	uguale(_quadro(b), ["ENEMY", "4", false], "a obiettivo riuscito: i nemici in volo")
	for a: Aereo in p.aerei:
		a.vivo = a.squadra == Mezzo.USA
	uguale(_quadro(b), ["", "", false], "nessun nemico: niente «0», resta il tempo")
	await fotogrammi(2)
	verifica(hiryu.vivo, "")
	b.smonta()
	# i bombardieri da fermare, letti dalle condizioni dell'obiettivo; nel volo libero gli Zero
	p = Missione.new()
	p.aereo = &"f4f"
	b = _banco("op3-m1", p)
	p.gruppo(&"kate", &"b5n", &"bombardiere", 3)
	p.gruppo(&"val", &"d3a", &"picchiatore", 2)
	_evento(b, Evento.Tipo.OBIETTIVO, &"difendi", 0.0)
	uguale(_quadro(b), ["BOMBERS", "5", false], "i bombardieri rimasti, non gli Zero")
	p.aerei[-1].vivo = false
	uguale(_quadro(b), ["BOMBERS", "4", false], "uno di meno")
	b.smonta()
	# i C-47 da scortare sono trasporti, non bombardieri (op5-m2)
	var c47: Aereo = Aereo.new()
	c47.tipo = &"c47"
	c47.ruolo = &"bombardiere"
	uguale(Obiettivi._nome_degli_aerei([c47]), "TRANSPORTS", "un C-47 non è un bombardiere")
	var prima: String = Traduzioni.lingua
	Traduzioni.imposta("it")
	uguale(Traduzioni.t("TRANSPORTS"), "TRASPORTI", "e in italiano si legge")
	Traduzioni.imposta(prima)
	b = _banco("")
	uguale(_quadro(b), ["ZEROS", "4", false], "volo libero")
	b.smonta()


## le missioni vere: all'apertura il riquadro ha di che parlare, e ogni obiettivo aperto ha qualcosa a schermo
func prova_riquadro_nelle_missioni_vere() -> void:
	for id: StringName in Campagna.giocabili():
		var dati: Dictionary = Campagna.missione(id)
		var b: Battaglia = Battaglia.new()
		b.missione = id
		b.prepara(dati, 1)
		var o: Obiettivi = Obiettivi.new()
		for i: int in 12:
			b.passo(ComandiVolo.new())
		o.aggiorna(b)       # senza eventi, come quando si riprende da metà
		var q: Array = o.quadro(b, dati, false)
		if id == &"op5-m2":
			uguale(q, ["TRANSPORTS", "3", true], "si contano i trasporti, anche se i segni stanno sui caccia")
		nota("%s: %s" % [id, " ".join(q.map(func(v: Variant) -> String: return str(v)))])
		verifica(q.is_empty() or q[0] != "ZEROS" or id in [&"op8-m1", &"op9-m1"], "%s: gli Zero non sono l'obiettivo" % id)   # a Saipan sì: si va a togliere loro il cielo; e sopra la Essex le file da rompere sono le loro
		for d: Dictionary in dati["obiettivi"]:
			if o.stati.get(d["id"], 1) == 0 and d["genere"] == "principale":
				verifica(not q.is_empty() and q[0] != "ENEMY" or id in SI_ASPETTA, "%s: il riquadro non parla dell'obiettivo" % id)


## chi appontando guarda la nave vede la nave: gli aerei parcheggiati non hanno un segno loro. Prima del salto la casa non si segna: è troppo lontana
func prova_segni_sul_ponte() -> void:
	var dati: Dictionary = Campagna.missione(&"op4-m3")
	var b: Battaglia = Battaglia.new()
	b.missione = &"op4-m3"
	b.prepara(dati, 1)
	for i: int in 12:
		b.passo(ComandiVolo.new())
	var segni: Segni = Segni.new()
	uguale([segni.segnabile(b.primo_di(&"ponte_a")), segni.segnabile(b.primo_di(&"due")), segni.segnabile(b.per_nave[&"enterprise"])], [false, true, true], "parcheggiato, in volo, la nave")
	segni.free()
	var o: Obiettivi = Obiettivi.new()
	o.aggiorna(b)
	uguale([o.quadro(b, dati, false)[0], o.quadro(b, dati, true)[0]], ["TARGET", "ENEMY"], "la portaerei da colpire; sganciata la bomba non la base, a 40 km")
	b.storia.scattati["ritorno"] = b.secondi()
	uguale([o.quadro(b, dati, true)[0], o.segnati(b, dati, true)], ["BASE", PackedInt32Array([b.per_nave[&"hornet"].id])], "di là dal salto si va a casa")
	b.storia.scattati["lampeggia"] = b.secondi()
	uguale(o.segnati(b, dati, true), PackedInt32Array([b.per_nave[&"enterprise"].id]), "casa brucia: si va sull'altra")


## Davide, 22/12: «troppi pulsanti, visuali, carrello e tutto»: col dito pochi, lo sgancio solo se c'è qualcosa da sganciare
## Il 23/12 ne ha chiesto uno per guardare il nemico agganciato (c'è solo quando un nemico c'è), il 24/12 ha voluto il freno
func prova_col_tocco_pochi_pulsanti() -> void:
	for formato: String in Banco.FORMATI:
		if Banco.FORMATI[formato][2] == 0:
			continue
		for caso: Array in [["op3-m1", [&"bersaglio", &"freno", &"fuoco", &"pausa", &"turbo"]], ["op3-m3", [&"bersaglio", &"freno", &"fuoco", &"pausa", &"sgancio", &"turbo"]]]:
			var p: Missione = Missione.new()
			var b: Banco = _banco(caso[0], p, formato)
			p.gregari = 1
			p.giocatore.pos.y = 60.0          # bassi e coi compagni in ascolto: è qui che comparivano tutti
			p.giocatore.carico_rimasto = 3 if caso[0] == "op3-m3" else 0
			b.passi(2)
			var visti: Array = b.hud.pulsanti.keys().filter(func(nome: StringName) -> bool: return b.hud.pulsanti[nome].visible)
			visti.sort_custom(func(x: StringName, y: StringName) -> bool: return String(x) < String(y))
			uguale(visti, caso[1], "%s, %s" % [formato, caso[0]])
			var freno: Rect2 = b.hud.pulsanti[&"freno"].get_global_rect().grow(-2.0)
			for e: Control in b.hud.elementi():
				if e != b.hud.pulsanti[&"freno"]:
					verifica(not freno.intersects(e.get_global_rect()), "%s, %s: il freno non copre %s" % [formato, caso[0], e.name])
			b.smonta()


## op5-s2: l'F-5 ha le macchine fotografiche al posto delle armi, e un pulsante che non spara non si mostra
func prova_senza_armi_niente_fuoco() -> void:
	for x: Array in [[&"op5-s2", false], [&"op5-m1", true]]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(x[0]), 1)
		uguale(HudVolo.armato(b.giocatore), x[1], "%s: il pulsante del fuoco %s" % [x[0], "c'è" if x[1] else "non c'è"])


## a schermo ci sono solo comandi che fanno qualcosa: col volo arcade niente manetta, col realistico sì
func prova_niente_comandi_finti() -> void:
	var p: Missione = Missione.new()
	var b: Banco = _banco("op3-m3", p)
	var io: Aereo = p.giocatore
	io.pos.y = 100.0
	io.giri = 0.64
	for fisico: bool in [false, true]:
		io.modello = VoloFisico.new() if fisico else VoloArcade.new()
		b.inquadra()
		b.passi()
		uguale(b.hud.leva.visible, fisico, "manetta, volo %s" % ("realistico" if fisico else "arcade"))
		verifica(b.hud.pulsanti[&"turbo"].visible and b.hud.pulsanti[&"fuoco"].visible, "gli altri restano")
	io.modello = VoloArcade.new()
	b.passi()
	uguale(b.hud.motore.valore, 64, "il quadrante dice quanto spinge il motore")
	b.smonta()


## col telefono in mano la leva nasce ovunque nella metà del pollice che vola: la carta non deve mai finirci sotto
func _leva_sulla_carta(b: Banco, mancino: bool, da_y: float) -> int:
	var schermo: Vector2 = Vector2(b.finestra.size)
	var carta: Rect2 = Rect2(b.hud.carta.position / b.hud.k, b.hud.carta.size / b.hud.k)
	for q: Control in b.strumento():
		carta = carta.merge(Rect2(q.position / b.hud.k, q.size / b.hud.k))
	var coperti: int = 0
	var x: float = schermo.x * 0.4 if mancino else 0.0
	var fino: float = schermo.x if mancino else schermo.x * 0.6
	while x <= fino:
		var y: float = schermo.y * da_y
		while y <= schermo.y:
			if Vector2(x, y).distance_to(Vector2(x, y).clamp(carta.position, carta.end)) < 64.0:
				coperti += 1
			y += 6.0
		x += 6.0
	return coperti


func prova_la_leva_non_copre_la_carta() -> void:
	for lato: String in ["destra", "sinistra"]:
		Impostazioni.scrivi("comandi/disposizione_tocco", lato)
		var b: Banco = _banco("op3-m2")
		uguale(_leva_sulla_carta(b, lato == "sinistra", 0.0), 0, "di lato, %s: la leva non copre mai la carta" % lato)
		b.smonta()
		b = _banco("op3-m2", null, "iphone-in-piedi")
		uguale(_leva_sulla_carta(b, lato == "sinistra", 0.45), 0, "in piedi, %s: dove sta il pollice la carta è libera" % lato)
		b.smonta()
	Impostazioni.scrivi("comandi/disposizione_tocco", "destra")
	# guasto voluto: la carta di prima, in basso dalla parte della leva
	var g: Banco = _banco("op3-m2")
	g.hud.carta.position = Vector2(47, 249) * g.hud.k
	verifica(_leva_sulla_carta(g, false, 0.0) > 0, "il controllo non vede la carta sotto la leva")
	g.smonta()


## Un tratto senza segni non deve lasciare chi gioca senza sapere dove andare: dopo due secondi una freccia sola, che sparisce appena c'è altro
func prova_c_e_sempre_dove_andare() -> void:
	var seguibili: Array = [Segni.Specie.RIQUADRO, Segni.Specie.PUNTO, Segni.Specie.OBIETTIVO, Segni.Specie.OBIETTIVO_FUORI, Segni.Specie.LUOGO,
			Segni.Specie.FRECCIA, Segni.Specie.ANTICIPO]
	var conta: Callable = func(b: Banco) -> int:
		return seguibili.reduce(func(n: int, specie: int) -> int: return n + _quanti(b, specie), 0)
	for formato: String in ["iphone-di-lato", "iphone-in-piedi", "mac"]:
		var p: Missione = Missione.new()
		p.zeri = []
		p.gregari = 0
		p.aereo = &"f4f"
		var b: Banco = _banco("", p, formato)
		var io: Aereo = p.giocatore
		var lontano: Aereo = p.aggiungi(&"a6m", Mezzo.GIAPPONE, io.pos + Vector3(300, 0, 4800), 110.0)     # alle spalle, oltre la portata dei segni
		b.passi(60)
		uguale(conta.call(b), 0, "%s: un buco di un secondo resta un buco" % formato)
		b.passi(120)
		uguale(conta.call(b), 1, "%s: poi un segno solo" % formato)
		uguale(_quanti(b, Segni.Specie.OBIETTIVO_FUORI, lontano.id), 1, "%s: la freccia verso chi c'è, anche lontano" % formato)
		lontano.pos = io.pos + Vector3(0, 0, -4800)
		b.passi(3)
		uguale(_quanti(b, Segni.Specie.RIQUADRO, lontano.id), 1, "%s: davanti al muso, lo si traguarda e ha la sua sagoma" % formato)
		lontano.visto_come = &"ignoto"
		b.passi(3)
		uguale(_quanti(b, Segni.Specie.LUOGO) + _quanti(b, Segni.Specie.OBIETTIVO_FUORI) + _quanti(b, Segni.Specie.FRECCIA), 0, "%s: chi non si sa chi sia non lo indica nessuno" % formato)
		lontano.visto_come = &""
		p.aggiungi(&"a6m", Mezzo.GIAPPONE, io.pos + Vector3(0, 0, 1500), 110.0)
		b.passi(3)
		uguale(_quanti(b, Segni.Specie.LUOGO, lontano.id) + _quanti(b, Segni.Specie.OBIETTIVO_FUORI, lontano.id), 0, "%s: con un nemico vero la riserva sparisce" % formato)
		verifica(conta.call(b) > 0, "%s: e resta quella vera" % formato)
		b.smonta()


## nelle missioni vere la riserva indica solo chi si può indicare: chi se ne va e chi non si sa ancora chi è non li nomina nessuno
func prova_la_riserva_nelle_missioni_vere() -> void:
	for id: StringName in [&"op1-s2", &"op2-s2", &"op3-s2", &"op8-m1"]:
		var dati: Dictionary = Campagna.missione(id)
		var b: Battaglia = Battaglia.new()
		b.prepara(dati, 1)
		var o: Obiettivi = Obiettivi.new()
		var c: ComandiVolo = ComandiVolo.new()
		c.automatico = true
		var dice: int = 0
		for i: int in 40 * 60:
			b.eventi.clear()
			b.passo(c)
			b.passo_n += 1
			if i % 60 != 0:
				continue
			o.aggiorna(b)
			var r: Dictionary = o.riserva(b, dati)
			dice += int(not r.is_empty())
			if r.get("id", -1) >= 0:
				var a: Aereo = b.mezzo(r["id"]) as Aereo
				verifica(a != null and a.vivo and a.visto_come == &"" and not Segni.se_ne_va(b, a), "%s, %d s: indica %s" % [id, i / 60, b.gruppo_di(r["id"])])
		if id == &"op2-s2":            # lì nessuno sa ancora chi c'è in giro: indicarlo rovinerebbe l'indovinello
			uguale(dice, 0, "%s: la riserva non rivela niente" % id)
		else:
			verifica(dice >= 30, "%s: ha qualcosa da indicare (%d s su 40)" % [id, dice])


class FollaDiMissione extends Missione:
	func prepara(dati: Dictionary, s: int) -> void:
		for i: int in 36:
			zeri.append(Vector3((i % 9) * 170.0 - 700.0, (i % 5) * 45.0 - 90.0, (i % 7) * 380.0 - 700.0))
		zeri = zeri.slice(4)
		super.prepara(dati, s)


func prova_costo_in_missione() -> void:
	var p: FollaDiMissione = FollaDiMissione.new()
	var b: Banco = _banco("op3-m3", p)
	p.nave(&"kaga", p.giocatore.pos + Vector3(0, -1200, -4000))
	for id: StringName in [&"bomba", &"stringiti", &"davanti"]:
		_evento(b, Evento.Tipo.OBIETTIVO, id, 0.0)
	_picchia(b, 70.0, false, 2500.0)
	var somma: int = 0
	for i: int in 300:
		Sessione.un_passo()
		b.inquadra()
		var t: int = Time.get_ticks_usec()
		b.ui.fotogramma(1.0 / 60.0)
		somma += Time.get_ticks_usec() - t
	nota("fotogramma dell'HUD in missione con %d mezzi, picchiata e obiettivi: media %.2f ms" % [p.aerei.size() + p.navi.size(), somma / 300000.0])
	verifica(somma / 300 < 8000, "un fotogramma dell'HUD costa troppo")
	b.smonta()
