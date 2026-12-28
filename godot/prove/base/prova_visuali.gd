extends "res://prove/nucleo/base_battaglia.gd"
## Le due viste chieste da Davide il 23/12, provate con la battaglia vera e la camera vera: quella che resta sul punto in cui cade la
## bomba e quella che si gira verso il nemico agganciato. Più il tasto col dito e sulla tastiera.

const VistaBomba := preload("res://regia/vista_bomba.gd")
const VistaBersaglio := preload("res://regia/vista_bersaglio.gd")
const Banco := preload("res://prove/interfaccia/banco_volo.gd")
const ProvaHud := preload("res://prove/interfaccia/prova_hud.gd")


class Mano extends SorgenteComandi:
	var molla: bool = false

	func leggi(c: ComandiVolo, _passo: int) -> void:
		c.azzera()
		c.sgancio = molla
		molla = false


var scena: ScenaVolo
var battaglia: Battaglia
var mano: Mano
var scoppi: Array[Vector3] = []


func _apri_volo(gruppi: Array = [], altro: Dictionary = {}) -> void:
	scena = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	radice.add_child(scena)
	Mondo.metti_origine(Vector3.ZERO)
	battaglia = Battaglia.new()
	mano = Mano.new()
	Sessione.inizia(battaglia, _missione(gruppi, altro), 1, mano)
	Sessione.evento.connect(_senti)


func _chiudi_volo() -> void:
	Sessione.evento.disconnect(_senti)
	Sessione.chiudi()
	scena.free()
	Mondo.metti_origine(Vector3.ZERO)


func _senti(e: Evento) -> void:
	if e.tipo == Evento.Tipo.SCOPPIO_BOMBA:
		scoppi.append(e.pos)


func _metti(dove: Vector3, v: Vector3) -> void:
	var io: Aereo = battaglia.giocatore
	io.pos = dove
	io.vel = v
	io.assetto = Basis.looking_at(v.normalized(), Vector3.UP).get_rotation_quaternion()
	Mondo.metti_origine(dove)
	for x: VistaMezzo in scena.viste.values():
		x.passo_fatto()
		x.stacca()


func _passo() -> void:
	Sessione.un_passo()
	scena._process(1.0 / 60.0)


func _passi(quanti: int) -> void:
	for i: int in quanti:
		_passo()


## senza schermo la finestra delle prove è di 64 punti: per dire dove cade un segno serve un telefono
func _telefono(formato: String = "iphone-di-lato") -> Vector2i:
	var w: Window = radice.get_tree().root
	var prima: Vector2i = w.size
	var f: Array = Banco.FORMATI[formato]
	var punti: Vector2 = Vector2(f[0] as Vector2i)
	HudVolo.punto_prova = 1.0 / minf(punti.x / 1280.0, punti.y / 720.0)
	HudVolo.sicura_prova.assign(f[1])
	HudVolo.tocco_prova = f[2]
	w.size = f[0]
	return prima


func _via_il_telefono(prima: Vector2i) -> void:
	HudVolo.punto_prova = 0.0
	HudVolo.sicura_prova.clear()
	HudVolo.tocco_prova = -1
	radice.get_tree().root.size = prima


## di quanto, in gradi, la camera guarda lontano da un punto della scena
func _fuori(p: Vector3) -> float:
	var c: Camera3D = scena.regia.camera
	return rad_to_deg((-c.global_basis.z).angle_to(p - c.global_position))


## l'aereo sta davanti alla camera e dentro lo schermo (in verticale, il lato più stretto di lato)
func _aereo_in_vista() -> bool:
	var c: Camera3D = scena.regia.camera
	var l: Vector3 = c.global_transform.affine_inverse() * scena.regia.soggetto.global_position
	return l.z < 0.0 and absf(rad_to_deg(atan2(l.y, -l.z))) < c.fov * 0.5 - 1.0 and absf(l.x) < -l.z


func _dal_giocatore() -> float:
	return scena.regia.camera.global_position.distance_to(scena.regia.soggetto.global_position)


