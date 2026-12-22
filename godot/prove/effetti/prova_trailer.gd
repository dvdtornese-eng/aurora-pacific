extends Prova
## Il trailer (effetti/trailer): dura quanto deve, taglia sulla musica, gli aerei volano da aerei, nessuno spara fuori dalle bocche vere e
## ogni ripresa ha la sua versione in piedi. Se è bello lo dicono i fotogrammi (strumenti/effetti/trailer.sh --fogli).

const LARGO: float = 16.0 / 9.0
const IN_PIEDI: float = 9.0 / 16.0
## la pagina riempie lo schermo: un iPhone (390x844) mostra solo questa parte della larghezza del video in piedi, e dell'altezza di quello largo
const RESTA: float = 0.82
const PASSO: float = 0.05
const COMPARSE: Array[String] = ["tbf"]      ## chi non è né il protagonista né l'avversario: gli aerosiluranti
const CREDITI: String = "res://../app-sorgenti/aurora-squadron/pacifico/CREDITS.md"

var _film: Dictionary = RipresaFilm.leggi()


func _riprese(in_piedi: bool = false) -> Array[RipresaFilm]:
	var tutte: Array[RipresaFilm] = []
	for n: int in range(1, (_film["riprese"] as Array).size() + 1):
		tutte.append(RipresaFilm.new(_film, n, in_piedi))
	return tutte


func prova_venti_trenta_secondi_tagliati_sulla_musica() -> void:
	var m: Dictionary = _film["musica"]
	var prima: float = 0.0
	for r: RipresaFilm in _riprese():
		verifica(absf(r.inizio - prima) < 1e-6, "«%s» comincia a %.3f, la ripresa prima finisce a %.3f" % [r.nome, r.inizio, prima])
		verifica(r.durata >= 1.0, "«%s» dura %.2f s: meno di un secondo non si legge" % [r.nome, r.durata])
		if r.inizio > 0.0:
			var fuori: float = wrapf(r.inizio - float(m["colpo"]), -float(m["ogni"]) * 0.5, float(m["ogni"]) * 0.5)
			verifica(absf(fuori) <= 0.03, "«%s» taglia a %.3f s dal colpo di musica" % [r.nome, fuori])
		prima = r.inizio + r.durata
	verifica(prima >= 20.0 and prima <= 30.0, "il trailer dura %.2f s: la pagina ne vuole fra 20 e 30" % prima)


## la musica ha l'autore e la licenza scritti nei crediti del gioco, e non viene da Pixabay
func prova_musica_con_licenza() -> void:
	var file: String = _film["musica"]["file"]
	verifica(FileAccess.file_exists("res://../" + file), "manca la musica: " + file)
	var trovata: bool = false
	for riga: String in FileAccess.get_file_as_string(CREDITI).split("\n"):
		if file.get_file() in riga:
			trovata = true
			verifica("incompetech.com" in riga and not "ixabay" in riga, "la musica non ha una licenza che si può ripubblicare: " + riga)
	verifica(trovata, "la musica del trailer non è nei crediti: " + file.get_file())


## protagonista e avversario si cambiano in cima al file e basta; la sola scritta è il titolo, sull'ultima ripresa
func prova_un_posto_solo_per_gli_aerei_e_per_le_scritte() -> void:
	var quante: int = (_film["riprese"] as Array).size()
	for i: int in quante:
		var q: Dictionary = _film["riprese"][i]
		verifica(q.has("titolo") == (i == quante - 1), "«%s»: il titolo va sull'ultima ripresa e su nessun'altra" % q["nome"])
		verifica(q.has("camera_in_piedi"), "«%s» non ha la versione in piedi" % q["nome"])
		for a: Dictionary in q.get("aerei", []):
			verifica(a["tipo"] in ["protagonista", "avversario", "nessuno"] + COMPARSE, "«%s»: l'aereo %s è scritto a mano" % [q["nome"], a["tipo"]])
		for s: Dictionary in q.get("navi", []):
			verifica(SchedaMezzo.di(StringName(s["tipo"]), &"nave") != null, "la nave %s non ha un modello" % s["tipo"])
	for chi: String in ["protagonista", "avversario"]:
		var s: SchedaMezzo = SchedaMezzo.di(StringName(_film[chi]))
		verifica(s != null and ResourceLoader.exists(s.scena), "l'aereo %s non ha un modello" % _film[chi])
	# una livrea che manca non dà errore: l'aereo esce con quella di serie, e il capo formazione torna uguale ai gregari
	var base: String = SchedaMezzo.di(StringName(_film["protagonista"])).scena.trim_suffix(".tscn")
	for chi: String in _film.get("livree", {}):
		verifica(ResourceLoader.exists("%s_%s_colore.webp" % [base, _film["livree"][chi]]), "l'aereo %s: manca la livrea %s" % [chi, _film["livree"][chi]])


