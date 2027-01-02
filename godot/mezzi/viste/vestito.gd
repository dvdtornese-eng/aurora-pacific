class_name Vestito
extends RefCounted
## Mette i materiali a un modello appena montato. I .glb non contengono immagini: qui si caricano le texture giuste per il dispositivo
## (piene o a metà misura), così un telefono non apre mai quelle da 4096. Nel profilo High il colore è pieno, rilievo e materiali a metà.
##   <cartella>/<id>[_<materiale>][_<livrea>]_colore.webp · <id>[_<materiale>]_orm.webp · <id>[_<materiale>]_normali.webp
## e gli stessi con _telefono alla fine. Il nome del materiale nel .glb dice il file: «vernice» resta senza nome, «lontano» ha solo il
## colore, «vetro» non ha immagini, «cruscotto» prende gli strumenti comuni a tutti gli aerei (strumenti/modelli/cruscotto.py), «interni» i mobili della cabina (InterniAereo). I materiali si tengono in memoria una volta sola: venti Zero uguali usano lo stesso.

const VERNICE: Shader = preload("res://mezzi/materiali/vernice.gdshader")
const VETRO: Shader = preload("res://mezzi/materiali/vetro.gdshader")
const ELICA: Shader = preload("res://mezzi/materiali/elica.gdshader")
const DISCO: Shader = preload("res://mezzi/materiali/elica_disco.gdshader")
const CRUSCOTTO: String = "res://mezzi/materiali/cruscotto"
## le immagini di sedili, mensole e pedaliere: una serie per nazione, comune ai suoi aerei (voce «interni» della scheda)
const INTERNI: String = "res://mezzi/materiali/interni_"
## la parte ferma al centro dell'elica, in parti del raggio
const MOZZO: float = 0.16
## pezzi la cui ombra si nota solo da vicino e su uno schermo grande
const PEZZI_FINI: Array[String] = ["Alettone", "Flap", "Freno", "Equilibratore", "Timone", "Elica", "Carrello", "Portello", "Torretta", "Canne", "Vano", "Vano2", "Lontano"]

static var _fatti: Dictionary[String, Material] = {}
static var _neutra: ImageTexture
static var _chiusi: Dictionary[String, Shader] = {}


## radice: la scena <id>.tscn, con i figli «Vicino» e «Lontano» (e «Rovina» per gli edifici). livrea vuota = quella di serie.
## in_mostra: un mezzo solo guardato da vicino (hangar): sui computer prende tutto a misura piena
static func metti(radice: Node, scheda: SchedaMezzo, profilo: ProfiloGrafico, livrea: String = "", in_mostra: bool = false) -> void:
	var stacco: float = stacco_di(scheda, profilo)
	var telefono: bool = profilo.leggero()
	var rilievo_mezzo: bool = telefono or (profilo.mezzi_rilievo_mezzo and not in_mostra)
	var al_chiuso: bool = in_mostra and RenderingServer.get_current_rendering_method() == "gl_compatibility"
	for quale: String in ["Vicino", "Lontano"]:
		var n: Node = radice.get_node_or_null(quale)
		if n == null:
			continue
		_vesti(n, scheda, livrea, telefono, rilievo_mezzo, al_chiuso)
		_distanze(n, 0.0 if quale == "Vicino" else stacco, stacco if quale == "Vicino" else 0.0)
	if radice.has_node(^"Rovina"):
		_vesti(radice.get_node(^"Rovina"), scheda, livrea, telefono, rilievo_mezzo, al_chiuso)
	if not profilo.mezzi_ombre_fini:
		for n: MeshInstance3D in _maglie(radice):
			if String(n.name).get_slice("_", 0) in PEZZI_FINI:
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## sposta a `stacco` metri lo scambio fra il modello vicino e quello da lontano di un mezzo già vestito
static func stacchi(radice: Node, stacco: float) -> void:
	for quale: String in ["Vicino", "Lontano"]:
		var n: Node = radice.get_node_or_null(quale)
		if n != null:
			_distanze(n, 0.0 if quale == "Vicino" else stacco, stacco if quale == "Vicino" else 0.0)


