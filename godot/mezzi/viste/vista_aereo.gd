class_name VistaAereo
extends VistaMezzo
## Un aereo in scena: elica, superfici di controllo, carrello. Le parti mobili si trovano per NOME nella scena del modello, col
## perno già sulla cerniera (contratto dei nomi: CONTRATTI.md, «Modelli»). Una parte che manca resta semplicemente ferma.

const ALETTONE: float = deg_to_rad(18.0)
const EQUILIBRATORE: float = deg_to_rad(22.0)
const TIMONE: float = deg_to_rad(20.0)
const FLAP: float = deg_to_rad(40.0)
## freni in picchiata dell'SBD: i pannelli di sotto (gli stessi del flap) scendono di 42 gradi, quelli di sopra salgono di 37,5 (Profile Publications 196)
const FRENO_GIU: float = deg_to_rad(42.0)
const FRENO_SU: float = deg_to_rad(37.5)
const FRENO_LENTO: float = 2.5            ## 1/s: i martinetti ci mettono un paio di secondi
## da lontano un aereo è un puntino: si disegna un po' più grande, fra questi metri dalla camera (Davide, 24/12: «io devo vedere
## l'aereo avversario»). Solo il disegno: la mezza apertura disegnata non supera quella vera più `GRANDE_PIU_M`, così un caccia
## lontano arriva a 1,9 volte e un bombardiere, che già si vede, molto meno
const GRANDE_DA: float = 300.0
const GRANDE_A: float = 900.0
const GRANDE_PIU_M: float = 5.0
## e si fa scuro, come una sagoma contro il cielo: chiaro com'è sul cielo chiaro sparisce, anche ingrandito
const SCURO_PIENO: float = 0.75           ## quanto copre al più la tinta scura
const SCURO_PASSI: int = 8                ## a gradini: pochi materiali, buoni per tutti gli aerei
static var _scuri: Array[StandardMaterial3D] = []

## i più vicini restano interi (pilota, superfici, immagini) fino a questa distanza anche dove il telefono cambierebbe prima (29/12)
const INTERI: int = 3
const INTERO_FINO: float = 350.0
const INTERO_MARGINE: float = 30.0        ## chi è già intero lo resta un poco oltre: senza, sul confine sfarfalla

var intero_fino: float = 0.0              ## m: fin dove si vede il modello intero per scelta di `scegli_interi`; 0 = come da scheda
var _dischi_sagoma: Array[MeshInstance3D] = []
var _parti: Dictionary[StringName, Node3D] = {}
var _riposo: Dictionary[StringName, Basis] = {}
var _angoli: Vector4 = Vector4.ZERO       ## rollio, beccheggio, imbardata, flap smorzati
var _freni: float = 0.0                   ## freni in picchiata: 0 chiusi, 1 aperti
var _anim: AnimationPlayer
var _carrello: float = 0.0
var _pilota: PilotaInCabina
var _interni: InterniAereo
var _abitacolo: Abitacolo
var _equipaggio: Array[PilotaInCabina] = []
var _appesi: Array[Node3D] = []           ## bombe, razzi o siluri ancora attaccati
var _quanti_appesi: int = 0
var _intero: bool = true                     ## falso quando è a pezzi: vedi _a_pezzi
var _grande: float = 1.0                  ## quanto è ingrandito il modello da lontano
var _nodo_lontano: Node3D = null
var _gradino: int = 0                     ## quanto è scurito, 0..SCURO_PASSI
var _quale_appeso: StringName = &""
var _carico: Array[StringName] = []       ## quello di quando si sono appesi: ricaricando può cambiare
const VANO_APRE: float = 1.4             ## s perché i portelli del vano si aprano (o si chiudano)
const VANO_DI_COLPO: float = 0.75        ## quanto sono già aperti se si sgancia a portelli chiusi: la bomba non li attraversa

var _portelli: Array[Node3D] = []        ## Vano_sx, Vano_dx e, col secondo vano, Vano2_… (strumenti/modelli/vano.py)
var _fondo: Node3D = null                ## l'interno del vano: si disegna solo a portelli aperti
var _aperto: float = 0.0
var _dentro: bool = false                ## il carico sta nel vano
var _andati: int = 0                      ## in questo passo
var _volo_a: Quaternion
var _volo_b: Quaternion
var _volo: Quaternion = Quaternion(0.0, 0.0, 0.0, 0.0)
var _mobili: Array[Mobile] = []           ## le torrette e le canne che girano


