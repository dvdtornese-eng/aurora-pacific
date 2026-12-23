class_name BattagliaSfondo
extends Node3D
## La battaglia viva attorno a chi gioca, in ogni modo di gioco: flotte che si sparano, duelli, bombardieri nella contraerea, cannoni
## e scoppi sulle isole, mezzi da sbarco. Si vede e basta: non entra nella simulazione, non sta sul radar e non vince né perde le
## missioni (chi gioca può però abbattere un caccia giapponese di sfondo o affondare una nave con le bombe). La scena la scrive
## `copione.gd`; qui si disegna, con un MultiMesh per modello (copie leggere in modelli/, strumenti/effetti/cuoci_sfondo.gd).
## Le posizioni sono in coordinate VERE: il nodo sta in -origine.

const MODELLI: String = "res://effetti/sfondo/modelli/"
const VERNICE: Shader = preload("res://mezzi/materiali/vernice.gdshader")
const SCIA: Shader = preload("res://effetti/sfondo/scia.gdshader")
const POLVERE: Shader = preload("res://effetti/sfondo/polvere.gdshader")
const SBARRAMENTO: Shader = preload("res://effetti/sfondo/sbarramento.gdshader")
const NUVOLE_TELEFONO: int = 56       ## scoppi di contraerea in cielo insieme (una chiamata sola)
const NUVOLE: int = 90
const VOLI_GIAPPONE: int = 10         ## posti per gli aerei che passano vicino, per parte
const VOLI_USA: int = 6
const GRANDI_A_TERRA: float = 1.7       ## carri e jeep più grandi del vero: a qualche centinaio di metri sarebbero puntini
const POLVERE_MISURE := Vector2(9.0, 34.0)
const SCOPPI_TELEFONO: int = 14       ## effetti interi insieme, solo per lo sfondo: non ruba posto agli scoppi della battaglia vera
const SCOPPI_PC: int = 24
const RICENTRA: float = 1000.0        ## un duello più lontano di così da chi gioca si sposta davanti a lui
const DERIVA: float = 0.93            ## quanto i duelli seguono la corsa di chi gioca: restano attorno più a lungo
const SCANSA: float = 55.0            ## un aereo di sfondo non si avvicina più di così
const DA_VICINO: float = 170.0        ## più lontano di così un aereo di sfondo è disegnato più grande (fino a INGRANDITO), o è un puntino
const INGRANDITO: float = 3.3
const COLPI_PER_CADERE: int = 4
const PERIODO_FRONTE: float = 1.1     ## secondi fra due scoppi a terra
const SCIA_MISURE := Vector2(46.0, 520.0)

var scoppi: Scoppi = Scoppi.new()
var traccianti: Traccianti
var nastri: Nastri
var colonne: Colonne
var suolo: Callable                   ## (pos) -> quota del terreno o 0
var viste: Dictionary[int, VistaMezzo] = {}
var rumore: Callable                  ## (pos, forza): fa sentire uno scoppio lontano; lo collega effetti.gd
var _ultimo_botto: float = -100.0
var giocatore: int = -1
var copione: CopioneSfondo
var bolla: BollaSfondo                ## quello che succede attorno a chi gioca (niente a scuola)
var scossa: Callable                  ## (pos, forza): scuote lo schermo per uno scoppio vicino; lo collega effetti.gd
var _nuvole: MultiMesh
var _prossima_nuvola: int = 0
var nuvole_fatte: int = 0                ## per le prove (senza schermo il motore non conserva i dati delle copie)
var _voli_modello: Array[String] = ["", ""]      ## [USA, Giappone]
var _voli_primo: Array[int] = [0, 0]
var _voli_posto: Dictionary[String, int] = {}
var _voli_dati: int = 0
var _voli_dati_usa: int = 0
var _scoppi_telefono: bool = false
var _camera: Camera3D
var _mm: Dictionary[String, MultiMesh] = {}
var _nodi: Array[Node] = []
var _scie: MultiMesh
var _navi_posto: Array[Array] = []       ## [modello, indice] per ogni nave del copione
var _duelli_posto: Array[Array] = []     ## [modello preda, indice, modello cacciatore, indice]
var _stormi_posto: Array[Array] = []     ## per stormo: [modello, primo indice]
var _barche_posto: Array[int] = []
var _cannoni_posto: Array[int] = []
var _colonne_posto: Array[Array] = []     ## per colonna: [modello, indice] di ogni mezzo
var _strada: Dictionary[int, float] = {}  ## metri fatti al fotogramma prima, per mezzo: se calano è arrivato in fondo
var _polveri: MultiMesh
var _caduti: Dictionary[String, Dictionary] = {}      ## chiave di un aereo -> {t, p, v}: l'ha abbattuto chi gioca (o il copione)
var _colpi: Dictionary[String, int] = {}
var _finiti: Dictionary[String, int] = {}             ## per chiave: il giro di duello in cui è già scoppiato a terra
var _mira: Array[Array] = []             ## aerei in volo questo fotogramma: [chiave, pos, vel, squadra]
var _turni: Dictionary[String, int] = {}
var _in_coda: Array[Array] = []          ## [ora, Callable]
var _rovinati: Dictionary[int, bool] = {}
var _prossimo_fumo: int = 0
var _qui := Vector3.ZERO                 ## dov'è chi gioca (o chi guarda)
var _vel_qui := Vector3.ZERO
var _acceso: bool = false
var _prima: float = 0.0                  ## ora del fotogramma di prima


func _init() -> void:
	add_child(scoppi)


func imposta_profilo(p: ProfiloGrafico) -> void:
	_scoppi_telefono = p.leggero()
	scoppi.posti_voluti = SCOPPI_TELEFONO if _scoppi_telefono else SCOPPI_PC
	scoppi.imposta_profilo(p)


func imposta_camera(c: Camera3D) -> void:
	_camera = c
	scoppi.imposta_camera(c)


