// Per ogni materiale Godot 4.8 (renderer Compatibility) prepara subito quattro programmi della scheda grafica con le opzioni di
// partenza, e poi al momento di disegnare ne prepara un quinto con le opzioni vere. I primi quattro qui non si usano MAI: le opzioni di
// partenza non dicono niente della luce precalcolata, mentre chi disegna sceglie sempre una fra DISABLE_LIGHTMAP, USE_LIGHTMAP e
// USE_LIGHTMAP_CAPTURE (_initialize_version in shader_gles3.cpp, _render_list_template in rasterizer_scene_gles3.cpp).
// Erano 104 programmi su 186, due terzi di tutto il testo da compilare: qui diventano programmi vuoti, pronti in un attimo.
// Va caricato prima del motore. prova-web.mjs controlla che nessun programma vuoto venga mai usato per disegnare.
// Se si cambia versione di Godot: rileggere quelle due funzioni.
(function () {
	'use strict';
	const VUOTO = '#version 300 es\nprecision highp float;\nvoid main() {}\n';
	const DI_PARTENZA = ['DISABLE_REFLECTION_PROBE', 'USE_RADIANCE_MAP', 'BASE_PASS', 'APPLY_TONEMAPPING'];
	const DI_CHI_DISEGNA = ['DISABLE_LIGHTMAP', 'USE_LIGHTMAP', 'USE_LIGHTMAP_CAPTURE'];
	const tipo = window.WebGL2RenderingContext && WebGL2RenderingContext.prototype;
	if (!tipo) return;
	const scrivi = tipo.shaderSource;
	tipo.shaderSource = function (pezzo, testo) {
		const testa = testo.slice(0, 4000);      // le opzioni stanno in cima, il resto sono più di centomila caratteri
		const ha = (opzione) => testa.includes('#define ' + opzione + '\n');
		return scrivi.call(this, pezzo, DI_PARTENZA.every(ha) && !DI_CHI_DISEGNA.some(ha) ? VUOTO : testo);
	};
})();

