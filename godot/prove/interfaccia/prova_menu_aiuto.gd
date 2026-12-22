class_name AiutoMenu
extends Prova
## Pezzi comuni alle prove di menu, hangar e impostazioni (non ha prove sue): aerei finti fatti di scatole, scritti in
## user://, uno schermo finto a misura di telefono e il ripristino di ciò che le prove cambiano.

const BASE: String = "user://prova_menu"
## formato -> margini dell'area sicura in punti (sinistra, sopra, destra, sotto)
const FORMATI: Dictionary = {"390x844": Vector4(0, 47, 0, 34), "844x390": Vector4(47, 0, 47, 21), "820x1180": Vector4(0, 24, 0, 20),
	"1180x820": Vector4(0, 24, 0, 20), "1440x900": Vector4(0, 0, 0, 0)}


## il genitore del menu, come `avvio/principale.gd`: si segna le azioni chieste
class Padre:
	extends Node
	var chiamate: Array[StringName] = []

	func ascolta(azione: StringName, _dati: Dictionary) -> void:
		chiamate.append(azione)


static func prima() -> Dictionary:
	var valori: Dictionary = {}
	for voce: String in Impostazioni.PARTENZA:
		var v: Variant = Impostazioni.leggi(voce)
		valori[voce] = (v as Dictionary).duplicate() if v is Dictionary else v
	aerei_finti()
	CatalogoHangar.cartella_aerei = BASE + "/aerei/"
	CatalogoHangar.cartella_dati = BASE + "/dati/"
	SceltaVolo.file_campagna = BASE + "/campagna_che_non_ce.json"
	SceltaVolo.missione_campagna = &"op3-m1"
	SceltaVolo.aereo = &""
	SceltaVolo.livrea = &""
	SceltaVolo.carico = &"pulito"
	SceltaVolo.scegli(&"campagna")
	KitMenu.punto_finto = 1.0
	KitMenu.sicura_finta = Vector4.ZERO
	Impostazioni.scrivi("gioco/lingua", "en")
	return valori


static func dopo(valori: Dictionary) -> void:
	for voce: String in valori:
		Impostazioni.scrivi(voce, valori[voce])
	CatalogoHangar.cartella_aerei = "res://mezzi/aerei/"
	CatalogoHangar.cartella_dati = "res://dati/aerei/"
	SceltaVolo.file_campagna = "res://dati/campagna/campagna.json"
	MenuPrincipale.scena_conto = "res://interfaccia/conto/conto.tscn"
	KitMenu.punto_finto = 0.0
	KitMenu.sicura_finta = Vector4(-1.0, -1.0, -1.0, -1.0)


static func scrivi_json(via: String, cosa: Variant) -> void:
	DirAccess.make_dir_recursive_absolute(via.get_base_dir())
	var f: FileAccess = FileAccess.open(via, FileAccess.WRITE)
	f.store_string(cosa if cosa is String else JSON.stringify(cosa))
	f.close()


## tre aerei di scatole (con carrello animato), uno non giocabile, una nave e una scheda rotta
static func aerei_finti() -> void:
	if FileAccess.file_exists(BASE + "/aerei/f6f/scheda.json"):
		return
	for id: String in ["f6f", "f4u", "a6m", "nonsigioca", "nave"]:
		var cartella: String = BASE + "/aerei/" + id
		DirAccess.make_dir_recursive_absolute(cartella)
		var scena: PackedScene = _modello(10.0 if id == "f4u" else 8.0)
		ResourceSaver.save(scena, cartella + "/" + id + ".tscn")
		var d: Dictionary = {"id": id, "categoria": "nave" if id == "nave" else "aereo", "nome": id.to_upper() + " di prova",
			"misure": [12.0, 4.0, 9.0], "scena": cartella + "/" + id + ".tscn", "dal": "1942-01-01", "al": "1945-09-02"}
		if id != "a6m":
			d["livree"] = [{"id": "fabbrica", "nome": "STANDARD", "campione": "#dddddd"}, {"id": "blu", "nome": "Blue", "tinta": "#8899bb"}]
		scrivi_json(cartella + "/scheda.json", d)
	scrivi_json(BASE + "/aerei/rotta/scheda.json", "{non è json")
	scrivi_json(BASE + "/dati/nonsigioca.json", {"giocabile": false})
	scrivi_json(BASE + "/dati/f6f.json", {"vel_max_kmh": 612, "armi": [{"nome": "Browning 12.7 mm", "quante": 6}]})