## `missione` è il dizionario della missione o del volo libero; si chiama quando la partita comincia
func prepara(p: Partita, missione: Dictionary) -> void:
	togli()
	if p == null or p.giocatore == null or not missione.get("sfondo", true):      # «sfondo: false»: lì si vede solo ciò che si può colpire
		return
	var id: String = String(p.missione)
	var partenza: Vector3 = p.giocatore.pos
	var area: Dictionary = missione.get("area", {})
	var c: Array = area.get("centro", [partenza.x, partenza.z])
	var vere := PackedVector3Array()
	for n: Mezzo in p.navi:
		vere.append(n.pos)
	var mondo: MondoSim = p.mondo
	copione = CopioneSfondo.componi({
		"seme": hash([id, p.seme]), "centro": Vector3(c[0], 0.0, c[1]), "partenza": partenza,
		"quota": func(x: float, z: float) -> float: return mondo.quota_suolo(x, z),
		"evita": vere, "epoca": CopioneSfondo.epoca(id, String(p.giocatore.tipo)),
		"telefono": _scoppi_telefono, "senza": CopioneSfondo.senza(id),
	})
	if not (CopioneSfondo.senza(id).has("bolla")):
		bolla = BollaSfondo.new(hash([id, p.seme, "bolla"]), _scoppi_telefono)
	# dove carri e jeep sono veri (agenti), le colonne dipinte non ci vogliono
	if p.altri.any(func(m: Mezzo) -> bool: return m.tipo in TipiAgenti.LEGGERI):
		copione.colonne.clear()
	var e: int = CopioneSfondo.epoca(id, String(p.giocatore.tipo))
	for squadra: int in 2:
		_voli_modello[squadra] = CopioneSfondo.CACCIA[e][squadra][0]
	_monta()
	_prima = Mondo.tempo
	_acceso = true


## ricomincia da capo quello che è in corso (scoppi, abbattuti, raffiche): la scena resta. Lo chiama anche chi rivede una partita
func svuota() -> void:
	scoppi.svuota()
	_caduti.clear()
	_colpi.clear()
	_finiti.clear()
	_turni.clear()
	_in_coda.clear()
	_mira.clear()
	_strada.clear()
	_voli_posto.clear()
	if bolla != null:
		bolla.svuota()
	if _nuvole != null:
		for i: int in _nuvole.instance_count:
			_nuvole.set_instance_custom_data(i, _MAI_NATA)


## via tutto: la partita è finita o ne comincia un'altra
func togli() -> void:
	svuota()
	_acceso = false
	copione = null
	for n: Node in _nodi:
		remove_child(n)
		n.queue_free()
	_nodi.clear()
	_mm.clear()
	_scie = null
	_navi_posto.clear()
	_duelli_posto.clear()
	_stormi_posto.clear()
	_barche_posto.clear()
	_cannoni_posto.clear()
	_colonne_posto.clear()
	_polveri = null
	_nuvole = null
	bolla = null
	_rovinati.clear()


## quanti aerei, navi e mezzi a terra ci sono in scena (per le prove)
func quanti() -> Dictionary:
	if copione == null:
		return {"aerei": 0, "navi": 0, "barche": 0, "cannoni": 0}
	var aerei: int = copione.duelli.size() * 2
	for s: CopioneSfondo.Stormo in copione.stormi:
		aerei += s.quanti
	var carri: int = 0
	for c: CopioneSfondo.Colonna in copione.colonne:
		carri += c.mezzi.size()
	return {"aerei": aerei, "navi": copione.navi.size(), "barche": copione.barche.size(), "cannoni": copione.cannoni.size(), "carri": carri}


## prima di volare: gli shader disegnati a copie (MultiMesh) sono varianti a sé, da compilare una volta; se no nel browser il
## gioco si ferma al primo aereo di sfondo. Si buttano via con svuota()
func mostra(dove: Vector3) -> void:
	var scia := MultiMesh.new()
	scia.transform_format = MultiMesh.TRANSFORM_3D
	scia.use_custom_data = true
	scia.mesh = _quadro_scia(SCIA)
	scia.instance_count = 1
	scia.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3(4.0, 1.0, 12.0)), dove))
	_nodo(scia)
	var polvere := MultiMesh.new()
	polvere.transform_format = MultiMesh.TRANSFORM_3D
	polvere.use_custom_data = true
	polvere.mesh = _quadro_scia(POLVERE)
	polvere.instance_count = 1
	polvere.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3(2.0, 1.0, 8.0)), dove + Vector3(3.0, 0.0, 0.0)))
	_nodo(polvere)
	var nuvola: MultiMesh = _crea_nuvole(1)
	nuvola.set_instance_transform(0, Transform3D(Basis.IDENTITY, dove + Vector3(0.0, 4.0, 0.0)))
	var ora: Vector2 = SediciBit.ora(Mondo.tempo)
	nuvola.set_instance_custom_data(0, Color(ora.x, ora.y, 3.0, 0.3))
	var aereo: MultiMesh = _multimesh("a6m", 1)
	if aereo != null:
		aereo.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.3), dove + Vector3(0.0, 1.0, 0.0)))


func fotogramma() -> void:
	if not _acceso or copione == null:
		return
	var t: float = Mondo.tempo
	position = -Mondo.origine
	var v: VistaMezzo = viste.get(giocatore)
	if v != null:
		_qui = v.mezzo.pos
		_vel_qui = v.mezzo.vel
	elif _camera != null:
		_qui = _camera.global_position + Mondo.origine
		_vel_qui = Vector3.ZERO
	_mira.clear()
	_fa_duelli(t)
	_fa_stormi(t)
	_fa_navi(t)
	_fa_barche(t)
	_fa_cannoni(t)
	_fa_colonne(t)
	_fa_terra(t)
	_fa_bolla(t)
	for i: int in range(_in_coda.size() - 1, -1, -1):
		if t >= _in_coda[i][0]:
			var fa: Callable = _in_coda[i][1]
			_in_coda.remove_at(i)
			fa.call()