## una sagoma senza il suo modello vicino si vede a ogni distanza
static func sempre(radice: Node) -> void:
	_distanze(radice, 0.0, 0.0)


## a quanti metri il modello da lontano prende il posto di quello vicino, su questo dispositivo. Una nave resta grande sullo schermo
## anche lontano: per lei l'accorciamento vale la metà
static func stacco_di(scheda: SchedaMezzo, profilo: ProfiloGrafico) -> float:
	var parte: float = profilo.mezzi_dettaglio
	if scheda.categoria != &"aereo":
		parte = lerpf(1.0, parte, 0.5)
	return scheda.grezza.get("lontano_da", 0.0) * parte


static func _vesti(radice: Node, scheda: SchedaMezzo, livrea: String, telefono: bool, rilievo_mezzo: bool, al_chiuso: bool) -> void:
	for n: MeshInstance3D in _maglie(radice):
		for i: int in n.mesh.get_surface_count():
			var suo: Material = n.mesh.surface_get_material(i)
			var nome: String = suo.resource_name if suo != null else "vernice"
			if nome == "vetro":
				n.set_surface_override_material(i, _vetro(scheda))
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				var gira: float = mozzo_di(scheda) if String(n.name).begins_with("Elica") else 0.0
				var pelle: ShaderMaterial = _vernice(base_immagini(scheda, nome), livrea, telefono, rilievo_mezzo, gira, al_chiuso) as ShaderMaterial
				pelle.set_shader_parameter(&"lustro", 1.0 if scheda.categoria == &"aereo" else 0.0)
				pelle.set_shader_parameter(&"strumenti", 1.0 if nome == "cruscotto" else 0.0)    # le lancette sul disegno
				if scheda.grezza.has("interni"):
					pelle.set_shader_parameter(&"interni", 1.0 if nome == "interni" else 2.0)
				n.set_surface_override_material(i, pelle)


## dove stanno le immagini di un materiale: accanto al modello, tranne il cruscotto, che è uno solo per tutti gli aerei, e le navi
## ricavate da un'altra («veste», strumenti/modelli/parente.py), che di loro hanno solo il colore da lontano
static func base_immagini(scheda: SchedaMezzo, nome: String) -> String:
	if nome == "cruscotto":
		return CRUSCOTTO
	if nome == "interni":
		return INTERNI + String(scheda.grezza["interni"])
	var cartella: String = scheda.scena.get_base_dir()
	var di: String = String(scheda.id)
	if nome != "lontano" and scheda.grezza.has("veste"):
		di = scheda.grezza["veste"]
		cartella = cartella.get_base_dir().path_join(di)
	return "%s/%s%s" % [cartella, di, "" if nome == "vernice" else "_" + nome]


## gli interni delle due nazioni hanno colori e scritte loro, ma bugne e materiali sono gli stessi: un'immagine sola
static func _rilievo(base: String) -> String:
	return INTERNI.trim_suffix("_") if base.begins_with(INTERNI) else base


## fin dove l'elica resta piena quando le pale spariscono, in metri. Un'ogiva grande (P-38) lo dice nella scheda con «mozzo», se no si sgrana
static func mozzo_di(scheda: SchedaMezzo) -> float:
	return scheda.grezza.get("mozzo", float(scheda.grezza.get("elica_raggio", 0.0)) * MOZZO)


## il disco delle pale in movimento, da mettere sul perno di un'elica. null se la scheda non dice quanto è grande
static func disco(scheda: SchedaMezzo) -> MeshInstance3D:
	var raggio: float = scheda.grezza.get("elica_raggio", 0.0)
	if raggio <= 0.0:
		return null
	var chiave: String = "disco|" + scheda.id
	if not _fatti.has(chiave):
		var m: ShaderMaterial = ShaderMaterial.new()
		m.shader = DISCO
		m.set_shader_parameter(&"raggio", raggio)
		m.set_shader_parameter(&"mozzo", mozzo_di(scheda))
		m.set_shader_parameter(&"pale", scheda.grezza.get("elica_pale", 3.0))
		_fatti[chiave] = m
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2.ONE * raggio * 2.04
	q.material = _fatti[chiave]
	var n: MeshInstance3D = MeshInstance3D.new()
	n.name = "Disco"
	n.mesh = q
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visible = false
	return n