func prova_la_camera_resta_sul_punto_dove_cade() -> void:
	_apri_volo()
	battaglia.carica(battaglia.giocatore, &"bombe_500_500")
	_metti(Vector3(0.0, 900.0, 0.0), Vector3(0.0, 0.0, -95.0))
	_passi(30)
	var di_sempre: float = _dal_giocatore()
	verifica(not scena.regia.bomba.attiva, "prima di sganciare la vista è quella di sempre")
	mano.molla = true
	_passo()
	verifica(scena.regia.bomba.attiva, "allo sgancio la camera va sul punto di caduta")
	var previsto: Vector3 = scena.regia.bomba.punto
	_passi(60)
	var mezzo: float = scena.regia.camera.fov * 0.5
	var fuori: float = _fuori(Mondo.in_scena(scena.regia.bomba.punto))
	verifica(fuori < mezzo * (VistaBomba.PUNTO_SU + 0.1), "guarda il punto, poco sopra il centro (%.1f° di %.1f)" % [fuori, mezzo])
	verifica(_aereo_in_vista(), "l'aereo resta nell'inquadratura mentre la bomba cade")
	var l: Vector3 = scena.regia.camera.global_transform.affine_inverse() * scena.regia.soggetto.global_position
	verifica(rad_to_deg(atan2(-l.y, -l.z)) < mezzo * (VistaBomba.AEREO_SOTTO + 0.1), "e non in fondo allo schermo (%.1f° di %.1f)" % [rad_to_deg(atan2(-l.y, -l.z)), mezzo])
	verifica(not scena.regia.bomba.vicina and _dal_giocatore() < 90.0, "all'inizio si sta dietro l'aereo (%.0f m)" % _dal_giocatore())
	var vicina: bool = false
	var passi: int = 0
	while scoppi.is_empty() and passi < 1500:
		_passo()
		passi += 1
		if scena.regia.bomba.vicina:
			vicina = true
	verifica(not scoppi.is_empty(), "la bomba scoppia")
	if not scoppi.is_empty():
		var sbaglia: float = Vector2(scoppi[0].x - previsto.x, scoppi[0].z - previsto.z).length()
		verifica(sbaglia < 12.0, "il punto guardato allo sgancio è dove scoppia (%.1f m)" % sbaglia)
	verifica(vicina, "con la strada libera, all'ultimo secondo si va da vicino")
	_passi(20)
	var d: float = scena.regia.camera.global_position.distance_to(Mondo.in_scena(scena.regia.bomba.punto))
	verifica(d < 200.0, "lo scoppio si vede da vicino (%.0f m)" % d)
	_passi(int(VistaBomba.RESTA_S * 60.0) + 5)
	verifica(not scena.regia.bomba.attiva, "dopo lo scoppio si torna al gioco")
	_passi(2)
	verifica(absf(_dal_giocatore() - di_sempre) < 8.0, "e la camera è di nuovo dietro l'aereo (%.0f m)" % _dal_giocatore())
	_chiudi_volo()


## in picchiata, col suolo vicino, l'aereo non si perde mai di vista
func prova_senza_strada_libera_non_si_lascia_l_aereo() -> void:
	_apri_volo()
	battaglia.carica(battaglia.giocatore, &"bomba_1000")
	_metti(Vector3(0.0, 260.0, 0.0), Vector3(0.0, -55.0, -80.0))
	_passi(2)
	mano.molla = true
	_passo()
	verifica(scena.regia.bomba.attiva, "anche in picchiata la camera va sul punto")
	var mai_vicina: bool = true
	var vista: bool = true
	for i: int in 200:
		_passo()
		if not scena.regia.bomba.attiva:
			break
		mai_vicina = mai_vicina and not scena.regia.bomba.vicina
		vista = vista and (i < 30 or _aereo_in_vista())
	verifica(mai_vicina, "col mare a pochi secondi non si va da vicino sul punto")
	verifica(vista, "l'aereo resta sempre nell'inquadratura")
	_chiudi_volo()


