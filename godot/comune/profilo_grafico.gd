class_name ProfiloGrafico
extends Resource
## Un profilo grafico: solo numeri, nessuna logica. I componenti lo ricevono con `imposta_profilo(p)`.
## I profili stanno in res://profili/. Il renderer NON si cambia a gioco acceso (Godot lo sceglie all'avvio):
## Mobile e Low girano col renderer Mobile, Medium, High e Ultra con Forward+, Web con Compatibility (nel browser c'è solo quello).

@export var nome: StringName = &"high"
@export var renderer: StringName = &"forward_plus"

@export_group("Schermo")
@export_range(0.5, 1.0) var scala_3d: float = 1.0
## fin dove la scala può scendere da sola in volo per tenere `fps_obiettivo` (Risoluzione)
@export_range(0.5, 1.0) var scala_minima: float = 0.5
## il 3D non supera mai questi pixel, per quanto grande sia lo schermo; 0 = nessun limite
@export var pixel_3d_max: int = 0
@export var fps_obiettivo: int = 60
## 0 niente, 1 FXAA, 2 MSAA 2x, 3 nel tempo (TAA), 4 MSAA 4x
@export var antialias: int = 0
## filtro delle texture viste di taglio: 0 spento, 1 2x, 2 4x, 3 8x, 4 16x (`Viewport.AnisotropicFiltering`)
@export_range(0, 4) var anisotropia: int = 1

@export_group("Mare")
## lato della maglia più fitta attorno alla camera, in metri
@export var mare_passo: float = 1.0
@export var mare_anelli: int = 7
## quante cascate di onde: 3 = onde lunghe, medie e corte
@export var mare_cascate: int = 3
@export var mare_schiuma: bool = true
@export var mare_scie_px: int = 1024
@export var mare_caustiche: bool = true

@export_group("Cielo e nuvole")
## 0 = nuvole a sagome cotte (Mobile), 1 = volumetriche
@export var nuvole_volumetriche: bool = true
## frazione della risoluzione a cui si calcolano le nuvole volumetriche
@export_range(0.25, 1.0) var nuvole_scala: float = 0.5
@export var nuvole_passi: int = 64
@export var nuvole_passi_luce: int = 6
@export var nuvole_sagome_max: int = 400
@export var ombra_nuvole: bool = true
@export var pioggia_gocce: int = 6000

@export_group("Isole")
@export var terreno_passo: float = 4.0
@export var terreno_anelli: int = 6
@export var piante_raggio: float = 1500.0
@export_range(0.0, 1.0) var piante_densita: float = 1.0
@export_range(0.0, 1.0) var vegetazione: float = 1.0   ## quanta se ne pianta sulle isole alte (`AmbienteMissione.per_le_piante`)
@export var erba_raggio: float = 120.0

@export_group("Luce")
@export var ombre_distanza: float = 1200.0
@export var ombre_cascate: int = 4
@export var ombre_browser: float = 0.0      ## m di ombre vere del sole nel browser, vicino alla camera (0 = niente, restano quelle finte)
@export var ssao: bool = true
@export var ssil: bool = false
@export var ssr: bool = false
@export var nebbia_volumetrica: bool = false
@export var bagliore: bool = true
@export var profondita_campo: bool = false

@export_group("Mezzi")
## rilievo e materiali dei mezzi a metà misura (il colore resta intero): 200 MB di memoria video in meno, a schermo quasi uguale
@export var mezzi_rilievo_mezzo: bool = false
## a quale parte della distanza scritta nella scheda (`lontano_da`) si passa al modello da lontano: su uno schermo piccolo prima
@export_range(0.1, 1.5) var mezzi_dettaglio: float = 1.0
## quanti pixel di errore si accettano prima di usare più triangoli (semplificazione automatica di Godot)
@export_range(0.5, 4.0) var mezzi_errore_px: float = 1.0
## anche alettoni, flap, timoni e ruote fanno ombra; falso = solo il corpo
@export var mezzi_ombre_fini: bool = true

@export_group("Effetti")
@export var particelle_max: int = 4000
@export_range(0.0, 1.0) var particelle_densita: float = 1.0
@export var luci_lampo_max: int = 4
@export var distorsione_calore: bool = true


## vero per telefono, tablet e browser: immagini a metà misura, meno posti per effetti e rottami, shader leggeri
func leggero() -> bool:
	return renderer != &"forward_plus"


## sul telefono si disegnano meno pixel 3D e meno particelle. iPad e computer restano interi
func per_telefono() -> ProfiloGrafico:
	var p := duplicate() as ProfiloGrafico
	p.scala_3d = minf(scala_3d, 0.67)
	p.particelle_densita = minf(particelle_densita, 0.55)
	return p


## il profilo di cui valgono le tabelle scritte per nome (passi, distanze): il browser usa quelle del telefono
func come() -> StringName:
	return &"mobile" if nome == &"web" else nome
