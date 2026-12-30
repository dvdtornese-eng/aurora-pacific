extends Prova
## Il suono del carrello sul direttore vero: c'è per tutto il movimento, finisce col colpo del blocco, tace negli altri
## casi, e il suo volume sta sopra il motore senza coprirlo.

const DT: float = 1.0 / 60.0

var d: DirettoreAudio
var p: PartitaFinta


func _monta() -> void:
	p = PartitaFinta.new()
	Sessione.inizia(p, {}, 7, ComandiFinti.new())
	Mondo.metti_origine(p.giocatore.pos)
	d = (load("res://audio/audio.tscn") as PackedScene).instantiate() as DirettoreAudio
	radice.add_child(d)
	d.fotogramma(DT)


func _voci(chiave: StringName) -> Array[VoceAudio]:
	return d.voci.voci.filter(func(v: VoceAudio) -> bool: return v.scheda.chiave == chiave)


## i passi della simulazione, con un fotogramma dell'audio ogni `ogni`; torna quanti fotogrammi ha girato la meccanica
func _muovi(passi: int, ogni: int = 1) -> int:
	var girati: int = 0
	for i: int in passi:
		p.giocatore.muovi_carrello(DT)
		if (i + 1) % ogni == 0:
			d.fotogramma(DT * ogni)
			girati += int(not _voci(&"carrello_moto").is_empty())
	return girati


func _muto(quando: String) -> void:
	verifica(_voci(&"carrello_moto").is_empty() and _voci(&"carrello_blocco").is_empty(), "%s: nessun suono del carrello" % quando)


func prova_suona_per_tutto_il_movimento_e_si_blocca() -> void:
	_monta()
	var a: Aereo = p.giocatore
	var passi: int = roundi(a.secondi_carrello / DT)
	_muto("alla nascita")
	for giu: bool in [true, false]:
		var verso: String = "in apertura" if giu else "in chiusura"
		a.comandi.carrello = giu
		uguale(_muovi(1), 1, verso + ": parte subito")
		var prima: VoceAudio = _voci(&"carrello_moto")[0]
		uguale(_muovi(passi - 11), passi - 11, verso + ": gira a ogni fotogramma")
		verifica(_voci(&"carrello_moto") == ([prima] as Array[VoceAudio]), verso + ": lo stesso giro, mai da capo")
		verifica((prima.lettore as AudioStreamPlayer).playing and (prima.lettore as AudioStreamPlayer).bus == &"Motori",
				verso + ": suona sul bus dei motori")
		verifica(_voci(&"carrello_blocco").is_empty(), verso + ": il colpo aspetta la fine corsa")
		_muovi(30)
		uguale(a.carrello, 1.0 if giu else 0.0, verso + ": a fine corsa")
		verifica(_voci(&"carrello_moto").is_empty(), verso + ": a fine corsa la meccanica tace")
		uguale(_voci(&"carrello_blocco").size(), 1, verso + ": un colpo secco, uno solo")
		for v: VoceAudio in _voci(&"carrello_blocco"):
			d.voci.ferma(v)


## su uno schermo più svelto della simulazione (o il contrario) il suono non singhiozza
func prova_regge_i_passi_sfasati() -> void:
	_monta()
	p.giocatore.comandi.carrello = true
	_muovi(1)
	var prima: VoceAudio = _voci(&"carrello_moto")[0]
	for i: int in 60:
		p.giocatore.muovi_carrello(DT)
		d.fotogramma(DT * 0.5)
		d.fotogramma(DT * 0.5)
	verifica(_voci(&"carrello_moto") == ([prima] as Array[VoceAudio]), "due fotogrammi per passo: sempre lo stesso giro")
	uguale(_muovi(60, 4), 15, "un fotogramma ogni quattro passi: sempre acceso")


func prova_tace_quando_non_si_muove_davvero() -> void:
	_monta()
	var a: Aereo = p.giocatore
	for salto: float in [1.0, 0.0, 1.0]:          # ponte dopo l'appontaggio, salto altrove, di nuovo sul ponte
		a.carrello = salto
		d.fotogramma(DT)
		_muto("rimesso lì col carrello a %.0f" % salto)
	var altro: Aereo = Aereo.new()
	altro.id = 9
	altro.carrello = 0.4
	p.aerei.append(altro)
	p.giocatore = altro
	d.fotogramma(DT)
	_muto("un aereo nuovo")
	altro.secondi_carrello = 0.0                  # ruote fisse: il valore va a 1 da solo
	altro.muovi_carrello(DT)
	d.fotogramma(DT)
	_muto("a ruote fisse")
	altro.secondi_carrello = 10.0
	altro.carrello = 0.0
	d.fotogramma(DT)
	altro.comandi.carrello = true
	_muovi(120)
	uguale(_voci(&"carrello_moto").size(), 1, "si muove")
	altro.carrello = 1.0                          # rimesso sul ponte mentre le ruote escono
	d.fotogramma(DT)
	_muto("rimesso lì a metà corsa")
	altro.carrello = 0.0
	d.fotogramma(DT)
	altro.carrello = 0.5
	d.fotogramma(DT)
	_muto("rimesso lì con le ruote a metà")
	_muovi(30)
	uguale(_voci(&"carrello_moto").size(), 1, "da lì si muove di nuovo")
	for i: int in 20:                             # fermo a metà corsa: non resta acceso
		d.fotogramma(DT)
	_muto("fermo a metà")
	altro.comandi.carrello = false               # torna su e si blocca, poi appena un niente fuori e di nuovo dentro
	_muovi(400)                                  # fino in fondo
	uguale(_voci(&"carrello_blocco").size(), 1, "tornate dentro, si bloccano")
	for v: VoceAudio in _voci(&"carrello_blocco"):
		d.voci.ferma(v)
	for i: int in 20:
		d.fotogramma(DT)
	altro.comandi.carrello = true
	_muovi(2)
	altro.comandi.carrello = false
	_muovi(4)
	verifica(altro.carrello == 0.0 and _voci(&"carrello_blocco").is_empty(), "appena mosso e tornato: nessun colpo")
	altro.comandi.carrello = true
	_muovi(30)
	altro.vivo = false
	_muovi(1)
	_muto("aereo perso")