func evento(e: Evento) -> void:
	if not _acceso or copione == null:
		return
	if e.tipo == Evento.Tipo.SPARO and e.chi == giocatore:
		_mirato(e.pos, e.verso.normalized())
	elif e.tipo == Evento.Tipo.SCOPPIO_BOMBA and e.forza > 0.0:
		_bombardato(e.pos)


# ----- chi gioca -----

## un colpo di chi gioca: il caccia o il bombardiere giapponese di sfondo sulla linea di mira (con l'anticipo) lo prende
func _mirato(da: Vector3, verso: Vector3) -> void:
	for a: Array in _mira:
		if a[3] != CopioneSfondo.GIAPPONE:
			continue
		var rel: Vector3 = (a[1] as Vector3) - da
		var lontano: float = rel.length()
		if lontano > 750.0 or rel.dot(verso) <= 0.0:
			continue
		var poi: Vector3 = rel + ((a[2] as Vector3) - _vel_qui) * (lontano / 850.0)
		if (poi - verso * poi.dot(verso)).length() > 7.5 + lontano * 0.006:
			continue
		var chiave: String = a[0]
		_colpi[chiave] = _colpi.get(chiave, 0) + 1
		scoppi.colpetto(&"lamiera", a[1], 2.0, Vector3.UP, a[2])
		if _colpi[chiave] >= COLPI_PER_CADERE:
			_abbatti(chiave, a[1], a[2], Mondo.tempo)
		return


func _bombardato(dove: Vector3) -> void:
	for i: int in copione.navi.size():
		var n: CopioneSfondo.NaveSfondo = copione.navi[i]
		if n.colpita_a == INF and n.posa(Mondo.tempo).origin.distance_to(dove) < 75.0:
			n.colpita_a = Mondo.tempo
			scoppi.lancia(&"bomba_nave", n.posa(Mondo.tempo).origin + Vector3.UP * 8.0, 1.5)


func _abbatti(chiave: String, p: Vector3, v: Vector3, t: float) -> void:
	_caduti[chiave] = {"t": t, "p": p, "v": v}
	_colpi.erase(chiave)
	if bolla != null:
		for volo: BollaSfondo.Volo in bolla.voli:
			if volo.chiave == chiave and volo.cade_a == INF:
				volo.cade_a = t
	scoppi.colpetto(&"granata", p, 1.4, Vector3.UP, v)


func _caduta(c: Dictionary, t: float) -> Vector3:
	var dt: float = t - float(c["t"])
	var p: Vector3 = c["p"]
	var v: Vector3 = c["v"]
	var avanti: float = (1.0 - exp(-0.18 * dt)) / 0.18
	return Vector3(p.x + v.x * avanti, p.y + minf(v.y, 0.0) * avanti - 14.0 * dt - 4.5 * dt * dt, p.z + v.z * avanti)


# ----- aerei -----

func _grande(p: Vector3) -> float:
	return clampf(p.distance_to(_qui) / DA_VICINO, 1.0, INGRANDITO)


func _scansa(p: Vector3) -> Vector3:
	var d: Vector3 = p - _qui
	var l: float = d.length()
	if l < SCANSA and l > 0.01:
		return _qui + d * (SCANSA / l)
	return p


func _assetto(avanti: Vector3, lato_g: float) -> Basis:
	if avanti.length_squared() < 0.01:
		return Basis.IDENTITY
	var su := Vector3.UP
	if absf(avanti.normalized().y) > 0.97:
		su = Vector3.BACK
	var b := Basis.looking_at(avanti, su)
	return b * Basis(Vector3.BACK, clampf(-atan(lato_g / 9.8), -1.35, 1.35))


## posto, velocità e accelerazione di lato da tre letture della pista
func _volo(pista: Callable, t: float) -> Array:
	var prima: Vector3 = pista.call(t - 0.1)
	var ora: Vector3 = pista.call(t)
	var dopo: Vector3 = pista.call(t + 0.1)
	var v: Vector3 = (dopo - prima) * 5.0
	var acc: Vector3 = (dopo - 2.0 * ora + prima) * 100.0
	var lato: Vector3 = v.cross(Vector3.UP).normalized()
	return [ora, v, clampf(acc.dot(lato), -40.0, 40.0)]


## disegna un aereo di sfondo; se sta cadendo lo segue fino a terra con la sua scia di fumo. Torna [posto, vel] o [] se non c'è
func _aereo(chiave: String, numero: int, pista: Callable, squadra: int, modello: String, posto: int, t: float, giro: int) -> Array:
	var mm: MultiMesh = _mm.get(modello)
	if mm == null:
		return []
	var caduto: Dictionary = _caduti.get(chiave, {})
	var volo: Array
	if caduto.is_empty():
		volo = _volo(pista, t)
	else:
		var p: Vector3 = _caduta(caduto, t)
		volo = [p, (p - _caduta(caduto, t - 0.1)) * 10.0, 0.0]
	var pos: Vector3 = _scansa(volo[0])
	var a_terra: float = float(suolo.call(pos))
	if not caduto.is_empty() and pos.y <= a_terra + 2.0:
		mm.set_instance_transform(posto, _NIENTE)
		if _finiti.get(chiave, -1) != giro:
			_finiti[chiave] = giro
			nastri.stacca(numero, &"fumo_scuro")
			var qui := Vector3(pos.x, a_terra, pos.z)
			scoppi.lancia(&"tuffo" if a_terra <= 0.05 else &"bomba_terra", qui, 0.8 if a_terra <= 0.05 else 0.7)
			_botto(qui, 1.0)
		return []
	var base: Basis = _assetto(volo[1], volo[2])
	if not caduto.is_empty():
		base = base * Basis(Vector3.BACK, (t - float(caduto["t"])) * 2.4)
		nastri.punto(numero, &"fumo_scuro", pos, 0.8, 0.8)
	mm.set_instance_transform(posto, Transform3D(base * Basis.from_scale(Vector3.ONE * _grande(pos)), pos))
	if not caduto.is_empty():
		return []
	_mira.append([chiave, pos, volo[1], squadra])
	return [pos, volo[1]]