## quante volte si disegna un aereo a `d` m dalla camera, con `apertura` m di ali
static func quanto_grande(d: float, apertura: float) -> float:
	var massimo: float = 1.0 + GRANDE_PIU_M / maxf(apertura / 2.0, 1.0)
	return lerpf(1.0, massimo, smoothstep(GRANDE_DA, GRANDE_A, d))


## la tinta scura del gradino `g` (da 1): senza luce e senza foschia, così il contrasto resta
static func scuro(g: int) -> StandardMaterial3D:
	if _scuri.is_empty():
		for i: int in SCURO_PASSI + 1:
			var m: StandardMaterial3D = StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.disable_fog = true
			m.albedo_color = Color(0.05, 0.07, 0.1, SCURO_PIENO * i / SCURO_PASSI)
			_scuri.append(m)
	return _scuri[g]


## più grande e più scuro, secondo i metri dalla camera. Solo il modello da lontano: il nodo dell'aereo, e con lui fumo e scie, resta vero
func da_lontano(d: float) -> void:
	# la sagoma provvisoria lascia il posto al modello intero: il nodo va ritrovato
	if _nodo_lontano == null or not is_instance_valid(_nodo_lontano) or not _nodo_lontano.is_inside_tree():
		_nodo_lontano = find_child("Lontano", true, false) as Node3D
		_grande = 1.0
		_gradino = 0
	if _nodo_lontano == null:
		return
	var quanto: float = quanto_grande(d, misure().x)
	if absf(quanto - _grande) > 0.005 or (quanto == 1.0 and _grande != 1.0):
		_grande = quanto
		_nodo_lontano.scale = Vector3.ONE * quanto
		# le eliche stanno fuori dal modello da lontano (che si scurisce): crescono con lui
		for i: int in _dischi.size():
			_dischi[i].position = _eliche[i].position * quanto
			_dischi[i].scale = Vector3.ONE * quanto
		if sagoma:
			for disco: MeshInstance3D in _dischi_sagoma:
				disco.position = (disco.get_meta(&"posto") as Vector3) * quanto
				disco.scale = Vector3.ONE * quanto
	var g: int = roundi(smoothstep(GRANDE_DA, GRANDE_A, d) * SCURO_PASSI)
	if g != _gradino:
		var coi_suoi_colori: bool = _gradino == 0
		_gradino = g
		for n: Node in _nodo_lontano.find_children("*", "MeshInstance3D", true, false):
			var pezzo: MeshInstance3D = n as MeshInstance3D
			# sopra il modello possono esserci le scritte (ScritteAereo): si mettono da parte e tornano da vicino
			if coi_suoi_colori:
				pezzo.set_meta(&"sotto_lo_scuro", pezzo.material_overlay)
			pezzo.material_overlay = pezzo.get_meta(&"sotto_lo_scuro", null) if g == 0 else scuro(g)


## Una postazione che gira: i nodi Torretta_i e Canne_i del modello (strumenti/modelli/torrette.py), nell'ordine di
## scheda.torrette_mobili. La torretta gira di lato, le canne alzano: a riposo puntano dove le ha lasciate il modello.
class Mobile:
	extends RefCounted
	var nome: String = ""            ## la postazione del volo (dati/aerei)
	var torretta: Node3D
	var canne: Node3D
	var occhio: Vector3              ## (su, indietro, di lato) dal perno delle canne: da lì guarda chi ci sta
	var fuori: float = 0.0           ## quanto si sporge in avanti quando mira molto in alto o in basso (finestrini)
	var chino: float = 0.0           ## quanto scende l'occhio mirando dalla parte opposta al riposo (le torrette di pancia: davanti c'è la fusoliera)
	var alza: float = 0.0            ## quanto sale l'occhio mirando quasi a picco: chi sta sotto un tettuccio ci finirebbe sotto
	var appeso: Dictionary = {}      ## torretta di pancia: l'occhio le sta sotto (m), vedi _occhio_appeso
	var riposo: Vector3              ## assi dell'aereo
	var verso: Vector3
	var giro: float = 0.0
	var mitragliere: PilotaInCabina  ## chi ci siede, se il modello lo fa vedere: gira con lei

	func punta(voluto: Vector3, k: float) -> void:
		var nuovo: Vector3 = verso.slerp(voluto, k)
		nuovo.y = clampf(nuovo.y, -0.98, 0.98)
		nuovo = nuovo.normalized()
		if nuovo.is_equal_approx(verso):
			return
		verso = nuovo
		if Vector2(nuovo.x, nuovo.z).length() > 0.1:      # quasi a piombo il lato non si sa: resta quello di prima
			giro = wrapf(atan2(-nuovo.x, -nuovo.z) - atan2(-riposo.x, -riposo.z), -PI, PI)
			if mitragliere != null:
				mitragliere.rotation.y = atan2(-nuovo.x, -nuovo.z)
		torretta.basis = Basis(Vector3.UP, giro)
		canne.basis = Basis.looking_at(torretta.basis.inverse() * nuovo, Vector3.UP)