## la vista di sempre ignorava il dito libero: trascinando non succedeva niente
func prova_col_dito_libero_ci_si_guarda_attorno_anche_nella_vista_di_sempre() -> void:
	_apri_volo()
	_passi(60)
	var camera: Camera3D = scena.regia.camera
	var dritto: Vector3 = -camera.global_basis.z
	var lontana: float = _dal_giocatore()
	scena.regia.sguardo = Vector2(1.4, 0.0)
	_passi(2)
	var lato: Vector3 = -camera.global_basis.z
	verifica(rad_to_deg(dritto.angle_to(lato)) > 60.0, "di lato si guarda di lato (%.0f gradi)" % rad_to_deg(dritto.angle_to(lato)))
	verifica(lato.dot(scena.regia.soggetto.global_basis.x) > 0.6, "verso destra quando il dito dice destra")
	vicino(_dal_giocatore(), lontana, 3.0, "l'aereo resta alla stessa distanza")
	verifica(_aereo_in_vista(), "e resta nell'inquadratura")
	scena.regia.sguardo = Vector2.ZERO
	_passi(2)
	verifica(rad_to_deg(dritto.angle_to(-camera.global_basis.z)) < 5.0, "lasciando si torna avanti")
	_chiudi_volo()


func prova_un_tocco_riporta_subito_all_aereo() -> void:
	_apri_volo()
	battaglia.carica(battaglia.giocatore, &"bombe_500_500")
	_metti(Vector3(0.0, 900.0, 0.0), Vector3(0.0, 0.0, -95.0))
	_passi(20)
	var di_sempre: float = _dal_giocatore()
	mano.molla = true
	_passi(90)
	scena.regia.torna_al_volo()
	_passo()
	verifica(not scena.regia.bomba.attiva and absf(_dal_giocatore() - di_sempre) < 8.0, "si torna subito dietro l'aereo (%.0f m)" % _dal_giocatore())
	mano.molla = true
	_passi(2)
	verifica(scena.regia.bomba.attiva, "la bomba dopo riapre la vista")
	_chiudi_volo()


func prova_il_siluro_non_sposta_la_camera() -> void:
	_apri_volo()
	battaglia.carica(battaglia.giocatore, &"siluro_mk13")
	_metti(Vector3(0.0, 30.0, 0.0), Vector3(0.0, 0.0, -80.0))
	mano.molla = true
	_passi(3)
	verifica(not scena.regia.bomba.attiva, "il siluro non ha la vista di caduta: si vola a trenta metri")
	_chiudi_volo()


## Nella Battaglia aperta (25/12) chi finiva in mare restava per sette secondi intero, piantato sull'acqua davanti alla camera, mentre
## i suoi pezzi volavano via: nell'elenco chi gioca resta, perché la camera lo guarda, ma il corpo intero non si deve più vedere
func prova_chi_si_schianta_non_resta_intero_sull_acqua() -> void:
	_apri_volo()
	var io: Aereo = battaglia.giocatore
	var mia: VistaMezzo = scena.viste[io.id]
	_metti(Vector3(0.0, 60.0, 0.0), Vector3(0.0, -90.0, -40.0))
	io.assetto_volo = Quaternion(0.0, 0.0, 0.0, 0.0)
	(io.modello as VoloArcade).inizia(io)
	_passo()
	verifica(io.vivo and mia.visible, "in volo l'aereo si vede")
	for i: int in 240:
		if not io.vivo:
			break
		_passo()
	_passi(2)
	verifica(not io.vivo, "in picchiata fino in fondo si finisce in mare")
	verifica(not mia.visible, "l'aereo intero sparisce quando si sfascia")
	verifica(scena.regia.soggetto == mia, "la camera guarda ancora il punto della caduta")
	_chiudi_volo()