func _fa_duelli(t: float) -> void:
	var passo: float = clampf(t - _prima, 0.0, 0.1)
	_prima = t
	var alto: float = maxf(_qui.y, CopioneSfondo.QUOTA_MINIMA)
	for i: int in copione.duelli.size():
		var d: CopioneSfondo.Duello = copione.duelli[i]
		var avanti := Vector3(_vel_qui.x, 0.0, _vel_qui.z)
		d.centro += avanti * DERIVA * passo
		d.centro.y = move_toward(d.centro.y, alto, 25.0 * passo)
		# lontano, o rimasto alle spalle: si sposta davanti (alle spalle nessuno lo vede sparire)
		var dal_qui := Vector3(d.centro.x - _qui.x, 0.0, d.centro.z - _qui.z)
		avanti = avanti.normalized() if avanti.length() > 1.0 else Vector3.ZERO
		if dal_qui.length() > RICENTRA or dal_qui.dot(avanti) < -350.0:
			avanti = avanti if avanti != Vector3.ZERO else Vector3.FORWARD
			var lato := Vector3(-avanti.z, 0.0, avanti.x)
			d.centro = Vector3(_qui.x, alto, _qui.z) + avanti * (330.0 + 150.0 * (i % 3)) + lato * (float(i / 3 % 3) - 1.0 + 0.4 * (i % 3 - 1)) * 230.0
		var posto: Array = _duelli_posto[i]
		var giro: int = d.giro(t)
		var chiave_p: String = "d%d.p.%d" % [i, giro]
		var chiave_c: String = "d%d.c" % i
		var colpito: float = d.colpito_a(t)
		if t >= colpito and not _caduti.has(chiave_p):
			_abbatti(chiave_p, d.pista(colpito), (d.pista(colpito) - d.pista(colpito - 0.1)) * 10.0, colpito)
		var preda: Array = _aereo(chiave_p, 1000000 + i * 2, d.posto_preda, d.squadra_preda, posto[0], posto[1], t, giro)
		var caccia: Array = _aereo(chiave_c, 1000001 + i * 2, d.posto_cacciatore, 1 - d.squadra_preda, posto[2], posto[3], t, giro)
		# l'inseguitore abbattuto da chi gioca torna col giro dopo
		if _caduti.has(chiave_c) and t - float(_caduti[chiave_c]["t"]) > 25.0:
			_caduti.erase(chiave_c)
		# raffiche brevi mentre insegue, e quella lunga che lo butta giù
		if preda.is_empty() or caccia.is_empty():
			continue
		var fuoco: bool = fposmod(t + i * 1.9, 5.5) < 1.1 or (colpito - t < 2.0 and colpito - t > 0.0)
		if fuoco and _nuovo_turno("raffica%d" % i, floori(t * 9.0)) and (caccia[0] as Vector3).distance_to(_qui) < 3500.0:
			var mira: Vector3 = (preda[0] as Vector3) + (preda[1] as Vector3) * 0.18
			var dir: Vector3 = (mira - (caccia[0] as Vector3)).normalized()
			var tipo: StringName = &"usa_50" if d.squadra_preda == CopioneSfondo.GIAPPONE else &"giappone_20"
			traccianti.spara((caccia[0] as Vector3) + dir * 8.0, dir * 800.0 + (caccia[1] as Vector3) * 0.3, 0.55, tipo, -1000 - i)
			if colpito - t < 0.9:
				scoppi.colpetto(&"lamiera", preda[0], 2.0, Vector3.UP, preda[1])


func _fa_stormi(t: float) -> void:
	for s: int in copione.stormi.size():
		var st: CopioneSfondo.Stormo = copione.stormi[s]
		var posto: Array = _stormi_posto[s]
		var testa: Vector3 = st.posto(0, t)
		var indietro := Vector3(testa.x - _qui.x, 0.0, testa.z - _qui.z)
		var corsa := Vector3(_vel_qui.x, 0.0, _vel_qui.z)
		# rimasti lontani o alle spalle: la formazione si ripresenta davanti, di traverso
		if corsa.length() > 1.0 and (indietro.length() > 6500.0 or indietro.dot(corsa.normalized()) < -1800.0):
			var qui := Vector3(_qui.x, maxf(_qui.y + 260.0 + 180.0 * s, 900.0), _qui.z) + corsa.normalized() * (2000.0 + 900.0 * s)
			st.da = qui - st.verso * (st.lungo * 0.5)
			st.scarto = st.lungo * 0.42 - st.velocita * t
		for i: int in st.quanti:
			var chiave: String = "s%d.%d" % [s, i]
			var passo: int = floori((st.velocita * t + st.scarto) / st.lungo)
			if _caduti.has(chiave) and int(_caduti[chiave].get("passo", passo)) != passo:
				_caduti.erase(chiave)
			if _caduti.has(chiave) and not _caduti[chiave].has("passo"):
				_caduti[chiave]["passo"] = passo
			_aereo(chiave, 1001000 + s * 32 + i, func(q: float) -> Vector3: return st.posto(i, q), st.squadra, posto[0], int(posto[1]) + i, t, passo)
		# la contraerea scoppia attorno alla formazione
		var capo: Vector3 = st.posto(st.quanti / 2, t)
		if capo.distance_to(_qui) < 6500.0 and _nuovo_turno("flak%d" % s, floori(t * 1.6 + s * 0.5)):
			var caso: int = hash([s, floori(t * 1.6)])
			var scarto := Vector3((caso % 241) - 120.0, ((caso / 241) % 101) - 50.0, ((caso / 24341) % 241) - 120.0)
			_nuvola(capo + scarto, 12.0, t)