## i mobili della cabina di un aereo, che stanno in un file a parte
static func metti_interni(radice: Node, scheda: SchedaMezzo, profilo: ProfiloGrafico, in_mostra: bool = false) -> void:
	_vesti(radice, scheda, "", profilo.leggero(), profilo.leggero() or (profilo.mezzi_rilievo_mezzo and not in_mostra), in_mostra and RenderingServer.get_current_rendering_method() == "gl_compatibility")


static func _maglie(radice: Node) -> Array[MeshInstance3D]:
	var tutte: Array[MeshInstance3D] = []
	if radice is MeshInstance3D:
		tutte.append(radice as MeshInstance3D)
	for n: Node in radice.find_children("*", "MeshInstance3D", true, false):
		tutte.append(n as MeshInstance3D)
	return tutte


## Senza margini: con il margine Godot tiene nascosto chi nasce (o ricompare) nella fascia dello scambio, e lì l'aereo non si vedeva affatto,
## né vicino né lontano, finché non ne usciva
static func _distanze(radice: Node, da: float, a: float) -> void:
	for n: MeshInstance3D in _maglie(radice):
		n.visibility_range_begin = da
		n.visibility_range_end = a
		n.visibility_range_begin_margin = 0.0
		n.visibility_range_end_margin = 0.0


## le copie da lontano hanno solo il colore: senza questa lo shader leggerebbe bianco, cioè metallo pieno, e verrebbero quasi nere
static func _opaca() -> Texture2D:
	if _neutra == null:
		var i: Image = Image.create_empty(4, 4, false, Image.FORMAT_RGB8)
		i.fill(Color(1.0, 0.85, 0.0))                                   # luce piena, ruvida, niente metallo
		_neutra = ImageTexture.create_from_image(i)
	return _neutra


## il vetro è uno per tutti, tranne per chi ha un muso a vetri coi telai (scheda «vetro_muso»: z, asse_y, spicchi, anelli, velo)
static func _vetro(scheda: SchedaMezzo) -> Material:
	var muso: Dictionary = scheda.grezza.get("vetro_muso", {})
	var chiave: String = "vetro" if muso.is_empty() else "vetro|" + scheda.id
	if not _fatti.has(chiave):
		var m: ShaderMaterial = ShaderMaterial.new()
		m.shader = VETRO
		if not muso.is_empty():
			m.set_shader_parameter(&"muso_z", float(muso["z"]))
			m.set_shader_parameter(&"muso_asse_y", float(muso["asse_y"]))
			m.set_shader_parameter(&"muso_spicchi", float(muso["spicchi"]))
			m.set_shader_parameter(&"muso_anelli", Vector2(float(muso["anelli"][0]), float(muso["anelli"][1])))
			m.set_shader_parameter(&"muso_velo", float(muso["velo"]))
		_fatti[chiave] = m
	return _fatti[chiave]


## Nel browser la vernice si illumina da sé col cielo del mondo (mezzi/materiali/browser.gdshaderinc). In una sala chiusa, con luci e
## riflessi suoi, quel cielo non c'è: lì lo stesso shader lascia fare a Godot, come sugli altri renderer
static func _al_chiuso(s: Shader) -> Shader:
	var chiave: String = s.resource_path
	if not _chiusi.has(chiave):
		var c: Shader = Shader.new()
		c.code = s.code.replace("CURRENT_RENDERER == RENDERER_COMPATIBILITY", "0").replace("#ifdef NEL_BROWSER", "#if 0").replace("#ifdef AL_CHIUSO", "#if 1")
		_chiusi[chiave] = c
	return _chiusi[chiave]