## il modello da lontano non ha eliche: finché quello intero non è arrivato, un disco che gira per motore, dove lo dice la sagoma
func _montata_sagoma(modello: Node3D) -> void:
	_dischi_sagoma.clear()
	for p: Vector3 in motori_di(mezzo.tipo):
		var d: MeshInstance3D = Vestito.disco(scheda)
		if d == null:
			return
		d.set_meta(&"posto", p)
		d.position = p
		d.visible = true
		d.set_instance_shader_parameter(&"forza", 1.0)
		modello.add_child(d)
		_dischi_sagoma.append(d)


## dove stanno le eliche di un tipo, secondo i volumi dei motori della sua sagoma (il davanti del motore, un poco avanti;
## chi ha l'elica dietro lo dice con «elica_z»)
static func motori_di(tipo: StringName) -> PackedVector3Array:
	var sagoma_sua: Dictionary = DatiAerei.di(tipo).get("sagoma", {})
	var posti: PackedVector3Array = PackedVector3Array()
	for parte: Dictionary in sagoma_sua.get("parti", []):
		if parte.get("parte") == "motore" and parte.has("p0"):
			posti.append(Vector3(parte["p0"][0], parte["p0"][1], float(parte.get("elica_z", float(parte["p0"][2]) - 0.15))))
	if posti.is_empty():
		for m: Dictionary in sagoma_sua.get("geometria", {}).get("motori", []):
			posti.append(Vector3(float(m.get("x", 0.0)), float(m.get("y", 0.0)), float(m["z"][0]) - 0.15))
	return posti


## il modello intero fino a INTERO_FINO per i più vicini, a prescindere dal dispositivo (`scegli_interi`)
func tieni_intero(si: bool) -> void:
	var vuole: float = INTERO_FINO + INTERO_MARGINE if si else 0.0
	if vuole == intero_fino or sagoma or scheda == null or get_child_count() == 0:
		return
	intero_fino = vuole
	Vestito.stacchi(get_child(0), maxf(Vestito.stacco_di(scheda, profilo), intero_fino))


## i tre aerei in vista più vicini all'occhio restano interi fino a INTERO_FINO metri
static func scegli_interi(aerei: Array[VistaAereo], occhio: Vector3) -> void:
	var voluti: Array[Array] = []
	for v: VistaAereo in aerei:
		var d: float = occhio.distance_to(v.global_position) - (INTERO_MARGINE if v.intero_fino > 0.0 else 0.0)
		if v.animata and not v.sagoma and d < INTERO_FINO:
			voluti.append([d, v])
		else:
			v.tieni_intero(false)
	voluti.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i: int in voluti.size():
		(voluti[i][1] as VistaAereo).tieni_intero(i < INTERI)


func categoria() -> StringName:
	return &"aereo"


func _montato() -> void:
	intero_fino = 0.0                     # il modello è nuovo: gli stacchi sono quelli della scheda
	_dischi_sagoma.clear()
	_monta_eliche()
	for n: Node in find_children("*", "Node3D", true, false):
		var nome_parte: StringName = n.name
		if String(nome_parte).get_slice("_", 0) in ["Alettone", "Equilibratore", "Timone", "Flap", "Freno"]:
			_parti[nome_parte] = n as Node3D
			_riposo[nome_parte] = (n as Node3D).basis
	var trovati: Array[Node] = find_children("*", "AnimationPlayer", true, false)
	if not trovati.is_empty():
		_anim = trovati[0] as AnimationPlayer
	_carrello = 1.0 if (mezzo as Aereo).comandi.carrello else 0.0
	_volo_a = (mezzo as Aereo).assetto_volo
	_volo_b = _volo_a
	_mostra_carrello()
	_appendi()
	if scheda != null and scheda.punti.has(&"occhi"):
		_pilota = PilotaInCabina.per_squadra(mezzo.squadra, scheda.grezza.has("interni"))
		add_child(_pilota)
		_pilota.siedi(punto(&"occhi"), Vestito.stacco_di(scheda, profilo))
		if mezzo.scritte.has("casco"):
			_pilota.casco(StringName(mezzo.scritte["casco"]))
		_interni = InterniAereo.di(scheda, profilo)
		if _interni != null:
			add_child(_interni)
	for posto: StringName in [&"equipaggio", &"mitragliere"]:
		for occhi: Vector3 in (scheda.punti.get(posto, []) if scheda != null else []):
			var p: PilotaInCabina = PilotaInCabina.per_squadra(mezzo.squadra)
			add_child(p)
			p.mani_ferme = true
			p.siedi(occhi, Vestito.stacco_di(scheda, profilo))
			p.rotation.y = PI if posto == &"mitragliere" else 0.0
			_equipaggio.append(p)
	_monta_torrette()
	_monta_vano()