# ----- attorno a chi gioca -----

func _crea_nuvole(quante: int) -> MultiMesh:
	var m := ShaderMaterial.new()
	m.shader = SBARRAMENTO
	m.set_shader_parameter(&"foglio", load(Scoppi.via_foglio("flak", _scoppi_telefono, ResourceLoader.exists)))
	var quadro := QuadMesh.new()
	quadro.size = Vector2.ONE
	quadro.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quadro
	mm.instance_count = quante
	for i: int in quante:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, _MAI_NATA)
	_nodo(mm)
	return mm


## uno scoppio nero di contraerea: nasce adesso, resta una decina di secondi
func _nuvola(dove: Vector3, raggio: float, t: float) -> void:
	if _nuvole == null:
		return
	_nuvole.set_instance_transform(_prossima_nuvola, Transform3D(Basis.IDENTITY, dove))
	var ora: Vector2 = SediciBit.ora(t)
	_nuvole.set_instance_custom_data(_prossima_nuvola, Color(ora.x, ora.y, raggio, fposmod(dove.x * 0.137 + dove.z * 0.071, 1.0)))
	_prossima_nuvola = (_prossima_nuvola + 1) % _nuvole.instance_count
	nuvole_fatte += 1


func _fa_bolla(t: float) -> void:
	if bolla == null:
		return
	for e: Dictionary in bolla.passo(t, _qui, _vel_qui, suolo_o_mare):
		match String(e["tipo"]):
			"nuvola":
				_nuvola(e["pos"], e["raggio"], t)
				if e["vicina"]:
					if scossa.is_valid():
						scossa.call(e["pos"], 0.4)
					_botto(e["pos"], 1.0)
			"terra":
				var p: Vector3 = e["pos"]
				scoppi.lancia(&"bomba_mare" if e["mare"] else &"bomba_terra", p, float(e["grande"]) * (0.7 if e["mare"] else 1.0))
				_botto(p, 1.0)
			"raffica":
				var da: Vector3 = e["pos"]
				var meta: Vector3 = e["meta"]
				var volo: float = da.distance_to(meta) / 620.0
				for k: int in 5:
					var sbaglio := Vector3((k % 3 - 1) * 9.0, (k % 2) * 8.0, (k - 2) * 6.0)
					_in_coda.append([t + k * 0.07, func() -> void:
						traccianti.spara(da, (meta + sbaglio - da).normalized() * 620.0, volo, &"contraerea_40" if k % 2 == 0 else &"contraerea_25", -4000)])
				_in_coda.append([t + volo, func() -> void: _nuvola(meta, 10.0, Mondo.tempo)])
	_fa_voli(t)


## la quota del terreno per chi compone la scena (0 il mare)
func suolo_o_mare(x: float, z: float) -> float:
	return float(suolo.call(Vector3(x, 0.0, z)))


func _fa_voli(t: float) -> void:
	for squadra: int in 2:
		var mm: MultiMesh = _mm.get(_voli_modello[squadra])
		if mm == null:
			continue
		for i: int in (VOLI_USA if squadra == CopioneSfondo.USA else VOLI_GIAPPONE):
			mm.set_instance_transform(_voli_primo[squadra] + i, _NIENTE)
	for v: BollaSfondo.Volo in bolla.voli:
		var nuovo: bool = not _voli_posto.has(v.chiave)
		if nuovo:
			if v.squadra == CopioneSfondo.USA:
				_voli_posto[v.chiave] = _voli_dati_usa % VOLI_USA
				_voli_dati_usa += 1
			else:
				_voli_posto[v.chiave] = _voli_dati % VOLI_GIAPPONE
				_voli_dati += 1
		var posto: int = _voli_posto[v.chiave]
		var numero: int = 1003000 + posto + (100 if v.squadra == CopioneSfondo.USA else 0)
		if nuovo:      # il posto era di un altro: la sua scia di fumo non continua fin qui
			nastri.stacca(numero, &"fumo_scuro")
		if t >= v.cade_a and not _caduti.has(v.chiave):
			_abbatti(v.chiave, v.posto(v.cade_a), (v.posto(v.cade_a) - v.posto(v.cade_a - 0.1)) * 10.0, v.cade_a)
			scoppi.lancia(&"incendio", v.posto(v.cade_a), 1.7)
			scoppi.colpetto(&"granata", v.posto(v.cade_a), 3.5, Vector3.UP, v.vel)
			_botto(v.posto(v.cade_a), 1.0)
		var ora: Array = _aereo(v.chiave, numero, v.posto, v.squadra, _voli_modello[v.squadra], _voli_primo[v.squadra] + posto, t, 0)
		if ora.is_empty():
			continue
		# spara chi insegue (prima che l'altro cada) e chi viene incontro (i colpi passano accanto)
		var avanti: Vector3 = (ora[1] as Vector3).normalized()
		var caccia: bool = v.chiave.ends_with(".c") and t - v.nato < 3.2 and t - v.nato > 0.6
		var incontro: bool = v.chiave.begins_with("bf") and (ora[0] as Vector3).distance_to(_qui) < 650.0 and (ora[0] as Vector3).distance_to(_qui) > 180.0
		if (caccia or incontro) and _nuovo_turno("fuoco" + v.chiave, floori(t * 11.0)):
			traccianti.spara((ora[0] as Vector3) + avanti * 8.0, avanti * 800.0, 0.55, &"usa_50" if v.squadra == CopioneSfondo.USA else &"giappone_20", -4100)


# ----- mare -----

