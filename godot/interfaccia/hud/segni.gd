extends "res://interfaccia/hud/pezzo.gd"
## I segni sulla scena: collimatore, punto d'anticipo, riquadri dei nemici con distanza e quota, segnetti, amici, frecce ai
## bordi per chi è fuori vista, e il segno ambra su chi è l'obiettivo o sul posto dove andare. Si ricalcolano a ogni fotogramma dalla partita: di un
## mezzo che sparisce non resta niente. Pochi segni:
## - riquadro intero solo al bersaglio scelto, a chi ti attacca e all'obiettivo: mai più di quattro;
## - distanza e quota accanto ai riquadri, su una targhetta scura (si legge sulle nuvole come sul mare); dove i riquadri sono
##   vicini la scrive solo il più importante: la nave da colpire, il bersaglio, poi chi è più vicino;
## - agli altri un segnetto che sfuma con la distanza;
## - oltre tre chilometri niente, salvo bersaglio e obiettivo; bombe e batterie mai, le installazioni solo se vanno difese o colpite;
## - un riquadro che finisce sotto gli strumenti si attenua, un segno piccolo sparisce;
## - sotto i 400 metri sul bersaglio inseguito non c'è niente: né riquadro, né frecce, né distanza. Si deve vedere l'aereo, e i colpi che
##   gli arrivano (Davide, 22/12: «sembra che i colpi li trapassano»); per mirare bastano il collimatore e il punto d'anticipo;
## - sul telefono e sul tablet (`pochi`) la metà di tutto: il riquadro al bersaglio, a un solo assalitore e alla nave da colpire, quattro
##   segnetti sopra e non addosso agli aerei, una freccia per i nemici e una per l'obiettivo, solo la distanza;
## - quattro trattini scattano attorno al collimatore quando un colpo entra, rossi e più grandi quando l'aereo va giù.

const PORTATA_MIRA: float = 1500.0     ## fin qui il nemico principale ha l'anticipo
const CONO: float = 0.7                ## rad dal muso entro cui si sceglie il principale
const RAGGIO_MIRA: float = 6.0 + 2.6   ## m: entro questo scarto i colpi prendono un caccia
const QUANTE_FRECCE: int = 3
const SOPRA_CHI_NON_SI_SA: float = 11.0  ## punti fra un aereo da riconoscere e il suo segno
const PORTATA_SEGNI: float = 3000.0    ## oltre, solo bersaglio e obiettivo
const INTERI: int = 4                  ## riquadri interi insieme
const ASSALITORI: int = 2
const DIST_ATTACCO: float = 1200.0
const VIA_DA: float = 450.0            ## m: chi se ne va ed è più lontano di così si lascia andare
const DA_VICINO: float = 400.0         ## m: più vicino di così sul bersaglio non si disegna niente
const POCHI_SEGNETTI: int = 4          ## sullo schermo a tocco: nemici col segnetto, e metà amici
const FRECCE_OBIETTIVO: int = 2
const DURA_COLPO: float = 0.16         ## s: i trattini del colpo a segno
const DURA_ABBATTUTO: float = 0.55
const VICINE: float = 80.0             ## punti: più vicini di così, scrive uno solo
const AMMUCCHIATI: float = 15.0        ## punti: due segnetti uguali più vicini di così sono uno solo, quello del più vicino
const LARGA_SCRITTA: float = 64.0
const SPAZIO_FRECCIA: float = 30.0     ## punti fra il centro di una freccia e ciò che non deve toccare
const SOTTO_HUD: float = 0.3           ## quanto resta di un segno intero finito sotto uno strumento
const SCURO: Color = Color(0.02, 0.04, 0.05)
const LATO_LUOGO: float = 22.0
const PRIMO_LUOGO: int = -10           ## i posti non sono mezzi: id sotto zero
const RISERVA: int = -100              ## il posto della freccia di riserva
const MUTO_S: float = 2.0              ## s senza un segno da seguire prima che compaia la riserva: un buco fra due segni non la chiama

static var SENZA_ARMI: Armi.Arma = Armi.Arma.new()   ## chi non ha armi fisse ha comunque un mirino

enum Specie { RIQUADRO, PUNTO, AMICO, FRECCIA, MIRA, ANTICIPO, OBIETTIVO, OBIETTIVO_FUORI, LUOGO }


class Segno extends RefCounted:
	var specie: int = 0
	var id: int = -1
	var p: Vector2 = Vector2.ZERO      ## punti
	var lato: float = 0.0
	var angolo: float = 0.0
	var dist: float = 0.0
	var quota: float = 0.0
	var scarto: float = 0.0            ## quota sua meno la mia
	var scritta: bool = false
	var dove: Vector2 = Vector2.ZERO   ## dove sta la scritta rispetto al segno
	var nave: bool = false
	var alta: float = 27.0             ## della scritta: distanza e quota, o solo la distanza per ciò che sta fermo sul mare o a terra
	var colore: Color = Color.WHITE
	var acceso: bool = false           ## anticipo: mira giusta
	var alfa: float = 1.0              ## sfuma con la distanza e sotto gli strumenti
	var alfa_scritta: float = 1.0


var segni: Array[Segno] = []           ## riusati di fotogramma in fotogramma
var quanti: int = 0
var occupati: Array[Rect2] = []        ## gli elementi dell'HUD, in punti: niente scritte sopra
var occupati_tondi: Array[bool] = []   ## quali di quelli sono cerchi
var pollice: Rect2 = Rect2()           ## il cerchio della leva mentre un dito la tiene: lì sotto una freccia non la vede nessuno
var striscia: Rect2 = Rect2()          ## la frase della radio adesso a schermo: le frecce non ci vanno sotto
var bersaglio: int = -1                ## id del nemico principale
var preso: int = -1                    ## id di chi sta nella presa del mirino (`Presa`), -1 = nessuno
var cloche: Vector2 = Vector2.ZERO
var obiettivi: PackedInt32Array = []   ## id dei mezzi da segnare
var luoghi: PackedVector3Array = []    ## posti dove andare, in metri del mondo
var riserva: Dictionary = {}           ## { id, pos } da indicare se da un po' non c'è niente da seguire (Obiettivi.riserva)
var muto: float = 0.0                  ## s da quando sullo schermo non c'è un segno da seguire
var difesi: PackedInt32Array = []      ## installazioni da difendere
var suolo_m: float = 0.0               ## terreno scritto nella missione (vedi `suolo_sotto`)
var pochi: bool = false                ## schermo a tocco: lo spazio è poco e si guarda il cielo
var senza_frecce: bool = false         ## bussola e carta guaste: niente frecce verso ciò che non si vede
var _colpo: float = 0.0                ## secondi che restano ai trattini del colpo a segno
var _abbattuto: bool = false           ## quelli rossi: è andato giù
var _dist_mira: float = 300.0
var _colore_mira: Color = CREMA
var _scritte: Dictionary[int, Array] = {}   ## id -> [distanza, quota, testo distanza, testo quota]
var _vuoto: bool = true
var _figure: Dictionary[StringName, TelaHud.Figura] = {}
var _libera: Rect2 = Rect2()       ## la zona di mezzo senza elementi: lì non serve controllarli uno per uno
var _libera_di: Array[Rect2] = []
var _messe: Array[Rect2] = []
var _molli: Array[Rect2] = []