## la bomba che rimbalza e quelle col paracadutino: il punto guardato è quello dove arrivano
func prova_il_punto_delle_bombe_particolari() -> void:
	for caso_: Array in [[&"bombe_500_rit_x4", 30.0, 100.0, 30.0], [&"parafrag_x35", 120.0, 105.0, 25.0]]:
		var b: Battaglia = _apri(_missione([]))
		_vola(b, 0.1)
		var io: Aereo = b.giocatore
		b.carica(io, caso_[0])
		io.pos = Vector3(0.0, caso_[1], 0.0)
		io.vel = Vector3(0.0, 0.0, -float(caso_[2]))
		io.assetto = Basis.looking_at(io.vel.normalized(), Vector3.UP).get_rotation_quaternion()
		b.eventi.clear()
		if io.frenate:
			b.semina(io, &"giocatore", 1)
			b._file()
		else:
			b._molla(io, &"giocatore", null, io.vel)
		var a: Array = VistaBomba.arrivo(b, b.ordigni[-1])
		var dove: Vector3 = Vector3.INF
		var t: float = 0.0
		while dove == Vector3.INF and t < 30.0:
			for e: Evento in _vola(b, 0.1):
				if e.tipo == Evento.Tipo.SCOPPIO_BOMBA and e.da == io.id:
					dove = e.pos
			t += 0.1
		var sbaglia: float = Vector2(dove.x - (a[0] as Vector3).x, dove.z - (a[0] as Vector3).z).length()
		verifica(sbaglia < float(caso_[3]), "%s: il punto è dove arriva (%.0f m, dopo %.1f s)" % [caso_[0], sbaglia, t])


func _due_nemici() -> Array:
	return [_gruppo("avanti", "a6m", "giappone", 1, [0, 3000, -600], 0, {"tipo": "naviga"}),
		_gruppo("dietro", "a6m", "giappone", 1, [1800, 3000, 2500], 0, {"tipo": "naviga"})]


func prova_la_camera_si_gira_sul_nemico_agganciato() -> void:
	_apri_volo(_due_nemici())
	_metti(Vector3(0.0, 3000.0, 0.0), Vector3(0.0, 0.0, -90.0))
	var v: VistaBersaglio = scena.regia.bersaglio
	_passi(3)
	var vicino_: int = battaglia.presa.chi
	verifica(vicino_ >= 0, "quello davanti è agganciato")
	_passi(2)
	uguale(v.chi, vicino_, "la camera si ricorda chi è agganciato")
	# gli si passa davanti: esce dal cerchio ma resta lui il bersaglio
	var lui: Aereo = VistaBersaglio.trova(battaglia, vicino_) as Aereo
	lui.pos = battaglia.giocatore.pos + Vector3(300.0, -80.0, 700.0)
	lui.vel = battaglia.giocatore.vel
	for x: VistaMezzo in scena.viste.values():
		x.passo_fatto()
		x.stacca()
	_passi(3)
	uguale(v.chi, vicino_, "uscito dal mirino resta il bersaglio")
	scena.regia.guarda_bersaglio(true)
	_passi(40)
	var dove: Vector3 = scena.viste[vicino_].global_position
	verifica(v.aperta and _fuori(dove) < 1.5, "tenendo il tasto si guarda lui, anche alle spalle (%.1f°)" % _fuori(dove))
	verifica(_aereo_in_vista() and _dal_giocatore() < 90.0, "col proprio aereo in vista")
	scena.regia.guarda_bersaglio(false)
	_passi(20)
	var avanti: Vector3 = -scena.regia.soggetto.global_basis.z
	var storto: float = rad_to_deg((-scena.regia.camera.global_basis.z).angle_to(avanti))
	verifica(not v.aperta and v.quanto == 0.0 and storto < 20.0, "lasciato il tasto si torna a guardare avanti (%.0f°)" % storto)
	# un tocco breve è un'occhiata
	scena.regia.guarda_bersaglio(true)
	_passi(5)
	scena.regia.guarda_bersaglio(false)
	_passi(30)
	verifica(v.aperta, "dopo un tocco breve la vista resta un momento")
	_passi(int(VistaBersaglio.OCCHIATA_S * 60.0))
	verifica(not v.aperta, "poi torna da sola")
	# abbattuto quello, si passa a un altro
	lui.vivo = false
	_passi(3)
	scena.regia.guarda_bersaglio(true)
	_passo()
	verifica(v.aperta and v.chi >= 0 and v.chi != vicino_, "caduto lui si guarda il nemico che resta")
	_chiudi_volo()


func _tocco_occhio() -> void:
	scena.regia.guarda_bersaglio(true)
	_passi(3)
	scena.regia.guarda_bersaglio(false)