## regola 2 di Davide: virate vere, niente aerei che ruotano come giocattoli
func prova_gli_aerei_volano_da_aerei() -> void:
	for r: RipresaFilm in _riprese():
		for a: RipresaFilm.Attore in r.attori.values():
			var peggio := Vector4(0.0, 1.0, 1.0, INF)      # rollio al secondo, g minimo e massimo, quota
			var t: float = 0.0
			while t < minf(r.durata, a.via):
				var qui: float = t - a.ritardo
				peggio.x = maxf(peggio.x, absf(rad_to_deg(a.volo.bancata(qui + 0.05) - a.volo.bancata(qui - 0.05))) / 0.1)
				peggio.y = minf(peggio.y, a.volo.carico(qui))
				peggio.z = maxf(peggio.z, a.volo.carico(qui))
				if a.via == INF:
					peggio.w = minf(peggio.w, a.pos(t).y)
				t += PASSO
			verifica(peggio.x <= 95.0, "«%s», aereo %d: rolla a %.0f gradi al secondo" % [r.nome, a.id, peggio.x])
			verifica(peggio.y >= 0.4 and peggio.z <= 6.0, "«%s», aereo %d: da %.1f a %.1f g" % [r.nome, a.id, peggio.y, peggio.z])
			verifica(peggio.w > 8.0, "«%s», aereo %d: scende a %.0f m" % [r.nome, a.id, peggio.w])


func prova_nessuno_si_tocca() -> void:
	for r: RipresaFilm in _riprese():
		var veri: Array = r.attori.values().filter(func(a: RipresaFilm.Attore) -> bool: return not a.finto)
		for i: int in veri.size():
			for j: int in range(i + 1, veri.size()):
				var vicini: float = INF
				var t: float = 0.0
				while t < r.durata:
					vicini = minf(vicini, (veri[i] as RipresaFilm.Attore).pos(t).distance_to((veri[j] as RipresaFilm.Attore).pos(t)))
					t += PASSO
				verifica(vicini > 14.0, "«%s»: %d e %d passano a %.1f m" % [r.nome, veri[i].id, veri[j].id, vicini])