## la quota da cui si misura l'altezza in un punto: il terreno dove c'è, il mare altrimenti. Se il mondo non ha ancora la
## mappa del teatro vale il terreno scritto nella missione, per chi ci sta sopra [approssimato]
static func suolo_sotto(p: Partita, pos: Vector3, della_missione: float) -> float:
	if p.mondo.mappa.is_empty() and della_missione > 0.0 and pos.y >= della_missione - 3.0:
		return della_missione
	return p.mondo.quota_suolo(pos.x, pos.z)


## bombe, siluri, batterie e aerei su una portaerei non si segnano mai; le installazioni solo se la missione dice di difenderle o di colpirle
func segnabile(m: Mezzo) -> bool:
	if m is Ordigno or m is Batteria or m.visto_come == &"niente":
		return false
	if m is Aereo and (m as Aereo).a_terra and (m as Aereo).modello is Rullaggio and ((m as Aereo).modello as Rullaggio).ponte.nave != null:
		return false                                     # chi sta su un ponte di volo: basta il segno della nave, se no la copre a chi appontando la guarda
	return not m is Installazione or difesi.has(m.id) or obiettivi.has(m.id)


## un caccia o un mitragliere nemico che ha preso di mira il giocatore, gli è vicino e gli punta il muso addosso
static func mi_attacca(a: Aereo, io: Aereo) -> bool:
	if a.squadra == io.squadra or a.intento.bersaglio != io.id:
		return false
	var v: Vector3 = io.pos - a.pos
	var d: float = v.length()
	return d < DIST_ATTACCO and (d < 1.0 or a.avanti().dot(v / d) > 0.5)


## Un nemico che ha finito e torna a casa. Il 22/12 il cerchio dell'anticipo restava su uno Zero senza più colpi, veloce quanto chi gioca:
## chi lo seguiva finiva fuori dalla zona e la missione era «abbandonata» (op3-m2)
static func se_ne_va(p: Partita, a: Aereo) -> bool:
	if not p is Battaglia or not a.pare_nemico(p.giocatore):
		return false
	var g: GruppoMissione = (p as Battaglia).gruppi.get((p as Battaglia).gruppo_di(a.id))
	# chi ha sganciato e poi riceve l'ordine di attaccare non se ne sta andando: op8-s1, i due Zero «tornano» e restavano senza segno (22/12)
	return g != null and (g.via or g.finito.has(a.id) and g.compito.get("tipo", "") != "attacca")


static func sfuma(d: float) -> float:
	return clampf(remap(d, 600.0, PORTATA_SEGNI, 1.0, 0.4), 0.4, 1.0)


func _segno(specie: int, id: int, p: Vector2) -> Segno:
	if quanti == segni.size():
		segni.append(Segno.new())
	var s: Segno = segni[quanti]
	quanti += 1
	s.specie = specie
	s.id = id
	s.p = p
	s.scritta = false
	s.nave = false
	s.acceso = false
	s.alfa = 1.0
	return s


## un colpo del giocatore è entrato (o ha buttato giù il bersaglio): si vede subito, attorno al collimatore
func a_segno(abbattuto: bool) -> void:
	if _colpo > 0.0 and _abbattuto and not abbattuto:
		return
	_abbattuto = abbattuto
	_colpo = DURA_ABBATTUTO if abbattuto else DURA_COLPO


func azzera() -> void:
	muto = 0.0
	riserva = {}
	quanti = 0
	_colpo = 0.0
	bersaglio = -1
	obiettivi.clear()
	luoghi.clear()
	difesi.clear()
	senza_frecce = false
	_scritte.clear()
	queue_redraw()


## dove sta in scena: la vista (già morbida fra due passi) se c'è, altrimenti la posizione della simulazione
func _in_scena(m: Mezzo, scena: ScenaVolo) -> Vector3:
	if scena != null and scena.viste.has(m.id):
		return scena.viste[m.id].global_position
	return Mondo.in_scena(m.pos)


func _schermo(camera: Camera3D, p: Vector3) -> Vector2:
	return camera.unproject_position(p) / k


## il lato del riquadro segue la grandezza vera sullo schermo, fra 18 e 72 punti
func _lato(camera: Camera3D, p: Vector3, s2: Vector2, m: Mezzo) -> float:
	var raggio: float = 90.0 if m is Nave else (40.0 if m is Installazione else 7.0)
	return clampf(_schermo(camera, p + camera.global_basis.x * raggio).distance_to(s2) * 2.0 + 8.0, 18.0, 72.0)