func _monta_vano() -> void:
	_fondo = find_child("Vano_fondo", true, false) as Node3D
	for n: Node in find_children("Vano*_?x", "Node3D", true, false):
		_portelli.append(n as Node3D)
		_riposo[n.name] = (n as Node3D).basis      # z del perno lungo la cerniera
	_apri_vano()


## a che punto sono i portelli: 0 chiusi, 1 aperti
func apertura_vano() -> float:
	return _aperto


func _muovi_vano(a: Aereo, delta: float) -> void:
	var voluto: float = 1.0 if a.vano_s > 0.0 and a.vivo else 0.0
	if _aperto != voluto:
		_aperto = move_toward(_aperto, voluto, delta / VANO_APRE)
		_apri_vano()


func _apri_vano() -> void:
	var v: Dictionary = scheda.grezza.get("vano", {}) if scheda != null else {}
	var angolo: float = deg_to_rad(float(v.get("apre", 0.0))) * smoothstep(0.0, 1.0, _aperto)
	# quelli a serranda del B-24 salgono lungo i fianchi: un filo più larghi, per scorrere fuori dalla pelle
	var largo: float = lerpf(1.0, float(v.get("gonfia", 1.0)), minf(_aperto * 5.0, 1.0))
	for n: Node3D in _portelli:
		var verso: float = 1.0 if String(n.name).ends_with("dx") else -1.0
		n.basis = (_riposo[n.name] * Basis(Vector3.BACK, verso * angolo)).scaled(Vector3(largo, largo, 1.0))
	if _fondo != null:
		_fondo.visible = _aperto > 0.0 and (_portelli.is_empty() or _portelli[0].visible)     # nell'aereo a pezzi no
	if _dentro:
		for n: Node3D in _appesi:
			n.visible = _aperto > 0.0


func _monta_torrette() -> void:
	var nomi: Array = scheda.grezza.get("torrette_mobili", []) if scheda != null else []
	for i: int in nomi.size():
		var t: Node3D = find_child("Torretta_%d" % (i + 1), true, false) as Node3D
		var c: Node3D = find_child("Canne_%d" % (i + 1), true, false) as Node3D
		if t == null or c == null:
			continue
		var m: Mobile = Mobile.new()
		m.nome = String(nomi[i])
		m.torretta = t
		m.canne = c
		var occhi: Array = scheda.grezza.get("torrette_occhi", [])
		if i < occhi.size() and occhi[i] is Dictionary:
			m.appeso = occhi[i]
		elif i < occhi.size() and occhi[i] != null:
			m.occhio = Vector3(float(occhi[i][0]), float(occhi[i][1]), float(occhi[i][2]) if (occhi[i] as Array).size() > 2 else 0.0)
			m.fuori = float(occhi[i][3]) if (occhi[i] as Array).size() > 3 else 0.0
			m.chino = float(occhi[i][4]) if (occhi[i] as Array).size() > 4 else 0.0
			m.alza = float(occhi[i][5]) if (occhi[i] as Array).size() > 5 else 0.0
		else:                                              # con la cupola che gira si guarda da più in alto
			m.occhio = Vector3(0.34, 0.5, 0.0) if t.get_child_count() > 1 else Vector3(0.17, 0.62, 0.0)
		m.riposo = (t.basis * c.basis * Vector3.FORWARD).normalized()
		m.verso = m.riposo
		for p: PilotaInCabina in _equipaggio:
			if absf(wrapf(p.rotation.y, 0.0, TAU) - PI) < 0.1 and Vector2(p.position.x - t.position.x, p.position.z - t.position.z).length() < 0.8:
				m.mitragliere = p
		_mobili.append(m)