## il segno che l'HUD dà a un mezzo: riquadro o freccia al bordo, -1 se nessuno dei due
func _segnato(id: int) -> int:
	var hud: HudVolo = scena.find_child("Hud", true, false) as HudVolo
	hud.aggiorna(1.0 / 60.0)
	for i: int in hud.segni.quanti:
		var s: RefCounted = hud.segni.segni[i]
		if s.id == id and (s.specie == hud.segni.Specie.RIQUADRO or s.specie == hud.segni.Specie.FRECCIA):
			return s.specie
	return -1


func prova_due_tocchi_sull_occhio_scelgono_il_nemico() -> void:
	var prima: Vector2i = _telefono()
	_apri_volo(_due_nemici())
	_metti(Vector3(0.0, 3000.0, 0.0), Vector3(0.0, 0.0, -90.0))
	var v: VistaBersaglio = scena.regia.bersaglio
	_passi(5)
	var primo: int = v.chi
	uguale(primo, battaglia.presa.chi, "si parte da quello nel mirino")
	var altro: int = -1
	for a: Aereo in battaglia.aerei:
		if a != battaglia.giocatore and a.id != primo:
			altro = a.id
	_tocco_occhio()
	_passi(20)
	verifica(v.aperta and v.chi == primo and not v.scelto, "un tocco solo guarda quello di adesso")
	_tocco_occhio()
	_passi(20)
	uguale(v.chi, altro, "il secondo tocco passa al successivo")
	verifica(v.aperta and v.scelto, "che adesso è il bersaglio scelto")
	_passi(int(VistaBersaglio.OCCHIATA_S * 60.0) + 30)
	verifica(not v.aperta, "l'occhiata finisce da sola")
	uguale(v.chi, altro, "e la scelta resta, anche se nel mirino c'è l'altro")
	verifica(_segnato(altro) >= 0, "l'HUD lo indica con il riquadro o con la freccia")
	_tocco_occhio()
	_passi(20)
	uguale(v.chi, altro, "un tocco solo, dopo, lo riguarda")
	_tocco_occhio()
	_passi(20)
	uguale(v.chi, primo, "altri due e si torna al primo")
	_passi(int(VistaBersaglio.OCCHIATA_S * 60.0) + 30)
	var scelto_: Aereo = VistaBersaglio.trova(battaglia, primo) as Aereo
	scelto_.vivo = false
	_passi(3)
	verifica(not v.scelto and v.chi != primo, "caduto lui la scelta si scioglie")
	_chiudi_volo()
	_via_il_telefono(prima)


## rimette l'altro aereo rispetto al mio (dietro, di lato, in su) col muso dove si dice, senza far avanzare la battaglia
func _alle_spalle(lui: Aereo, dietro: float, lato: float, muso_su_di_me: bool) -> void:
	var io: Aereo = battaglia.giocatore
	lui.pos = io.pos - io.avanti() * dietro + io.assetto * Vector3.RIGHT * lato
	var verso: Vector3 = (io.pos - lui.pos).normalized() * (1.0 if muso_su_di_me else -1.0)
	lui.vel = verso * 90.0
	lui.assetto = Basis.looking_at(verso, Vector3.UP).get_rotation_quaternion()
	for x: VistaMezzo in scena.viste.values():
		x.passo_fatto()
		x.stacca()
	scena._process(1.0 / 60.0)


## il segno di chi è in coda, se c'è
func _coda(id: int) -> RefCounted:
	var hud: HudVolo = scena.find_child("Hud", true, false) as HudVolo
	hud.aggiorna(1.0 / 60.0)
	for i: int in hud.segni.quanti:
		var s: RefCounted = hud.segni.segni[i]
		if s.id == id and s.specie == hud.segni.Specie.CODA:
			return s
	return null


func _raffica(id: int) -> void:
	var e: Evento = Evento.new(Evento.Tipo.SPARO)
	e.chi = id
	(scena.find_child("Hud", true, false) as HudVolo).evento(e)