func aggiorna(partita: Partita, camera: Camera3D, scena: ScenaVolo, sicura: Rect2, delta: float) -> void:
	quanti = 0
	bersaglio = -1
	_colpo = maxf(0.0, _colpo - delta)
	var io: Aereo = partita.giocatore if partita != null else null
	if io == null or camera == null or partita.finita:
		if not _vuoto:
			_vuoto = true
			queue_redraw()
		return
	var qui: Vector3 = _in_scena(io, scena)
	var muso: Vector3 = io.avanti()
	if scena != null and scena.viste.has(io.id):
		muso = -scena.viste[io.id].global_basis.z
	var occhio: Transform3D = camera.global_transform.affine_inverse()
	var schermo: Rect2 = Rect2(Vector2.ZERO, dim()).grow(-14.0)
	var dentro: Rect2 = sicura.grow(-6.0)
	if occupati != _libera_di:
		_libera_di = occupati.duplicate()
		_libera = zona_libera(dentro, occupati)
	var principale: Mezzo = null
	var migliore: float = INF
	var colore_nemico: Color = TemaUI.nemico()     # una lettura delle impostazioni, non una a mezzo
	var colore_amico: Color = TemaUI.amico()
	var tutti: Array = []          # [distanza, mezzo, posizione in scena]
	# chi sta nella presa del mirino: i colpi vanno a lui, quindi il bersaglio è lui e il cerchio si accende
	preso = -1
	if partita is Battaglia and io.vivo:
		var b: Battaglia = partita
		preso = b.postazioni.preso if b.postazioni.attivo > 0 else b.presa.chi
	var assalitori: Array = []
	var di_missione: Array = []
	var lasciati: Dictionary[int, bool] = {}      # nemici che se ne vanno: un puntino sbiadito, né cerchio né freccia
	for lista: Array in [partita.aerei, partita.navi, partita.altri]:
		for m: Mezzo in lista:
			if m == io or not m.vivo or not segnabile(m):
				continue
			var mio_obiettivo: bool = obiettivi.has(m.id)
			# chi è ben oltre la portata non costa nemmeno il calcolo della posizione sullo schermo
			if not mio_obiettivo and io.pos.distance_squared_to(m.pos) > (PORTATA_SEGNI + 100.0) * (PORTATA_SEGNI + 100.0):
				continue
			var p: Vector3 = _in_scena(m, scena)
			var v: Vector3 = p - qui
			var d: float = v.length()
			var voce: Array = [d, m, p]
			tutti.append(voce)
			if mio_obiettivo:
				di_missione.append(voce)
			if not m.pare_nemico(io) or not m is Aereo:
				continue
			if d > VIA_DA and not mio_obiettivo and se_ne_va(partita, m as Aereo):
				lasciati[m.id] = true
				if m.id == preso:
					preso = -1
				continue
			if d < PORTATA_MIRA and d > 1.0:
				var a: float = muso.angle_to(v / d)
				var voto: float = -1.0 if m.id == preso else a + d / 4000.0
				if a < CONO and voto < migliore and io.vivo:
					migliore = voto
					principale = m
			if mi_attacca(m as Aereo, io):
				assalitori.append(voce)
	# chi ha il riquadro intero: il bersaglio, chi attacca, l'obiettivo, in quest'ordine
	var interi: PackedInt32Array = []
	if principale != null:
		interi.append(principale.id)
	assalitori.sort_custom(_piu_vicino)
	for i: int in mini(assalitori.size(), 1 if pochi else ASSALITORI):
		if not interi.has((assalitori[i][1] as Mezzo).id):
			interi.append((assalitori[i][1] as Mezzo).id)
	di_missione.sort_custom(_piu_vicino)
	var fermo: int = -1            # la nave o il bersaglio a terra più vicino fra quelli da colpire: uno solo
	for voce: Array in di_missione:
		var m: Mezzo = voce[1]
		if interi.size() >= INTERI or not m.pare_nemico(io) or interi.has(m.id) or (pochi and m is Aereo):
			continue
		if not m is Aereo:
			if fermo >= 0:
				continue
			fermo = m.id
		interi.append(m.id)

	var riquadri: Array[Segno] = []
	var fuori: Array = []
	var ignoti: PackedVector3Array = []    # chi ha già il suo rombo sopra: il posto della missione non lo copre con l'anello
	var segnetti: int = 0
	var amici: int = 0
	tutti.sort_custom(_piu_vicino)     # il posto va ai più vicini
	for voce: Array in tutti:
		var d: float = voce[0]
		var m: Mezzo = voce[1]
		var p: Vector3 = voce[2]
		var nemico: bool = m.pare_nemico(io)
		var intero: bool = interi.has(m.id)
		var mio_obiettivo: bool = obiettivi.has(m.id)
		if d > PORTATA_SEGNI and not intero and not mio_obiettivo:
			continue
		var davanti: bool = not camera.is_position_behind(p)
		var s2: Vector2 = _schermo(camera, p) if davanti else Vector2.ZERO
		if davanti and schermo.has_point(s2):
			var s: Segno
			var mezza: float = clampf(_schermo(camera, p + camera.global_basis.x * 7.0).distance_to(s2), 0.0, 24.0) if m is Aereo else 0.0
			if m == principale and d < DA_VICINO:
				continue
			elif nemico and intero:
				s = _segno(Specie.RIQUADRO, m.id, s2)
				s.lato = _lato(camera, p, s2, m)
				s.colore = colore_nemico
				s.quota = m.pos.y - suolo_sotto(partita, m.pos, suolo_m)
				s.scarto = m.pos.y - io.pos.y
				riquadri.append(s)
			elif nemico:
				segnetti += int(m is Aereo)
				if pochi and m is Aereo and segnetti > POCHI_SEGNETTI:
					continue
				s = _segno(Specie.PUNTO, m.id, s2 + Vector2.UP * (mezza + 9.0) if pochi else s2)
				s.lato = 10.0
				s.colore = AMBRA if mio_obiettivo else colore_nemico
				s.alfa = 1.0 if mio_obiettivo else (0.4 if lasciati.has(m.id) else sfuma(d))
			elif m.visto_come == &"ignoto":                  # sopra e non addosso: è proprio lui che si deve guardare per capire chi è
				ignoti.append(m.pos)
				s = _segno(Specie.PUNTO, m.id, s2 + Vector2.UP * (mezza + SOPRA_CHI_NON_SI_SA))
				s.lato = 10.0
				s.colore = AMBRA
			else:
				amici += int(m is Aereo)
				if pochi and m is Aereo and amici > POCHI_SEGNETTI / 2:
					continue
				s = _segno(Specie.AMICO, m.id, s2)
				s.lato = maxf(6.0, mezza)
				s.colore = colore_amico
				s.alfa = sfuma(d)
			s.nave = m is Nave
			s.alta = 27.0 if m is Aereo and not pochi else 14.0
			s.dist = d
		elif nemico and not senza_frecce and not mio_obiettivo and not lasciati.has(m.id):
			fuori.append([d, m.id, _verso(occhio, p)])

	_sfoltisci(riquadri)

	# le frecce: i nemici fuori vista più vicini
	fuori.sort_custom(_piu_vicino)
	var angoli: PackedFloat32Array = PackedFloat32Array()
	for f: Array in fuori:
		if angoli.size() >= (1 if pochi else QUANTE_FRECCE):
			break
		var a: float = f[2]
		if _gia_li(angoli, a):
			continue
		angoli.append(a)
		var s: Segno = _segno(Specie.FRECCIA, f[1], _sul_bordo(a, dentro))
		s.angolo = a
		s.dist = f[0]
		s.colore = colore_nemico
		s.lato = 1.25 if angoli.size() == 1 else 1.0
	_obiettivi(io, camera, dentro, occhio, di_missione, interi, riquadri, principale, ignoti)
	muto = 0.0 if _c_e_da_seguire(lasciati) else muto + delta
	if muto > MUTO_S and riserva.has("pos"):
		_di_riserva(io, camera, dentro, occhio, riquadri)
	_attenua()
	# collimatore e anticipo: prima delle scritte, che se possono gli stanno fuori
	var reticolo: Rect2 = Rect2()
	var alla_torretta: Battaglia = partita as Battaglia
	if alla_torretta != null and alla_torretta.postazioni.attivo > 0:
		reticolo = _mira_torretta(alla_torretta, io, camera, scena)
	elif io.vivo and not io.a_terra:
		reticolo = _mira(partita, io, principale, camera, scena, qui, muso, delta)
	_scrivi_accanto(riquadri, dentro, reticolo, fermo)
	_dimentica()
	_vuoto = quanti == 0
	queue_redraw()


