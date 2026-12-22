extends Prova
## I sottotitoli in volo, sull'HUD e sul direttore veri: solo se accesi, mai più di due righe in nessuna lingua e
## formato, col nome di chi parla, mai sopra il mirino.

const Banco := preload("res://prove/interfaccia/banco_volo.gd")
const Radio := preload("res://interfaccia/hud/radio.gd")
const Segni := preload("res://interfaccia/hud/segni.gd")
const DT: float = 1.0 / 30.0

var b: Banco
var d: DirettoreAudio


func _monta(formato: String) -> void:
	Impostazioni.scrivi("accesso/sottotitoli", true)
	b = Banco.new(radice, formato)
	d = (load("res://audio/audio.tscn") as PackedScene).instantiate() as DirettoreAudio
	radice.add_child(d)
	d.imposta_camera(b.camera)


func _smonta() -> void:
	d.free()
	b.smonta()
	Traduzioni.imposta("en")


func _avanti(secondi: float) -> void:
	for i: int in int(ceil(secondi / DT)):
		d.fotogramma(DT)
		b.ui.fotogramma(DT)


func _radio() -> Radio:
	return b.hud.radio


func _dire(nome: StringName) -> void:
	var e: Evento = Evento.new(Evento.Tipo.RADIO, b.partita.giocatore.pos)
	e.nome = nome
	Sessione.evento.emit(e)
	d.evento(e)


func prova_solo_se_accesi_col_nome_e_la_frase() -> void:
	_monta("iphone-di-lato")
	Traduzioni.imposta("it")
	Impostazioni.scrivi("accesso/sottotitoli", false)
	_dire(&"op3-m1.radio.radar")
	_avanti(0.5)
	verifica(d.coda_radio.in_corso != null and not _radio().visible, "spenti: si sente e non si legge")
	Impostazioni.scrivi("accesso/sottotitoli", true)
	_avanti(0.1)
	verifica(_radio().visible and _radio().messaggi.size() == 1, "accesi: compare")
	uguale(_radio().messaggi[0][2], "MIDWAY", "il nome di chi parla")
	var battuta: Battuta = d.coda_radio.in_corso.battuta
	verifica(TranslationServer.translate(battuta.chiave_frase(0)).begins_with(_radio().messaggi[0][0]), "la frase detta: %s" % _radio().messaggi[0][0])
	_avanti(battuta.durata + 2.0)
	verifica(not _radio().visible and _radio().messaggi.is_empty(), "finita la voce, sparisce")
	# una battuta di più frasi (le radio ne hanno una sola: si usa il briefing): il testo segue la voce
	_dire(&"op3-m1.briefing")
	_avanti(0.3)
	battuta = d.coda_radio.in_corso.battuta
	verifica(battuta.frasi.size() > 2, "una battuta di più frasi")
	verifica(TranslationServer.translate(battuta.chiave_frase(0)).begins_with(_radio().messaggi[0][0]), "la prima frase")
	_avanti(battuta.frasi[1] - d.coda_radio.in_corso.tempo + 0.1)
	verifica(TranslationServer.translate(battuta.chiave_frase(1)).begins_with(_radio().messaggi[0][0]), "poi la seconda: %s" % _radio().messaggi[0][0])
	_avanti(battuta.durata + 2.0)
	_dire(&"op3-m1.radio.avvistati")
	_avanti(0.6)
	uguale(_radio().messaggi[0][2], "CAPO", "nella lingua del gioco")
	# senza voce registrata resta il testo
	_avanti(8.0)
	_dire(&"op3-m3.radio.flotta")
	_avanti(0.6)
	verifica(_radio().visible and Campagna.testo(&"op3-m3.radio.flotta", &"it").begins_with(_radio().messaggi[0][0]),
			"la battuta non registrata si legge lo stesso")
	# accesi e spenti a metà di una frase
	Impostazioni.scrivi("accesso/sottotitoli", false)
	_avanti(0.1)
	verifica(not _radio().visible, "spenti a metà: via subito")
	Impostazioni.scrivi("accesso/sottotitoli", true)
	_smonta()


## in una partita vera la scritta era già sfumata e la cornice no: per un attimo restava una targa vuota in mezzo al cielo
func prova_la_targa_sfuma_con_la_scritta() -> void:
	for quanto: float in [1.0, 0.5, 0.0]:
		var s: StyleBoxFlat = Radio.stile_targa(1.0, 8.0, 0.5, quanto)
		for parte: Array in [["fondo", s.bg_color.a, 0.5], ["bordo", s.border_color.a, 0.28], ["ombra", s.shadow_color.a, 0.22]]:
			vicino(parte[1], float(parte[2]) * quanto, 0.005, "%s a %d%%" % [parte[0], quanto * 100])