## i colpi partono dalle bocche del modello, lungo le canne, contro il nemico; vanno a segno solo dove il modello c'è
func prova_i_colpi_partono_dalle_bocche_vere() -> void:
	var spari: int = 0
	var presi: int = 0
	for r: RipresaFilm in _riprese():
		for e: Dictionary in r.eventi:
			verifica(e.has("lancia") or Evento.Tipo.has(e["evento"]), "«%s»: evento sconosciuto %s" % [r.nome, e.get("evento", "")])
			var chi: RipresaFilm.Attore = r.attori.get(int(e.get("chi", -1)))
			if e.get("evento") == "SPARO" and chi != null:
				spari += 1
				var bocche: Array = SchedaMezzo.di(chi.tipo).punti[&"bocche"]
				verifica(bocche.has(e["locale"]), "«%s»: l'aereo %d spara da %s, che non è una bocca" % [r.nome, chi.id, e["locale"]])
				var fuori: float = rad_to_deg((chi.assetto(float(e["t"])) * Vector3.FORWARD).angle_to(e["verso"]))
				verifica(fuori < 2.5, "«%s»: colpo storto di %.1f gradi rispetto alla canna" % [r.nome, fuori])
			elif e.get("evento") == "COLPO_AEREO":
				presi += 1
				var mezza: Vector3 = SchedaMezzo.di(chi.tipo).misure * 0.5
				var p: Vector3 = e["locale"]
				verifica(absf(p.x) < mezza.x and absf(p.y) < 1.1, "«%s»: colpo a segno nel vuoto, %s" % [r.nome, p])
				verifica(r.attori[int(e["da"])].squadra != chi.squadra, "«%s»: %d colpisce un amico" % [r.nome, int(e["da"])])
			if String(e.get("evento", "")) in ["NAVE_COLPITA", "SILURO_A_SEGNO"]:
				var nave: int = int((e["nave"] as Array)[0]) if e.has("nave") else int(e.get("chi", -1))
				verifica(r.scafi.has(nave) and r.scafi[nave].squadra == 1, "«%s»: si colpiscono solo le navi giapponesi" % r.nome)
	verifica(spari > 40 and presi > 10, "nel trailer si spara poco: %d colpi, %d a segno" % [spari, presi])


static func _sullo_schermo(q: Vector3, in_piedi: bool) -> bool:
	return q.z > 0.5 and absf(q.x) < (RESTA if in_piedi else 1.0) and absf(q.y) < (1.0 if in_piedi else RESTA)


## in tutti e due i formati si vede sempre un aereo o una nave, intero e grande abbastanza, e la camera non finisce sott'acqua
func prova_c_e_sempre_qualcuno_nel_quadro() -> void:
	for in_piedi: bool in [false, true]:
		var aspetto: float = IN_PIEDI if in_piedi else LARGO
		for r: RipresaFilm in _riprese(in_piedi):
			var visto: float = 0.0
			var tutto: float = 0.0
			var t: float = 0.0
			while t < r.durata:
				tutto += 1.0
				var visto_ora: bool = false
				var alto: float = tan(deg_to_rad(r.campo(t)) * 0.5)
				for a: RipresaFilm.Attore in r.attori.values():
					if a.finto:
						continue
					# nei primi piani si guarda il pilota; di chi è caduto in mare, il punto dove è entrato
					var occhi: Array = SchedaMezzo.di(a.tipo).punti.get(&"occhi", [])
					var primo_piano: bool = r.camera(t).origin.distance_to(a.pos(t)) < 4.0 and not occhi.is_empty()
					var q: Vector3 = r.nel_quadro(a.posa(t) * (occhi[0] as Vector3) if primo_piano else a.pos(minf(t, a.via)), t, aspetto)
					if _sullo_schermo(q, in_piedi) and SchedaMezzo.di(a.tipo).misure.x / (2.0 * alto * q.z * aspetto) > 0.05:
						visto_ora = true
						break
				if not visto_ora:
					for s: RipresaFilm.Scafo in r.scafi.values():
						var q: Vector3 = r.nel_quadro(s.posa(t).origin, t, aspetto)
						if _sullo_schermo(q, in_piedi) and SchedaMezzo.di(s.tipo, &"nave").misure.z / (2.0 * alto * q.z * aspetto) > 0.15:
							visto_ora = true
				if visto_ora:
					visto += 1.0
				var c: Transform3D = r.camera(t)
				verifica(c.origin.y > 2.0, "«%s»: la camera è a %.1f m dal mare" % [r.nome, c.origin.y])
				t += PASSO
			verifica(visto / tutto > 0.7, "«%s»%s: aerei e navi nel quadro solo per il %.0f%% del tempo" % [r.nome, " in piedi" if in_piedi else "", visto / tutto * 100.0])