## una formazione lontana è un mucchio di segni uno sull'altro: dove se ne vedrebbero due attaccati ne resta uno, e dentro un riquadro
## nessuno. Avvicinandosi si separano da soli
func _sfoltisci(riquadri: Array[Segno]) -> void:
	var tenuti: int = 0
	for i: int in quanti:
		var s: Segno = segni[i]
		if (s.specie == Specie.PUNTO or s.specie == Specie.AMICO) and _doppione(s, tenuti, riquadri):
			continue
		segni[i] = segni[tenuti]
		segni[tenuti] = s
		tenuti += 1
	quanti = tenuti


func _doppione(s: Segno, tenuti: int, riquadri: Array[Segno]) -> bool:
	for r: Segno in riquadri:
		if maxf(absf(r.p.x - s.p.x), absf(r.p.y - s.p.y)) < r.lato * 0.5 + 4.0:
			return true
	for i: int in tenuti:
		var t: Segno = segni[i]
		if t.specie == s.specie and t.nave == s.nave and t.colore == s.colore and t.p.distance_squared_to(s.p) < AMMUCCHIATI * AMMUCCHIATI:
			return true
	return false


static func _piu_vicino(a: Array, b: Array) -> bool:
	return a[0] < b[0]


## l'angolo sullo schermo verso un punto fuori vista
static func _verso(occhio: Transform3D, p: Vector3) -> float:
	var l: Vector3 = occhio * p
	var v: Vector2 = Vector2(l.x, -l.y)
	return v.angle() if v.length() > 0.001 else PI / 2.0


static func _gia_li(angoli: PackedFloat32Array, a: float) -> bool:
	for altro: float in angoli:
		if absf(angle_difference(a, altro)) < 0.4:
			return true
	return false


## il segno ambra sugli obiettivi: sopra quelli col riquadro (e sugli amici da coprire), e per i due più vicini fuori
## vista una freccia al bordo (se ancora si può). Lo stesso per i posti: un anello con la distanza
func _obiettivi(io: Aereo, camera: Camera3D, dentro: Rect2, occhio: Transform3D, di_missione: Array, interi: PackedInt32Array, riquadri: Array[Segno],
		principale: Mezzo, ignoti: PackedVector3Array) -> void:
	var angoli: PackedFloat32Array = PackedFloat32Array()
	var amici: int = 0
	# col tocco, se uno da colpire (o da proteggere) si vede già, la freccia per gli altri della stessa specie è di troppo
	var si_vede: Dictionary[bool, bool] = {}
	if pochi:
		for voce: Array in di_missione:
			if not camera.is_position_behind(voce[2]) and dentro.has_point(_schermo(camera, voce[2])):
				si_vede[(voce[1] as Mezzo).pare_nemico(io)] = true
	for voce: Array in di_missione:
		var m: Mezzo = voce[1]
		var p: Vector3 = voce[2]
		var davanti: bool = not camera.is_position_behind(p)
		var s2: Vector2 = _schermo(camera, p) if davanti else Vector2.ZERO
		if davanti and dentro.has_point(s2):
			if not m.pare_nemico(io):
				amici += 1
				if amici > 2:
					continue
			elif not interi.has(m.id) or (m == principale and voce[0] < DA_VICINO):
				continue
			var s: Segno = _segno(Specie.OBIETTIVO, m.id, s2)
			s.lato = _lato(camera, p, s2, m)
			s.dist = voce[0]
		elif not si_vede.has(m.pare_nemico(io)):
			_fuori_vista(m.id, voce[0], _verso(occhio, p), dentro, angoli)
	for i: int in luoghi.size():
		var p: Vector3 = Mondo.in_scena(luoghi[i])
		var d: float = io.pos.distance_to(luoghi[i])
		var s2: Vector2 = _schermo(camera, p) if not camera.is_position_behind(p) else Vector2.INF
		if s2.is_finite() and dentro.has_point(s2):
			if _segnato(ignoti, luoghi[i]):
				continue
			var s: Segno = _segno(Specie.LUOGO, PRIMO_LUOGO - i, s2)
			s.lato = LATO_LUOGO
			s.dist = d
			s.colore = AMBRA
			s.alta = 14.0
			riquadri.append(s)
		else:
			_fuori_vista(PRIMO_LUOGO - i, d, _verso(occhio, p), dentro, angoli)


func _c_e_da_seguire(lasciati: Dictionary[int, bool]) -> bool:
	for i: int in quanti:
		if segni[i].specie not in [Specie.AMICO, Specie.MIRA] and not lasciati.has(segni[i].id):
			return true
	return false


## un segno solo, con la distanza: il posto o l'aereo a cui andare
func _di_riserva(io: Aereo, camera: Camera3D, dentro: Rect2, occhio: Transform3D, riquadri: Array[Segno]) -> void:
	var p: Vector3 = Mondo.in_scena(riserva["pos"])
	var d: float = io.pos.distance_to(riserva["pos"])
	var s2: Vector2 = _schermo(camera, p) if not camera.is_position_behind(p) else Vector2.INF
	if s2.is_finite() and dentro.has_point(s2):
		var s: Segno = _segno(Specie.LUOGO, riserva["id"], s2)
		s.lato = LATO_LUOGO
		s.dist = d
		s.colore = AMBRA
		s.alta = 14.0
		riquadri.append(s)
	else:
		_fuori_vista(riserva["id"], d, _verso(occhio, p), dentro, PackedFloat32Array())