func prova_pausa_e_fine_partita() -> void:
	_monta()
	p.giocatore.comandi.carrello = true
	_muovi(30)
	var lettore: AudioStreamPlayer = _voci(&"carrello_moto")[0].lettore as AudioStreamPlayer
	await fotogrammi(2)
	radice.get_tree().paused = true
	await fotogrammi(2)
	verifica(not lettore.playing, "in pausa è fermo")
	radice.get_tree().paused = false
	await fotogrammi(2)
	Sessione.chiudi()
	await fotogrammi(2)
	verifica(d.voci.voci.is_empty() and not lettore.playing, "partita chiusa: spento")
	p = PartitaFinta.new()
	Sessione.inizia(p, {}, 8, ComandiFinti.new())
	p.giocatore.carrello = 1.0
	d.fotogramma(DT)
	_muto("partita nuova")


## sopra i 450 Hz (ciò che esce da un iPhone) la meccanica sta sopra il motore a tutta manetta, di ogni famiglia, e il
## colpo del blocco sopra la meccanica; in tutto, bassi compresi, il motore resta almeno forte quanto lei
func prova_si_sente_sopra_il_motore_senza_coprirlo() -> void:
	_monta()
	var moto: SchedaSuono = d.tab.scheda(&"carrello_moto")
	var blocco: SchedaSuono = d.tab.scheda(&"carrello_blocco")
	var famiglie: Dictionary = d.tab.grezza["motori"]["famiglie"]
	var medie_moto: float = _livello("carrello_moto", 3.0, true) + moto.db
	var tutto_moto: float = _livello("carrello_moto", 3.0, false) + moto.db
	var medie_blocco: float = _livello("carrello_blocco", 0.12, true) + blocco.db
	for nome: String in famiglie:
		var file: String = String(famiglie[nome]["file"]) + "_alto"
		var db: float = famiglie[nome]["db"]
		var sopra: float = medie_moto - (_livello(file, 3.0, true) + db)
		var intero: float = tutto_moto - (_livello(file, 3.0, false) + db)
		var colpo: float = medie_blocco - (_livello(file, 3.0, true) + db)
		verifica(sopra >= 1.0 and sopra <= 9.0, "%s: meccanica %.1f dB sopra il motore nelle medie (da 1 a 9)" % [nome, sopra])
		verifica(intero <= 1.0, "%s: meccanica %.1f dB sul motore in tutto (al massimo 1)" % [nome, intero])
		verifica(colpo >= 4.0 and colpo <= 12.0, "%s: blocco %.1f dB sopra il motore nelle medie (da 4 a 12)" % [nome, colpo])
		nota("%s: meccanica %+.1f medie, %+.1f in tutto; blocco %+.1f" % [nome, sopra, intero, colpo])


## livello (dB) del file così com'è; con `medie` dopo due passa-alto del primo ordine a 450 Hz
func _livello(file: String, secondi: float, medie: bool) -> float:
	var lettura: AudioStreamPlayback = (load("res://audio/suoni/%s.ogg" % file) as AudioStream).instantiate_playback()
	lettura.start(0.0)
	var x: PackedFloat32Array = PackedFloat32Array()
	for v: Vector2 in lettura.mix_audio(1.0, int(AudioServer.get_mix_rate() * secondi)):
		x.append((v.x + v.y) * 0.5)
	var a: float = 1.0 / (1.0 + TAU * 450.0 / AudioServer.get_mix_rate())
	for giro: int in (2 if medie else 0):
		var prima: float = 0.0
		var y: float = 0.0
		for i: int in x.size():
			y = a * (y + x[i] - prima)
			prima = x[i]
			x[i] = y
	var energia: float = 0.0
	for v: float in x:
		energia += v * v
	return linear_to_db(sqrt(energia / x.size()))