// Il resto dei programmi lo si prepara in anticipo. Godot li chiede uno alla volta e ogni volta si ferma ad aspettarli; ma il browser sa
// farne tanti insieme, e mentre scarica e accende il motore non ha altro da fare. Perciò la pagina si ricorda i testi che il gioco ha
// chiesto le altre volte (stanno su questo dispositivo, in IndexedDB) e all'apertura li fa compilare subito, nella tela vera. Quando Godot
// chiede un programma con lo stesso testo, parola per parola, riceve quello già pronto; un testo mai visto fa la strada di sempre.
// Alla prima visita i testi arrivano col gioco: li raccoglie registra-programmi.mjs, aprendo la pagina prima di pubblicarla. Sono due elenchi,
// uno per Safari (su iPhone lo sono tutti i browser) e uno per gli altri: Godot non scrive agli uni e agli altri gli stessi testi (22/12: 0 su 197).
// Misura del 22/12 su Safari 27.2: menu da 19,5 a 5,8 secondi, briefing da 27 a 13 dopo il tocco su «Vola». Con ?anticipo=0 si spegne.
// Qualunque cosa vada storta (memoria piena, browser vecchio) si torna alla strada di sempre: qui dentro non si ferma mai il gioco.
(function () {
	'use strict';
	const tipo = window.WebGL2RenderingContext && WebGL2RenderingContext.prototype;
	if (!tipo || !window.indexedDB || !window.CompressionStream) return;
	if (/[?&]anticipo=0\b/.test(location.search)) return;
	const CASA = 'aurora-pacific-3d-programmi', QUANTI = 320, INSIEME = 8, ASSENZE = 4;   // assenze: aperture senza usarlo, poi lo si dimentica
	const COMPILATO = 0x8b81, UNITO = 0x8b82, FINITO = 0x91b1, VERTICI = 0x8b31, PUNTI = 0x8b30;
	const vere = {};
	for (const n of ['createProgram', 'createShader', 'shaderSource', 'compileShader', 'getShaderParameter', 'attachShader', 'transformFeedbackVaryings', 'linkProgram',
		'getProgramParameter', 'deleteShader']) vere[n] = tipo[n];
	const conto = window.auroraProgrammi = { noti: 0, avviati: 0, usati: 0, nuovi: 0, falliti: 0, righe: [], guasto: '' };
	Object.defineProperty(conto, 'esporta', { value: async () => [...new Uint8Array(await chiudi())] });   // per registra-programmi.mjs

	// ---------------------------------------------------------------- i testi: quasi tutte le righe si ripetono da un programma all'altro
	const righe = [], posto = new Map();            // ogni riga diversa una volta sola
	const smonta = (testo) => {                     // un testo = tratti di righe consecutive del registro: [prima, quante, prima, quante…]
		const tratti = [];
		for (const r of testo.split('\n')) {
			let i = posto.get(r);
			if (i === undefined) {
				i = righe.push(r) - 1;
				posto.set(r, i);
				if (conto.noti && conto.righe.length < 12) conto.righe.push(r.slice(0, 120));   // se un elenco non va bene per questo browser, qui si legge perché
			}
			const u = tratti.length;
			if (u && tratti[u - 2] + tratti[u - 1] === i) tratti[u - 1]++; else tratti.push(i, 1);
		}
		return tratti;
	};
	const monta = (tratti) => {
		const pezzi = [];
		for (let i = 0; i < tratti.length; i += 2) for (let k = 0; k < tratti[i + 1]; k++) pezzi.push(righe[tratti[i] + k]);
		return pezzi.join('\n');
	};
	const impronta = (t) => {                       // due numeri da 32 cifre binarie: per scambiare due testi ce ne vorrebbero miliardi
		let a = 0xdeadbeef ^ t.length, b = 0x41c6ce57 ^ t.length;
		for (let i = 0; i < t.length; i++) { const c = t.charCodeAt(i); a = Math.imul(a ^ c, 2654435761); b = Math.imul(b ^ c, 1597334677); }
		return (a >>> 0).toString(36) + '.' + (b >>> 0).toString(36);
	};

	// ---------------------------------------------------------------- il registro su questo dispositivo
	const noti = new Map();                         // chiave -> { v, p, giro, modo, assenze }: testi dei vertici e dei punti, uscite del giro
	const apri = () => new Promise((si, no) => {
		const r = indexedDB.open(CASA, 1);
		r.onupgradeneeded = () => r.result.createObjectStore('registro');
		r.onsuccess = () => si(r.result);
		r.onerror = () => no(r.error);
	});
	const passa = (dati, come) => new Response(new Blob([dati]).stream().pipeThrough(come));
	const apriTesti = async (dati) => JSON.parse(await passa(dati, new DecompressionStream('gzip')).text());
	async function leggi() {
		const base = await apri();
		const r = await new Promise((si, no) => { const q = base.transaction('registro').objectStore('registro').get('testi'); q.onsuccess = () => si(q.result); q.onerror = () => no(q.error); });
		base.close();
		return r ? apriTesti(r) : null;
	}
	// quelli arrivati col gioco: si leggono una volta per versione, poi vale ciò che questo dispositivo ha chiesto davvero
	const configurazione = document.getElementById('configurazione');
	const elenco = ((configurazione && JSON.parse(configurazione.textContent).programmi) || {})[/^Apple/.test(navigator.vendor) ? 'webkit' : 'chromium'] || '';
	async function scarica() {
		const r = await fetch(elenco);
		return r.ok ? apriTesti(await r.arrayBuffer()) : null;
	}
	let modi = null, daScrivere = 0;
	const chiudi = async () => {
		const usati = [...noti].filter(([, x]) => x.assenze === 0), estranei = conto.avviati && !conto.usati;   // un elenco che non è per questo browser
		const altri = estranei ? [] : [...noti].filter(([, x]) => x.assenze > 0 && x.assenze < ASSENZE);
		return passa(JSON.stringify({ righe, modi, elenco, programmi: [...usati, ...altri].slice(0, QUANTI) }), new CompressionStream('gzip')).arrayBuffer();
	};
	async function scrivi() {
		const d = await chiudi();
		const base = await apri();
		await new Promise((si, no) => { const t = base.transaction('registro', 'readwrite'); t.objectStore('registro').put(d, 'testi'); t.oncomplete = si; t.onerror = () => no(t.error); });
		base.close();
		conto.scritti = Math.min(QUANTI, noti.size);
		conto.peso = d.byteLength;
	}
	const scriviPoi = () => {                       // a cose ferme: quando per un po' non ne è nato nessuno
		clearTimeout(daScrivere);
		daScrivere = setTimeout(() => scrivi().catch((e) => { conto.guasto = String(e); }), 3000);
	};

	// ---------------------------------------------------------------- in anticipo
	const pronti = new Map(), mezzi = new Set();     // chiave -> programma già avviato; impronte dei testi che stanno in un programma avviato
	function avvia(gl, elenco) {
		const insieme = gl.getExtension('KHR_parallel_shader_compile');
		const inCorso = [];
		const passo = () => {
			for (let i = inCorso.length - 1; i >= 0; i--) if (!insieme || vere.getProgramParameter.call(gl, inCorso[i], FINITO)) inCorso.splice(i, 1);
			while (inCorso.length < INSIEME && elenco.length && !gl.isContextLost()) {
				const [chiave, x] = elenco.shift();
				if (x.assenze === 0) continue;       // Godot è arrivato prima
				const p = vere.createProgram.call(gl);
				for (const [genere, tratti] of [[VERTICI, x.v], [PUNTI, x.p]]) {
					const o = vere.createShader.call(gl, genere);
					vere.shaderSource.call(gl, o, monta(tratti));
					vere.compileShader.call(gl, o);
					vere.attachShader.call(gl, p, o);
					vere.deleteShader.call(gl, o);   // se ne va col programma
				}
				if (x.giro) vere.transformFeedbackVaryings.call(gl, p, x.giro, x.modo);
				vere.linkProgram.call(gl, p);
				pronti.set(chiave, p);
				for (const m of chiave.split('|', 2)) mezzi.add(m);
				inCorso.push(p);
				conto.avviati++;
			}
			if (elenco.length) setTimeout(passo, insieme ? 8 : 40);
		};
		passo();
	}

	let tela = null;
	const contesto = HTMLCanvasElement.prototype.getContext;
	HTMLCanvasElement.prototype.getContext = function (nome, come) {
		const gl = contesto.call(this, nome, come);
		if (gl && nome === 'webgl2' && this.id === 'canvas' && come && !modi) modi = { ...come };
		return gl;
	};
	// se l'ultima volta il telefono ha chiuso il gioco da solo (lo dice il diario di pagina.js) si riparte leggeri: niente in anticipo
	let caduta = false;
	try { const d = JSON.parse(localStorage.getItem('aurora-pacific-3d-diario')); caduta = !!d && !d.dietro; } catch (e) { /* senza memoria non si sa */ }
	const innesta = (r) => {
		// il motore può aver già cominciato a chiedere: le sue righe restano dove sono, quelle del registro si aggiungono
		const dove = r.righe.map((t) => { let i = posto.get(t); if (i === undefined) { i = righe.push(t) - 1; posto.set(t, i); } return i; });
		const sposta = (tratti) => {
			const t = [];
			for (let i = 0; i < tratti.length; i += 2) for (let k = 0; k < tratti[i + 1]; k++) {
				const n = dove[tratti[i] + k], u = t.length;
				if (u && t[u - 2] + t[u - 1] === n) t[u - 1]++; else t.push(n, 1);
			}
			return t;
		};
		for (const [chiave, x] of r.programmi) if (!noti.has(chiave)) noti.set(chiave, { ...x, v: sposta(x.v), p: sposta(x.p), assenze: x.assenze + 1 });
		return r.modi;
	};
	leggi().catch(() => null).then(async (mio) => {
		const suo = elenco && (!mio || mio.elenco !== elenco) ? await scarica().catch(() => null) : null;
		if (suo) for (const [, x] of suo.programmi) x.assenze = 0;
		const come = [mio, suo].map((r) => r && innesta(r)).find(Boolean);
		conto.noti = noti.size;
		if (caduta) { conto.guasto = 'l’ultima volta il gioco si è chiuso da solo: niente in anticipo'; return; }
		tela = document.getElementById('canvas');
		// la tela si apre con le stesse opzioni che userà Godot: chi arriva dopo riceve la stessa, quelle della prima volta valgono per sempre
		const gl = tela && come && contesto.call(tela, 'webgl2', modi || come);
		if (gl) avvia(gl, [...noti].filter(([, x]) => x.assenze > 0));
	}).catch((e) => { conto.guasto = String(e); });

	// ---------------------------------------------------------------- quando li chiede Godot
	const chi = new WeakMap();                      // pezzo -> { testo, m: impronta, genere, tardi: non ancora dato alla scheda grafica }
	const parti = new WeakMap();                    // programma -> { pezzi, giro, modo }
	const diCuiParla = (p) => (p && p.gemello) || p;
	tipo.createShader = function (genere) {
		const o = vere.createShader.call(this, genere);
		if (o) chi.set(o, { genere, testo: '', m: '', tardi: false });
		return o;
	};
	tipo.shaderSource = function (o, testo) {
		const x = chi.get(o);
		if (!x) return vere.shaderSource.call(this, o, testo);
		x.testo = testo;
		x.m = impronta(testo);
		x.tardi = mezzi.has(x.m);                    // forse il programma intero è già pronto: lo si sa quando i pezzi si uniscono
		if (!x.tardi) vere.shaderSource.call(this, o, testo);
	};
	tipo.compileShader = function (o) {
		if (!(chi.get(o) || {}).tardi) vere.compileShader.call(this, o);
	};
	tipo.getShaderParameter = function (o, che) {
		return che === COMPILATO && (chi.get(o) || {}).tardi ? true : vere.getShaderParameter.call(this, o, che);
	};
	tipo.attachShader = function (p, o) {
		const x = parti.get(p) || { pezzi: [], giro: null, modo: 0 };
		x.pezzi.push(o);
		parti.set(p, x);
		return vere.attachShader.call(this, p, o);
	};
	tipo.transformFeedbackVaryings = function (p, nomi, modo) {
		const x = parti.get(p) || { pezzi: [], giro: null, modo: 0 };
		x.giro = [...nomi];
		x.modo = modo;
		parti.set(p, x);
		return vere.transformFeedbackVaryings.call(this, p, nomi, modo);
	};
	tipo.linkProgram = function (p) {
		const x = parti.get(p), pezzi = x ? x.pezzi.map((o) => chi.get(o)) : [];
		const v = pezzi.find((y) => y && y.genere === VERTICI), f = pezzi.find((y) => y && y.genere === PUNTI);
		if (!v || !f || v.testo.length + f.testo.length < 400) return vere.linkProgram.call(this, p);   // i programmi vuoti qui sopra non contano
		const chiave = v.m + '|' + f.m + '|' + (x.giro ? x.giro.join() + x.modo : '');
		let gemello = pronti.get(chiave);
		parti.delete(p);
		pronti.delete(chiave);
		if (gemello && !vere.getProgramParameter.call(this, gemello, UNITO)) { conto.falliti++; gemello = null; }   // Godot lo chiederebbe subito dopo
		if (gemello) {
			p.gemello = gemello;
			conto.usati++;
		} else {
			for (const o of x.pezzi) {
				const y = chi.get(o);
				if (y && y.tardi) { y.tardi = false; vere.shaderSource.call(this, o, y.testo); vere.compileShader.call(this, o); }
			}
			vere.linkProgram.call(this, p);
			conto.nuovi++;
		}
		const gia = noti.get(chiave);
		if (gia && gia.assenze === 0) return;
		noti.set(chiave, gia ? { ...gia, assenze: 0 } : { v: smonta(v.testo), p: smonta(f.testo), giro: x.giro, modo: x.modo, assenze: 0 });
		scriviPoi();
	};
	for (const n of ['useProgram', 'getProgramParameter', 'getProgramInfoLog', 'getUniformLocation', 'getUniformBlockIndex', 'uniformBlockBinding', 'getActiveUniform', 'getActiveAttrib',
		'getActiveUniformBlockName', 'getActiveUniformBlockParameter', 'getAttribLocation', 'getUniform', 'getUniformIndices', 'getActiveUniforms', 'getFragDataLocation', 'validateProgram']) {
		const vera = tipo[n];
		tipo[n] = function (p, ...altro) { return vera.call(this, diCuiParla(p), ...altro); };
	}
	const butta = tipo.deleteProgram;
	tipo.deleteProgram = function (p) {
		if (p && p.gemello) butta.call(this, p.gemello);
		return butta.call(this, p);
	};
})();