func prova_chi_ti_spara_in_coda_ha_un_segno_dalla_sua_parte() -> void:
	var prima: Vector2i = _telefono()
	_apri_volo([_gruppo("caccia", "a6m", "giappone", 1, [0, 3000, 900], 0, {"tipo": "naviga"})])
	_metti(Vector3(0.0, 3000.0, 0.0), Vector3(0.0, 0.0, -90.0))
	_passi(5)
	var lui: Aereo = null
	for a: Aereo in battaglia.aerei:
		if a != battaglia.giocatore:
			lui = a
	var hud: HudVolo = scena.find_child("Hud", true, false) as HudVolo
	_alle_spalle(lui, 250.0, 90.0, true)
	for i: int in 90:
		hud.aggiorna(1.0 / 60.0)
	verifica(_coda(lui.id) == null, "senza raffiche non c'è nessun avviso")
	_raffica(lui.id)
	var destra: RefCounted = _coda(lui.id)
	verifica(destra != null, "spara da dietro: compare il segno")
	if destra != null:
		verifica(destra.p.x > hud.segni.dim().x * 0.5 and destra.p.y > hud.segni.dim().y * 0.5, "in basso a destra, dalla parte sua (%s)" % str(destra.p))
	verifica(_segnato(lui.id) != hud.segni.Specie.FRECCIA, "al posto della freccia, non insieme")
	_alle_spalle(lui, 250.0, -90.0, true)
	_raffica(lui.id)
	var sinistra: RefCounted = _coda(lui.id)
	verifica(sinistra != null and sinistra.p.x < hud.segni.dim().x * 0.5, "a sinistra se viene da sinistra")
	_alle_spalle(lui, 250.0, 0.0, false)
	_raffica(lui.id)
	verifica(_coda(lui.id) == null, "col muso altrove non mi sta attaccando")
	_alle_spalle(lui, -250.0, 0.0, true)
	_raffica(lui.id)
	verifica(_coda(lui.id) == null, "di fronte si vede: niente avviso")
	_alle_spalle(lui, 1200.0, 0.0, true)
	_raffica(lui.id)
	verifica(_coda(lui.id) == null, "da troppo lontano i colpi non arrivano")
	_alle_spalle(lui, 250.0, 0.0, true)
	_raffica(lui.id)
	for i: int in int(hud.segni.CODA_RESTA * 60.0) + 5:
		hud.aggiorna(1.0 / 60.0)
	verifica(_coda(lui.id) == null, "smesso di sparare il segno se ne va")
	_chiudi_volo()
	_via_il_telefono(prima)


func prova_l_asso_ha_il_nome_sul_riquadro_e_la_sua_livrea() -> void:
	var prima: Vector2i = _telefono()
	scena = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	radice.add_child(scena)
	battaglia = Battaglia.new()
	mano = Mano.new()
	Sessione.inizia(battaglia, Campagna.missione(&"op2-m3").duplicate(true), 1, mano)
	Sessione.evento.connect(_senti)
	var id: int = AssiNemici.id_in(battaglia)
	battaglia.entra(&"zero")
	_passi(3)
	var io: Aereo = battaglia.giocatore
	var lui: Aereo = battaglia.mezzo(id) as Aereo
	lui.pos = io.pos + io.avanti() * 500.0
	lui.vel = io.vel
	for x: VistaMezzo in scena.viste.values():
		x.passo_fatto()
		x.stacca()
	scena._process(1.0 / 60.0)
	_passi(2)
	var hud: HudVolo = scena.find_child("Hud", true, false) as HudVolo
	uguale(hud.segni.asso, id, "l'HUD sa chi è l'asso")
	uguale(hud.segni.asso_nome, "KAGAMI", "e come si chiama")
	var segno: Variant = null
	for i: int in hud.segni.quanti:
		if hud.segni.segni[i].id == id:
			segno = hud.segni.segni[i]
	verifica(segno != null and segno.alta > 20.0 + 1.0, "la sua targhetta ha la riga del nome")
	verifica((scena.viste[id] as VistaMezzo).find_child("Scritte", true, false) != null, "è dipinto da asso")
	for x: int in scena.viste:
		if x != id and x != io.id and battaglia.mezzo(x) is Aereo:
			verifica((scena.viste[x] as VistaMezzo).find_child("Scritte", true, false) == null, "gli altri no")
			break
	verifica(lui.scritte.is_empty(), "la simulazione non è toccata")
	_chiudi_volo()
	_via_il_telefono(prima)


