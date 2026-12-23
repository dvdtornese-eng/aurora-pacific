extends Node
## L'officina nell'hangar, nei cinque formati, con l'area sicura dell'iPhone; la carriera è usa e getta.
##   godot --path godot res://prove/interfaccia/foto_officina.tscn -- [--formati=390x844,844x390] [--cartella=/tmp/foto-officina]

const SCALE: Dictionary = {"390x844": 2.0, "844x390": 2.0, "820x1180": 1.0, "1180x820": 1.0, "1440x900": 1.0}
const SICURE: Dictionary = {"390x844": Vector4(0, 47, 0, 34), "844x390": Vector4(47, 0, 47, 21), "820x1180": Vector4(0, 24, 0, 20), "1180x820": Vector4(0, 24, 0, 20), "1440x900": Vector4(0, 0, 0, 0)}

var _cartella: String = "/tmp/foto-officina"


func _ready() -> void:
	var formati: PackedStringArray = PackedStringArray(SCALE.keys())
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--formati="):
			formati = a.get_slice("=", 1).split(",")
		elif a.begins_with("--cartella="):
			_cartella = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_cartella)
	Impostazioni.salva_su_disco = false
	Impostazioni.scrivi("gioco/lingua", "it")
	preload("res://prove/interfaccia/comune_conto.gd").svuota("user://foto_officina")
	Archivio.apri(ServizioLocale.new("user://foto_officina"))
	var c: Dictionary = Archivio.officina()
	c["punti"] = 5200
	c["vittorie"] = 13
	Archivio.conto().scrivi_carriera(c)
	Archivio.cambia_firma("Davide")
	for scelta: Array in [["nome", "Bella Lina"], ["dedica", "per mamma"], ["numero", "27"], ["fascia", "gialla"]]:
		Archivio.monta("f4f", scelta[0], scelta[1])
	Archivio.compra("emblema:squalo")
	Archivio.monta("f4f", "emblema", "squalo")
	Archivio.compra("p:f4f:mun:1")
	Archivio.cambia_casco("bianco")
	for f: String in formati:
		await _formato(f)
	get_tree().quit()


func _formato(f: String) -> void:
	var k: float = SCALE[f]
	var v: SubViewport = SubViewport.new()
	v.size = Vector2i(Vector2(f.get_slice("x", 0).to_int(), f.get_slice("x", 1).to_int()) * k)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(v)
	KitMenu.punto_finto = k
	KitMenu.sicura_finta = SICURE[f]
	var m: MenuPrincipale = (load("res://interfaccia/menu.tscn") as PackedScene).instantiate() as MenuPrincipale
	v.add_child(m)
	await get_tree().create_timer(2.0).timeout
	m.hangar.mostra(&"f4f")
	m.apri_voce(&"hangar")
	await _scatta(v, f, "1-hangar", 2.5)
	m._apri_officina()
	await _scatta(v, f, "2-officina", 2.0)
	m.hangar.orbita(1.35, -0.05)          # di fianco, per leggere le scritte
	await _scatta(v, f, "3-di-fianco", 1.5)
	var scorri: ScrollContainer = m.officina._scorri
	scorri.scroll_vertical = 100000
	await _scatta(v, f, "4-in-fondo", 0.6)
	m.hangar.mostra(&"p40")
	await _scatta(v, f, "5-bloccato", 3.0)
	v.remove_child(m)
	m.queue_free()
	v.queue_free()
	await get_tree().process_frame


func _scatta(v: SubViewport, formato: String, nome: String, attesa: float) -> void:
	await get_tree().create_timer(attesa).timeout
	for i: int in 3:
		v.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png("%s/%s_%s.png" % [_cartella, nome, formato])
	print("foto ", nome, " ", formato)