## ogni battuta che può passare in volo, in ogni lingua e formato
func prova_mai_piu_di_due_righe() -> void:
	var battute: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://personaggi/voci/battute.json"))["battute"]
	var chiavi: Array[StringName] = []
	for nome: String in battute:
		if nome.contains("_radio_") or nome.begins_with("radio_"):
			for i: int in (battute[nome]["frasi"] as Array).size():
				chiavi.append(StringName("%s_%d" % [nome, i + 1]))
	var nomi: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://audio/suoni.json"))["radio"]["nomi"]
	var piu_lungo: Array[String] = []
	for formato: String in Banco.FORMATI:
		_monta(formato)
		var radio: Radio = _radio()
		var pagine_max: int = 0
		var minimo: int = 100
		var guai: PackedStringArray = PackedStringArray()
		for l: String in Traduzioni.LINGUE:
			Traduzioni.imposta(l)
			piu_lungo.clear()
			for nome: String in nomi.values():
				piu_lungo.append(Traduzioni.t(nome))
			piu_lungo.sort_custom(func(x: String, y: String) -> bool: return x.length() > y.length())
			for chiave: StringName in chiavi:
				var testo: String = TranslationServer.translate(chiave)
				var insieme: PackedStringArray = PackedStringArray()
				for i: int in 40:
					var pagina: String = radio._pagina(testo, piu_lungo[0], i / 40.0)
					if insieme.is_empty() or insieme[-1] != pagina:
						insieme.append(pagina)
				pagine_max = maxi(pagine_max, insieme.size())
				minimo = mini(minimo, radio._corpo)
				if "".join(insieme).replace(" ", "") != testo.replace(" ", ""):
					guai.append("%s %s: si perde del testo" % [l, chiave])
				for pagina: String in insieme:
					radio.messaggi = [[pagina, 1.0, piu_lungo[0]]]
					var righe: Array[Array] = radio.righe()
					if righe.size() != 1 or (righe[0][0] as TextParagraph).get_line_count() > 2 or not radio.testi_stretti().is_empty():
						guai.append("%s %s: più di due righe" % [l, chiave])
		radio.zitta()
		verifica(guai.is_empty(), "%s: %s" % [formato, guai.slice(0, 4)])
		verifica(minimo >= int(TemaUI.CORPO_MINIMO), "%s: mai sotto gli 11 punti (%d)" % [formato, minimo])
		nota("%s: striscia larga %d punti, al massimo %d pagine per frase, corpo minimo %d" % [formato, roundi(radio.dim().x), pagine_max, minimo])
		_smonta()
	verifica(chiavi.size() > 60, "le frasi di radio provate: %d" % chiavi.size())
	# il guasto apposta: una frase lunghissima, senza dividerla, sfonderebbe
	_monta("iphone-in-piedi")
	_radio().messaggi = [["word ".repeat(60), 1.0, "MIDWAY"]]
	verifica((_radio().righe()[0][0] as TextParagraph).get_line_count() > 2, "la misura se ne accorge")
	_smonta()


func prova_mai_sopra_il_mirino() -> void:
	for formato: String in Banco.FORMATI:
		_monta(formato)
		_dire(&"op3-m1.radio.radar")
		_avanti(0.5)
		var radio: Radio = _radio()
		var segni: Segni = b.hud.segni
		var mirino: Vector2 = Vector2.INF
		for i: int in segni.quanti:
			if segni.segni[i].specie == Segni.Specie.MIRA:
				mirino = segni.segni[i].p
		verifica(mirino != Vector2.INF, "%s: c'è un mirino" % formato)
		var striscia: Rect2 = Rect2(radio.position / b.hud.k + radio.riquadro.position + Vector2(0.0, radio.sposta), radio.riquadro.size)
		verifica(striscia.has_area() and not striscia.grow(20.0).has_point(mirino), "%s: la striscia %s non copre il mirino %s" % [formato, striscia, mirino])
		# il mirino sale fin lì (cabrata): la striscia si sposta sotto
		for i: int in segni.quanti:
			if segni.segni[i].specie == Segni.Specie.MIRA:
				segni.segni[i].p = striscia.get_center()
				radio.scorri(0.0)
				var nuova: Rect2 = Rect2(radio.position / b.hud.k + radio.riquadro.position + Vector2(0.0, radio.sposta), radio.riquadro.size)
				verifica(radio.sposta > 0.0 and not nuova.grow(20.0).has_point(segni.segni[i].p), "%s: gli passa sotto (%.0f)" % [formato, radio.sposta])
		_smonta()