func _fa_navi(t: float) -> void:
	for i: int in copione.navi.size():
		var n: CopioneSfondo.NaveSfondo = copione.navi[i]
		var posto: Array = _navi_posto[i]
		var mm: MultiMesh = _mm.get(posto[0])
		if mm == null:
			continue
		if n.affondata(t):
			mm.set_instance_transform(posto[1], _NIENTE)
			_scie.set_instance_transform(i, _NIENTE)
			nastri.stacca(1002000 + i, &"fumo_scuro")
			continue
		var posa: Transform3D = n.posa(t)
		mm.set_instance_transform(posto[1], posa)
		var avanti: Vector3 = -posa.basis.z
		avanti.y = 0.0
		avanti = avanti.normalized()
		var lungo: float = mm.mesh.get_aabb().size.z
		var base := Basis(Vector3(-avanti.z, 0.0, avanti.x), Vector3.UP, -avanti) * Basis.from_scale(Vector3(SCIA_MISURE.x, 1.0, SCIA_MISURE.y))
		var dietro: Vector3 = Vector3(posa.origin.x, 0.9, posa.origin.z) + avanti * (lungo * 0.45)
		_scie.set_instance_transform(i, Transform3D(base, dietro) if n.colpita_a == INF or t - n.colpita_a < 10.0 else _NIENTE)
		# una per flotta brucia dall'inizio, le altre se le colpisce chi gioca
		var brucia: bool = n.colpita_a != INF or i % 4 == 2
		if brucia and posa.origin.distance_to(_qui) < 9000.0:
			nastri.punto(1002000 + i, &"fumo_scuro", posa * Vector3(0.0, 9.0, 6.0), 1.0, 1.7)
			if _nuovo_turno("rogo%d" % i, floori(t / 2.2)) and posa.origin.distance_to(_qui) < 5000.0:
				scoppi.lancia(&"incendio", posa * Vector3(0.0, 6.0, 6.0), 1.0 if n.colpita_a == INF else 1.6)
		if n.colpita_a == INF:
			_contraerea_di(i, posa.origin + Vector3.UP * 10.0, n.squadra, t, 7.0)
	_salve(t)


func _salve(t: float) -> void:
	if copione.flotte[CopioneSfondo.USA] == Vector3.INF or copione.flotte[CopioneSfondo.GIAPPONE] == Vector3.INF:
		return
	var turno: int = floori(t / 1.7)
	if not _nuovo_turno("salve", turno):
		return
	var chi: int = hash([turno, 7]) % copione.navi.size()
	var tira: CopioneSfondo.NaveSfondo = copione.navi[chi]
	var contro: Array[CopioneSfondo.NaveSfondo] = []
	for n: CopioneSfondo.NaveSfondo in copione.navi:
		if n.squadra != tira.squadra and n.colpita_a == INF:
			contro.append(n)
	if contro.is_empty() or tira.colpita_a != INF:
		return
	var bersaglio: CopioneSfondo.NaveSfondo = contro[hash([turno, 11]) % contro.size()]
	var da: Vector3 = tira.posa(t).origin + Vector3.UP * 9.0
	var verso: Vector3 = bersaglio.posa(t).origin - da
	if da.distance_to(_qui) > 9000.0:
		return
	var dir: Vector3 = (verso.normalized() + Vector3.UP * 0.18).normalized()
	scoppi.lancia(&"salva", da + dir * 14.0, 1.6, dir)
	var arrivo: float = t + 2.2 + verso.length() / 2600.0
	var scarto := Vector3((hash([turno, 1]) % 120) - 60.0, 0.0, (hash([turno, 2]) % 120) - 60.0)
	_in_coda.append([arrivo, func() -> void:
		var p: Vector3 = bersaglio.posa(Mondo.tempo).origin + scarto
		p.y = 0.0
		scoppi.lancia(&"bomba_mare", p, 0.75)
		_botto(p, 1.2)
		scoppi.colpetto(&"mare", p + Vector3(38.0, 0.0, -22.0), 3.0)
		scoppi.colpetto(&"mare", p + Vector3(-30.0, 0.0, 41.0), 2.6)])


## traccianti da una nave o da un cannone verso l'aereo di sfondo avversario più vicino (o in cielo), con gli scoppi in fondo
func _contraerea_di(chi: int, da: Vector3, squadra: int, t: float, ogni: float) -> void:
	var fase: float = fposmod(t + chi * 1.37, ogni)
	if fase > 1.4 or da.distance_to(_qui) > 6000.0 or not _nuovo_turno("aa%d" % chi, floori(t * 7.0)):
		return
	var meta := Vector3.INF
	var vicino: float = 2600.0
	for a: Array in _mira:
		if a[3] != squadra and da.distance_to(a[1]) < vicino:
			vicino = da.distance_to(a[1])
			meta = a[1]
	var giro: int = floori((t + chi * 1.37) / ogni)
	if meta == Vector3.INF:
		var ang: float = TAU * (hash([chi, giro]) % 100) / 100.0
		meta = da + Vector3(cos(ang) * 550.0, 700.0, sin(ang) * 550.0)
		vicino = da.distance_to(meta)
	var sbaglio := Vector3((hash([chi, floori(t * 7.0)]) % 90) - 45.0, (hash([floori(t * 7.0), chi]) % 70) - 35.0, (hash([chi, giro, floori(t * 7.0)]) % 90) - 45.0)
	var dir: Vector3 = (meta + sbaglio - da).normalized()
	traccianti.spara(da, dir * 780.0, clampf(vicino / 700.0, 0.5, 3.5), &"contraerea_25" if chi % 3 != 0 else &"contraerea_40", -2000 - chi)
	if fase < 0.15 and vicino < 2600.0:
		_in_coda.append([t + vicino / 700.0, func() -> void: _nuvola(meta + sbaglio, 9.0, Mondo.tempo)])