## la formazione d'apertura si vede tutta, ali comprese, dal primo all'ultimo fotogramma anche su un iPhone, che taglia i lati del video in piedi
func prova_la_formazione_si_vede_tutta() -> void:
	for in_piedi: bool in [false, true]:
		var r: RipresaFilm = RipresaFilm.new(_film, 1, in_piedi)
		verifica(r.attori.size() >= 4, "la formazione ha %d aerei" % r.attori.size())
		for a: RipresaFilm.Attore in r.attori.values():
			for i: int in 23:
				var t: float = r.durata * i / 22.0
				var aspetto: float = IN_PIEDI if in_piedi else LARGO
				var q: Vector3 = r.nel_quadro(a.pos(t), t, aspetto)
				var mezza: float = SchedaMezzo.di(a.tipo).misure.z * 0.5 / (tan(deg_to_rad(r.campo(t)) * 0.5) * q.z * aspetto)      # vista di fianco: conta la fusoliera
				verifica(_sullo_schermo(q, in_piedi) and absf(q.x) + mezza < (RESTA if in_piedi else 1.0),
					"%s: l'aereo %d esce dal quadro, %.2f ± %.2f, %.2f" % ["in piedi" if in_piedi else "largo", a.id, q.x, mezza, q.y])


## il primo piano è del pilota se il modello ha il vetro; col tettuccio opaco si gira lo stesso momento da fuori, mai una cabina murata
func prova_il_primo_piano_segue_il_tettuccio() -> void:
	for chi: String in ["f6f", "f4u"]:
		var film: Dictionary = _film.duplicate()
		film["protagonista"] = chi
		var vetro: bool = not (SchedaMezzo.di(StringName(chi)).punti.get(&"occhi", []) as Array).is_empty()
		for in_piedi: bool in [false, true]:
			var r: RipresaFilm = RipresaFilm.new(film, 2, in_piedi)
			var lontana: float = r.camera(r.durata * 0.5).origin.distance_to(r.attori[1].pos(r.durata * 0.5))
			verifica(lontana < 4.0 if vetro else lontana > 6.0, "%s, tettuccio %s: la camera sta a %.1f m" % [chi, "di vetro" if vetro else "opaco", lontana])


## ogni fotogramma finito fonde quelli disegnati a 240 al secondo (960 nelle riprese «fitta»): se fra uno e l'altro l'immagine si sposta troppo,
## il mosso si vede a gradini e l'aereo sembra stampato cinque volte. In punti del video finito (1280 di lato lungo)
func prova_il_mosso_non_va_a_gradini() -> void:
	for in_piedi: bool in [false, true]:
		for r: RipresaFilm in _riprese(in_piedi):
			var dt: float = 1.0 / (960.0 if r.dati.get("fitta", false) else 240.0)
			var peggio: float = 0.0
			var quando: float = 0.0
			var t: float = 0.0
			while t < r.durata - dt:
				var alto: float = 1280.0 if in_piedi else 720.0
				var fuoco: float = alto * 0.5 / tan(deg_to_rad(r.campo(t)) * 0.5)
				var passo: float = r.camera(t).basis.z.angle_to(r.camera(t + dt).basis.z) * fuoco
				if passo > peggio:
					peggio = passo
					quando = t
				t += 1.0 / 120.0
			verifica(peggio < 12.0, "«%s»%s: a %.2f s l'immagine salta di %.0f punti fra un disegno e l'altro" % [r.nome, " in piedi" if in_piedi else "", quando, peggio])


## la scritta cresce piano: se Godot la appoggia ai punti interi, sale a scatti
func prova_il_titolo_cresce_liscio() -> void:
	var finestra: SubViewport = SubViewport.new()
	finestra.size = Vector2i(1280, 720)
	radice.add_child(finestra)
	var titolo: TitoloFilm = TitoloFilm.new()
	finestra.add_child(titolo)
	titolo.testo("AURORA", {"da": 0.0, "entra": 0.3})
	verifica(not finestra.gui_snap_controls_to_pixels, "il titolo si muove a punti interi: cresce a scatti")
	titolo.testo("", {})
	verifica(finestra.gui_snap_controls_to_pixels, "finito il titolo, il resto torna ai punti interi")
	finestra.queue_free()
