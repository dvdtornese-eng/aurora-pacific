# Piano piattaforme

## 1. Dove esce il gioco

| Piattaforma | Come si prova adesso | Che cosa manca | Costo | Gate |
|---|---|---|---|---|
| **iPhone e iPad** | app installata dal Mac con Xcode e account Apple gratuito: scade ogni 7 giorni | account Apple dentro Xcode sul Mac di Davide | 0 | G2, G6 |
| App Store e TestFlight | non si fa per ora (Davide, 22/12: «mai per ora») | Apple Developer Program | 99 USD l'anno | quando Davide vorrà |
| **Mac** | app per Apple Silicon, compilata nel cloud | firma e notarizzazione vogliono l'account a pagamento; senza, si apre da Impostazioni › Privacy | 0 | G2, G7 |
| **Windows** | eseguibile compilato nel cloud | un PC vero per la prova | 0 | G7 |
| **Android** | APK compilato nel cloud, si installa a mano | un telefono vero; Google Play chiede 25 USD una volta | 0 | G6 |
| **Steam** | niente prima di G7 | 100 USD per gioco, resi dopo 1.000 USD di vendite | 100 USD | G7 |
| Browser (tornil.it) | resta il gioco di oggi | la versione Godot nel browser perde nebbia volumetrica, riflessi e profondità di campo | 0 | dopo G9, se serve |

Nessuna spesa parte senza che Davide la approvi.

## 2. Profili grafici

| Profilo | Per chi | Renderer | Obiettivo |
|---|---|---|---|
| Ultra | computer con scheda dedicata, Mac Pro e Max | Forward+ | 60 fps a 1440p |
| High | Mac M1-M3, PC di fascia media | Forward+ | 60 fps a 1440p con riscalatura |
| Medium | PC con grafica integrata | Forward+ | 60 fps a 1080p con riscalatura |
| Low | iPad e iPhone recenti (A15 e successivi) | Mobile | 60 fps |
| Mobile | telefoni più vecchi, Android medi | Mobile | 30 fps stabili, 60 dove si può |

Al primo avvio il gioco sceglie da solo dal nome della scheda grafica e da una misura di pochi secondi; poi si può cambiare. Se il telefono scalda, si abbassa la risoluzione prima degli effetti. I numeri veri li dà la misura di G2 su iPhone.

## 3. Comandi

| | In volo | Menu |
|---|---|---|
| Tocco | leva virtuale o inclinazione del telefono, manetta a scorrimento, fuoco a destra | tocco |
| Tastiera e mouse | WASD o frecce, mouse per mirare | mouse, frecce |
| Controller | leva sinistra vola, destra guarda, grilletti manetta e fuoco | croce e pulsanti |

Tutti passano da `SorgenteComandi`, quindi la simulazione non sa chi sta giocando. Aree di tocco di almeno 44 punti, fuori dalla tacca e dalla barra di casa.

## 4. Che cosa cambia da un'app a un sito

- **Interruzioni:** telefonata, blocco schermo, cambio app. Si mette in pausa e si salva subito.
- **Audio:** rispetta il tasto silenzioso solo se Davide lo vuole; oggi il gioco suona sempre.
- **Accesso a Tornil:** serve un accesso con token al posto del cookie del sito. Se in futuro si va su App Store e si offrono accessi di terzi, va aggiunto «Accedi con Apple» `[DA VERIFICARE con le regole del momento]`.
- **Difetti noti di Godot su iOS** da tenere d'occhio in G2: blocco dopo 10-30 minuti di suoni ([116750](https://github.com/godotengine/godot/issues/116750)), schermo congelato ([126426](https://github.com/godotengine/godot/issues/126426)). La prova di G2 dura 30 minuti apposta.

## 5. Build automatiche

Ogni modifica a `godot/` fa girare i controlli nel cloud. Le build per Windows, Mac e Android si compilano nel cloud e restano scaricabili; quella per iPhone si completa sul Mac, perché la firma gratuita sta lì. **Una build non è «riuscita» finché qualcuno non l'ha aperta.**
