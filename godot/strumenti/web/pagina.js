// Aurora Pacific 3D nel browser: scarica il gioco a pezzi, lo accende e offre a Godot ciò che solo la pagina sa.
// La configurazione (blocco di dati in index.html) la scrive impacchetta.mjs. Niente eval: le regole di sicurezza del sito lo bloccano.
(function () {
	'use strict';

	const config = JSON.parse(document.getElementById('configurazione').textContent);
	// Safari e Firefox aprono anche brotli, che pesa meno: chi lo sa fare prende quella copia. Se una volta è andata male si torna a gzip
	const SOLO_GZIP = 'aurora-pacific-3d-gzip';
	const BROTLI = (() => { try { new DecompressionStream('brotli'); return !localStorage.getItem(SOLO_GZIP); } catch (e) { return false; } })();
	for (const f of [...Object.values(config.file), ...Object.values(config.pacchetti || {})]) {
		f.come = BROTLI && f.br ? 'brotli' : 'gzip';
		f.gz = f.pezzi;
		if (f.come === 'brotli') f.pezzi = f.br;
	}
	const elemento = (id) => document.getElementById(id);
	const attesa = elemento('attesa'), barra = elemento('barra'), nota = elemento('nota'), riprova = elemento('riprova');
	const tela = elemento('canvas');
	const domanda = new URLSearchParams(location.search);

	// ---------------------------------------------------------------- testi
	const TESTI = {
		it: ['Scarico il gioco', 'Accendo i motori', 'Connessione persa: riprovo', 'Lo scaricamento non è riuscito. Controlla la connessione.', 'Riprova',
			'Questo browser non può aprire il gioco. Aggiornalo o provane un altro.', 'Per entrare serve di nuovo l’accesso a Tornil.', 'Entra',
			'Il telefono ha chiuso la grafica del gioco. I progressi salvati ci sono ancora.', 'A tutto schermo: Condividi, poi «Aggiungi alla schermata Home».', 'C’è una versione nuova del gioco: la apro.', 'L’ultima volta il gioco si è chiuso da solo.', 'Accendi l’audio', 'Spegni l’audio', 'Tocca per la musica', 'Clicca per la musica'],
		en: ['Downloading the game', 'Starting engines', 'Connection lost: trying again', 'The download failed. Check your connection.', 'Try again',
			'This browser cannot run the game. Update it or try another one.', 'Please sign in to Tornil again.', 'Sign in',
			'The device closed the game graphics. Your saved progress is safe.', 'Full screen: Share, then “Add to Home Screen”.', 'There is a new version of the game: opening it.', 'Last time the game closed on its own.', 'Sound on', 'Sound off', 'Tap for music', 'Click for music'],
		es: ['Descargando el juego', 'Arrancando motores', 'Conexión perdida: reintentando', 'La descarga ha fallado. Comprueba la conexión.', 'Reintentar',
			'Este navegador no puede abrir el juego. Actualízalo o prueba otro.', 'Hay que volver a entrar en Tornil.', 'Entrar',
			'El dispositivo cerró los gráficos del juego. El progreso guardado sigue ahí.', 'Pantalla completa: Compartir y «Añadir a pantalla de inicio».', 'Hay una versión nueva del juego: la abro.', 'La última vez el juego se cerró solo.', 'Activar el sonido', 'Quitar el sonido', 'Toca para la música', 'Haz clic para la música'],
		fr: ['Téléchargement du jeu', 'Démarrage des moteurs', 'Connexion perdue : nouvel essai', 'Le téléchargement a échoué. Vérifiez la connexion.', 'Réessayer',
			'Ce navigateur ne peut pas ouvrir le jeu. Mettez-le à jour ou essayez-en un autre.', 'Il faut se reconnecter à Tornil.', 'Se connecter',
			'L’appareil a fermé l’affichage du jeu. La progression enregistrée est intacte.', 'Plein écran : Partager, puis « Sur l’écran d’accueil ».', 'Une nouvelle version du jeu est là : je l’ouvre.', 'La dernière fois, le jeu s’est fermé tout seul.', 'Activer le son', 'Couper le son', 'Touchez pour la musique', 'Cliquez pour la musique'],
		de: ['Spiel wird geladen', 'Motoren starten', 'Verbindung verloren: neuer Versuch', 'Der Download ist fehlgeschlagen. Prüfe die Verbindung.', 'Erneut versuchen',
			'Dieser Browser kann das Spiel nicht öffnen. Aktualisiere ihn oder nimm einen anderen.', 'Bitte melde dich wieder bei Tornil an.', 'Anmelden',
			'Das Gerät hat die Spielgrafik beendet. Der gespeicherte Fortschritt ist noch da.', 'Vollbild: Teilen, dann „Zum Home-Bildschirm“.', 'Es gibt eine neue Version des Spiels: Sie wird geöffnet.', 'Beim letzten Mal hat sich das Spiel von selbst geschlossen.', 'Ton an', 'Ton aus', 'Für Musik tippen', 'Für Musik klicken'],
		ja: ['ゲームをダウンロード中', 'エンジン始動', '接続が切れました。再試行中', 'ダウンロードに失敗しました。接続を確認してください。', '再試行',
			'このブラウザではゲームを開けません。更新するか別のブラウザをお試しください。', 'Tornilにもう一度ログインしてください。', 'ログイン',
			'端末がゲームの描画を終了しました。保存した進行状況は残っています。', '全画面: 共有から「ホーム画面に追加」。', '新しいバージョンがあります。開きます。', '前回、ゲームが自動的に終了しました。', '音を出す', '音を消す', 'タップで音楽', 'クリックで音楽'],
		pt: ['A transferir o jogo', 'A ligar os motores', 'Ligação perdida: nova tentativa', 'A transferência falhou. Verifica a ligação.', 'Tentar de novo',
			'Este navegador não consegue abrir o jogo. Atualiza-o ou tenta outro.', 'É preciso entrar de novo no Tornil.', 'Entrar',
			'O dispositivo fechou os gráficos do jogo. O progresso guardado continua lá.', 'Ecrã inteiro: Partilhar e «Adicionar ao ecrã principal».', 'Há uma versão nova do jogo: vou abri-la.', 'Da última vez o jogo fechou-se sozinho.', 'Ligar o som', 'Desligar o som', 'Toca para a música', 'Clica para a música'],
	};
	const VOCI = ['scarico', 'accendo', 'persa', 'fallito', 'riprova', 'vecchio', 'accesso', 'entra', 'grafica', 'home', 'nuova', 'caduto', 'suona', 'zitto', 'tocca', 'clicca'];
	const lingua = (navigator.languages || [navigator.language || 'en']).map((l) => l.slice(0, 2).toLowerCase()).find((l) => TESTI[l]) || 'en';
	const t = (voce) => TESTI[lingua][VOCI.indexOf(voce)];
	document.documentElement.lang = lingua;

	// ---------------------------------------------------------------- che dispositivo è
	const TOCCO = navigator.maxTouchPoints > 1;
	const IPAD = /Macintosh/.test(navigator.userAgent) && TOCCO;                     // l'iPad si presenta come un Mac
	const APPLE = /iPhone|iPod|iPad/.test(navigator.userAgent) || IPAD;
	// Godot guarda solo il nome che il browser si dà: senza questo su iPad farebbe un gioco da computer, senza comandi a tocco
	if (IPAD) Object.defineProperty(navigator, 'userAgent', { value: navigator.userAgent.replace('Macintosh; Intel Mac OS X', 'iPad; CPU OS'), configurable: true });
	const IN_HOME = navigator.standalone === true || matchMedia('(display-mode: standalone)').matches || matchMedia('(display-mode: fullscreen)').matches;

	// Oltre 2 pixel veri per punto l'occhio non vede differenza, ma la scheda grafica lavora più del doppio.
	const TETTO = 2;
	const vera = Object.getOwnPropertyDescriptor(window, 'devicePixelRatio');
	if (vera && vera.get) {
		try {
			Object.defineProperty(window, 'devicePixelRatio', { configurable: true, get: () => Math.min(TETTO, vera.get.call(window)) });
		} catch (e) { /* il browser non lo permette: si resta alla densità piena */ }
	}

	// ---------------------------------------------------------------- a che punto si era
	const APERTO = 'aurora-pacific-3d-aperto';      // in questa scheda il gioco è già stato aperto
	// Quando iOS chiude una pagina o le toglie la grafica non dice perché, e dal telefono di chi gioca non arriva niente. La pagina si segna
	// a che punto è e quanta memoria ha il motore: se la volta dopo trova il segno ancora aperto si ferma a dirlo, e una foto dello schermo
	// basta a capire. Fermarsi spezza anche il giro di Safari, che riapre da solo una pagina appena caduta. Resta tutto sul dispositivo.
	// Safari apre la pagina nuova in un altro processo, e quella può leggere il segno prima che la vecchia, che se ne va apposta, lo tolga
	// (iPhone 27.3, 22/12: uscire dal volo sembrava una caduta). Perciò chi esce lascia detto quale pagina era, e chi trova un segno aspetta
	// un momento quel biglietto prima di parlare di caduta.
	const DIARIO = 'aurora-pacific-3d-diario', USCITA = DIARIO + '-uscita', nascita = Date.now();
	let fase = 'scarico', memoria = null, uscita = false;
	const sistema = (/Version\/([\d.]+)/.exec(navigator.userAgent) || (IPAD ? [] : /CPU (?:iPhone )?OS ([\d_]+)/.exec(navigator.userAgent)) || [])[1]; // la versione di iOS che Safari dichiara è ferma, la sua no
	const punto = () => ({ id: nascita, fase, secondi: Math.round((Date.now() - nascita) / 1000), mega: memoria ? Math.round(memoria.buffer.byteLength / 1e6) : 0, dietro: document.hidden, versione: config.versione });
	const riga = (d) => [d.fase, d.secondi + ' s', d.mega + ' MB', APPLE ? (IPAD ? 'iPad' : 'iPhone') + (sistema ? ' ' + sistema.replace(/_/g, '.') : '') : '', d.versione].filter(Boolean).join(' · ');
	const segna = (nuova) => { fase = nuova || fase; if (uscita) return; try { localStorage.setItem(DIARIO, JSON.stringify(punto())); } catch (e) { /* senza memoria si gioca lo stesso */ } };
	const leggi = (che) => { try { return JSON.parse(localStorage.getItem(che)); } catch (e) { return null; } };
	const chiudi = () => { uscita = true; try { localStorage.setItem(USCITA, String(nascita)); if ((leggi(DIARIO) || {}).id === nascita) localStorage.removeItem(DIARIO); } catch (e) { /* idem */ } };
	const uscitaApposta = async (d) => { for (let i = 0; i < 10; i++) { if (d.id && leggi(USCITA) === d.id) return true; await new Promise((f) => setTimeout(f, 100)); } return false; };
	let caduta = leggi(DIARIO);
	if (caduta && caduta.dietro) caduta = null;                  // era dietro ad altre app: chiuderla è il mestiere del telefono
	segna();
	setInterval(segna, 4000, '');
	window.addEventListener('pagehide', (e) => {                 // dopo pagehide arriva ancora visibilitychange: non deve riaprire il segno
		chiudi();
		salvaMisure();
		// La pagina lasciata resta in memoria finché il browser non fa pulizia, e Safari a volte la rimanda: riaprendo il gioco ce n'erano due,
		// tre, quattro (22-23/12: una riapertura su sette, da 500 fino a 1911 MB; un iPhone a quel punto chiude tutto). Succede anche alla pagina
		// tenuta da parte per il tasto «indietro» e al riquadro del Portale. Si lascia subito ciò che pesa, e chi torna indietro riparte da capo
		if (motoreAcceso) lascia();
	});
	function lascia() {
		const gl = tela.getContext('webgl2'), spegni = gl && gl.getExtension('WEBGL_lose_context');
		if (spegni) spegni.loseContext();                     // immagini, modelli e programmi della scheda grafica
		tela.width = tela.height = 1;                         // e i fogli su cui disegnava
		for (const c of contesti) if (c.state !== 'closed') c.close().catch(() => {});   // un audio acceso tiene viva la pagina intera
		memoria = motore = null;
	}
	window.addEventListener('pageshow', (e) => {
		if (e.persisted) { location.reload(); return; }
		uscita = false;
		segna();
	});
	document.addEventListener('visibilitychange', () => segna());
	// Riaprendo il gioco nella stessa scheda, il motore di prima (239 MB) può essere ancora in memoria: il browser butta le cose vecchie solo
	// quando ne chiede molte di nuove. Gliele si chiede: blocchi grandi, mai scritti (non occupano memoria vera) e lasciati subito. Va mentre il
	// gioco si scarica, prima di accendere il motore nuovo; alla prima apertura non serve
	const posto = (async () => {
		try { const gia = sessionStorage.getItem(APERTO); sessionStorage.setItem(APERTO, '1'); if (!gia) return; } catch (e) { return; }
		let blocco = null;
		for (let i = 0; i < 16; i++) {
			try { blocco = new ArrayBuffer(32 << 20); } catch (e) { return; }
			await new Promise((f) => setTimeout(f, blocco.byteLength ? 20 : 0));
			blocco = null;
		}
	})();
	// la memoria del motore la conosce solo chi lo accende
	for (const come of ['instantiate', 'instantiateStreaming']) {
		const vera = WebAssembly[come];
		if (vera) WebAssembly[come] = (...a) => vera.apply(WebAssembly, a).then((r) => { memoria = Object.values((r.instance || r).exports).find((e) => e instanceof WebAssembly.Memory) || memoria; return r; });
	}

	// ---------------------------------------------------------------- le misure di chi gioca, da fotografare (Pausa o Impostazioni)
	// Si contano mentre si gioca: apertura, fotogrammi in volo e nel menu, memoria, riaperture. Restano solo su questo dispositivo: niente
	// nomi e niente invii. La schermata la vede l'amministratore (lo dice il gioco) o chi ha aperto il gioco con ?misure=1 (?misure=0 toglie).
	const MISURE = 'aurora-pacific-3d-misure', PERMESSE = MISURE + '-si';
	const conto = () => ({ n: 0, ms: 0, peggio: 0, blocchi: 0, isto: {} });
	const vuote = () => ({ versione: config.versione, da: Date.now(), volo: conto(), menu: conto(), aperture: [], volte: 1, cadute: 0, wasm: 0, js: 0, scala: 0, scalaMin: 0 });
	let misure = leggi(MISURE), alMenu = false, prima = 0, foglioMisure = null;
	if (misure && misure.versione === config.versione) misure.volte++; else misure = vuote();
	const permetti = (si) => { try { if (si) localStorage.setItem(PERMESSE, '1'); else localStorage.removeItem(PERMESSE); } catch (e) { /* senza memoria non si ricorda */ } };
	if (domanda.has('misure')) permetti(domanda.get('misure') !== '0');
	// quanta risoluzione sta usando il disegno 3D (lo dice il gioco: scende da sola se i fotogrammi non arrivano)
	const scalaDisegno = (s) => { misure.scala = s; misure.scalaMin = misure.scalaMin ? Math.min(misure.scalaMin, s) : s; };
	const salvaMisure = () => {
		misure.wasm = Math.max(misure.wasm, punto().mega);
		if (performance.memory) misure.js = Math.max(misure.js, Math.round(performance.memory.usedJSHeapSize / 1e6));
		try { localStorage.setItem(MISURE, JSON.stringify(misure)); } catch (e) { /* idem */ }
	};
	const scenaMisurata = (nome) => {
		if (nome !== 'menu' || alMenu) return;
		alMenu = true;
		misure.aperture = [...misure.aperture, Math.round(performance.now() / 100) / 10].slice(-20);
		salvaMisure();
	};
	// In battaglia sull'iPhone il gioco va a ritmo fisso (`ritmo`, più sotto): si salta un richiamo del browser sì e uno no. Il `max_fps`
	// di Godot qui non va bene: la sua scadenza cade proprio sul quadro dello schermo e i fotogrammi oscillano fra 17, 33 e 50 ms
	let minimo = 0;                              // ms fra due fotogrammi, 0 = tutti
	const aRitmo = (richiama, dopo) => {
		const visto = new WeakMap();
		return (f) => richiama(function passo(ora) {
			if (minimo && ora - (visto.get(f) ?? -1e9) < minimo) { richiama(passo); return; }
			visto.set(f, ora);
			f(ora);
			if (dopo) dopo(ora);
		});
	};
	// chi conta i fotogrammi non passa dalla copia per il video di sotto: la copierebbe vuota
	const quadro = aRitmo(window.requestAnimationFrame.bind(window));
	const fotogramma = (ora) => {
		const d = ora - prima, dove = foglioMisure ? null : fase === 'volo' ? misure.volo : fase === 'menu' ? misure.menu : null;
		if (dove && prima && d > 0) {
			const ms = Math.min(250, Math.round(d));
			dove.n++; dove.ms += d; dove.peggio = Math.max(dove.peggio, d); dove.blocchi += d > 100 ? 1 : 0; dove.isto[ms] = (dove.isto[ms] || 0) + 1;
		}
		prima = ora;
		quadro(fotogramma);
	};
	quadro(fotogramma);
	document.addEventListener('visibilitychange', () => { prima = 0; salvaMisure(); });   // il tempo passato dietro ad altre app non è un blocco
	setInterval(salvaMisure, 4000);
	/** quanti fotogrammi al secondo ha il centesimo più lento */
	const peggiori = (c) => {
		let visti = 0;
		for (const ms of Object.keys(c.isto).map(Number).sort((a, b) => a - b)) if ((visti += c.isto[ms]) >= c.n * 0.99) return Math.round(1000 / Math.max(1, ms));
		return 0;
	};
	const fotogrammi = (c) => (c.n ? Math.round(1000 * c.n / c.ms) + ' al secondo · nei momenti peggiori ' + peggiori(c) : 'non ancora');
	function righeMisure() {
		const m = misure, a = m.aperture, mb = (n) => (n ? n + ' MB' : 'non lo dice');
		const punti = window.innerWidth + '×' + window.innerHeight + ' a ' + Math.round((vera && vera.get ? vera.get.call(window) : window.devicePixelRatio) * 100) / 100 + 'x';
		return [
			['Telefono', [APPLE ? (IPAD ? 'iPad' : 'iPhone') : /Android/.test(navigator.userAgent) ? 'Android' : 'computer', APPLE && sistema ? 'iOS ' + sistema.replace(/_/g, '.') : '', punti].filter(Boolean).join(' · ')],
			['Volo misurato', Math.floor(m.volo.ms / 60000) + ' min ' + Math.floor(m.volo.ms / 1000) % 60 + ' s'],
			['Apertura fino al menu', a.length ? 'ultima ' + a[a.length - 1] + ' s · la più lunga ' + Math.max(...a) + ' s' : 'non ancora'],
			['In volo', fotogrammi(m.volo)],
			['Nitidezza del disegno', m.scala ? 'adesso ' + Math.round(100 * m.scala) + '% · la più bassa ' + Math.round(100 * m.scalaMin) + '%' : 'non ancora'],
			['Blocchi in volo', m.volo.n ? 'il più lungo ' + Math.round(m.volo.peggio) + ' ms · ' + m.volo.blocchi + ' oltre un decimo di secondo' : 'non ancora'],
			['Nel menu', fotogrammi(m.menu)],
			['Memoria del gioco', 'al massimo ' + mb(m.wasm) + (m.js ? ' · pagina ' + mb(m.js) : '')],
			['Aperture', m.volte + ' · chiuso dal telefono: ' + m.cadute],
			['Versione', config.versione + ' · dal ' + new Date(m.da).toLocaleString('it-IT', { day: 'numeric', month: 'numeric', hour: '2-digit', minute: '2-digit' })],
		];
	}
	function mostraMisure() {
		if (foglioMisure) return;
		salvaMisure();
		const fai = (tipo, testo, dentro) => { const x = document.createElement(tipo); if (testo) x.textContent = testo; if (dentro) dentro.appendChild(x); return x; };
		foglioMisure = fai('div', '', document.body);
		foglioMisure.id = 'misure';
		fai('h1', 'Misure su questo telefono', foglioMisure);
		const elenco = fai('dl', '', foglioMisure);
		const riempi = () => { elenco.textContent = ''; for (const [nome, valore] of righeMisure()) { fai('dt', nome, elenco); fai('dd', valore, elenco); } };
		riempi();
		fai('p', 'Gioca 15 minuti, poi fai una foto a questa schermata.', foglioMisure);
		const tasti = fai('div', '', foglioMisure);
		fai('button', 'Azzera e ricomincia', tasti).onclick = () => { misure = vuote(); salvaMisure(); riempi(); };
		fai('button', 'Chiudi', tasti).onclick = () => { foglioMisure.remove(); foglioMisure = null; prima = 0; tela.focus(); };
	}

	// ---------------------------------------------------------------- il video di presentazione, mentre il gioco si scarica
	// Non fa aspettare nessuno: appena il gioco è pronto lascia il posto. Parte muto, perché i telefoni non fanno suonare una pagina prima
	// di un tocco; se il telefono risparmia batteria o dati resta la prima immagine, e va bene lo stesso. Resta l'immagine anche con la rete
	// lenta: i 6 MB del video scenderebbero insieme al gioco e lo farebbero aspettare di più (Davide, 23/12: «c'è pochissima banda»)
	const video = elemento('presentazione'), tastoAudio = elemento('audio'), inPiedi = matchMedia('(orientation: portrait)');
	let coiVideo = false, soloH264 = false;
	// la copia HEVC, se il browser la sa aprire (iPhone, iPad, Mac): stessa immagine, meno byte. Se poi non parte si passa all'altra
	const quale = (v) => v.leggero && !soloH264 && video.canPlayType('video/mp4; codecs="hvc1.1.6.L93.B0, mp4a.40.2"') ? v.leggero : v.video;
	const solito = () => {
		if (!coiVideo || soloH264 || !video.getAttribute('src')) return;
		soloH264 = true;
		video.src = config.presentazione[inPiedi.matches ? 'verticale' : 'orizzontale'].video;
		video.play().catch(() => {});
	};
	video.addEventListener('error', solito);
	video.addEventListener('loadedmetadata', () => { if (!video.videoWidth) solito(); });      // suono senza immagine: non è partito
	function mettiVideo() {
		const v = config.presentazione && config.presentazione[inPiedi.matches ? 'verticale' : 'orizzontale'];
		if (!v || attesa.classList.contains('guasto')) return;
		const da = video.currentTime || 0;
		coiVideo = true;
		attesa.classList.add('video');
		video.hidden = false;
		video.style.backgroundImage = 'url("' + v.foto + '")';     // non «poster»: resta anche sotto un video che non parte
		if (matchMedia('(prefers-reduced-motion: reduce)').matches || (navigator.connection && navigator.connection.saveData)) return;
		reteRegge().then((regge) => {
			// intanto il gioco può essere già pronto, o il telefono girato dall'altra parte
			if (!regge || !coiVideo || v !== config.presentazione[inPiedi.matches ? 'verticale' : 'orizzontale']) return;
			video.src = quale(v);
			if (da) video.addEventListener('loadedmetadata', () => { video.currentTime = Math.min(da, video.duration || da); }, { once: true });   // girato il telefono si continua da lì
			video.play().then(() => { tastoAudio.hidden = false; }, () => { /* risparmio energetico: parte al primo tocco */ });
		});
	}
	/** lo toglie e gli fa mollare la memoria: da qui in poi serve tutta al gioco */
	function togliVideo() {
		if (!coiVideo) return;
		coiVideo = false;
		inPiedi.removeEventListener('change', mettiVideo);
		attesa.classList.remove('video');
		video.pause();
		video.removeAttribute('src');
		video.load();
		video.remove();
		tastoAudio.hidden = true;
	}
	// I browser non fanno suonare niente prima di un gesto (Davide, 23/12: «non c'è musica»): il primo tocco, clic o tasto in un punto
	// qualunque accende l'audio del video, e finché è muto lo dice un invito grande in mezzo
	const GESTI = ['touchend', 'pointerup', 'click', 'keydown'], dito = matchMedia('(pointer: coarse)').matches;
	let silenzio = false;                       // l'ha spento col tasto chi gioca: un tocco non lo riaccende
	const dilloAudio = () => {
		const invita = video.muted && !silenzio;
		tastoAudio.textContent = t(invita ? (dito ? 'tocca' : 'clicca') : video.muted ? 'suona' : 'zitto');
		tastoAudio.classList.toggle('invita', invita);
	};
	const accendiVideo = () => {
		video.muted = false;
		video.volume = 1;
		// se il browser non conta quel gesto, il video continua muto e l'invito resta. Solo quel rifiuto: un play() interrotto non è un no
		video.play().then(() => { tastoAudio.hidden = false; }, (e) => { if (e && e.name === 'NotAllowedError') { video.muted = true; dilloAudio(); video.play().catch(() => {}); } });
		dilloAudio();
	};
	for (const gesto of GESTI) window.addEventListener(gesto, (e) => {
		if (coiVideo && video.src && video.muted && !silenzio && e.target !== tastoAudio && navigator.userActivation?.isActive !== false) accendiVideo();
	}, { capture: true, passive: true });
	tastoAudio.onclick = (e) => {
		e.stopPropagation();
		silenzio = !video.muted;
		if (silenzio) video.muted = true; else accendiVideo();
		dilloAudio();
	};
	// chi scarica piano non resta nel silenzio dopo il primo giro (con l'attributo «loop» il WebKit di prova ci metteva secondi a smontarlo)
	video.addEventListener('ended', () => { if (coiVideo) { video.currentTime = 0; video.play().catch(() => {}); } });
	attesa.addEventListener('click', () => { if (coiVideo && video.src && video.paused && !video.ended) video.play().then(() => { tastoAudio.hidden = false; }, () => {}); });
	inPiedi.addEventListener('change', mettiVideo);
	dilloAudio();

	// ---------------------------------------------------------------- schermate di avviso
	function guasto(testo, tasto, fai) {
		togliVideo();
		if (!attesa.isConnected) document.body.appendChild(attesa);
		attesa.classList.remove('via');
		attesa.classList.add('guasto');
		nota.textContent = testo;
		riprova.hidden = !tasto;
		riprova.textContent = tasto || '';
		riprova.onclick = fai || null;
	}
	const ricarica = () => location.reload();
	const entra = () => location.assign('/?torna=' + encodeURIComponent(location.pathname));

	for (const gesto of ['contextmenu', 'gesturestart', 'dblclick']) document.addEventListener(gesto, (e) => e.preventDefault());
	// Le schede Apple prendono i valori «flat» degli shader dal primo vertice, WebGL li vuole dall'ultimo: Safari allora riscrive gli indici di
	// ogni disegno, che costa, e su iOS 18 fino al 18.4 gli iPhone con A12-A14 ci perdevano la grafica (WebKit 286297). Nei nostri shader quei
	// valori sono uguali su tutto il triangolo, quindi l'immagine non cambia
	const contestoVero = tela.getContext;
	tela.getContext = function (...a) {
		const gl = contestoVero.apply(this, a);
		const v = gl && a[0] === 'webgl2' ? gl.getExtension('WEBGL_provoking_vertex') : null;
		if (v) v.provokingVertexWEBGL(v.FIRST_VERTEX_CONVENTION_WEBGL);
		return gl;
	};
	// iOS toglie la grafica alle pagine che pesano troppo o restano a lungo dietro: si spiega e si riparte con un tocco
	tela.addEventListener('webglcontextlost', (e) => {
		e.preventDefault();
		e.stopImmediatePropagation();
		if (uscita) return;                                   // l'ha lasciata la pagina, andandosene
		guasto(t('grafica') + '\n' + riga(punto()), t('riprova'), ricarica);
	}, true);

	// ---------------------------------------------------------------- audio: iPhone lo tiene spento finché non si tocca
	// «playback» = si sente anche con il tasto del silenzioso, come nelle app di giochi e video
	try { if (navigator.audioSession) navigator.audioSession.type = 'playback'; } catch (e) { /* Safari vecchio */ }
	const contesti = [];
	const Vero = window.AudioContext || window.webkitAudioContext;
	if (Vero) {
		window.AudioContext = class extends Vero {
			constructor(...a) { super(...a); contesti.push(this); this.addEventListener('statechange', () => dillaMusica()); }
			// Safari rifiuta se l'uscita audio non parte (telefonata, nessun altoparlante) e Godot non guarda la risposta: si riprova al tocco dopo
			resume() { return super.resume().catch((e) => console.warn('audio non ancora acceso: ' + e.message)); }
		};
	}
	// dopo una telefonata o il blocco dello schermo lo stato è «interrupted», non «suspended»
	const riaccendi = () => {
		for (const c of contesti) if (c.state !== 'running' && c.state !== 'closed') c.resume().catch(() => {});
	};
	for (const gesto of ['touchend', 'pointerup', 'mouseup', 'click', 'keydown']) window.addEventListener(gesto, riaccendi, { capture: true, passive: true });   // mouse e tasti: Safari sul Mac
	// finito il video, se il browser tiene ancora spento l'audio del gioco (nessun gesto finora) il menu sarebbe muto: lo si dice
	let invito = null;
	function dillaMusica() {
		const serve = !coiVideo && contesti.some((c) => c.state !== 'running' && c.state !== 'closed') && !document.hidden;
		if (serve && !invito) {
			invito = document.createElement('div');
			invito.id = 'invito';
			invito.setAttribute('role', 'status');
			invito.textContent = t(dito ? 'tocca' : 'clicca');
			document.body.appendChild(invito);
		} else if (!serve && invito) { invito.remove(); invito = null; }
	}
	document.addEventListener('visibilitychange', () => {
		if (document.hidden) for (const c of contesti) { if (c.state === 'running') c.suspend().catch(() => {}); } else riaccendi();
	});
	window.addEventListener('pageshow', riaccendi);

	// ---------------------------------------------------------------- il video della giocata migliore
	// La tela del gioco si ricopia su una più piccola (LARGO sul lato lungo) e si registra quella: sul telefono pesa meno, e il file si manda
	// anche con poca rete. La copia si fa appena il gioco ha disegnato: più tardi WebGL può averla già svuotata. Il suono si prende dagli
	// stessi nodi che vanno all'altoparlante. H.264 a livello 4 (E028): il 3.1 si ferma a 1280x720, meno di un iPad o della finestra di un Mac
	const LARGO = 1280, TIPI_VIDEO = ['video/mp4;codecs=avc1.42E028,mp4a.40.2', 'video/mp4', 'video/webm;codecs=vp9,opus', 'video/webm'];
	const tipoVideo = typeof MediaRecorder === 'function' && HTMLCanvasElement.prototype.captureStream ? TIPI_VIDEO.find((x) => MediaRecorder.isTypeSupported(x)) : undefined;
	const alloSpeaker = new Set();
	let ripresa = null, filmato = null, toccoVisto = null;
	const aOgniVsync = window.requestAnimationFrame.bind(window);      // senza il ritmo fisso: serve a ?misura=1
	if (Vero && tipoVideo) {
		const collega = AudioNode.prototype.connect;
		AudioNode.prototype.connect = function (a, ...r) {
			if (a instanceof AudioDestinationNode) alloSpeaker.add(this);
			return collega.call(this, a, ...r);
		};
	}
	// il gioco passa di qui: al ritmo voluto, e dopo ogni suo giro la copia per il video
	window.requestAnimationFrame = aRitmo(aOgniVsync, (ora) => { if (ripresa) ripresa.copia(ora); if (toccoVisto) toccoVisto(); });
	const giraVideo = () => {
		const giu = Math.min(1, LARGO / Math.max(tela.width, tela.height)), pari = (n) => Math.round(n * giu / 2) * 2;      // H.264 vuole misure pari
		const piccola = document.createElement('canvas');
		piccola.width = pari(tela.width);
		piccola.height = pari(tela.height);
		const penna = piccola.getContext('2d', { alpha: false }), flusso = piccola.captureStream(30), pezzi = [];
		const accesi = [...alloSpeaker].filter((n) => n.context.state === 'running'), contesto = accesi.length ? accesi[0].context : null;
		const nodi = accesi.filter((n) => n.context === contesto);
		const presa = nodi.length ? contesto.createMediaStreamDestination() : null;
		for (const n of nodi) n.connect(presa);
		if (presa) flusso.addTrack(presa.stream.getAudioTracks()[0]);
		const nastro = new MediaRecorder(flusso, { mimeType: tipoVideo, videoBitsPerSecond: 6e6, audioBitsPerSecond: 128e3 });
		const io = {
			ultima: 0,
			copia(ora) {                                  // trenta al secondo bastano; se non riesce il gioco non deve accorgersene
				if (ora - this.ultima < 28) return;
				this.ultima = ora;
				try { penna.drawImage(tela, 0, 0, piccola.width, piccola.height); } catch (e) { this.buttata = true; }
			},
			ferma() { if (nastro.state !== 'inactive') nastro.stop(); },
			buttata: false,
		};
		nastro.ondataavailable = (e) => { if (e.data.size) pezzi.push(e.data); };
		nastro.onerror = () => { io.buttata = true; };
		nastro.onstop = () => {
			for (const n of nodi) n.disconnect(presa);
			for (const x of flusso.getTracks()) x.stop();
			if (!io.buttata && pezzi.length) filmato = new Blob(pezzi, { type: tipoVideo.split(';')[0] });
		};
		nastro.start(1000);
		return io;
	};
	/** un file al telefono: col tocco il foglio di condivisione, dove c'è «Salva»; se non c'è o non si apre, scaricato */
	const consegna = (file) => {
		const scarica = () => {
			const a = document.createElement('a');
			a.href = URL.createObjectURL(file);
			a.download = file.name;
			a.click();
			setTimeout(() => URL.revokeObjectURL(a.href), 30000);      // subito interromperebbe lo scarico
		};
		if (TOCCO && navigator.canShare && navigator.canShare({ files: [file] })) navigator.share({ files: [file] }).catch((e) => { if (e.name !== 'AbortError') scarica(); });
		else scarica();
	};

	// ---------------------------------------------------------------- ciò che il gioco può chiedere alla pagina (window.auroraPagina)
	const righello = document.createElement('div');
	righello.id = 'margini';
	document.body.appendChild(righello);
	window.auroraPagina = {
		inHome: IN_HOME,
		apple: APPLE,
		tocco: TOCCO,
		/** la schermata delle misure: chi la può aprire, e aprirla */
		misureVisibili: () => { try { return !!localStorage.getItem(PERMESSE); } catch (e) { return false; } },
		permettiMisure: () => permetti(true),
		misure: () => mostraMisure(),
		scala: scalaDisegno,
		densita: () => window.devicePixelRatio || 1,
		/** spazio di tacca, angoli e barra Home, in punti CSS */
		margini() {
			const s = getComputedStyle(righello), n = (v) => parseFloat(v) || 0;
			return { sinistra: n(s.paddingLeft), alto: n(s.paddingTop), destra: n(s.paddingRight), basso: n(s.paddingBottom) };
		},
		puoSchermoIntero: () => Boolean(document.documentElement.requestFullscreen || document.documentElement.webkitRequestFullscreen),
		/** va chiamata dentro un tocco o un clic */
		schermoIntero() {
			const d = document.documentElement, dentro = document.fullscreenElement || document.webkitFullscreenElement;
			const fai = dentro ? (document.exitFullscreen || document.webkitExitFullscreen).bind(document) : (d.requestFullscreen || d.webkitRequestFullscreen || (() => {})).bind(d);
			Promise.resolve(fai()).catch(() => {});
		},
		/** torna al Portale; dentro il riquadro di Tornil si porta via la pagina intera, se no il sito si aprirebbe dentro sé stesso */
		esci() { chiudi(); (window.top || window).location.assign('/dashboard#/app'); },
		/** una foto del modo foto, JPEG in base64 */
		foto(dati, nome) { consegna(new File([Uint8Array.from(atob(dati), (c) => c.charCodeAt(0))], nome, { type: 'image/jpeg' })); },
		/** comincia e finisce il video di ciò che si vede. Se il browser non sa farlo il gioco va avanti lo stesso, senza video */
		gira(si) {
			if (ripresa) ripresa.ferma();
			ripresa = null;
			if (!si || !tipoVideo) return;
			filmato = null;
			try { ripresa = giraVideo(); } catch (e) { console.warn('niente video: ' + e.message); }
		},
		haVideo: () => filmato !== null,
		condividiVideo(nome) { if (filmato) consegna(new File([filmato], nome + (filmato.type === 'video/mp4' ? '.mp4' : '.webm'), { type: filmato.type })); },
		buttaVideo() {
			if (ripresa) { ripresa.buttata = true; ripresa.ferma(); }
			ripresa = filmato = null;
		},
		/** un telefono (non un tablet né un computer): il gioco gli fa arrivare le immagini ridotte dei mezzi degli altri */
		telefono: () => /iPhone|iPod/.test(navigator.userAgent) || (/Android/.test(navigator.userAgent) && /Mobile/.test(navigator.userAgent)),
		/** fotogrammi al secondo fissi, solo sull'iPhone (0 = tutti). Restituisce il ritmo messo */
		ritmo(fps) {
			const si = fps > 0 && /iPhone|iPod/.test(navigator.userAgent);
			minimo = si ? 1000 / fps - 6 : 0;       // 6 ms di agio: a 60 e a 120 Hz ne passa uno ogni 33, e se iOS è già a 30 passano tutti
			return si ? fps : 0;
		},
		/** i pacchetti che il gioco può chiedere mentre va: {nome: {scaricare, disco}} in byte, come testo */
		pacchetti: () => JSON.stringify(Object.fromEntries(Object.entries(config.pacchetti || {}).map(
			([nome, f]) => [nome, { scaricare: f.pezzi.reduce((a, p) => a + p.byte, 0), disco: f.byte }]))),
		chiediPacchetto,
		/** da 0 a 1 mentre scende, 2 = pronto da montare, -1 = non riuscito (si può richiedere) */
		statoPacchetto(nome) {
			const s = statoPacchetti[nome];
			if (s !== undefined && s !== 0) return s;
			const f = config.pacchetti && config.pacchetti[nome];
			if (!f) return -1;
			return Math.min(0.99, f.pezzi.reduce((a, p) => a + (scesi[p.nome] || 0), 0) / f.pezzi.reduce((a, p) => a + p.byte, 0));
		},
		/** byte che devono ancora passare dalla rete: ciò che è già sul dispositivo non conta */
		daScaricare: (nome) => ((config.pacchetti && config.pacchetti[nome] || { pezzi: [] }).pezzi).reduce((a, p) => a + (tenuti.has(p.nome) ? 0 : p.byte), 0),
		viaPacchetto: (nome) => '/tmp/pacchetti/' + nome + '.pck',
		anticipaPacchetti: (nomi) => { anticipa(nomi.split(',')); },
		/** il menu si sta preparando dietro al video: a che punto è, da 0 a 1 */
		preparo(parte) { preparato = parte; avanza(); },
		/** libera la memoria di un pacchetto già caricato; richiederlo lo rimette allo stesso posto, dal disco del browser */
		lasciaPacchetto(nome) {
			if (statoPacchetti[nome] !== 2) return;
			motore.copyToFS(window.auroraPagina.viaPacchetto(nome), null);
			delete statoPacchetti[nome];
		},
	};

	// ---------------------------------------------------------------- scaricare: pezzi piccoli, pochi alla volta, tenuti sul dispositivo
	// Su una rete debole una richiesta può restare appesa per sempre, senza nessun errore: la barra si fermava lì (Davide, 25/12: «si blocca il
	// caricamento»). Ogni richiesta ha una scadenza sul silenzio, non sulla durata: finché arrivano byte si aspetta, quando tacciono si richiede
	const INSIEME = 3;                              // pezzi in anticipo per ogni file
	const STRADE = 4;                               // richieste vere insieme, in tutto: la banda poca non si divide in dieci
	const SILENZIO = config.silenzio || 20000;      // ms senza un byte (le prove lo accorciano)
	const PAZIENZA = 8;                             // giri di fila senza un byte in più prima di dirlo e fermarsi
	const aspetta = (ms) => new Promise((fatto) => setTimeout(fatto, ms));
	// anche il magazzino del browser può non rispondere (Safari, ogni tanto): dopo un po' si fa senza
	const entro = (promessa, ms) => Promise.race([promessa.catch(() => null), aspetta(ms).then(() => null)]);
	const DISPENSA = 'aurora-pacific-3d';
	const dispensa = 'caches' in window ? entro(caches.open(DISPENSA), 4000) : Promise.resolve(null);
	let libere = STRADE;
	const fila = [];
	const prenota = () => (libere > 0 ? (libere--, Promise.resolve()) : new Promise((tocca) => fila.push(tocca)));
	const libera = () => { const tocca = fila.shift(); if (tocca) tocca(); else libere++; };
	/** fra un giro e l'altro: poco, poi sempre di più; se il telefono ritrova la linea si riparte subito */
	const respiro = (giri) => new Promise((fatto) => {
		const vai = () => { clearTimeout(tempo); window.removeEventListener('online', vai); fatto(); };
		const tempo = setTimeout(vai, Math.min(8000, 500 * 2 ** giri));
		window.addEventListener('online', vai);
	});
	const tenuti = new Set();                       // i pezzi già sul dispositivo
	dispensa.then((d) => d && d.keys()).then((k) => {
		for (const r of k || []) tenuti.add(r.url.replace(/^.*\/(?=pezzi\/)/, ''));
		// un pacchetto già sul dispositivo nella copia gzip (preso quando non c'era ancora quella brotli) si tiene: non si riscarica
		for (const f of Object.values(config.pacchetti || {})) {
			if (f.come === 'brotli' && f.gz.every((p) => tenuti.has(p.nome))) { f.come = 'gzip'; f.pezzi = f.gz; }
		}
	}).catch(() => {});
	const prendiVero = window.fetch.bind(window);
	const primi = [...new Map(Object.values(config.file).flatMap((f) => f.pezzi).map((p) => [p.nome, p])).values()];   // due tratti uguali sono un file solo
	const daScaricare = primi.reduce((n, p) => n + p.byte, 0);
	const scesi = {};                               // nome del pezzo → byte arrivati

	// quanto va la rete, contando solo ciò che scende davvero da lì (Safari non lo dice). Si guarda un attimo dopo il primo byte; ciò che è
	// già sul dispositivo, o arriva tutto subito, vale come rete buona
	const LENTA = 1.2e6, MISURA = 1500;             // byte al secondo (circa 10 megabit), millisecondi
	const rete = { byte: 0, da: 0 };
	let reggeRete = null;
	function reteRegge() {
		if (!reggeRete) reggeRete = new Promise((fatto) => {
			const guarda = setInterval(() => {
				const tutto = primi.every((p) => scesi[p.nome] === p.byte);
				const durata = rete.da ? performance.now() - rete.da : 0;
				if (!tutto && durata < MISURA) return;
				clearInterval(guarda);
				fatto(durata < MISURA / 3 || rete.byte * 1000 / durata >= LENTA);
			}, 100);
		});
		return reggeRete;
	}
	const statoPacchetti = {};
	let dallaRete = false;                          // si è fermato perché un pezzo non arrivava, non perché non si apriva
	let motore = null, motoreAcceso = false;

	/** la barra è una sola: lo scarico, poi la preparazione del menu, che racconta il gioco (preparo) */
	const PARTE_SCARICO = 0.7;
	let preparato = 0;
	function avanza() {
		if (!attesa.isConnected) return;
		const f = Math.min(1, primi.reduce((n, p) => n + (scesi[p.nome] || 0), 0) / daScaricare);
		barra.style.transform = 'scaleX(' + (coiVideo ? f * PARTE_SCARICO + preparato * (1 - PARTE_SCARICO) : f) + ')';
		if (attesa.classList.contains('guasto')) return;
		const mega = (n) => Math.round(n / 1e6);
		const passo = f < 0.999 ? t('scarico') + ' · ' + mega(f * daScaricare) + ' / ' + mega(daScaricare) + ' MB' : t('accendo') + (preparato ? ' · ' + Math.floor(preparato * 100) + '%' : '');
		nota.textContent = passo + (APPLE && !IN_HOME && !IPAD && f < 0.999 ? '\n' + t('home') : '');
	}

	class SenzaAccesso extends Error {}
	class Superata extends Error {}                 // quel pezzo sul server non c'è più: questa pagina è di una versione vecchia

	let superata = false;                           // versione nuova uscita a volo aperto: si riapre quando il volo è finito

	/** si riapre da sola con la versione nuova; se è appena successo e non è bastato, è un guasto come gli altri */
	function rinnova() {
		let ultima = 0;
		try { ultima = Number(sessionStorage.getItem(DISPENSA)) || 0; sessionStorage.setItem(DISPENSA, String(Date.now())); } catch (e) { return false; }
		if (Date.now() - ultima < 60000) return false;
		guasto(t('nuova'));
		setTimeout(ricarica, 1500);
		return true;
	}

	/** Godot non si accorge di uno scaricamento fallito a metà e aspetterebbe per sempre: lo si dice da qui */
	function fermato(errore) {
		if (motoreAcceso) return;
		console.error(errore);
		if (BROTLI && !dallaRete) try { localStorage.setItem(SOLO_GZIP, '1'); } catch (e) { /* si riprova così com'è */ }
		if (attesa.classList.contains('guasto')) return;   // vale il primo: quelli che seguono sono la sua eco nel motore
		if (errore instanceof SenzaAccesso) guasto(t('accesso'), t('entra'), entra);
		else if (!(errore instanceof Superata) || !rinnova()) {
			guasto(t('fallito'), t('riprova'), ricarica);
			window.addEventListener('online', ricarica, { once: true });   // tornata la linea si riparte da sé, coi pezzi già presi
		}
	}

	// lo stesso pezzo può servire a due insieme (scendeva in anticipo e il gioco lo chiede): si scarica una volta sola
	const inArrivo = {};
	const pezzo = (p) => inArrivo[p.nome] || (inArrivo[p.nome] = prendiPezzo(p).finally(() => { delete inArrivo[p.nome]; }));

	async function prendiPezzo(p) {
		const d = await dispensa;
		const gia = d && await entro(d.match(p.nome), 4000);
		if (gia) {
			const dati = await entro(gia.arrayBuffer(), 8000);
			if (dati && dati.byteLength === p.byte) { scesi[p.nome] = p.byte; avanza(); return dati; }
			await entro(d.delete(p.nome), 4000);
			tenuti.delete(p.nome);
		}
		for (let giri = 0, meglio = 0; ;) {
			await prenota();
			let n = 0;
			try {
				const dati = await scarica(p, giri > 0, (quanti) => { n = quanti; });
				// se lo spazio sul dispositivo è finito si gioca lo stesso: la prossima volta si riscarica
				if (d) p.tenuto = d.put(p.nome, new Response(dati.slice(0), { headers: { 'Content-Type': 'application/octet-stream' } })).then(() => { tenuti.add(p.nome); }).catch((e) => console.warn('non tenuto sul dispositivo: ' + e.name + ' ' + e.message));
				return dati.buffer;
			} catch (e) {
				// un giro arrivato più avanti di tutti i precedenti non è tempo perso: si ricomincia a contare
				giri = n > meglio ? 1 : giri + 1;
				meglio = Math.max(meglio, n);
				if (e instanceof SenzaAccesso || e instanceof Superata || giri >= PAZIENZA) throw e;
				scesi[p.nome] = 0;
				if (!motoreAcceso) nota.textContent = t('persa');
				console.warn('pezzo ' + p.nome + ', giro ' + giri + ': ' + e.message);
			} finally {
				libera();
			}
			await respiro(giri);
		}
	}

	/** una richiesta sola: si abbandona se per SILENZIO millisecondi non arriva niente, nemmeno la risposta */
	async function scarica(p, daCapo, conta) {
		const ferma = new AbortController();
		let sveglia = 0, taci = null;
		const muto = new Promise((_, no) => { taci = no; });
		muto.catch(() => {});
		const sorveglia = () => {
			clearTimeout(sveglia);
			sveglia = setTimeout(() => {
				if (document.hidden) { sorveglia(); return; }   // pagina dietro le altre: il telefono ferma tutto, non è la linea
				taci(new Error('muto da ' + Math.round(SILENZIO / 1000) + ' s'));
				ferma.abort();
			}, SILENZIO);
		};
		try {
			sorveglia();
			// dopo un giro andato male non ci si fida della copia che il browser può avere tenuto
			const r = await Promise.race([prendiVero(p.nome, { credentials: 'same-origin', signal: ferma.signal, cache: daCapo ? 'reload' : 'default' }), muto]);
			if (r.redirected || (r.ok && (r.headers.get('Content-Type') || '').startsWith('text/html'))) throw new SenzaAccesso();
			if (r.status === 404) throw new Superata('HTTP 404');
			if (!r.ok) throw new Error('HTTP ' + r.status);
			const dati = new Uint8Array(p.byte);
			const lettore = r.body.getReader();
			let n = 0;
			for (;;) {
				sorveglia();
				const { done, value } = await Promise.race([lettore.read(), muto]);
				if (done) break;
				if (n + value.length > p.byte) throw new Error('più lungo del previsto');
				dati.set(value, n);
				n += value.length;
				conta(n);
				scesi[p.nome] = n;
				if (!rete.da) rete.da = performance.now();
				rete.byte += value.length;
				avanza();
			}
			if (n !== p.byte) throw new Error('interrotto a ' + n + ' su ' + p.byte);
			return dati;
		} catch (e) {
			ferma.abort();
			throw e;
		} finally {
			clearTimeout(sveglia);
		}
	}

	/** i pezzi di un file, aperti e in ordine, come un flusso solo (ognuno è compresso per conto suo); intanto si scaricano i successivi */
	function flusso(f) {
		const attesi = [];
		let prossimo = 0;
		const lancia = () => {
			while (prossimo < f.pezzi.length && attesi.length < INSIEME) {
				const p = pezzo(f.pezzi[prossimo++]);
				p.catch(() => {});                  // l'errore lo raccoglie chi aspetta quel pezzo, più sotto
				attesi.push(p);
			}
		};
		return new ReadableStream({
			start: lancia,
			async pull(via) {
				if (!attesi.length) { via.close(); return; }
				const dati = await attesi.shift().catch((e) => { dallaRete = true; fermato(e); throw e; });
				lancia();
				via.enqueue(new Uint8Array(await new Response(new Blob([dati]).stream().pipeThrough(new DecompressionStream(f.come))).arrayBuffer()));
			},
		}, { highWaterMark: 0 });
	}

	const aperto = (f, tipo) => new Response(flusso(f), { headers: { 'Content-Type': tipo } });

	/** un file aperto in un blocco solo della misura giusta: su iPhone il momento più pesante è l'apertura, e ogni copia in più conta doppio */
	async function intero(f) {
		const dati = new Uint8Array(f.byte), lettore = flusso(f).getReader();
		let n = 0;
		for (;;) {
			const { done, value } = await lettore.read();
			if (done) break;
			if (n + value.length > f.byte) throw new Error('più lungo del previsto');
			dati.set(value, n);
			n += value.length;
		}
		if (n !== f.byte) throw new Error('pesa ' + n + ', attesi ' + f.byte);
		return dati.buffer;
	}

	/** un pacchetto in più mentre il gioco va: si scarica, si apre e si mette dove Godot lo può montare */
	function chiediPacchetto(nome) {
		const f = config.pacchetti && config.pacchetti[nome];
		if (!f || statoPacchetti[nome] === 0 || statoPacchetti[nome] === 2) return;
		statoPacchetti[nome] = 0;
		intero(f).then((dati) => {
			motore.copyToFS(window.auroraPagina.viaPacchetto(nome), dati);
			statoPacchetti[nome] = 2;
		}).catch((e) => {
			console.error('pacchetto ' + nome + ': ' + e.message);
			if (e instanceof Superata) { if (fase === 'volo') superata = true; else rinnova(); }   // non sotto le mani di chi vola
			// sessione del sito scaduta a gioco aperto: «riprova» dal gioco non basterebbe mai, serve rientrare
			else if (e instanceof SenzaAccesso) guasto(t('accesso'), t('entra'), entra);
			statoPacchetti[nome] = -1;
		});
	}

	// ---------------------------------------------------------------- in anticipo: mentre si guarda il menu
	/** fa scendere sul dispositivo ciò che servirà, un pezzo alla volta e solo quando nessuno aspetta altro. In memoria non resta niente */
	let coda = [], anticipando = false;
	async function anticipa(nomi) {
		const d = await dispensa;
		if (!d || (navigator.connection && navigator.connection.saveData)) return;      // senza dispensa si scaricherebbe due volte
		coda = nomi.map((n) => config.pacchetti && config.pacchetti[n]).filter(Boolean).flatMap((f) => f.pezzi);
		if (anticipando) return;                                                          // c'è già chi la svuota: prosegue con la nuova
		anticipando = true;
		try {
			while (coda.length) {
				while (document.hidden || Object.values(statoPacchetti).includes(0)) await aspetta(500);
				const p = coda.shift();
				if (!p || await entro(d.match(p.nome), 4000)) continue;
				await pezzo(p);
				await entro(Promise.resolve(p.tenuto), 8000);
				scesi[p.nome] = 0;                                    // chi lo chiederà conta da capo, e lo troverà qui
			}
		} catch (e) {
			coda = [];                                                // è solo un anticipo: chi ne ha bisogno lo richiede e, se serve, protesta
			console.warn('anticipo interrotto: ' + e.message);
		}
		anticipando = false;
	}

	// Godot chiede il motore con fetch(): gli si dà il flusso già ricomposto e aperto, e lo compila mentre arriva
	window.fetch = (che, opzioni) => {
		const nome = typeof che === 'string' ? che.split('?')[0].split('/').pop() : '';
		const f = Object.prototype.hasOwnProperty.call(config.file, nome) ? config.file[nome] : null;
		if (!f) return prendiVero(che, opzioni);
		return Promise.resolve(aperto(f, nome.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream'));
	};

	async function pulisci() {
		const d = await dispensa;
		if (!d) return;
		const vivi = new Set([...Object.values(config.file), ...Object.values(config.pacchetti || {})].flatMap((f) => f.pezzi.map((p) => new URL(p.nome, location.href).href)));
		for (const r of await d.keys()) if (!vivi.has(r.url)) await d.delete(r);
	}

	// ---------------------------------------------------------------- ?misura=1: fotogrammi e memoria a schermo, da fotografare sul telefono vero
	function misura() {
		const riquadro = document.createElement('pre');
		riquadro.style.cssText = 'position:fixed;left:50%;top:env(safe-area-inset-top);transform:translateX(-50%);margin:0;padding:3px 8px;font:11px/1.35 ui-monospace,monospace;color:#fff;background:#000a;pointer-events:none;z-index:9;white-space:pre';
		document.body.appendChild(riquadro);
		const gl = tela.getContext('webgl2');
		const info = gl && gl.getExtension('WEBGL_debug_renderer_info');
		const scheda = gl ? gl.getParameter(info ? info.UNMASKED_RENDERER_WEBGL : gl.RENDERER) : '?';
		let tempi = [], prima = performance.now(), ultima = prima, peggio = 0;
		// dal dito al fotogramma che lo mostra (il vetro dello schermo ne aggiunge un po', uguale per tutti)
		let tocco = 0;
		const attese = [];
		for (const tipo of ['touchstart', 'touchmove']) addEventListener(tipo, (e) => { tocco ||= e.timeStamp; }, { capture: true, passive: true });
		toccoVisto = () => {                 // il gioco ha appena fatto un fotogramma, con dentro i tocchi arrivati fin qui
			const da = tocco;
			tocco = 0;
			if (da && fase === 'volo') aOgniVsync((ora) => { attese.push(ora - da); if (attese.length > 120) attese.shift(); });
		};
		const passo = (ora) => {
			tempi.push(ora - prima);
			prima = ora;
			if (ora - ultima > 1000) {
				tempi.sort((a, b) => a - b);
				const fps = 1000 * tempi.length / (ora - ultima), lento = tempi[Math.floor(tempi.length * 0.95)];
				peggio = Math.max(peggio, tempi[tempi.length - 1]);
				riquadro.textContent = fps.toFixed(0) + ' fps · 95%: ' + lento.toFixed(0) + ' ms · peggiore ' + peggio.toFixed(0) + ' ms · ' + fase + '\n'
					+ tela.width + '×' + tela.height + ' · ' + punto().mega + ' MB · ' + String(scheda).slice(0, 34) + '\n' + config.versione;
				const messe = [...attese].sort((a, b) => a - b), tocchi = messe.length ? Math.round(messe[messe.length >> 1]) : 0;
				if (tocchi) riquadro.textContent += '\ntocco → schermo ' + tocchi + ' ms · 95%: ' + Math.round(messe[Math.floor(messe.length * 0.95)]) + ' ms';
				window.__misura = { fps, lento, peggio, tocchi };
				ultima = ora; tempi = [];
			}
			quadro(passo);
		};
		quadro(passo);
	}

	// ---------------------------------------------------------------- partenza
	const soccorso = elemento('soccorso');          // il «tocca per ricaricare» di riserva: c'è finché questo file non ha preso in mano le cose
	if (soccorso) soccorso.remove();
	// il motore è un file a parte: se non è arrivato intero non c'è niente da accendere, e prima la pagina restava ferma senza dire niente
	if (typeof Engine === 'undefined') {
		guasto(t('fallito'), t('riprova'), () => Promise.all([...document.querySelectorAll('script[src]')].map((x) => prendiVero(x.src, { cache: 'reload' }).catch(() => {}))).then(ricarica));
		return;
	}
	const manca = Engine.getMissingFeatures({ threads: false });
	if (!('DecompressionStream' in window)) manca.push('DecompressionStream');
	if (manca.length) {
		console.error(manca.join('\n'));
		guasto(t('vecchio'));
		return;
	}
	// per le prove: ?scena=volo&missione=op3-m1&seme=7&profilo=mobile diventano gli argomenti di Godot. In un volo libero anche aereo e carico
	const argomenti = ['scena', 'missione', 'seme', 'profilo', 'prepara', 'aereo', 'carico'].filter((k) => /^[a-z0-9_-]{1,40}$/i.test(domanda.get(k) || '')).map((k) => '--' + k + '=' + domanda.get(k));
	motore = new Engine({
		...config.godot,
		canvas: tela,
		onExit: () => window.auroraPagina.esci(),
		onPrint: (...a) => {
			console.log(...a);
			const scena = /^SCENA (\w+)/.exec(a.join(' '));
			if (scena) { segna(scena[1]); scenaMisurata(scena[1]); alzaIlSipario(); if (superata && scena[1] !== 'volo') rinnova(); }
		},
	});
	/** il gioco è pronto lì sotto: la schermata di attesa se ne va in dissolvenza, col video o senza */
	let alzando = false;
	function alzaIlSipario() {
		if (alzando || !attesa.isConnected) return;
		alzando = true;
		// «SCENA» esce prima che il primo fotogramma sia disegnato, e quello si fa aspettare (shader, immagini): sfumando subito si vedrebbe la
		// tela nera. Si lasciano passare alcuni quadri: finché il gioco è fermo a prepararlo non ne passa nessuno
		let quadri = 4;
		const disegnato = () => {
			if (--quadri > 0) { aOgniVsync(disegnato); return; }
			alzando = false;
			if (attesa.classList.contains('guasto')) return;      // intanto è successo qualcosa che va letto
			attesa.classList.add('via');
			setTimeout(() => { if (attesa.classList.contains('via')) { togliVideo(); attesa.remove(); attesa.classList.remove('via'); dillaMusica(); } }, 450);
		};
		aOgniVsync(disegnato);
	}
	// come startGame di Godot, ma il gioco lo si apre qui, in un blocco solo
	const gioco = config.godot.mainPack;
	const parti = () => Promise.all([
		posto.then(() => motore.init(config.godot.executable)),
		intero(config.file[gioco]).then((dati) => motore.preloadFile(dati, gioco)),
	]).then(() => motore.start({ args: ['--main-pack', gioco, ...(argomenti.length ? ['--', ...argomenti] : [])] })).then(() => {
		motoreAcceso = true;
		if (fase === 'scarico') segna('avvio');
		setTimeout(alzaIlSipario, 120000);       // l'attesa copre la preparazione del menu; se il gioco non dice mai «pronto», si guarda che cosa fa
		tela.focus();
		pulisci().catch(() => {});
		// chiede al browser di non buttare salvataggi e pacchetto quando manca spazio
		if (navigator.storage && navigator.storage.persist) navigator.storage.persist().catch(() => {});
		if (domanda.get('misura')) misura();
	}, fermato);
	const caduto = () => {
		console.warn('chiuso da solo: ' + riga(caduta));
		misure.cadute++;
		salvaMisure();
		if (argomenti.length) { comincia(); return; }
		guasto(t('caduto') + '\n' + riga(caduta), t('riprova'), () => {
			attesa.classList.remove('guasto');
			riprova.hidden = true;
			comincia();
		});
	};
	const comincia = () => {
		if (!argomenti.length) mettiVideo();             // con ?scena= si va dritti a ciò che si vuole provare
		avanza();
		parti();
	};
	if (caduta) uscitaApposta(caduta).then((apposta) => (apposta ? comincia() : caduto()));
	else comincia();
}());