## in quel posto c'è uno sconosciuto che ha già il suo segno (il posto si rilegge qualche volta al secondo: basta che sia vicino)
static func _segnato(ignoti: PackedVector3Array, posto: Vector3) -> bool:
	for p: Vector3 in ignoti:
		if p.distance_squared_to(posto) < 150.0 * 150.0:
			return true
	return false


func _fuori_vista(id: int, d: float, angolo: float, dentro: Rect2, angoli: PackedFloat32Array) -> void:
	if senza_frecce or angoli.size() >= (1 if pochi else FRECCE_OBIETTIVO) or _gia_li(angoli, angolo):
		return
	angoli.append(angolo)
	var s: Segno = _segno(Specie.OBIETTIVO_FUORI, id, _sul_bordo(angolo, dentro))
	s.angolo = angolo
	s.dist = d


## l'ingombro di un segno che sta sul mezzo, in punti
static func ingombro(s: Segno) -> Rect2:
	match s.specie:
		Specie.RIQUADRO, Specie.LUOGO:
			return Rect2(s.p - Vector2(s.lato, s.lato) / 2.0, Vector2(s.lato, s.lato))
		Specie.AMICO:
			return Rect2(s.p.x - 6.0, s.p.y - s.lato / 2.0 - 12.0, 12.0, 11.0)
		Specie.OBIETTIVO:
			return Rect2(s.p.x - 9.0, s.p.y - s.lato / 2.0 - 24.0, 18.0, 17.0)
		Specie.PUNTO:
			return Rect2(s.p - Vector2(8, 6), Vector2(16, 12)) if s.nave else Rect2(s.p - Vector2(5, 5), Vector2(10, 10))
	return Rect2()


## un rettangolo di `dentro` che non tocca nessun elemento: per ogni elemento si taglia il lato che costa meno
static func zona_libera(dentro: Rect2, elementi: Array[Rect2]) -> Rect2:
	var z: Rect2 = dentro
	for o: Rect2 in elementi:
		if not z.intersects(o):
			continue
		var tagli: Array[Rect2] = [
			Rect2(z.position, Vector2(z.size.x, o.position.y - z.position.y)), Rect2(z.position, Vector2(o.position.x - z.position.x, z.size.y)),
			Rect2(z.position.x, o.end.y, z.size.x, z.end.y - o.end.y), Rect2(o.end.x, z.position.y, z.end.x - o.end.x, z.size.y)]
		var meglio: Rect2 = Rect2()
		for t: Rect2 in tagli:
			if t.size.x > 0.0 and t.size.y > 0.0 and t.get_area() > meglio.get_area():
				meglio = t
		z = meglio
	return z


## se il riquadro tocca uno degli elementi dell'HUD (i tondi per quello che sono)
func coperto(r: Rect2) -> bool:
	if _libera.encloses(r):
		return false
	for i: int in occupati.size():
		var o: Rect2 = occupati[i]
		if not o.intersects(r):
			continue
		if not occupati_tondi[i]:
			return true
		var c: Vector2 = o.get_center()
		if c.clamp(r.position, r.end).distance_to(c) < o.size.x / 2.0:
			return true
	return false


func _attenua() -> void:
	for i: int in quanti:
		var s: Segno = segni[i]
		if s.specie == Specie.FRECCIA or s.specie == Specie.OBIETTIVO_FUORI or not coperto(ingombro(s)):
			continue
		s.alfa = s.alfa * SOTTO_HUD if s.specie in [Specie.RIQUADRO, Specie.OBIETTIVO, Specie.LUOGO] else 0.0


## la distanza accanto ai riquadri interi: sotto; se lì c'è altro, sopra, a destra o a sinistra. Fra riquadri vicini la scrive
## solo il più importante: `fermo` (la nave o la cosa a terra da colpire), il bersaglio, poi il più vicino
func _scrivi_accanto(riquadri: Array[Segno], dentro: Rect2, reticolo: Rect2, fermo: int) -> void:
	riquadri.sort_custom(func(a: Segno, b: Segno) -> bool:
		var ra: int = 0 if a.id == fermo else (1 if a.id == bersaglio else 2)
		var rb: int = 0 if b.id == fermo else (1 if b.id == bersaglio else 2)
		return ra < rb or (ra == rb and a.dist < b.dist))
	_messe.clear()
	for i: int in quanti:
		if segni[i].specie in [Specie.RIQUADRO, Specie.OBIETTIVO, Specie.LUOGO]:
			_messe.append(ingombro(segni[i]))
	# gli ostacoli «morbidi», da scansare se si può: il collimatore e i segnetti
	_molli.clear()
	_molli.append(reticolo)
	for i: int in quanti:
		if segni[i].specie == Specie.PUNTO:
			_molli.append(Rect2(segni[i].p - Vector2(5, 5), Vector2(10, 10)))
	for n: int in riquadri.size():
		var s: Segno = riquadri[n]
		var da_solo: bool = true
		for prima: int in n:
			da_solo = da_solo and not (riquadri[prima].scritta and riquadri[prima].p.distance_to(s.p) < VICINE)
		if not da_solo:
			continue
		var sotto: float = s.lato / 2.0 + 3.0
		var alta: float = s.alta
		var posti: Array[Vector2] = [Vector2(0, sotto), Vector2(0, -sotto - alta), Vector2(sotto + 36.0, -alta / 2.0), Vector2(-sotto - 36.0, -alta / 2.0)]
		# chi sta dentro il collimatore scrive sopra o sotto l'anello, non attraverso
		if reticolo.has_point(s.p):
			posti.append(Vector2(0, reticolo.position.y - s.p.y - alta - 2.0))
			posti.append(Vector2(0, reticolo.end.y - s.p.y + 2.0))
		s.scritta = true
		s.dove = posti[0]
		s.alfa_scritta = 0.0           # se non c'è un posto libero non si scrive: mezza targhetta sotto uno strumento non si legge
		# due giri: il primo fuori anche dagli ostacoli morbidi, il secondo si accontenta
		for giro: int in posti.size() * 2:
			var q: Vector2 = posti[giro % posti.size()]
			var r: Rect2 = Rect2(s.p.x + q.x - LARGA_SCRITTA / 2.0, s.p.y + q.y, LARGA_SCRITTA, alta)
			if (giro >= posti.size() or _sgombro(r)) and _libero(r, dentro):
				s.dove = q
				s.alfa_scritta = 1.0
				_messe.append(r)
				break