## mozzo maggiore di zero = è un'elica: le pale oltre quel raggio possono sparire
static func _vernice(base: String, livrea: String, telefono: bool, rilievo_mezzo: bool, mozzo: float, al_chiuso: bool) -> Material:
	var chiave: String = "%s|%s|%s|%s|%s|%s" % [base, livrea, telefono, rilievo_mezzo, mozzo, al_chiuso]
	if _fatti.has(chiave):
		return _fatti[chiave]
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = ELICA if mozzo > 0.0 else VERNICE
	if al_chiuso:
		m.shader = _al_chiuso(m.shader)
	if mozzo > 0.0:
		m.set_shader_parameter(&"mozzo", mozzo)
	var tinta: Texture2D = _immagine(base + "_" + livrea + "_colore", telefono, true) if livrea != "" else null
	if tinta == null:                                                  # una livrea che questo modello non ha: si vede quella di serie
		tinta = _immagine(base + "_colore", telefono)
	if tinta == null:
		push_error("manca la texture " + base + "_colore.webp")
	m.set_shader_parameter(&"colore", tinta)
	var orm: Texture2D = _immagine(_rilievo(base) + "_orm", rilievo_mezzo)
	m.set_shader_parameter(&"orm", orm if orm != null else _opaca())
	m.set_shader_parameter(&"normali", _immagine(_rilievo(base) + "_normali", rilievo_mezzo))
	_fatti[chiave] = m
	return m


## prima quella giusta per il dispositivo, poi l'altra: l'app per iPhone porta con sé solo quelle da telefono (147 MB in meno), e le
## immagini piccole esistono in una misura sola. Nel browser le immagini di un mezzo sono un pacchetto a parte: se le piene non sono
## arrivate (o sono state lasciate per far posto) si prende il gemello ridotto, che ai telefoni basta per i mezzi degli altri. Vuota se
## non c'è. `solo_arrivate` è per le livree: il loro pacchetto può mancare del tutto, e allora si veste quella di serie
static func _quale(via: String, a_meta: bool, solo_arrivate: bool = false) -> String:
	var misure: Array = ["_telefono.webp", ".webp"] if a_meta else [".webp", "_telefono.webp"]
	for coda: String in misure + ["_ridotte.webp"]:
		var f: String = via + coda
		if not Pacchetti.deve_arrivare(f) and ResourceLoader.exists(f):
			return f
	if not solo_arrivate:                  # dove il gioco è intero, e nelle prove: il file c'è anche se la pagina finta non l'ha «portato»
		for coda: String in misure:
			if ResourceLoader.exists(via + coda):
				return via + coda
	return ""


## null se non c'è: lo shader ha un suo valore neutro
static func _immagine(via: String, a_meta: bool, solo_arrivate: bool = false) -> Texture2D:
	var f: String = _quale(via, a_meta, solo_arrivate)
	return load(f) as Texture2D if f != "" else null


## le immagini che `metti` caricherà per questo mezzo, per chi le vuole pronte prima (Scorta)
static func immagini(scheda: SchedaMezzo, profilo: ProfiloGrafico, livrea: String = "") -> PackedStringArray:
	var telefono: bool = profilo.leggero()
	var rilievo_mezzo: bool = telefono or profilo.mezzi_rilievo_mezzo
	var t: PackedStringArray = []
	for nome: String in ["vernice", "lontano"] + (scheda.grezza.get("materiali", []) as Array) + (["interni"] if scheda.grezza.has("interni") else []):
		var base: String = base_immagini(scheda, nome)
		var tinta: String = _quale(base + "_" + livrea + "_colore", telefono, true) if livrea != "" else ""
		for f: String in [tinta if tinta != "" else _quale(base + "_colore", telefono), _quale(_rilievo(base) + "_orm", rilievo_mezzo), _quale(_rilievo(base) + "_normali", rilievo_mezzo)]:
			if f != "" and not f in t:
				t.append(f)
	return t


## i materiali tengono in memoria le immagini di ogni mezzo mai visto: cambiando schermata si dimenticano, e quelle che nessuno mostra
## più se ne vanno (20 MB ad aereo). Chi è ancora in scena tiene i suoi
static func dimentica() -> void:
	_fatti.clear()