## le canne vanno dove punta la torretta del volo: di chi gioca subito, dei mitraglieri col tempo di brandeggiare
func _punta_torrette(a: Aereo, delta: float) -> void:
	var d: Danni = a.danni as Danni
	if d == null:
		return
	var indietro: Basis = global_basis.orthonormalized().inverse()
	for m: Mobile in _mobili:
		if m.mitragliere != null:
			m.mitragliere.visible = true
		var voluto: Vector3 = m.riposo
		var fretta: float = 3.0
		for i: int in d.armamento.torrette.size():
			var t: Armi.Torretta = d.armamento.torrette[i]
			if t.nome != m.nome:
				continue
			if (d.armamento.torrette_fuori & (1 << i)) != 0:
				fretta = 0.0                     # rotta: resta com'è
			elif t.verso != Vector3.ZERO:
				voluto = (indietro * t.verso).normalized()
				fretta = 25.0 if (d.armamento.torrette_occupate & (1 << i)) != 0 else 9.0
		if fretta > 0.0:
			m.punta(voluto, 1.0 - exp(-fretta * delta))


## le armi vere dietro le canne del posto di chi gioca (mezzi/armi): [file, lunghezza, quanto sporge sopra, quanto sotto l'asse]
const ARMI_VERE: Dictionary[String, Array] = {"USA": ["res://mezzi/armi/m2.glb", 0.86, 0.13, 0.07], "Giappone": ["res://mezzi/armi/type92.glb", 0.39, 0.09, 0.154]}
var _armi_mano: Array[Node3D] = []

## il collimatore davanti a chi pilota: il centro del vetro sta sulla linea dei colpi, a MIRINO_M dall'occhio
const MIRINI: Dictionary[String, String] = {"USA": "res://mezzi/armi/mirino_usa.glb", "Giappone": "res://mezzi/armi/mirino_jp.glb"}
const COL_MIRINO: Array[StringName] = [&"a6m", &"d4y", &"j2m", &"j7w", &"f4f", &"f4u", &"f6f", &"p38", &"p40", &"p47", &"p51", &"sbd", &"tbf"]
const MIRINO_M: float = 0.55
const COL_COFANO: Array[StringName] = [&"sbd"]        # le altre armi sul muso si vedono dal modello, o sono nascoste davvero
const COFANO_SU: float = 0.1             ## m sopra la linea di volata: più in basso restano dentro il cofano
var _davanti: Array[Node3D] = []        ## quello che si monta davanti a chi pilota


## sedendosi si montano, alzandosi si tolgono: da fuori l'aereo resta quello di tutti
func _mirino_vero(si: bool) -> void:
	if not si:
		for n: Node3D in _davanti:
			if is_instance_valid(n):
				remove_child(n)
				n.free()
		_davanti.clear()
		return
	if not _davanti.is_empty():
		return
	if scheda.id in COL_MIRINO:
		var file: String = MIRINI.get(DatiAerei.di(scheda.id).get("nazione", "USA"), "")
		if not ResourceLoader.exists(file):
			file = MIRINI["Giappone"]          # un collimatore c'è per tutti, finché non c'è quello della sua nazione
		if ResourceLoader.exists(file):
			var s: Array = DatiAerei.leggi_json("res://regia/cabine.json").get(String(scheda.id), [0.0, 0.0])
			_monta(file, punto(&"occhi") + Vector3(float(s[0]), float(s[1]), -MIRINO_M))
	if scheda.id in COL_COFANO:       # la mitragliatrice che il modello non ha, sopra il cofano
		for g: Dictionary in DatiAerei.parte(scheda.id, "armamento").get("gruppi", []):
			for b: Array in g.get("bocche", []):
				var cassetta: Node3D = _monta(ARMI_VERE["USA"][0], Sagome._v(b) + Vector3(0.0, COFANO_SU, 0.0)).find_child("Cassetta", true, false) as Node3D
				if cassetta != null:
					cassetta.visible = false


func _monta(file: String, dove: Vector3) -> Node3D:
	var n: Node3D = (load(file) as PackedScene).instantiate() as Node3D
	add_child(n)
	n.position = dove
	_davanti.append(n)
	return n