func _sgombro(r: Rect2) -> bool:
	for o: Rect2 in _molli:
		if o.intersects(r):
			return false
	return true


func _libero(r: Rect2, dentro: Rect2) -> bool:
	if not dentro.encloses(r) or coperto(r):
		return false
	for o: Rect2 in _messe:
		if o.intersects(r):
			return false
	return true


## il punto della freccia: su un'ellisse dentro l'area sicura, ritirata finché non scansa gli elementi dell'HUD
func _sul_bordo(angolo: float, dentro: Rect2) -> Vector2:
	var c: Vector2 = dim() / 2.0
	var raggi: Vector2 = Vector2(minf(c.x - dentro.position.x, dentro.end.x - c.x), minf(c.y - dentro.position.y, dentro.end.y - c.y)) - Vector2(22, 26)
	var t: float = 1.0
	var p: Vector2 = c
	while t > 0.3:
		p = c + Vector2(cos(angolo), sin(angolo)) * raggi * t
		var q: Rect2 = Rect2(p, Vector2.ZERO).grow(SPAZIO_FRECCIA)
		if not coperto(q) and not striscia.intersects(q) and not _sotto_il_pollice(p):
			break
		t -= 0.05
	return p


func _sotto_il_pollice(p: Vector2) -> bool:
	return pollice.has_area() and p.distance_to(pollice.get_center()) < pollice.size.x / 2.0 + SPAZIO_FRECCIA / 2.0


## l'arma con cui si mira: quella che fa più danno al secondo fra chi ha ancora colpi. Nello Zero sono i 20 mm finché durano
static func gruppo_che_conta(io: Aereo) -> Armi.Gruppo:
	var meglio: Armi.Gruppo = null
	var quanto: float = 0.0
	var d: Danni = io.danni as Danni
	if d != null and d.armamento != null:
		for g: Armi.Gruppo in d.armamento.gruppi:
			var fa: float = g.arma.danno * g.arma.cadenza_vera * g.bocche.size()
			if g.colpi > 0 and fa > quanto:
				meglio = g
				quanto = fa
	return meglio


## dove portare il mirino perché i colpi arrivino insieme al nemico: conta quanto corre quell'arma (i 20 mm dello Zero un terzo
## meno di una Browning), l'aria che la frena come in `Balistica`, la caduta, e la velocità dell'aereo, che in virata non va dove
## guarda il muso
static func punto_di_tiro(io: Aereo, qui: Vector3, p: Vector3, vel: Vector3) -> Vector3:
	var g: Armi.Gruppo = gruppo_che_conta(io)
	var arma: Armi.Arma = g.arma if g != null else SENZA_ARMI
	var freno: float = arma.resistenza * MondoSim.densita_relativa(io.pos.y)
	var meta: Vector3 = p - qui
	var tiro: Vector3 = meta
	for giro: int in 5:
		var verso: Vector3 = meta.normalized()
		var spinta: float = verso.dot(io.vel)
		var parte: float = spinta + sqrt(maxf(1.0, arma.velocita * arma.velocita - io.vel.length_squared() + spinta * spinta))
		var t: float = minf((exp(freno * meta.length()) - 1.0) / (freno * parte), arma.vita)
		tiro = verso * parte - io.vel
		meta = p + vel * t - qui + Vector3(0.0, 0.5 * Numeri.G * t * t, 0.0)
	# le canne guardano un filo più su del muso, per la caduta alla convergenza: quel filo non lo deve aggiungere chi mira
	var alzo: float = 0.0
	if g != null:
		var lontano: float = (io.danni as Danni).armamento.convergenza
		alzo = 0.5 * Numeri.G * lontano * pow((1.0 + 0.5 * arma.resistenza * lontano) / arma.velocita, 2.0)
	return qui + (tiro.normalized() - io.assetto * Vector3.UP * alzo) * qui.distance_to(p)


func _mira(partita: Partita, io: Aereo, principale: Mezzo, camera: Camera3D, scena: ScenaVolo, qui: Vector3, muso: Vector3, delta: float) -> Rect2:
	var voluta: float = 300.0
	var anticipo: Vector3 = Vector3.ZERO
	var dentro: bool = false
	if principale != null:
		bersaglio = principale.id
		var p: Vector3 = _in_scena(principale, scena)
		voluta = qui.distance_to(p)
		anticipo = punto_di_tiro(io, qui, p, principale.vel)
		var lungo: float = (anticipo - qui).dot(muso)
		dentro = principale.id == preso or lungo > 0.0 and ((anticipo - qui) - muso * lungo).length() < RAGGIO_MIRA
	_dist_mira += (clampf(voluta, 100.0, PORTATA_MIRA) - _dist_mira) * (1.0 - exp(-delta * 6.0))
	var centro: Vector3 = qui + muso * _dist_mira
	if camera.is_position_behind(centro):
		return Rect2()
	_colore_mira = TemaUI.ROSSO if dentro else (AMBRA if principale != null and voluta < 600.0 else CREMA)
	var m: Segno = _segno(Specie.MIRA, -1, _schermo(camera, centro))
	m.acceso = dentro
	m.colore = _colore_mira
	if principale != null and not camera.is_position_behind(anticipo):
		var a: Segno = _segno(Specie.ANTICIPO, principale.id, _schermo(camera, anticipo))
		a.acceso = dentro
		a.colore = TemaUI.nemico()
	return Rect2(m.p, Vector2.ZERO).grow(28.0)


