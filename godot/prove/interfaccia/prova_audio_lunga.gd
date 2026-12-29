extends Prova
## L'ascolto lungo (Davide, 17/12 e 23/12): in una battaglia vera, giocata per minuti, il motore non tace mai, le sirene
## suonano quando arriva un attacco, i colpi a segno si sentono, e nessun suono riparte a raffica. Ciò che si sente davvero
## (volumi, fischi) lo guardano le misure di strumenti/interfaccia/audio; qui si guarda quante volte parte che cosa.

const DT: float = 1.0 / 60.0
const SECONDI: float = 150.0
## lo stesso colpo non riparte più di tante volte in un secondo, e un anello non si riaccende più di tante volte in dieci
const AL_SECONDO: int = 8
const ANELLI_IN_DIECI: int = 12
const DI_UN_AEREO: int = 3       ## il motore dello stesso aereo, in dieci secondi: entra, esce e torna al massimo una volta e mezza


## la prova corre più in fretta del tempo vero: un colpo singolo va chiuso quando nel gioco sarebbe finito, se no le
## voci restano tutte occupate e si rubano il posto come in partita non succede
func _finite(pool: PoolVoci, nate: Dictionary[int, float], ora: float) -> void:
	for v: VoceAudio in pool.voci.duplicate():
		if v.scheda.anello or not nate.has(v.get_instance_id()):
			continue
		var flusso: AudioStream = v.lettore.get(&"stream")
		if ora - nate[v.get_instance_id()] >= flusso.get_length() / maxf(v.tono, 0.1):
			pool.ferma(v)


## le partenze dentro la finestra più fitta di `secondi`
func _fitte(tempi: Array, secondi: float) -> int:
	var massimo: int = 0
	var da: int = 0
	for a: int in tempi.size():
		while float(tempi[a]) - float(tempi[da]) >= secondi:
			da += 1
		massimo = maxi(massimo, a - da + 1)
	return massimo


func prova_in_battaglia_niente_suoni_a_raffica_e_niente_silenzi() -> void:
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "seme": 2})
	m["difficolta"] = "medio"
	m["senza_danni"] = true
	var b: Battaglia = Battaglia.new()
	Sessione.inizia(b, m, 2, ComandiFinti.new())
	Mondo.metti_origine(b.giocatore.pos)
	var camera: Camera3D = Camera3D.new()
	radice.add_child(camera)
	camera.make_current()
	var d: DirettoreAudio = (load("res://audio/audio.tscn") as PackedScene).instantiate() as DirettoreAudio
	radice.add_child(d)
	d.imposta_camera(camera)

	var chi: PilotaFinto = PilotaFinto.new()
	var nate: Dictionary[int, float] = {}
	var partenze: Dictionary[StringName, Array] = {}
	var anelli: Dictionary[StringName, bool] = {}
	var allarmi: int = 0
	var colpi_miei: int = 0
	var colpi_presi: int = 0
	var senza_motore: int = 0
	for passo: int in int(SECONDI / DT):
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
		var io: Aereo = b.giocatore
		camera.global_position = Mondo.in_scena(io.pos) + Vector3(-12.0, 3.0, 0.0)
		for e: Evento in b.eventi:
			allarmi += int(e.tipo == Evento.Tipo.ALLARME)
			if e.tipo == Evento.Tipo.COLPO_AEREO:
				colpi_miei += int(e.da == io.id and e.chi != io.id)
				colpi_presi += int(e.chi == io.id)
			d.evento(e)
		d.fotogramma(DT)
		_finite(d.voci, nate, passo * DT)
		for v: VoceAudio in d.voci.voci:
			var id: int = v.get_instance_id()
			if nate.has(id):
				continue
			nate[id] = passo * DT
			var chiave: StringName = v.scheda.chiave
			# i motori e le mitragliatrici degli altri si contano aereo per aereo: un'ondata che arriva, o sei caccia che sparano, sono
			# tanti suoni, non lo stesso che riparte
			if v.scheda.anello and v.posizionale:
				for k: int in d.motori._altri:
					if d.motori._altri[k].voce == v:
						chiave = StringName("motore di un altro #%d" % k)
				for k: int in d.ambiente._fuochi:            # e gli incendi, mezzo per mezzo: a Midway ne passano tanti vicino
					if d.ambiente._fuochi[k].voce == v:
						chiave = StringName("fuoco di #%d" % k)
				for k: String in d.raffiche.in_corso:
					if d.raffiche.in_corso[k].strato.voce == v:
						chiave = StringName("%s di #%s" % [v.scheda.chiave, k.get_slice(":", 0)])
			if not partenze.has(chiave):
				partenze[chiave] = []
			(partenze[chiave] as Array).append(passo * DT)
			anelli[chiave] = v.scheda.anello
		if passo > 120 and passo % 60 == 0 and io.vivo and d.motori.voce_propria("alto") == null \
				and d.motori.voce_propria("basso") == null and d.motori.voce_propria("crociera") == null \
				and d.motori.voce_propria("alto_dentro") == null and d.motori.voce_propria("crociera_dentro") == null:
			senza_motore += 1

	var a_raffica: PackedStringArray = PackedStringArray()
	var riga: PackedStringArray = PackedStringArray()
	var motori_altrui: int = partenze.keys().filter(func(k: StringName) -> bool: return String(k).begins_with("motore di un altro")).size()
	riga.append("motori di altri aerei %d" % motori_altrui)
	for chiave: StringName in partenze:
		var tempi: Array = partenze[chiave]
		var quante: int = _fitte(tempi, 10.0) if anelli[chiave] else _fitte(tempi, 1.0)
		var tetto: int = AL_SECONDO
		if anelli[chiave]:
			tetto = DI_UN_AEREO if String(chiave).begins_with("motore di un altro") or String(chiave).begins_with("fuoco di #") else ANELLI_IN_DIECI
		if quante > tetto:
			a_raffica.append("%s: %d volte in %s" % [chiave, quante, "10 s" if anelli[chiave] else "1 s"])
		if not String(chiave).begins_with("motore di un altro"):
			riga.append("%s %d" % [chiave, tempi.size()])
	riga.sort()
	nota("allarmi %d, colpi a segno %d, presi %d; partenze: %s" % [allarmi, colpi_miei, colpi_presi, ", ".join(riga)])
	nota("voci rubate %d, rifiutate %d" % [d.voci.rubate, d.voci.rifiutate])
	uguale(a_raffica, PackedStringArray(), "nessun suono riparte a raffica")
	uguale(senza_motore, 0, "il proprio motore non tace mai")
	verifica(allarmi > 0 and (partenze.has(&"sirena") or partenze.has(&"allarme_nave")), "quando arriva un attacco suona la sirena (%d allarmi)" % allarmi)
	verifica(colpi_miei > 0 and partenze.has(&"a_segno"), "i miei colpi a segno si sentono (%d)" % colpi_miei)
	verifica(colpi_presi == 0 or partenze.has(&"lamiera_mia"), "i colpi che prendo suonano di lamiera (%d)" % colpi_presi)
	Sessione.chiudi()