func prova_il_tasto_col_dito_e_sulla_tastiera() -> void:
	var b: Banco = Banco.new(radice, "iphone-di-lato")
	for i: int in 16:
		b.hud.aggiorna(1.0 / 60.0)
	var tasto: Control = b.hud.pulsanti[&"bersaglio"]
	verifica(tasto.visible, "col nemico in cielo il tasto con l'occhio c'è")
	var centro: Vector2 = tasto.get_global_rect().get_center()
	verifica(b.comandi.su_un_tasto(centro), "è un tasto del volo")
	b.dito(3, b.centro(tasto), true)
	verifica(b.comandi.guarda_bersaglio(), "tenuto col pollice si guarda il bersaglio")
	b.dito(3, b.centro(tasto), false)
	verifica(not b.comandi.guarda_bersaglio(), "lasciato, non più")
	for codice: Key in [KEY_Y, KEY_TAB]:
		b.tasto(codice, true)
		verifica(b.comandi.guarda_bersaglio(), "il tasto %s lo tiene" % OS.get_keycode_string(codice))
		b.tasto(codice, false)
		verifica(not b.comandi.guarda_bersaglio(), "e lo lascia")
	# mentre si guarda la bomba: un tocco sullo spazio libero torna all'aereo, uno sul fuoco no
	var r: Regia = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate().get_node("Regia") as Regia
	b.ui.regia = r
	r.bomba.attiva = true
	var fuoco: Vector2 = b.centro(b.hud.pulsanti[&"fuoco"])
	b.dito(1, fuoco, true)
	b.dito(1, fuoco, false)
	verifica(r.bomba.attiva, "sparando la vista resta")
	b.dito(2, Vector2(400.0, 120.0), true)
	b.dito(2, Vector2(400.0, 120.0), false)
	verifica(not r.bomba.attiva, "un tocco altrove riporta subito all'aereo")
	b.ui.regia = null
	r.get_parent().free()
	b.smonta()


## il tasto nuovo non va sopra a niente, né sopra l'aereo, con e senza lo sgancio e il tasto del posto, carta piccola e grande
func prova_il_tasto_non_copre_niente() -> void:
	var guardia: Prova = ProvaHud.new()
	guardia.radice = radice
	for formato: String in Banco.FORMATI:
		if Banco.FORMATI[formato][2] == 0:
			continue
		var b: Banco = Banco.new(radice, formato, ProvaHud.Piena.new())
		guardia.call(&"_accendi", b)
		for carico: bool in [true, false]:
			if not carico:
				b.partita.giocatore.carico_rimasto = 0
				b.partita.giocatore.appeso = &""
				b.hud.set(&"_sagome", PackedByteArray())
			for giro: String in ["", " ingranditi"]:
				for i: int in 40:
					b.hud.aggiorna(1.0 / 60.0)
				verifica(b.hud.pulsanti[&"bersaglio"].visible and b.hud.pulsanti[&"sgancio"].visible == carico,
					"%s%s: bersaglio acceso, sgancio %s" % [formato, giro, "acceso" if carico else "spento"])
				for posto: bool in [false, true]:
					b.hud.pulsanti[&"posto"].visible = posto
					b.hud.disponi()
					var dove: String = "%s%s, carico %s, posto %s" % [formato, giro, carico, posto]
					for d: String in guardia.call(&"_difetti", b, formato):
						verifica(not d.contains("Bersaglio"), "%s: %s" % [dove, d])
					# il tasto del posto c'è solo sui grandi aerei: si guardano quelli che ce l'hanno, e qui solo il tasto nuovo
					for tipo: StringName in ([&"b25", &"b26", &"b29", &"pb4y", &"g4m"] if posto else [&"f4u", &"f6f", &"sbd", &"tbf", &"a6m"]):
						for d: String in ProvaHud._pulsanti_sull_aereo(b, tipo):
							verifica(not d.begins_with("bersaglio"), "%s: %s" % [dove, d])
				b.hud.ingrandisci()
		b.smonta()