## alla torretta il mirino sta dove puntano le canne, al centro della vista; chi è nel tiro aiutato lo accende, e il puntino dice dove
## vanno i colpi. Al traguardo di puntamento non c'è: lì vale il cerchio di caduta (`Caduta`)
func _mira_torretta(b: Battaglia, io: Aereo, camera: Camera3D, scena: ScenaVolo) -> Rect2:
	var posto: Postazioni.Posto = b.postazioni.posto()
	if posto == null or posto.torretta < 0 or not io.vivo:
		return Rect2()
	var centro: Vector3 = camera.global_position + b.postazioni.direzione(io) * PORTATA_MIRA
	if camera.is_position_behind(centro):
		return Rect2()
	_colore_mira = TemaUI.ROSSO if preso >= 0 else CREMA
	var m: Segno = _segno(Specie.MIRA, -1, _schermo(camera, centro))
	m.acceso = preso >= 0
	m.colore = _colore_mira
	var t: Armi.Torretta = (io.danni as Danni).armamento.torrette[posto.torretta]
	for a: Aereo in b.aerei:
		if a.id != preso or not a.vivo:
			continue
		bersaglio = a.id
		var qui: Vector3 = _in_scena(a, scena)
		var la: Vector3 = Armi.versore_di_tiro(io.pos + io.assetto * t.pos, a.pos, a.vel, io.vel, t.arma)
		var punto: Vector3 = camera.global_position + la * camera.global_position.distance_to(qui)
		if not camera.is_position_behind(punto):
			var s: Segno = _segno(Specie.ANTICIPO, a.id, _schermo(camera, punto))
			s.acceso = true
			s.colore = TemaUI.nemico()
	return Rect2(m.p, Vector2.ZERO).grow(28.0)


func _dimentica() -> void:
	if _scritte.is_empty():
		return
	var vivi: Dictionary[int, bool] = {}
	for i: int in quanti:
		vivi[segni[i].id] = true
	for id: int in _scritte.keys():
		if not vivi.has(id):
			_scritte.erase(id)


static func distanza(d: float) -> String:
	if d < 1000.0:
		return "%d M" % maxi(10, roundi(d / 10.0) * 10)
	return "%.1f KM" % (d / 1000.0)


# ---------------------------------------------------------------- le figure, disegnate una volta sola

func _rombo(r: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(0, -r), Vector2(r, 0), Vector2(0, r), Vector2(-r, 0)])


## un segno di poche righe: `che` dice quale; il pieno è bianco (si tinge), il bordo scuro
func _figura(che: StringName) -> TelaHud.Figura:
	var f: TelaHud.Figura = _figure.get(che)
	if f == null:
		f = figura("segno|" + che, _riquadro_figura(che), func(p: Control) -> void: _disegna_figura(p, che))
		_figure[che] = f
	return f


## quanto posto serve a ogni figura, in punti attorno al suo centro: l'immagine dell'HUD non ne spreca
static func _riquadro_figura(che: StringName) -> Rect2:
	match che:
		&"arco":
			return Rect2(35, -16, 10, 32)
		&"obiettivo":
			return Rect2(-15, -21, 30, 29)
		&"freccia":
			return Rect2(-20, -20, 40, 40)
		&"obiettivo_cerchio":
			return Rect2(-20, -20, 40, 40)
	return Rect2(-13, -13, 26, 26)


func _disegna_figura(p: Control, che: StringName) -> void:
	match che:
		&"segnetto":
			p.call(&"poli", _rombo(4.5), Color.WHITE, Color(0, 0, 0, 0.8), 1.2)
		&"scafo":
			p.call(&"poli", PackedVector2Array([Vector2(-8, -1), Vector2(8, -1), Vector2(5, 4), Vector2(-6, 4)]), Color.WHITE, Color(0, 0, 0, 0.8), 1.2)
			p.call(&"rett", Rect2(-2, -5, 4, 4), Color.WHITE)
		&"amico":
			p.call(&"poli", PackedVector2Array([Vector2(-6, -5), Vector2(0, -1), Vector2(6, -5), Vector2(0, 4)]), Color.WHITE, Color(0, 0, 0, 0.8), 1.2)
		&"obiettivo":
			# due frecce ambra che indicano in giù, sopra il mezzo
			for y: float in [-9.0, 0.0]:
				var v: PackedVector2Array = PackedVector2Array([Vector2(-9, y - 6), Vector2(0, y + 1), Vector2(9, y - 6)])
				p.call(&"spezzata", v, Color(SCURO, 0.8), 5.4)
				p.call(&"spezzata", v, AMBRA, 3.0)
		&"obiettivo_cerchio":
			p.call(&"anello", Vector2.ZERO, 16.0, Color(SCURO, 0.65), 3.6)
			p.call(&"anello", Vector2.ZERO, 16.0, AMBRA, 2.0)
		&"luogo":
			p.call(&"anello", Vector2.ZERO, 8.0, Color(SCURO, 0.65), 3.6)
			p.call(&"anello", Vector2.ZERO, 8.0, AMBRA, 2.0)
		&"obiettivo_punta":
			p.call(&"poli", PackedVector2Array([Vector2(9, 0), Vector2(-5, -7), Vector2(-1, 0), Vector2(-5, 7)]), AMBRA, Color(SCURO, 0.85), 1.2)
		&"freccia":
			p.call(&"poli", PackedVector2Array([Vector2(16, 0), Vector2(-7, -11), Vector2(-2, 0), Vector2(-7, 11)]), Color.WHITE, Color(SCURO, 0.85), 1.6)
		&"anticipo_filo", &"anticipo_ombra":
			var chiuso: PackedVector2Array = _rombo(8.0)
			chiuso.append(chiuso[0])
			p.call(&"spezzata", chiuso, Color.WHITE, 1.8 if che == &"anticipo_filo" else 3.6)
		&"arco":
			p.call(&"arco", Vector2.ZERO, 40.0, -0.3, 0.3, Color.WHITE, 1.2)
		&"su", &"giu":
			var v: float = -4.0 if che == &"su" else 4.0
			p.call(&"poli", PackedVector2Array([Vector2(0, v), Vector2(-4, -v), Vector2(4, -v)]), CREMA, Color(0, 0, 0, 0.8))


func cataloga() -> void:
	_figure.clear()
	for che: StringName in [&"segnetto", &"scafo", &"amico", &"obiettivo", &"obiettivo_cerchio", &"obiettivo_punta", &"luogo", &"freccia",
			&"anticipo_filo", &"anticipo_ombra", &"arco", &"su", &"giu"]:
		_figura(che)
	for w: float in [1.4, 1.6, 2.4]:
		for spesso: float in [w, w + 1.8]:
			tela.linea(spesso, false)
			tela.linea(spesso, true)
	for w: float in [2.2, 4.0, 3.2, 5.0]:
		tela.linea(w, false)
	anello_figura(24.0, 1.4)
	anello_figura(24.0, 3.0)
	tondo_figura(2.9)
	tondo_figura(1.7)
	tondo_figura(1.8)
	tela.bianco()
	cifre(13, "0123456789 .MK")
	cifre(11, "0123456789-")


