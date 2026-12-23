extends Prova
## Nel browser arrivano solo i modelli che la missione elenca (Scorta): la schermata d'attesa e la battaglia non devono
## chiederne altri. Carri e jeep degli agenti sono copie leggere: chi cercava il loro modello intero avvisava «manca il modello».


func prova_l_attesa_non_cerca_modelli_che_non_arrivano() -> void:
	var sorgente: String = FileAccess.get_file_as_string("res://interfaccia/attesa/preparazione.gd")
	verifica(not sorgente.contains("VistaTerra.new("), "l'attesa sceglie le viste come la battaglia (ScenaVolo._vista_per)")
	var missioni: Array[Dictionary] = [Campagna.missione(&"op2-m2"), Campagna.missione(&"op8-m1"),
			Modi.missione(&"atollo", {"seme": 7, "aereo": "f6f"})]
	for m: Dictionary in missioni:
		var nome: String = String(m.get("id", "midway"))
		var b: Battaglia = Battaglia.new()
		b.prepara(m, 1)
		var arrivano: PackedStringArray = Scorta.modelli(m)
		var leggeri: int = 0
		for x: Mezzo in Preparazione.mezzi_da_preparare(b):
			var v: VistaMezzo = ScenaVolo._vista_per(x)
			if v is VistaVeicolo:
				leggeri += 1
			elif v is VistaTerra:
				var cat: StringName = VistaTerra.cartella(x.tipo)
				var s: SchedaMezzo = SchedaMezzo.di(x.tipo, cat) if cat != &"" else null
				if s != null:
					verifica(arrivano.has(s.scena), "%s: il modello di %s non arriva nel browser" % [nome, x.tipo])
			v.free()
		if nome == "op2-m2":
			verifica(leggeri > 0, "op2-m2 ha i suoi carri o le sue jeep")
