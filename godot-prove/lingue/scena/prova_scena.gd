# Pagina di prova: le stesse frasi del gioco in tutte e sette le lingue, una sotto l'altra, ciascuna nel suo carattere.
# Serve alla foto (foto/lingue.png) e a guardare il cambio lingua. Con --foto=PERCORSO salva la foto e chiude.
extends Control

const NOMI := {"en": "English", "it": "Italiano", "es": "Español", "fr": "Français", "de": "Deutsch", "ja": "日本語", "pt": "Português"}
const FRASI: Array[String] = ["MISSION BRIEFING", "BACK TO TEST BUILD", "LEAVE THE MISSION?", "SQUADRON", "DIARY"]
const LUNGA := "A flight counts when you finish it, or when you leave it after at least {} seconds in the air. Points: 100 for every enemy plane shot down (50 more for a bomber), 40 for a ground target, 300 for a mission completed and 150 for every new star; everything ×1.5 on Hard. Flights before 6 December 2026 count 100 points per victory."

var _fotoPercorso := ""
var _fotogrammi := 0
var _colonna: VBoxContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var sfondo := ColorRect.new()
	sfondo.color = Color(0.05, 0.08, 0.13)
	sfondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(sfondo)
	var scorri := ScrollContainer.new()
	scorri.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scorri)
	var colonna := VBoxContainer.new()
	colonna.custom_minimum_size.x = 960
	colonna.add_theme_constant_override("separation", 10)
	scorri.add_child(colonna)
	_colonna = colonna
	for l: String in Traduzioni.LINGUE:
		colonna.add_child(_blocco(l))
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--foto="):
			_fotoPercorso = a.trim_prefix("--foto=")


func _process(_delta: float) -> void:
	if _fotoPercorso == "":
		return
	_fotogrammi += 1
	if _fotogrammi == 3:
		# la finestra si allunga quanto la pagina: nella foto ci sono tutte le lingue, senza scorrere
		get_window().size = Vector2i(1000, int(_colonna.get_combined_minimum_size().y) + 40)
	if _fotogrammi == 8:
		var img := get_viewport().get_texture().get_image()
		img.save_png(_fotoPercorso)
		print("foto salvata: ", _fotoPercorso)
		get_tree().quit(0)


func _blocco(l: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var titolo := Label.new()
	titolo.text = "%s · %s" % [NOMI[l], l]
	titolo.add_theme_font_override("font", Lingua.font_titoli(l))
	titolo.add_theme_font_size_override("font_size", 22)
	titolo.add_theme_color_override("font_color", Color(0.45, 0.85, 1.0))
	box.add_child(titolo)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	box.add_child(riga)
	for k: String in FRASI:
		var b := Button.new()
		b.text = Lingua.frase_in(l, k)
		b.add_theme_font_override("font", Lingua.font_testo(l))
		b.add_theme_font_size_override("font_size", 18)
		riga.add_child(b)
	var testo := Label.new()
	testo.text = Lingua.frase_in(l, LUNGA, ["7"])
	testo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	testo.custom_minimum_size.x = 940
	testo.add_theme_font_override("font", Lingua.font_testo(l))
	testo.add_theme_font_size_override("font_size", 16)
	box.add_child(testo)
	var bussola := Label.new()
	bussola.text = Lingua.frase_in(l, "NEXT {} · {}s · {}", ["1500", "9", Lingua.rosa_di(l)])
	bussola.add_theme_font_override("font", Lingua.font_testo(l))
	bussola.add_theme_font_size_override("font_size", 16)
	box.add_child(bussola)
	return box