## la targhetta accanto al riquadro: distanza, e quota con il triangolo (su = più alto di me, giù = più basso). Il filo a
## sinistra ha il colore del segno; i numeri sono sempre chiari su scuro
func _etichetta(s: Segno, centro: Vector2, alfa: float) -> void:
	var c: Array = _scritte.get_or_add(s.id, [-1, -1, "", ""])
	var d: int = roundi(s.dist / 10.0)
	var q: int = roundi(s.quota / 10.0)
	if c[0] != d:
		c[0] = d
		c[2] = distanza(s.dist)
	if c[1] != q:
		c[1] = q
		c[3] = str(q * 10)
	var due: bool = s.alta > 20.0
	var l: float = tela.largo_cifre(c[3], cifre(11)) / k if due else 0.0
	var larga: float = maxf(tela.largo_cifre(c[2], cifre(13)) / k, l + 14.0) + 12.0
	barra(Rect2(centro.x - larga / 2.0, centro.y, larga, s.alta), Color(NOTTE, 0.66 * alfa))
	barra(Rect2(centro.x - larga / 2.0, centro.y, 2.0, s.alta), Color(s.colore, alfa))
	numero(c[2], centro + Vector2(1, 7), 13, Color(CREMA, alfa), false)
	if not due:
		return
	numero(c[3], centro + Vector2(6, 20), 11, Color(CREMA, alfa), false)
	var t: Vector2 = centro + Vector2(6 - l / 2.0 - 7.0, 20)
	if absf(s.scarto) < 50.0:
		barra(Rect2(t - Vector2(3, 1), Vector2(6, 2)), Color(CREMA, alfa))
	else:
		timbro(_figura(&"su" if s.scarto > 0.0 else &"giu"), t, Color(1, 1, 1, alfa))


## un tratto scuro sotto e uno colorato sopra: si legge sul cielo chiaro come sul mare
func _doppio(a: Vector2, b: Vector2, col: Color, spesso: float) -> void:
	tratto(a, b, Color(SCURO, 0.7 * col.a), spesso + 1.8)
	tratto(a, b, col, spesso)


## i trattini del colpo a segno: partono larghi e si stringono spegnendosi
func _trattini(p: Vector2) -> void:
	var t: float = _colpo / (DURA_ABBATTUTO if _abbattuto else DURA_COLPO)
	var da: float = (13.0 if _abbattuto else 9.0) + 5.0 * t
	var lunghi: float = 13.0 if _abbattuto else 8.0
	var col: Color = Color(TemaUI.ROSSO if _abbattuto else Color.WHITE, minf(1.0, t * 2.0))
	for i: int in 4:
		var v: Vector2 = Vector2.from_angle(PI * 0.25 + i * PI * 0.5)
		_doppio(p + v * da, p + v * (da + lunghi), col, 3.2 if _abbattuto else 2.2)


func _draw() -> void:
	for i: int in quanti:
		var s: Segno = segni[i]
		if s.alfa <= 0.0:
			continue
		var p: Vector2 = s.p
		var tinta: Color = Color(s.colore, s.alfa)
		match s.specie:
			Specie.RIQUADRO:
				var h: float = s.lato / 2.0
				var l: float = maxf(5.0, s.lato * 0.28)
				var forte: float = 2.4 if s.id == bersaglio else 1.6
				for v: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var a: Vector2 = p + v * h
					_doppio(a, a - Vector2(v.x * l, 0), tinta, forte)
					_doppio(a, a - Vector2(0, v.y * l), tinta, forte)
				if s.scritta and s.alfa_scritta > 0.0:
					_etichetta(s, p + s.dove, s.alfa_scritta)
			Specie.PUNTO:
				timbro(_figura(&"scafo" if s.nave else &"segnetto"), p, tinta)
			Specie.OBIETTIVO:
				timbro(_figura(&"obiettivo"), p + Vector2(0, -s.lato / 2.0 - 9.0), Color(1, 1, 1, s.alfa))
			Specie.LUOGO:
				timbro(_figura(&"luogo"), p, Color(1, 1, 1, s.alfa))
				timbro(_figura(&"obiettivo"), p + Vector2(0, -s.lato / 2.0 - 9.0), Color(1, 1, 1, s.alfa))
				if s.scritta and s.alfa_scritta > 0.0:
					_etichetta(s, p + s.dove, s.alfa_scritta)
			Specie.OBIETTIVO_FUORI:
				timbro(_figura(&"obiettivo_cerchio"), p)
				girato(_figura(&"obiettivo_punta"), p, s.angolo)
			Specie.AMICO:
				timbro(_figura(&"amico"), p + Vector2(0, -s.lato / 2.0 - 7.0), tinta)
			Specie.FRECCIA:
				girato(_figura(&"freccia"), p, s.angolo, s.colore, s.lato)
			Specie.MIRA:
				var col: Color = s.colore
				if s.acceso:
					col.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() / 70.0)
				cerchio_vuoto(p, 24.0, Color(SCURO, 0.65 * col.a), 3.0)
				cerchio_vuoto(p, 24.0, col, 1.4)
				for v: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
					_doppio(p + v * 20.0, p + v * 30.0, col, 1.4)
				tondo_pieno(p, 2.9, Color(SCURO, 0.7))
				tondo_pieno(p, 1.7, col)
				if _colpo > 0.0:
					_trattini(p)
				# quanto si tira la cloche: una tacca fuori dall'anello, lunga quanto è piegata
				var f: float = minf(1.0, cloche.length())
				if f >= 0.05 and not pochi:     # col dito la leva si vede già sotto il pollice
					var a: float = atan2(-cloche.y, cloche.x)
					var alone: Color = Color(col, 0.35 + 0.6 * f)
					girato(_figura(&"arco"), p, a, alone)
					_doppio(p + Vector2.from_angle(a) * 40.0, p + Vector2.from_angle(a) * (44.0 + 8.0 * f), alone, 2.2)
			Specie.ANTICIPO:
				if s.acceso:          # mira giusta: un punto e basta, sotto c'è l'aereo
					tondo_pieno(p, 2.9, Color(SCURO, 0.7))
					tondo_pieno(p, 1.8, s.colore)
				else:
					timbro(_figura(&"anticipo_ombra"), p, Color(SCURO, 0.7))
					timbro(_figura(&"anticipo_filo"), p, s.colore)
					tondo_pieno(p, 1.8, s.colore)
