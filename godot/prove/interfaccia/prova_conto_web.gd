extends Prova
## La schermata «Account» nel browser. Godot 4.8 lì va in errore se il campo chiede la tastiera «email»
## (InvalidStateError su setSelectionRange). L'altra metà, l'altezza della tastiera che il browser non sa dire,
## la controlla strumenti/interfaccia/web/prova-web.mjs guardando la console.

const Finto: GDScript = preload("res://prove/interfaccia/conto_finto.gd")


func _tipo_del_nome(nel_browser: bool) -> LineEdit.VirtualKeyboardType:
	var prima: bool = SchermataConto.web
	SchermataConto.web = nel_browser
	var s: SchermataConto = (load("res://interfaccia/conto/conto.tscn") as PackedScene).instantiate() as SchermataConto
	s.servizio = Finto.new()
	radice.add_child(s)
	await fotogrammi(2)
	var tipo: LineEdit.VirtualKeyboardType = s._utente.virtual_keyboard_type
	SchermataConto.web = prima
	s.queue_free()
	await fotogrammi(1)
	return tipo


func prova_nel_browser_il_nome_non_chiede_la_tastiera_email() -> void:
	uguale(await _tipo_del_nome(true), LineEdit.KEYBOARD_TYPE_DEFAULT, "nel browser")
	uguale(await _tipo_del_nome(false), LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS, "nelle app resta la tastiera con la chiocciola")