## le bocche misurate (nucleo/volo/bocche.json), lette da qui: nominare la classe delle postazioni si porterebbe dietro la battaglia
static var _bocche_viste: Dictionary = {}


## Mette culatta, impugnature e caricatore in coda alle canne di quel posto, solo per chi gioca e finché ci sta; "" le toglie.
## `occhio` (mondo) è quello di quando ci si siede: l'arma sta un palmo davanti e sotto la linea di mira, rimpicciolita se serve
func arma_in_mano(nome: String, occhio: Vector3 = Vector3.ZERO) -> void:
	for n: Node3D in _armi_mano:
		if is_instance_valid(n):
			n.get_parent().remove_child(n)
			n.free()
	_armi_mano.clear()
	if nome == "" or nome.contains("CANNON"):               # i cannoni da 20 hanno un'altra forma: restano le loro canne
		return
	if _bocche_viste.is_empty():
		_bocche_viste = DatiAerei.leggi_json("res://nucleo/volo/bocche.json")
	var punte: Array = (_bocche_viste.get(String(scheda.id), {}) as Dictionary).get(nome, {}).get("punte", [])
	var arma: Array = ARMI_VERE.get(DatiAerei.di(scheda.id).get("nazione", "USA"), ARMI_VERE["USA"])
	for m: Mobile in _mobili:
		var canne: MeshInstance3D = m.canne as MeshInstance3D
		if m.nome != nome or canne == null or not ResourceLoader.exists(arma[0]):
			continue
		var e: Vector3 = canne.global_transform.affine_inverse() * occhio
		for punta: Array in punte:
			var p: Vector3 = Sagome._v(punta)
			var fondo: float = canne.mesh.get_aabb().end.z + 0.25
			var alta: float = float(arma[2] if e.y > p.y else arma[3])
			var sotto: float = (absf(e.y - p.y) - 0.07) / alta      # sta sotto la linea di mira, anche puntando in alto
			if sotto < 0.4:                                   # occhio basso sulle canne: meno margine pur di avere l'arma
				sotto = (absf(e.y - p.y) - 0.05) / alta
			if absf(e.x - p.x) > 0.1:                         # o di lato, e il mirino resta libero
				sotto = maxf(sotto, 0.6)
			var dietro: float = minf(e.z - 0.1, fondo)
			var misura: float = minf(sotto, minf(1.0, (dietro - p.z - 0.22) / float(arma[1])))      # davanti resta della canna
			if misura < 0.4:                                  # canne corte: l'arma parte dalla bocca, se no resta tutta dietro l'occhio
				misura = minf(sotto, minf(1.0, (fondo - p.z - 0.06) / float(arma[1])))
				dietro = p.z + 0.06 + float(arma[1]) * misura
			if misura < 0.4:
				continue
			var g: Node3D = (load(arma[0]) as PackedScene).instantiate() as Node3D
			canne.add_child(g)
			g.scale = Vector3.ONE * misura
			g.position = Vector3(p.x, p.y, dietro - float(arma[1]) * misura)
			var cassetta: Node3D = g.find_child("Cassetta", true, false) as Node3D
			if cassetta != null and punte.size() > 1:        # nelle torrette binate le cassette si compenetrano
				cassetta.visible = false
			_armi_mano.append(g)


## chi gioca sta a quella torretta e guarda verso «dove» (mondo): i suoi occhi, dietro e sopra le canne. Senza modello che gira, INF
func occhio_alle_canne(nome: String, dove: Vector3) -> Vector3:
	for m: Mobile in _mobili:
		if m.nome == nome:
			if m.mitragliere != null:
				m.mitragliere.visible = false    # è lui: se no la sua testa è davanti alla camera
			if not m.appeso.is_empty():
				return _occhio_appeso(m, dove)
			# l'occhio si mette negli assi dell'aereo, come le canne: in quelli del mondo, con l'aereo inclinato, finiva nella lamiera
			var su: Vector3 = global_basis.y.normalized()
			var b: Basis = Basis.looking_at(dove, su if absf(dove.dot(su)) < 0.9995 else -global_basis.z.normalized())
			# puntando in alto «dietro le canne» sarebbe dentro la fusoliera e lo schermo resterebbe nero: l'occhio non scende (29/12)
			var dietro: Vector3 = b.z - su * minf(0.0, b.z.dot(su)) * 0.8
			var sporto: float = m.fuori * clampf((absf(dove.dot(su)) - 0.1) / 0.4, 0.0, 1.0)      # se no vede solo il tetto del finestrino
			var avanti: float = clampf(-dove.dot((global_basis * m.riposo).normalized()) / 0.6, 0.0, 1.0)
			var salito: float = m.alza * clampf((dove.dot(su) - 0.7) / 0.25, 0.0, 1.0)
			return m.canne.global_position + b.y * (m.occhio.x - m.chino * avanti) + dietro * m.occhio.y + b.x * m.occhio.z + (global_basis * m.riposo).normalized() * sporto + su * salito
	return Vector3.INF


