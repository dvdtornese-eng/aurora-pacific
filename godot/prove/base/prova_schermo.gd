extends Prova
## Tacca e barra Home: menu e strumenti in volo leggono gli stessi margini (22/12: il menu ignorava quelli del collaudo).


func prova_tutti_leggono_la_stessa_tacca() -> void:
	uguale(Schermo.margini(radice.get_window()), Vector4.ZERO, "senza tacca niente margini")
	ProjectSettings.set_setting(Schermo.FINTI, [59, 7, 59, 21])
	uguale(Schermo.margini(radice.get_window()), Vector4(59.0, 7.0, 59.0, 21.0), "sinistra, alto, destra, basso")
	uguale(KitMenu.margini(), Vector4(59.0, 7.0, 59.0, 21.0), "il menu")
	var hud: HudVolo = (load("res://interfaccia/hud/hud.tscn") as PackedScene).instantiate() as HudVolo
	radice.add_child(hud)
	var m: Array[float] = hud._margini()                       # alto, destra, basso, sinistra, in punti
	vicino(m[3] / m[0], 59.0 / 7.0, 0.01, "gli strumenti in volo: sinistra e alto")
	verifica(m[1] > 0.0 and m[2] > 0.0, "gli strumenti in volo: destra e basso")
	hud.queue_free()
	ProjectSettings.set_setting(Schermo.FINTI, null)
	verifica(not ProjectSettings.has_setting(Schermo.FINTI), "la finta non resta")
