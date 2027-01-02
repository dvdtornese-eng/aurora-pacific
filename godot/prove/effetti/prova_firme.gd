extends Prova
## Ogni cosa che scoppia ha la sua firma: la bomba di un aereo e la granata di una nave non sono la stessa ricetta, il deposito ha le sue
## secondarie a catena, il siluro è una colonna senza fuoco, l'onda d'urto è un anello solo per scoppio.

const POSTO: Vector3 = Vector3(9000.0, 0.0, -7000.0)


func prova_la_granata_di_una_nave_non_e_una_bomba() -> void:
	Mondo.scorre = false
	Mondo.metti_origine(POSTO)
	Mondo.tempo = 100.0
	var e: Effetti = (load("res://effetti/effetti.tscn") as PackedScene).instantiate() as Effetti
	radice.add_child(e)
	e.imposta_profilo(load("res://profili/web.tres") as ProfiloGrafico)
	var nave := Nave.new()
	nave.id = 3
	var v := VistaMezzo.new()
	radice.add_child(v)
	v.mezzo = nave
	e.metti_viste({3: v} as Dictionary[int, VistaMezzo])
	for caso: Array in [[3, &"mare", &"granata_mare"], [3, &"nave", &"granata_nave"], [-1, &"mare", &"bomba_mare"], [-1, &"nave", &"bomba_nave"]]:
		e.svuota()
		var ev := Evento.new(Evento.Tipo.SCOPPIO_BOMBA, POSTO + Vector3(40.0, 0.0, 0.0))
		ev.da = caso[0]
		ev.nome = caso[1]
		ev.forza = 1.0
		e.evento(ev)
		var nati: Array = e.scoppi._posti.filter(func(p: Scoppi.Posto) -> bool: return p.id >= 0).map(func(p: Scoppi.Posto) -> StringName: return p.nome)
		uguale(nati, [caso[2]], "scoppio %s di %d" % [caso[1], caso[0]])
	e.queue_free()
	v.queue_free()


func prova_le_secondarie_del_deposito_vengono_una_dopo_l_altra() -> void:
	var a_catena: Array = RicetteScoppi.TUTTE[&"deposito"]["strati"].filter(func(s: Dictionary) -> bool: return s.get("a_passo", false) and s["disegno"] is String and s["disegno"] == "a")
	uguale(a_catena.size(), 1, "uno strato di palle secondarie")
	verifica(float(a_catena[0]["ritardo"][1]) - float(a_catena[0]["ritardo"][0]) >= 2.0, "sparse su almeno due secondi")


func prova_l_onda_d_urto_e_il_siluro() -> void:
	for nome: StringName in [&"aereo", &"bomba_mare", &"bomba_terra", &"bomba_nave", &"siluro", &"granata_mare", &"granata_nave", &"deposito"]:
		var anelli: int = 0
		var quante: int = 0
		for s: Dictionary in RicetteScoppi.TUTTE[nome]["strati"]:
			anelli += int(s["n"]) if s.get("forma", "") == "anello" else 0
			quante += int(s["n"])
		verifica(anelli >= 1 and anelli <= 2, "%s: la sua onda d'urto (%d)" % [nome, anelli])
		verifica(quante <= Scoppi.PARTICELLE, "%s: %d particelle" % [nome, quante])
	for s: Dictionary in RicetteScoppi.TUTTE[&"siluro"]["strati"]:
		verifica(float(s.get("emissione", 0.0)) == 0.0, "il siluro non ha fuoco")