static func _modello(apertura: float) -> PackedScene:
	var radice_modello: Node3D = Node3D.new()
	radice_modello.name = "Modello"
	var pezzi: Array = [["Fusoliera", Vector3(1.3, 1.4, 9.0), Vector3(0.0, 1.9, 0.0)], ["Ali", Vector3(apertura + 2.0, 0.2, 2.0), Vector3(0.0, 1.7, -0.8)],
		["RuotaSx", Vector3(0.25, 0.7, 0.7), Vector3(-1.8, 1.6, -1.4)], ["RuotaDx", Vector3(0.25, 0.7, 0.7), Vector3(1.8, 1.6, -1.4)],
		["Ruotino", Vector3(0.2, 0.3, 0.3), Vector3(0.0, 0.75, 4.0)], ["Elica", Vector3(3.4, 0.15, 0.1), Vector3(0.0, 1.9, -4.6)]]
	for p: Array in pezzi:
		var m: MeshInstance3D = MeshInstance3D.new()
		m.name = p[0]
		var scatola: BoxMesh = BoxMesh.new()
		scatola.size = p[1]
		var colore: StandardMaterial3D = StandardMaterial3D.new()
		var tela: Image = Image.create_empty(4, 4, false, Image.FORMAT_RGB8)
		tela.fill(Color(0.6, 0.6, 0.65))
		colore.albedo_texture = ImageTexture.create_from_image(tela)
		scatola.material = colore
		m.mesh = scatola
		m.position = p[2]
		radice_modello.add_child(m)
		m.owner = radice_modello
	var anima: AnimationPlayer = AnimationPlayer.new()
	anima.name = "Anima"
	radice_modello.add_child(anima)
	anima.owner = radice_modello
	var carrello: Animation = Animation.new()
	carrello.length = 1.0
	for r: Array in [["RuotaSx", Vector3(-1.8, 0.35, -1.4), Vector3(-1.8, 1.6, -1.4)], ["RuotaDx", Vector3(1.8, 0.35, -1.4), Vector3(1.8, 1.6, -1.4)]]:
		var t: int = carrello.add_track(Animation.TYPE_POSITION_3D)
		carrello.track_set_path(t, NodePath(r[0]))
		carrello.position_track_insert_key(t, 0.0, r[2])
		carrello.position_track_insert_key(t, 1.0, r[1])
	var libreria: AnimationLibrary = AnimationLibrary.new()
	libreria.add_animation(&"carrello", carrello)
	anima.add_animation_library(&"", libreria)
	var scena: PackedScene = PackedScene.new()
	scena.pack(radice_modello)
	radice_modello.free()
	return scena


## uno schermo finto largo quanto il formato (un'unità = un punto), dentro al nodo della prova
func schermo(formato: String) -> SubViewport:
	var v: SubViewport = SubViewport.new()
	v.size = Vector2i(int(formato.get_slice("x", 0)), int(formato.get_slice("x", 1)))
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	radice.add_child(v)
	KitMenu.sicura_finta = FORMATI[formato]
	return v


## il menu vero dentro uno schermo finto, figlio di un genitore che registra ciò che chiede
func menu_in(v: SubViewport) -> MenuPrincipale:
	var padre: Padre = Padre.new()
	v.add_child(padre)
	var m: MenuPrincipale = (load("res://interfaccia/menu.tscn") as PackedScene).instantiate() as MenuPrincipale
	m.chiede.connect(padre.ascolta)
	padre.add_child(m)
	await fotogrammi(3)
	return m


static func pad(v: Viewport, tasto: JoyButton) -> void:
	for giu: bool in [true, false]:
		var e: InputEventJoypadButton = InputEventJoypadButton.new()
		e.button_index = tasto
		e.pressed = giu
		v.push_input(e)


static func escape(v: Viewport) -> void:
	for giu: bool in [true, false]:
		var e: InputEventKey = InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.physical_keycode = KEY_ESCAPE
		e.pressed = giu
		v.push_input(e)


static func comandi_in(n: Node) -> Array[Control]:
	var r: Array[Control] = []
	for c: Node in n.find_children("*", "Control", true, false):
		if (c as Control).is_visible_in_tree() and (c as Control).get_focus_mode_with_override() == Control.FOCUS_ALL:
			r.append(c as Control)
	return r
