extends AiutoMenu
## I segni sulle missioni (tondo col numero, doppio bordo, rombo, sole) non dicevano che cosa sono (collaudo del 23/12):
## la campagna ha una legenda piccola, in tutte le lingue, che non copre niente.

const SCHERMI: Array[String] = ["375x667", "667x375", "390x844", "844x390", "820x1180", "1180x820", "1440x900"]
const CHIAVI: Array[String] = ["Main", "Final", "Side", "Japanese"]


func prova_la_legenda_dei_segni() -> void:
	var v: Dictionary = prima()
	for lingua: String in Traduzioni.LINGUE:
		for chiave: String in CHIAVI:
			Traduzioni.imposta(lingua)
			# «Final» in spagnolo e portoghese resta com'è
			verifica(Traduzioni.t(chiave) != chiave or lingua in ["en", "es", "pt"], "%s: «%s» senza traduzione" % [lingua, chiave])
			var font: Font = TemaUI.note()
			for lettera: String in Traduzioni.t(chiave):
				verifica(font.has_char(lettera.unicode_at(0)), "%s: nel carattere manca «%s»" % [lingua, lettera])
	Traduzioni.imposta("en")
	SceltaVolo._pronte = []
	for o: int in range(1, 11):
		SceltaVolo._pronte.append_array(StatoCampagna.missioni(o))
	var male: Dictionary[String, String] = {}
	for formato: String in SCHERMI:
		var vista: SubViewport = schermo(formato)
		var c: SchermoCampagna = SchermoCampagna.new()
		c.theme = TemaUI.tema()
		vista.add_child(c)
		await fotogrammi(2)
		for lingua: String in Traduzioni.LINGUE:
			Impostazioni.scrivi("gioco/lingua", lingua)
			await fotogrammi(1)
			for o: int in range(1, 11):
				c.apri_operazione(o)
				c.impagina(true)
				for d: String in _difetti_legenda(c, KitMenu.area(vista)):
					male.get_or_add(d, "%s %s op%d" % [formato, lingua, o])
		vista.queue_free()
		await fotogrammi(1)
	verifica(male.is_empty(), "%d difetti: %s" % [male.size(), "; ".join(male.keys().slice(0, 8).map(func(d: String) -> String: return "[%s] %s" % [male[d], d]))])
	dopo(v)


func _difetti_legenda(c: SchermoCampagna, area: Rect2) -> Array[String]:
	var l: Control = c.find_child("Leggenda", true, false) as Control
	if l == null or not l.is_visible_in_tree():
		return ["non c'è la legenda dei segni"]
	var male: Array[String] = []
	var r: Rect2 = l.get_global_rect()
	if not area.grow(1.0).encloses(r):
		male.append("esce dall'area sicura: %s" % r)
	if r.size.y > area.size.y * 0.16:
		male.append("non è piccola: %s" % r)
	var scritte: PackedStringArray = []
	var posti: Array[Rect2] = []
	for n: Node in l.find_children("*", "Label", true, false):
		var s: Label = n as Label
		scritte.append(s.text)
		var q: Rect2 = s.get_global_rect()
		if not r.grow(1.0).encloses(q):
			male.append("la scritta «%s» esce dalla legenda" % s.text)
		if s.get_theme_font("font").get_string_size(s.text, HORIZONTAL_ALIGNMENT_LEFT, -1, s.get_theme_font_size("font_size")).x > s.size.x + 1.5:
			male.append("scritta più larga del suo posto: «%s»" % s.text)
		if s.get_theme_font_size("font_size") < 11:
			male.append("scritta sotto gli 11 punti: «%s»" % s.text)
		if posti.any(func(o: Rect2) -> bool: return o.grow(-0.5).intersects(q)):
			male.append("due scritte della legenda si montano: «%s»" % s.text)
		posti.append(q)
	for chiave: String in CHIAVI:
		if not scritte.has(Traduzioni.t(chiave)):
			male.append("manca la voce «%s»" % chiave)
	var vicini: Array = [c.tasto_indietro, c._titolo, c._totale, c.precedente, c.successiva, c.tasto_vola] + c.atti + c.tessere + c.targhe
	for x: Control in vicini:
		if x.is_visible_in_tree() and r.grow(-0.5).intersects(x.get_global_rect()):
			male.append("copre %s" % x.name)
	if r.intersects(c._scheda.get_global_rect().grow(-1.0)):
		male.append("entra nella scheda dell'operazione")
	# ogni strada dei dati ha il suo segno spiegato
	var spiegate: Array = LeggendaCampagna.VOCI.map(func(v: Array) -> String: return v[0])
	for id: StringName in StatoCampagna.missioni(c.operazione):
		if not spiegate.has(StatoCampagna.missione(id)["ruolo"]):
			male.append("il segno «%s» non è spiegato" % StatoCampagna.missione(id)["ruolo"])
	return male