## l'occhio di una torretta di pancia sta sempre sotto il perno; mirando avanti, a filo della fusoliera, scende e arretra ancora,
## se no davanti alla mira c'è la pancia
func _occhio_appeso(m: Mobile, dove: Vector3) -> Vector3:
	var su: Vector3 = global_basis.y.normalized()
	var riposo: Vector3 = (global_basis * m.riposo).normalized()
	var alto: float = dove.dot(su)
	var piano: Vector3 = dove - su * alto
	var verso: Vector3 = piano.normalized() if piano.length() > 0.001 else riposo
	var avanti: float = smoothstep(0.55, 0.85, -verso.dot(riposo))
	var filo: float = avanti * (1.0 - smoothstep(0.02, 0.15, -alto))
	var salita: float = avanti * maxf(0.0, alto)
	var pancia: Array = m.appeso["pancia"]          # [giù, indietro] in più mirando avanti a filo
	var sopra: Array = m.appeso["salita"]           # e per ogni unità di seno sopra l'orizzonte
	var giu: float = float(m.appeso["sotto"]) + float(pancia[0]) * filo + float(sopra[0]) * salita
	var indietro: float = float(m.appeso["dietro"]) + float(pancia[1]) * filo + float(sopra[1]) * salita
	return m.canne.global_position - su * giu - verso * indietro


## chi siede ai comandi: la regia gli dice dove guardare, null se il modello non ha un posto per lui
func pilota() -> PilotaInCabina:
	return _pilota


## si guarda dal posto di guida: la cabina prende i suoi particolari e gli strumenti si muovono. Lo chiama la regia a ogni fotogramma
func abitacolo(si: bool, attorno: Vector3 = Vector3.INF) -> void:
	if not si:
		arma_in_mano("")
		_mirino_vero(false)
		if _abitacolo != null:
			_abitacolo.spegni()
		return
	if sagoma or scheda == null or not scheda.punti.has(&"occhi"):
		return
	if _abitacolo == null:
		_abitacolo = Abitacolo.new(self)
		if _interni != null:
			_interni.pieni()
	_abitacolo.accendi(attorno if attorno.is_finite() else punto(&"occhi"))
	_mirino_vero(not attorno.is_finite())


func passo_fatto() -> void:
	super()
	_volo_a = _volo_b
	_volo_b = (mezzo as Aereo).assetto_volo
	if (mezzo as Aereo).carico_rimasto != _quanti_appesi or (mezzo as Aereo).appeso != _quale_appeso:
		_appendi()
	_a_pezzi((mezzo as Aereo).danni as Danni)


## Esploso o schiantato: il corpo intero sparisce e restano i pezzi e il fumo degli effetti. Gli altri aerei li toglie la simulazione;
## quello di chi gioca resta nell'elenco perché la camera lo guarda, e si vedeva sano, fermo sull'acqua, fino alla fine della partita
func _a_pezzi(d: Danni) -> void:
	var intero: bool = d == null or d.presente()
	if intero != _intero:
		_intero = intero
		visible = intero


## dov'era appeso il prossimo pezzo che se ne va, rispetto all'aereo: chi ne segue la caduta parte da lì. INF se non si vedeva
func lascia() -> Vector3:
	_andati += 1
	return _appesi[_andati - 1].position if _andati <= _appesi.size() else Vector3.INF


