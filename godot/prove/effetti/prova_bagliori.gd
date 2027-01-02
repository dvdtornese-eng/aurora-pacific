extends Prova
## La luce di scoppi e fuochi senza luci vere: al più quattro fonti, si spengono da sole, i focolai vicini fanno un chiarore solo


func prova_fonti_poche_e_a_termine() -> void:
	var era: float = Mondo.tempo
	Mondo.tempo = 100.0
	Bagliori.svuota()
	Bagliori.fuoco(Vector3.ZERO, 60.0, 1.0)
	Bagliori.fuoco(Vector3(10.0, 0.0, 0.0), 60.0, 1.0)
	verifica(Bagliori.quante_vive() == 1, "due focolai vicini, una fonte (%d)" % Bagliori.quante_vive())
	Bagliori.lampo(Vector3(500.0, 0.0, 0.0), 60.0, 1.0, 0.2)
	Bagliori.acceso(7, Vector3(900.0, 0.0, 0.0), 60.0, 1.0)
	verifica(Bagliori.quante_vive() == 3, "lampo e fuoco fermo si aggiungono (%d)" % Bagliori.quante_vive())
	Mondo.tempo = 102.0
	verifica(Bagliori.quante_vive() == 2, "il lampo si è spento da solo (%d)" % Bagliori.quante_vive())
	Bagliori.via(7)
	Mondo.tempo = 110.0
	verifica(Bagliori.quante_vive() == 0, "niente resta acceso (%d)" % Bagliori.quante_vive())
	Bagliori.svuota()
	Mondo.tempo = era
