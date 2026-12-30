extends Prova
## In volo i pannelli parlano una lingua sola (scena campione, miglioria 4): vetro scuro e Barlow. La carta e la macchina da
## scrivere sono del briefing e del taccuino a gioco fermo, mai sopra la scena.

const Guida := preload("res://interfaccia/hud/guida.gd")
const Radio := preload("res://interfaccia/hud/radio.gd")
const Pezzo := preload("res://interfaccia/hud/pezzo.gd")
const HUD: String = "res://interfaccia/hud/"


func prova_in_volo_niente_carta_ne_macchina_da_scrivere() -> void:
	var guardati: int = 0
	for nome: String in DirAccess.get_files_at(HUD):
		if not nome.ends_with(".gd"):
			continue
		guardati += 1
		var sorgente: String = FileAccess.get_file_as_string(HUD + nome)
		for vietato: String in ["TemaUI.testo()", "courier", "CARTA_PAGINA", "TemaUI.foglio(", "Taccuino.", "TemaUI.VERDE"]:
			verifica(not sorgente.contains(vietato), "%s usa «%s»" % [nome, vietato])
	verifica(guardati >= 18, "l'HUD si legge davvero (%d file)" % guardati)


func prova_il_vetro_e_scuro_e_velato() -> void:
	var s: StyleBoxFlat = Pezzo.stile_vetro(1.0, 6.0, Pezzo.VELO_VETRO, 1.0)
	verifica(Color(s.bg_color, 1.0) == TemaUI.INCHIOSTRO, "il fondo è l'inchiostro")
	verifica(s.bg_color.a >= 0.6 and s.bg_color.a <= 0.75, "velato fra il 60 e il 75%%: %s" % s.bg_color.a)
	for quanto: float in [0.5, 0.0]:
		var v: StyleBoxFlat = Pezzo.stile_vetro(1.0, 6.0, Pezzo.VELO_VETRO, quanto)
		vicino(v.bg_color.a, Pezzo.VELO_VETRO * quanto, 0.005, "il vetro della radio sfuma con le parole")


## la frase dell'obiettivo e la radio: mai sotto i 12 punti, e il vetro della radio sta attorno alle parole
func prova_le_parole_si_leggono() -> void:
	verifica(Guida.CORPO_FRASE_MINIMO >= 12 and Radio.CORPO_PIU_PICCOLO >= 12, "almeno 12 punti")
	var sottotitoli: bool = Impostazioni.leggi("accesso/sottotitoli")
	Impostazioni.scrivi("accesso/sottotitoli", true)
	var r: Radio = Radio.new()
	radice.add_child(r)
	r.k = 1.0
	r.size = Vector2(210.0, Radio.ALTA)
	r.di("RADIO")
	verifica(r.riquadro.size.x <= 210.0 and r.riquadro.size.y <= Radio.ALTA and r.riquadro.size.x > Radio.BORDO * 2.0, "il vetro sta nel posto della radio: %s" % r.riquadro)
	verifica(r.testi_stretti().is_empty(), "le parole stanno nel vetro")
	Impostazioni.scrivi("accesso/sottotitoli", sottotitoli)
	r.queue_free()