## quello che si stacca lo segue VistaOrdigno
func _appendi() -> void:
	var a: Aereo = mezzo as Aereo
	var via: int = _quanti_appesi - a.carico_rimasto
	_quanti_appesi = a.carico_rimasto
	_quale_appeso = a.appeso
	_andati = 0
	# ognuno ha il suo posto: se ne vanno i primi, gli altri non si toccano
	if via > 0 and _dentro and _aperto < VANO_DI_COLPO:
		_aperto = VANO_DI_COLPO
		_apri_vano()
	if via > 0 and _appesi.size() == a.carico_rimasto + via and _carico == a.portati:
		for i: int in via:
			(_appesi.pop_front() as Node3D).queue_free()
		return
	for n: Node3D in _appesi:
		n.queue_free()
	_appesi.clear()
	_carico.assign(a.portati)
	if scheda == null or a.carico_rimasto > a.portati.size():
		return
	_dentro = VistaOrdigno.nel_vano(scheda, a.portati)
	_appesi = VistaOrdigno.sotto(scheda, a.portati, a.carico_rimasto, profilo)
	for n: Node3D in _appesi:
		n.visible = not _dentro or _aperto > 0.0
		add_child(n)


func disegna(f: float, delta: float) -> void:
	super(f, delta)
	_muovi_carrello(delta)
	if _volo_a.length_squared() > 0.5 and _volo_b.length_squared() > 0.5:
		_volo = _volo_a.slerp(_volo_b, f)


func assetto_volo() -> Quaternion:
	return _volo


func _anima(delta: float) -> void:
	var a: Aereo = mezzo as Aereo
	_gira_eliche(a.giri * GIRI_MAX, delta, (a.danni as Danni).motore_fermo if a.danni is Danni else 0)
	if not minuta:
		return
	var voluti: Vector4 = Vector4(a.comandi.rollio, a.comandi.beccheggio, a.comandi.imbardata, a.comandi.flap)
	_angoli = _angoli.lerp(voluti, 1.0 - exp(-12.0 * delta))
	# x del perno verso destra, bordo d'uscita verso +z: un angolo positivo abbassa il bordo d'uscita
	_gira(&"Alettone_dx", Vector3.RIGHT, -_angoli.x * ALETTONE)
	_gira(&"Alettone_sx", Vector3.RIGHT, _angoli.x * ALETTONE)
	# nei canard (J7W) l'equilibratore sta davanti: per tirare su il bordo d'uscita va giù
	var canard: float = -1.0 if scheda.grezza.get("canard", false) else 1.0
	_gira(&"Equilibratore", Vector3.RIGHT, -_angoli.y * EQUILIBRATORE * canard)
	_gira(&"Timone", Vector3.UP, _angoli.z * TIMONE)
	_gira(&"Timone_2", Vector3.UP, _angoli.z * TIMONE)       # il secondo, a sinistra, di chi ha due derive (B-25)
	var flap: float = _angoli.w * FLAP
	if _parti.has(&"Freno_dx"):
		_freni = lerpf(_freni, 1.0 if a.comandi.freni_picchiata else 0.0, 1.0 - exp(-FRENO_LENTO * delta))
		_gira(&"Freno_sx", Vector3.RIGHT, -_freni * FRENO_SU)
		_gira(&"Freno_dx", Vector3.RIGHT, -_freni * FRENO_SU)
		flap = maxf(flap, _freni * FRENO_GIU)
	_gira(&"Flap_sx", Vector3.RIGHT, flap)
	_gira(&"Flap_dx", Vector3.RIGHT, flap)
	if _pilota != null:
		_pilota.segui(a, delta)
		if _interni != null:
			_interni.segui(_pilota.mani())
	if _abitacolo != null:
		_abitacolo.aggiorna(a, delta)
	for p: PilotaInCabina in _equipaggio:
		p.segui(a, delta)
	if not _mobili.is_empty():
		_punta_torrette(a, delta)
	if not _portelli.is_empty():
		_muovi_vano(a, delta)


func _gira(parte: StringName, asse: Vector3, angolo: float) -> void:
	if _parti.has(parte):
		_parti[parte].basis = _riposo[parte] * Basis(asse, angolo)


## il carrello si muove anche per chi nessuno inquadra: fermato lì (vedi Quadro), un nemico decollato tornava in vista a ruote giù
func _muovi_carrello(delta: float) -> void:
	var a: Aereo = mezzo as Aereo
	var giu: float = 1.0 if a.comandi.carrello or a.secondi_carrello <= 0.0 else 0.0
	if _carrello != giu:
		_carrello = move_toward(_carrello, giu, delta / maxf(a.secondi_carrello, 0.1))
		_mostra_carrello()


## l'animazione «carrello» del modello va da tutto su (inizio) a tutto giù (fine)
func _mostra_carrello() -> void:
	if _anim != null and _anim.has_animation(&"carrello"):
		_anim.play(&"carrello")
		_anim.seek(_carrello * _anim.current_animation_length, true)
		_anim.pause()