func _fa_barche(t: float) -> void:
	var mm: MultiMesh = _mm.get("mezzo_da_sbarco")
	if mm == null:
		return
	var prima_scia: int = copione.navi.size()
	for i: int in copione.barche.size():
		var b: CopioneSfondo.Barca = copione.barche[i]
		var posa: Transform3D = b.posa(t)
		mm.set_instance_transform(_barche_posto[i], posa)
		var avanti: Vector3 = -posa.basis.z
		var base := Basis(Vector3(-avanti.z, 0.0, avanti.x), Vector3.UP, -avanti) * Basis.from_scale(Vector3(13.0, 1.0, 110.0))
		_scie.set_instance_transform(prima_scia + i, Transform3D(base, posa.origin + Vector3.UP * 0.8 + avanti * 6.0) if b.in_corsa(t) else _NIENTE)
		# sotto il fuoco: colonne d'acqua vicino ai mezzi che vanno a riva
		if b.in_corsa(t) and posa.origin.distance_to(_qui) < 2400.0 and _nuovo_turno("sbarco%d" % i, floori(t / 2.3 + i * 0.4)):
			var k: int = hash([i, floori(t / 2.3)])
			scoppi.colpetto(&"mare", posa.origin + Vector3((k % 50) - 25.0, 0.0, ((k / 50) % 50) - 25.0), 2.4)


# ----- terra -----

func _fa_cannoni(t: float) -> void:
	for i: int in copione.cannoni.size():
		if not _rovinati.has(i):
			_contraerea_di(100 + i, copione.cannoni[i] + Vector3.UP * 2.5, copione.cannoni_di[i], t, 6.0)


func _fa_colonne(t: float) -> void:
	var n: int = 0
	for c: int in copione.colonne.size():
		var col: CopioneSfondo.Colonna = copione.colonne[c]
		var posti: Array = _colonne_posto[c]
		for i: int in col.mezzi.size():
			var s: float = col.strada(i, t)
			var posa: Transform3D = col.posa(s)
			var mm: MultiMesh = _mm.get(posti[i][0])
			if mm != null:
				mm.set_instance_transform(posti[i][1], Transform3D(posa.basis.scaled(Vector3.ONE * GRANDI_A_TERRA), posa.origin))
			var dietro: Vector3 = posa.basis.z
			var base := Basis(Vector3(dietro.z, 0.0, -dietro.x).normalized() * POLVERE_MISURE.x, Vector3.UP, dietro * POLVERE_MISURE.y)
			_polveri.set_instance_transform(n, Transform3D(base, posa.origin + Vector3.UP * 1.2 + dietro * 4.0))
			# chi arriva in fondo alla strada salta in aria; ne riparte uno dall'inizio
			if s < float(_strada.get(n, s)) - 1.0 and col.via[col.via.size() - 1].distance_to(_qui) < 6000.0:
				var fine: Vector3 = col.via[col.via.size() - 1]
				scoppi.lancia(&"bomba_terra", fine, 0.5)
				_botto(fine, 0.8)
			_strada[n] = s
			n += 1
		_spara_il_carro(c, col, t)


## ogni due o tre secondi un carro della colonna tira: lampo alla bocca, il colpo che vola basso, la terra che salta di là
func _spara_il_carro(c: int, col: CopioneSfondo.Colonna, t: float) -> void:
	var turno: int = floori(t / 2.4 + c * 0.37)
	if not _nuovo_turno("carro%d" % c, turno):
		return
	var i: int = posmod(hash([c, turno]), col.mezzi.size())
	var posa: Transform3D = col.posa(col.strada(i, t))
	if col.mezzi[i] == "jeep" or posa.origin.distance_to(_qui) > 3500.0:
		return
	var avanti: Vector3 = -posa.basis.z
	var bocca: Vector3 = posa.origin + Vector3.UP * 3.6 + avanti * 6.0
	var meta: Vector3 = col.via[col.via.size() - 1] + avanti * 70.0 + Vector3((hash([turno, c]) % 40) - 20.0, 1.0, (hash([c, turno, 7]) % 40) - 20.0)
	var volo: float = bocca.distance_to(meta) / 420.0
	traccianti.spara(bocca, (meta - bocca).normalized() * 420.0, volo, &"contraerea_40", -3000 - c)
	scoppi.colpetto(&"granata", bocca, 1.4)
	_in_coda.append([t + volo, func() -> void:
		scoppi.colpetto(&"terra", meta, 1.6)
		_botto(meta, 0.7)])


func _fa_terra(t: float) -> void:
	if copione.fronte.is_empty():
		return
	var turno: int = floori(t / PERIODO_FRONTE)
	if _nuovo_turno("fronte", turno):
		var p: Vector3 = copione.fronte[hash([turno, 3]) % copione.fronte.size()]
		if p.distance_to(_qui) < 7000.0:
			scoppi.lancia(&"bomba_terra", p, 0.55 + (hash([turno, 5]) % 50) / 100.0)
			_botto(p, 0.9)
	if colonne != null and _prossimo_fumo < copione.fumi.size() + copione.relitti.size():
		if _prossimo_fumo < copione.fumi.size():
			colonne.accendi(-9001 - _prossimo_fumo, copione.fumi[_prossimo_fumo], 0.55, 60.0)
		else:
			colonne.accendi(-9001 - _prossimo_fumo, copione.relitti[_prossimo_fumo - copione.fumi.size()], 0.22, 60.0)
		_prossimo_fumo += 1


## si sente solo il vicino, e non più di uno ogni due secondi: deve restare il rumore di una battaglia, non un frastuono
func _botto(p: Vector3, forza: float) -> void:
	if rumore.is_valid() and p.distance_to(_qui) < 3200.0 and Mondo.tempo - _ultimo_botto > 1.8:
		_ultimo_botto = Mondo.tempo
		rumore.call(p, forza)


func _nuovo_turno(chiave: String, turno: int) -> bool:
	if _turni.get(chiave, -0x7fffffff) == turno:
		return false
	_turni[chiave] = turno
	return true


