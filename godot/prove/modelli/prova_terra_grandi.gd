extends Prova
## Davide, 29/12: «gli elementi a terra sono troppo piccoli, diventano visibili solo quando ti sparano». Nella Battaglia aperta mezzi e
## cannoni sono il doppio, carri e jeep 2,6 volte, gli edifici un terzo in più; le missioni restano com'erano.


func _apri() -> Battaglia:
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "seme": 3})
	var b: Battaglia = Battaglia.new()
	b.prepara(m, 3)
	return b


func prova_nella_battaglia_aperta_mezzi_e_cannoni_sono_il_doppio() -> void:
	var b: Battaglia = _apri()
	uguale(b.scala_terra(), Battaglia.TERRA_GRANDI, "è la Battaglia aperta")
	var carri: Array = b.installazioni.values().filter(func(x: Installazione) -> bool: return x is Veicolo and x.tipo in TipiAgenti.LEGGERI)
	verifica(not carri.is_empty(), "ci sono carri e jeep")
	for x: Veicolo in carri:
		vicino(x.grandezza * ModelliLeggeri.GRANDI_A_TERRA, 2.6, 0.001, "%s: 2,6 volte il vero in tutto" % x.nome)
	var cannoni: int = 0
	var edifici: int = 0
	for x: Installazione in b.installazioni.values():
		if x is Veicolo:
			continue
		if x is Batteria:
			vicino(x.grandezza, 2.0, 0.001, "%s: cannone più grande" % x.nome)
			vicino(x.raggio, Battaglia.CANNONE_RAGGIO * 2.0, 0.001, "%s: e più largo da colpire" % x.nome)
			cannoni += 1
		else:
			vicino(x.grandezza, Battaglia.EDIFICI_GRANDI, 0.001, "%s: un terzo in più" % x.nome)
			edifici += 1
	verifica(cannoni > 10 and edifici > 10, "cannoni %d, edifici %d" % [cannoni, edifici])
	var v: VistaTerra = VistaTerra.new()
	radice.add_child(v)
	var batteria: Batteria = b.installazioni.values().filter(func(x: Installazione) -> bool: return x is Batteria and not x is Veicolo)[0]
	v.prepara(batteria, load("res://profili/mobile.tres") as ProfiloGrafico)
	vicino((v.get_child(0) as Node3D).scale.x, 2.0, 0.001, "anche il modello")
	v.free()


func prova_le_missioni_restano_com_erano() -> void:
	var b: Battaglia = Battaglia.new()
	verifica(b.scala_terra() == 1.0, "senza la Battaglia aperta niente cambia")
