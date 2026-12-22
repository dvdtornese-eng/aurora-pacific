extends RefCounted
## Chi occupa la memoria video? Si percorre la scena aperta e si pesa ogni immagine e ogni maglia una volta sola, poi si somma per
## cartella. Quello che resta fuori sono le tele del motore (3D, ombre, profondità, nuvole) e la scorta che la scheda tiene per sé.
## Lo chiama il collaudo nelle tappe con "pesi" (memoria.json); il giro intero sta nel diario, righe «COLLAUDO MEMORIA».

const MB: float = 1048576.0
const RIGHE: int = 40
const CATENE: int = 6                 ## cartelle del percorso tenute nella somma

var _visti: Dictionary = {}           ## id dell'oggetto -> vero
var _pesi: Dictionary = {}            ## chi -> [byte, descrizione]


func pesa(_misura: Callable, _assesta: int) -> Array[Dictionary]:
	var giro: SceneTree = Engine.get_main_loop() as SceneTree
	_nodo(giro.root)
	var cartelle: Dictionary = {}
	var trovati: Dictionary = {"immagini": 0, "maglie": 0}
	for chi: String in _pesi:
		var voce: Array = _pesi[chi]
		var dove: String = "/".join(chi.trim_prefix("res://").get_slice("::", 0).get_base_dir().split("/").slice(0, CATENE)) if chi.begins_with("res://") else "fatte in gioco"
		cartelle[dove] = int(cartelle.get(dove, 0)) + int(voce[0])
		trovati[voce[2]] += int(voce[0])
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	var immagini: int = rd.get_memory_usage(RenderingDevice.MEMORY_TEXTURES) if rd != null else 0
	var maglie: int = rd.get_memory_usage(RenderingDevice.MEMORY_BUFFERS) if rd != null else 0
	var tutto: int = rd.get_memory_usage(RenderingDevice.MEMORY_TOTAL) if rd != null else 0
	print("COLLAUDO MEMORIA tutto %.0f MB: immagini e tele %.0f (trovate nella scena %.0f), buffer %.0f (maglie trovate %.0f), scorta della scheda %.0f" % [
		tutto / MB, immagini / MB, trovati["immagini"] / MB, maglie / MB, trovati["maglie"] / MB, (tutto - immagini - maglie) / MB])
	_stampa("cartella", cartelle)
	_stampa("file", _pesi)
	await _tele(giro)
	var esito: Array[Dictionary] = []
	for v: Array in [["tutto", tutto], ["immagini e tele", immagini], ["immagini della scena", trovati["immagini"]], ["buffer", maglie], ["maglie della scena", trovati["maglie"]]]:
		esito.append({"parte": "%s, MB" % v[0], "gpu_ms": snappedf(v[1] / MB, 0.1), "ms": 0.0, "chiamate": 0, "risparmio_ms": 0.0})
	return esito


## le tele a schermo: si spegne una cosa per volta, si fanno rifare le tele e si guarda quanta memoria torna libera
func _tele(giro: SceneTree) -> void:
	var volo: ScenaVolo = (giro.current_scene as Principale).attuale as ScenaVolo
	if volo == null:
		push_error("memoria: non si sta volando")
		return
	giro.paused = true
	var vista: Viewport = giro.root
	var ambiente: Environment = (volo.pezzi[&"cielo"].find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	var prima: Vector2 = await _rifatte(giro, vista)
	print("COLLAUDO MEMORIA tele: finestra %s, scala 3D %.2f, ingrandimento %d, TAA %s, HDR 2D %s: immagini %.0f MB, tutto %.0f MB" % [
		vista.get_visible_rect().size if not vista is Window else Vector2((vista as Window).size), vista.scaling_3d_scale, vista.scaling_3d_mode, vista.use_taa, vista.use_hdr_2d, prima.x, prima.y])
	for v: Array in [
		["ingrandimento (senza: semplice)", vista, &"scaling_3d_mode", Viewport.SCALING_3D_MODE_BILINEAR], ["antialias nel tempo", vista, &"use_taa", false],
		["bagliore", ambiente, &"glow_enabled", false], ["ombre negli angoli (SSAO)", ambiente, &"ssao_enabled", false],
		["ombre delle luci (atlante)", vista, &"positional_shadow_atlas_size", 0], ["HDR nel 2D", vista, &"use_hdr_2d", false],
		["3D: da qui a un quarto dei punti", vista, &"scaling_3d_scale", vista.scaling_3d_scale * 0.5]]:
		var com_era: Variant = v[1].get(v[2])
		if com_era == v[3]:
			continue
		v[1].set(v[2], v[3])
		var senza: Vector2 = await _rifatte(giro, vista)
		v[1].set(v[2], com_era)
		print("COLLAUDO MEMORIA tela %7.1f MB  %s  (tutto %.1f)" % [prima.x - senza.x, v[0], prima.y - senza.y])
	await _rifatte(giro, vista)
	giro.paused = false


## il motore rifà le tele solo quando cambia la misura del 3D: la si sposta di un niente e la si rimette. Restituisce [immagini, tutto] in MB
func _rifatte(giro: SceneTree, vista: Viewport) -> Vector2:
	var scala: float = vista.scaling_3d_scale
	for x: float in [scala * 0.98, scala]:
		vista.scaling_3d_scale = x
		for i: int in 5:
			await giro.process_frame
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	return Vector2(rd.get_memory_usage(RenderingDevice.MEMORY_TEXTURES), rd.get_memory_usage(RenderingDevice.MEMORY_TOTAL)) / MB


func _stampa(titolo: String, pesi: Dictionary) -> void:
	var peso: Callable = func(k: String) -> int: return int(pesi[k][0]) if pesi[k] is Array else int(pesi[k])
	var ordine: Array = pesi.keys()
	ordine.sort_custom(func(a: String, b: String) -> bool: return peso.call(a) > peso.call(b))
	for k: String in ordine.slice(0, RIGHE):
		print("COLLAUDO MEMORIA %s %7.1f MB  %s%s" % [titolo, peso.call(k) / MB, k, "  " + pesi[k][1] if pesi[k] is Array else ""])


func _nodo(n: Node) -> void:
	_oggetto(n)
	for f: Node in n.get_children(true):
		_nodo(f)


## tutto quello che si raggiunge da un oggetto: materiali, immagini, maglie, elenchi, variabili degli script
func _oggetto(o: Object) -> void:
	if o == null or _visti.has(o.get_instance_id()):
		return
	_visti[o.get_instance_id()] = true
	if o is Texture:
		_immagine(o as Texture)
	elif o is Mesh:
		_maglia(o as Mesh)
	elif o is Image or o is Script or o is AudioStream or o is Animation:
		return
	for p: Dictionary in o.get_property_list():
		if p["type"] in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY] and not p["name"] in ["owner", "multiplayer", "script"]:
			_valore(o.get(p["name"]))