# ----- montaggio -----

const _MAI_NATA := Color(-200.0, 0.0, 0.0, 0.0)       ## uno scoppio di mezz'ora fa: non si disegna
const _NIENTE := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)


func _monta() -> void:
	var conti: Dictionary[String, int] = {}
	var prendi := func(modello: String, n: int) -> int:
		var primo: int = conti.get(modello, 0)
		conti[modello] = primo + n
		return primo
	for n: CopioneSfondo.NaveSfondo in copione.navi:
		_navi_posto.append([n.modello, prendi.call(n.modello, 1)])
	for d: CopioneSfondo.Duello in copione.duelli:
		var a: int = prendi.call(d.preda, 1)
		_duelli_posto.append([d.preda, a, d.cacciatore, prendi.call(d.cacciatore, 1)])
	for s: CopioneSfondo.Stormo in copione.stormi:
		_stormi_posto.append([s.modello, prendi.call(s.modello, s.quanti)])
	for i: int in copione.barche.size():
		_barche_posto.append(prendi.call("mezzo_da_sbarco", 1))
	for i: int in copione.cannoni.size():
		_cannoni_posto.append(prendi.call("flak_76", 1))
	var mezzi_a_terra: int = 0
	for col: CopioneSfondo.Colonna in copione.colonne:
		var posti: Array = []
		for m: String in col.mezzi:
			posti.append([m, prendi.call(m, 1)])
		_colonne_posto.append(posti)
		mezzi_a_terra += col.mezzi.size()
	var primo_relitto: int = prendi.call("chi_ha", copione.relitti.size())
	for squadra: int in 2:
		_voli_primo[squadra] = prendi.call(_voli_modello[squadra], VOLI_USA if squadra == CopioneSfondo.USA else VOLI_GIAPPONE)
	for modello: String in conti:
		var mm: MultiMesh = _multimesh(modello, conti[modello])
		if mm != null:
			_mm[modello] = mm
	var cannoni: MultiMesh = _mm.get("flak_76")
	for i: int in copione.cannoni.size():
		if cannoni != null:
			cannoni.set_instance_transform(_cannoni_posto[i], Transform3D(Basis(Vector3.UP, i * 1.9), copione.cannoni[i]))
	var fermi: MultiMesh = _mm.get("chi_ha")
	for i: int in copione.relitti.size():
		if fermi != null:
			var storto := Basis(Vector3.UP, i * 2.3) * Basis(Vector3.BACK, 0.22)
			fermi.set_instance_transform(primo_relitto + i, Transform3D(storto.scaled(Vector3.ONE * GRANDI_A_TERRA), copione.relitti[i]))
	_polveri = MultiMesh.new()
	_polveri.transform_format = MultiMesh.TRANSFORM_3D
	_polveri.use_custom_data = true
	_polveri.mesh = _quadro_scia(POLVERE)
	_polveri.instance_count = mezzi_a_terra
	for i: int in mezzi_a_terra:
		_polveri.set_instance_transform(i, _NIENTE)
		_polveri.set_instance_custom_data(i, Color(i * 3.17, 0.0, 0.0, 0.0))
	_nodo(_polveri)
	_nuvole = _crea_nuvole(NUVOLE_TELEFONO if _scoppi_telefono else NUVOLE)
	_prossima_nuvola = 0
	_scie = MultiMesh.new()
	_scie.transform_format = MultiMesh.TRANSFORM_3D
	_scie.use_custom_data = true
	_scie.mesh = _quadro_scia(SCIA)
	_scie.instance_count = copione.navi.size() + copione.barche.size()
	for i: int in _scie.instance_count:
		_scie.set_instance_transform(i, _NIENTE)
		_scie.set_instance_custom_data(i, Color(i * 7.31, 0.0, 0.0, 0.0))
	_nodo(_scie)
	_prossimo_fumo = 0


func _multimesh(modello: String, quanti_: int) -> MultiMesh:
	var mm: MultiMesh = multimesh(modello, quanti_)
	if mm != null:
		_nodo(mm)
	return mm


## un modello leggero dello sfondo in tanti esemplari, tutti nascosti (lo usano anche gli agenti, effetti/agenti/)
static func multimesh(modello: String, quanti_: int) -> MultiMesh:
	var via: String = MODELLI + modello + ".res"
	if not ResourceLoader.exists(via):
		return null
	var m := ShaderMaterial.new()
	m.shader = VERNICE
	m.set_shader_parameter(&"colore", load(MODELLI + modello + "_colore.webp"))
	m.set_shader_parameter(&"orm", _neutra())
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = (load(via) as ArrayMesh).duplicate()
	mm.mesh.surface_set_material(0, m)
	mm.instance_count = quanti_
	for i: int in quanti_:
		mm.set_instance_transform(i, _NIENTE)
	return mm


func _nodo(mm: MultiMesh) -> void:
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-60000.0, -500.0, -60000.0), Vector3(120000.0, 12000.0, 120000.0))
	add_child(n)
	_nodi.append(n)


static var _orm: ImageTexture


## solo il colore: luce piena, ruvida, niente metallo (come le copie da lontano dei mezzi veri)
static func _neutra() -> ImageTexture:
	if _orm == null:
		var i: Image = Image.create_empty(4, 4, false, Image.FORMAT_RGB8)
		i.fill(Color(1.0, 0.85, 0.0))
		_orm = ImageTexture.create_from_image(i)
	return _orm


## un quadrato steso in piano, lungo 1 verso +Z (dietro), largo 1: UV.y 0 a prua
static func _quadro_scia(shader: Shader) -> ArrayMesh:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 0, 1), Vector3(-0.5, 0, 1)])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var s := ShaderMaterial.new()
	s.shader = shader
	s.render_priority = -1
	m.surface_set_material(0, s)
	return m
