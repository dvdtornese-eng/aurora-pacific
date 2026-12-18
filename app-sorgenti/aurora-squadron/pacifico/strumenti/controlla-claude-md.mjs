// Controllo di build: i file di istruzioni restano corti (18/12, Davide: «stai espandendo troppo»).
// Ogni CLAUDE.md del repo (radice e pacifico/), ogni agente di .claude/agents/ e .claude/REGOLE-AGENTI.md pesano al massimo
// 4096 byte (byte, non caratteri: le lettere accentate ne valgono 2). Chi supera il tetto ferma la build: i dettagli si spostano in
// un documento (DECISIONI-DAVIDE.md, ARCHITETTURA.md, REGOLE-GRAFICA.md…) lasciando nel file solo un puntatore. Il tetto non si alza.
// Uso: node strumenti/controlla-claude-md.mjs        (prima prova se stesso, poi misura i file veri)
import fs from 'node:fs';
import path from 'node:path';
import { PAC, REPO } from './comune.mjs';

export const TETTO = 4096;

// Dà l'elenco dei file troppo grandi: [{ nome, byte }]. `file` = [{ nome, byte }].
export function troppoGrandi(file, tetto = TETTO) { return file.filter(f => f.byte > tetto); }

function elenco() {
  const nomi = [path.join(REPO, 'CLAUDE.md'), path.join(PAC, 'CLAUDE.md'), path.join(REPO, '.claude/REGOLE-AGENTI.md')];
  const cartellaAgenti = path.join(REPO, '.claude/agents');
  if (fs.existsSync(cartellaAgenti)) for (const f of fs.readdirSync(cartellaAgenti).sort()) if (f.endsWith('.md')) nomi.push(path.join(cartellaAgenti, f));
  return nomi.filter(n => fs.existsSync(n)).map(n => ({ nome: path.relative(REPO, n), byte: fs.statSync(n).size }));
}

// Prova di sé: un controllo che non può fallire non vale niente.
{
  const ko = [];
  const t = (nome, ok) => { if (!ok) ko.push(nome); };
  t('4096 byte passano', troppoGrandi([{ nome: 'a', byte: 4096 }]).length === 0);
  t('4097 byte si fermano', troppoGrandi([{ nome: 'a', byte: 4097 }]).length === 1);
  t('si contano i byte, non i caratteri', Buffer.byteLength('à'.repeat(2049)) === 4098 && troppoGrandi([{ nome: 'a', byte: Buffer.byteLength('à'.repeat(2049)) }]).length === 1);
  if (ko.length) { console.error('controlla-claude-md: la prova di sé non passa → ' + ko.join('; ')); process.exit(1); }
}

if (import.meta.filename === process.argv[1]) {
  const file = elenco();
  const grandi = troppoGrandi(file);
  if (!file.some(f => f.nome.endsWith('CLAUDE.md'))) { console.error('controlla-claude-md: nessun CLAUDE.md trovato (percorsi cambiati?)'); process.exit(1); }
  if (grandi.length) {
    for (const f of grandi) console.error(`controlla-claude-md: ${f.nome} pesa ${f.byte} byte, il tetto è ${TETTO} (${f.byte - TETTO} di troppo). Sposta i dettagli in un documento e lascia un puntatore.`);
    process.exit(1);
  }
  const maggiore = file.reduce((a, b) => (b.byte > a.byte ? b : a));
  console.log(`controlla-claude-md: ${file.length} file sotto ${TETTO} byte (il più grande: ${maggiore.nome}, ${maggiore.byte})`);
}
