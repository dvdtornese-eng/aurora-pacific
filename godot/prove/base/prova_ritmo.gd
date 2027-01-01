extends Prova
## La Battaglia aperta sull'iPhone va a 30 fotogrammi fissi (`Ritmo`): chi conta i fotogrammi si adegua, il resto del gioco no.


class Pagina:
	extends RefCounted
	var chiesto: int = -1

	func pacchetti() -> String:
		return "{}"

	func ritmo(fps: int) -> int:
		chiesto = fps
		return fps


func prova_solo_la_battaglia_aperta_va_a_ritmo_fisso() -> void:
	var prima: Object = Pacchetti.fonte
	var recuperi: int = Engine.max_physics_steps_per_frame
	var pagina: Pagina = Pagina.new()
	Pacchetti.fonte = pagina
	var aperta: Battaglia = Battaglia.new()
	aperta.regole = Regole.di(Modi.missione(&"atollo"))
	var campagna: Battaglia = Battaglia.new()
	campagna.regole = Regole.di(Campagna.missione(&"op3-m1"))
	uguale(Ritmo.per(aperta), 30, "la Battaglia aperta")
	uguale(Ritmo.per(campagna), 30, "e la campagna, allo stesso modo")
	uguale(Ritmo.per(PartitaFinta.new()), 0, "una partita senza regole anche")
	Ritmo.metti(30)
	uguale(pagina.chiesto, 30, "lo chiede alla pagina")
	uguale([Ritmo.ogni(2), Ritmo.ogni(6)], [1, 3], "suoni, cruscotto e viste tengono il loro passo")
	uguale(Engine.max_physics_steps_per_frame, 3, "a trenta: due passi e uno solo di recupero")
	var scala: Risoluzione = Risoluzione.new(load("res://profili/web.tres") as ProfiloGrafico)
	radice.add_child(scala)
	var viva: bool = Risoluzione.viva
	Risoluzione.viva = true
	scala._process(0.0)
	vicino(scala.regola.obiettivo, 1000.0 / 30.0, 0.01, "la nitidezza non scende perché i fotogrammi durano 33 ms")
	Ritmo.metti(0)
	uguale(Ritmo.ogni(6), 6, "libero come prima")
	uguale(Engine.max_physics_steps_per_frame, 2, "libero: se il calcolo non ce la fa il gioco rallenta, non si ferma a ogni immagine")
	scala._process(0.0)
	vicino(scala.regola.obiettivo, 1000.0 / 60.0, 0.01, "e l'obiettivo torna quello di prima")
	Risoluzione.viva = viva
	scala.free()
	Pacchetti.fonte = prima
	Engine.max_physics_steps_per_frame = recuperi


func prova_si_accorge_se_non_ce_la_fa() -> void:
	var fps: int = Ritmo.fps
	Ritmo.fps = 30
	Ritmo.fatica = false
	for k: int in 1200:
		Ritmo.senti(34.0 if k % 40 else 200.0)             # a ritmo, con qualche intoppo
	verifica(not Ritmo.fatica, "a trenta al secondo va tutto bene")
	for k: int in 400:
		Ritmo.senti(45.0)
	verifica(Ritmo.fatica, "a ventidue no")
	Ritmo.fps = fps
	Ritmo.fatica = false


func prova_sul_telefono_le_formazioni_sono_ridotte() -> void:
	var telefono: bool = Pacchetti.sul_telefono
	var fatica: bool = Ritmo.fatica
	Ritmo.fatica = false
	Pacchetti.sul_telefono = false
	verifica(not Ritmo.formazioni_ridotte(), "computer e iPad che reggono: formazioni intere")
	Pacchetti.sul_telefono = true
	verifica(Ritmo.formazioni_ridotte(), "sul telefono sempre ridotte")
	var leggero: ProfiloGrafico = Impostazioni.profilo_grafico()
	Pacchetti.sul_telefono = false
	var intero: ProfiloGrafico = Impostazioni.profilo_grafico()
	verifica(leggero.scala_3d <= 0.67 and leggero.particelle_densita <= 0.55, "sul telefono meno pixel e meno particelle")
	verifica(leggero.nome == intero.nome and intero.particelle_densita > leggero.particelle_densita, "altrove il profilo resta intero")
	Pacchetti.sul_telefono = telefono
	Ritmo.fatica = fatica
