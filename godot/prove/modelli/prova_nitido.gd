extends Prova
## L'aereo di chi gioca, nella Battaglia aperta del browser, legge le sue mappe un gradino più fitte (a 0,75 risultava molle). Solo lì:
## fuori torna a zero, anche se il materiale, uno per tipo, resta in memoria da una partita all'altra.


func prova_solo_battaglia_aperta_nel_browser() -> void:
	var web: ProfiloGrafico = load("res://profili/web.tres") as ProfiloGrafico
	var alto: ProfiloGrafico = load("res://profili/high.tres") as ProfiloGrafico
	verifica(Nitido.quanto({"id": "atollo"}, web) > 0.0, "battaglia aperta nel browser: nessuna correzione")
	verifica(Nitido.quanto({"id": "dogfight"}, web) == 0.0, "la correzione è arrivata anche al duello")
	verifica(Nitido.quanto({"id": "atollo"}, alto) == 0.0, "la correzione è arrivata anche al profilo high")


func prova_la_vernice_dell_aereo() -> void:
	var web: ProfiloGrafico = load("res://profili/web.tres") as ProfiloGrafico
	var n: Node3D = (load("res://mezzi/aerei/f6f/f6f.tscn") as PackedScene).instantiate() as Node3D
	radice.add_child(n)
	Vestito.metti(n, SchedaMezzo.di(&"f6f"), web)
	var mat: ShaderMaterial = null
	for x: Node in n.find_children("*", "MeshInstance3D", true, false):
		var m: ShaderMaterial = (x as MeshInstance3D).get_active_material(0) as ShaderMaterial
		if m != null and m.shader == Nitido.VERNICE:
			mat = m
			break
	verifica(mat != null, "f6f: nessun pezzo verniciato")
	Nitido.metti(n, Nitido.ATOLLO)
	verifica(float(mat.get_shader_parameter(&"nitido")) == Nitido.ATOLLO, "la vernice dell'aereo non riceve la correzione")
	Nitido.metti(n, 0.0)
	verifica(float(mat.get_shader_parameter(&"nitido")) == 0.0, "la correzione resta sul materiale dopo la partita")
	for mappa: String in ["orm", "colore", "normali"]:
		verifica(Nitido.VERNICE.code.contains("texture(%s, UV, -nitido)" % mappa), "vernice: la mappa %s non usa la correzione" % mappa)
