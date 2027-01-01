extends Prova
## I tre livelli di qualità del browser: prestazioni, alta e ultra.


func _profilo(nome: String) -> ProfiloGrafico:
	return load("res://profili/%s.tres" % nome) as ProfiloGrafico


func prova_la_scelta_porta_al_livello() -> void:
	uguale(Impostazioni.profilo_per("auto", true, false), "web", "senza scegliere si ha la qualità alta")
	uguale(Impostazioni.profilo_per("ultra", true, false), "web", "le scelte vecchie, che nel browser non facevano niente, restano alte")
	uguale(Impostazioni.profilo_per("web_fluida", true, true), "web_fluida", "prestazioni")
	uguale(Impostazioni.profilo_per("web_ultra", true, false), "web_ultra", "ultra")
	uguale(Impostazioni.profilo_per("auto", false, true), "mobile", "fuori dal browser come prima")


func prova_ogni_livello_costa_piu_del_precedente() -> void:
	var a: ProfiloGrafico = _profilo("web_fluida")
	var b: ProfiloGrafico = _profilo("web")
	var c: ProfiloGrafico = _profilo("web_ultra")
	for voce: StringName in [&"scala_3d", &"anisotropia", &"ombre_distanza", &"piante_densita", &"particelle_densita", &"particelle_max", &"mezzi_dettaglio"]:
		verifica(float(a.get(voce)) <= float(b.get(voce)) and float(b.get(voce)) <= float(c.get(voce)) and float(a.get(voce)) < float(c.get(voce)), "%s cresce col livello" % voce)
	verifica(a.mezzi_errore_px > b.mezzi_errore_px and b.mezzi_errore_px > c.mezzi_errore_px, "il modello da lontano arriva prima nei livelli leggeri")
	uguale([a.antialias, b.antialias, c.antialias], [0, 2, 4], "bordi: niente, 2x, 4x")
	uguale([a.nome, b.nome, c.nome], [&"web", &"web", &"web"], "le tabelle scritte per nome valgono per tutti e tre")