func _valore(v: Variant) -> void:
	if v is Object:
		if is_instance_valid(v) and not v is Node:
			_oggetto(v)
	elif v is Array:
		if not (v as Array).is_typed() or (v as Array).get_typed_builtin() == TYPE_OBJECT:
			for x: Variant in v:
				_valore(x)
	elif v is Dictionary:
		for x: Variant in (v as Dictionary).values():
			_valore(x)


func _immagine(t: Texture) -> void:
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	var rid: RID = RenderingServer.texture_get_rd_texture(t.get_rid()) if rd != null else RID()
	if not rid.is_valid() or not rd.texture_is_valid(rid):
		return
	var f: RDTextureFormat = rd.texture_get_format(rid)
	var byte: float = 0.0
	for m: int in f.mipmaps:
		byte += ceilf(maxi(f.width >> m, 1) / 4.0) * ceilf(maxi(f.height >> m, 1) / 4.0) * 16.0 * maxi(f.depth >> m, 1) * _byte_a_punto(f.format)
	byte *= maxi(f.array_layers, 1)
	_segna(t, int(byte), "%dx%d%s formato %d" % [f.width, f.height, "x%d" % maxi(f.depth, f.array_layers) if maxi(f.depth, f.array_layers) > 1 else "", f.format], "immagini")


static func _byte_a_punto(formato: int) -> float:
	match formato:
		RenderingDevice.DATA_FORMAT_BC1_RGB_UNORM_BLOCK, RenderingDevice.DATA_FORMAT_BC1_RGB_SRGB_BLOCK, RenderingDevice.DATA_FORMAT_BC1_RGBA_UNORM_BLOCK, \
		RenderingDevice.DATA_FORMAT_BC1_RGBA_SRGB_BLOCK, RenderingDevice.DATA_FORMAT_BC4_UNORM_BLOCK, RenderingDevice.DATA_FORMAT_ETC2_R8G8B8_UNORM_BLOCK, \
		RenderingDevice.DATA_FORMAT_ETC2_R8G8B8_SRGB_BLOCK, RenderingDevice.DATA_FORMAT_EAC_R11_UNORM_BLOCK:
			return 0.5
		RenderingDevice.DATA_FORMAT_R8_UNORM:
			return 1.0
		RenderingDevice.DATA_FORMAT_R8G8_UNORM, RenderingDevice.DATA_FORMAT_R16_SFLOAT, RenderingDevice.DATA_FORMAT_R16_UNORM:
			return 2.0
		RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, RenderingDevice.DATA_FORMAT_R32G32_SFLOAT:
			return 8.0
		RenderingDevice.DATA_FORMAT_R32G32B32A32_SFLOAT:
			return 16.0
		_:
			return 1.0 if formato >= RenderingDevice.DATA_FORMAT_BC1_RGB_UNORM_BLOCK else 4.0


func _maglia(m: Mesh) -> void:
	var byte: int = 0
	var punti: int = 0
	for i: int in m.get_surface_count():
		var s: Dictionary = RenderingServer.mesh_get_surface(m.get_rid(), i)
		punti += int(s.get("vertex_count", 0))
		for k: String in ["vertex_data", "attribute_data", "skin_data", "index_data", "blend_shape_data"]:
			byte += (s.get(k, PackedByteArray()) as PackedByteArray).size()
		for l: Dictionary in s.get("lods", []):
			byte += (l["index_data"] as PackedByteArray).size()
	_segna(m, byte, "%d punti" % punti, "maglie")


func _segna(r: Resource, byte: int, cosa: String, tipo: String) -> void:
	var chi: String = r.resource_path if r.resource_path != "" else "%s %s (%d)" % [r.get_class(), r.resource_name, r.get_instance_id()]
	_pesi[chi] = [byte, cosa, tipo]
