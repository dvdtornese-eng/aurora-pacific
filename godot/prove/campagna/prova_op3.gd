extends "res://prove/nucleo/base_giocate.gd"
## L'operazione 3, Midway, giocata nel motore vero. Le prime tre missioni stanno ancora in prove/nucleo.

const Attese := preload("res://prove/campagna/attese.gd")


## su otto semi, a bravura 0,5, se ne vincono sette. Conta anche come: la seconda ondata arriva e il giocatore ci mette del suo
func prova_yorktown() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op3-m4", 0.5, 2)
	verifica(b.storia.scattati.has(&"si_dividono"), "arriva la seconda ondata, da due lati")
	verifica(b.abbattuti(&"val", &"giocatore") >= 2 and b.abbattuti(&"prua", &"giocatore") >= 1, "gli abbattimenti decisivi sono suoi")
	# buttati giù gli aerosiluranti si restava un minuto a guardare le scie: gli Zero rimasti vengono addosso, e si aspetta meno
	var attesa: float = b.secondi() - 18.0 - (b.storia.scattati[&"lanciati"] as float)
	verifica(attesa < 50.0, "dall'ultimo silurante alla vittoria passano %.0f s" % attesa)


func prova_yorktown_gli_zero_rimasti_attaccano() -> void:
	for i: Dictionary in Campagna.missione(&"op3-m4")["inneschi"]:
		if i["id"] == "lanciati":
			var chi: Array = (i["allora"] as Array).filter(func(x: Dictionary) -> bool: return x.get("gruppo", "") == "zero_due")
			verifica(chi.size() == 1 and (chi[0]["compito"] as Dictionary)["gruppi"] == ["giocatore"], "mentre i siluri corrono c'è ancora chi combattere")


## le portaerei giapponesi dalla parte degli Zero: su otto semi, a bravura 0,5, se ne vincono sei. Chi vola dritto lascia passare i siluri
## sul fianco della Kaga; e anche quando si vince, alla fine i picchiatori arrivano
func prova_cielo_scoperto() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op3-g2", 0.5, 3)
	verifica(b.abbattuti(&"sul_fianco", &"giocatore") >= 2, "il gruppo sul fianco della Kaga lo ferma il giocatore")
	verifica(b.storia.scattati.has(&"kaga_brucia") and b.storia.scattati.has(&"un_ponte"), "il finale non si può evitare: resta un ponte solo")


## «La quarta portaerei»: su otto semi, a bravura 0,5, si vince sempre; chi va avanti dritto non la trova mai. Il rapporto dice tutto solo a chi ha contato
func prova_quarta_portaerei() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op3-s1")
	for nome: StringName in [&"vista", &"tutte", &"trasmette_tutto", &"ricevuto"]:
		verifica(b.storia.scattati.has(nome), "la ricognizione passa da «%s»" % nome)
	verifica(b.storia.scattati[&"ricevuto"] - b.storia.scattati[&"trasmette"] > 40.0, "il messaggio in Morse prende il suo tempo")


## «Gli incrociatori in fuga»: su otto semi, a bravura 0,5, si vince sempre. Quando la nave si ferma la contraerea tace, nessuno le spara più
## e si passa accanto per la fotografia: è il gesto della missione
func prova_incrociatori_in_fuga() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op3-s2", 0.5, 2)
	for nome: StringName in [&"quella", &"si_ferma", &"scatto"]:
		verifica(b.storia.scattati.has(nome), "l'attacco passa da «%s»" % nome)
	# le strade sono due: la bomba a segno, oppure le tre bombe in mare e la porta aperta alla coda della formazione
	verifica(b.storia.scattati.has(&"presa") or b.storia.scattati.has(&"porta_aperta"), "la Mikuma la ferma il giocatore, o chi lui fa passare")
	verifica(not b.storia.scattati.has(&"infierisce"), "chi smette di sparare non viene sgridato")
	verifica(b.storia.scattati[&"scatto"] > b.storia.scattati[&"si_ferma"], "la fotografia viene dopo che la nave si è fermata")


## la nave ferita si riconosce dal fumo: quando il capo lo chiede, fra il giocatore e i due incrociatori non ci devono essere nuvole, e il fumo
## che si vede da lontano deve stare subito dietro la Mikuma. (Difetto visto nelle foto del 22/12: le navi erano sotto le nuvole)
func prova_fumo_della_mikuma() -> void:
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/campagna/missioni/op3-s2.json"))
	var ambiente: Dictionary = m["ambiente"]
	var vento: Vector3 = _v3(ambiente["vento"])
	var meteo: Object = (load("res://nuvole/meteo.gd") as GDScript).new()
	meteo.call(&"genera", ambiente["livello"], Vector2(vento.x, vento.z))
	var io: Dictionary = m["giocatore"]
	var fumo: Array = ambiente["fumi"][0]["pos"]
	for nave: Dictionary in m["navi"]:
		if nave["id"] not in ["mikuma", "mogami"]:
			continue
		var va: Vector3 = _verso(nave["rotta"]) * float(nave["nodi"]) * 0.5144
		if nave["id"] == "mikuma":
			var scarto: Vector3 = Vector3(fumo[0], 0.0, fumo[1]) - _v3(nave["pos"])
			verifica(scarto.length() < 180.0 and scarto.dot(va) < 0.0, "il fumo comincia subito dietro la Mikuma (%.0f m)" % scarto.length())
		for t: float in [16.0, 19.0, 22.0, 26.0, 30.0]:
			var occhio: Vector3 = _v3(io["pos"]) + _verso(io["rotta"]) * 95.0 * t - vento * t
			var ponte: Vector3 = _v3(nave["pos"]) + Vector3.UP * 40.0 + va * t - vento * t
			var nuvola: float = 0.0
			for k: int in 80:
				var p: Vector3 = ponte.lerp(occhio, k / 80.0)
				nuvola = maxf(nuvola, float(meteo.call(&"densita_meteo", p.x, p.y, p.z)))
			verifica(nuvola < 0.3, "a %.0f s niente nuvole davanti alla %s (%.2f)" % [t, nave["id"], nuvola])


static func _v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


static func _verso(rotta: float) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, -deg_to_rad(rotta))


## la scorta vista dagli Zero: su otto semi, a bravura 0,5, si vincono tutti. Chi si mette sulla strada dei caccia li fa girare prima
## che sparino; chi vola dritto li lascia passare tutte e due le volte
func prova_scorta_su_midway() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op3-g1", 0.5, 3)
	verifica(b.storia.scattati.has(&"in_mezzo") and b.storia.scattati.has(&"in_mezzo_2"), "li fa girare tutte e due le volte")
	verifica((b.gruppi[&"guida"].membri[0].danni as Danni).perdita > 0.0, "la guida torna con la sua riga bianca")


## 2/1/27: col pollice il primo colpo arrivava a 74 s: ci si tuffava sulla Kaga solo dopo un minuto di volo
func prova_sulla_kaga_ci_si_tuffa_entro_50_secondi() -> void:
	var m: Dictionary = Attese.misura(&"op3-m3")
	verifica(float(m.quando.get(&"giu", INF)) <= 50.0, "la picchiata comincia a %.0f s" % m.quando.get(&"giu", INF))
	verifica(m.primo <= 60.0, "il primo nemico entro un minuto (a %.0f s)" % m.primo)
