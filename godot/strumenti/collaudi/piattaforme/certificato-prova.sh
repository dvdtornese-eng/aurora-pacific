#!/usr/bin/env bash
# Un certificato di un giorno per 127.0.0.1, fidato SOLO sul Mac usa e getta di GitHub:  certificato-prova.sh CARTELLA
# Safari butta la pagina lasciata («no-store», come risponde tornil.it) soltanto in https: in http la memoria misurata era più alta del vero.
set -euo pipefail
[ "${GITHUB_ACTIONS:-}" = true ] || { echo "solo su GitHub: su un computer vero non si aggiungono certificati fidati"; exit 2; }
mkdir -p "$1"; cd "$1"
cat > richiesta.cnf <<'C'
[req]
prompt = no
distinguished_name = nome
x509_extensions = estese
[nome]
CN = 127.0.0.1
[estese]
subjectAltName = IP:127.0.0.1,DNS:localhost
extendedKeyUsage = serverAuth
basicConstraints = critical,CA:TRUE
C
openssl req -x509 -newkey rsa:2048 -nodes -days 1 -config richiesta.cnf -keyout chiave.pem -out certificato.pem 2> /dev/null
# macOS può chiedere conferma a schermo, e qui non c'è nessuno: un limite di tempo, poi si guarda se il certificato vale davvero.
# Se non vale la prova resta in http e lo scrive: la memoria di chi riapre risulta più alta e non fa testo
limite() { perl -e 'alarm shift; exec @ARGV' "$@"; }
vale() { security verify-cert -c certificato.pem -p ssl -s 127.0.0.1 > /dev/null 2>&1; }
limite 30 sudo security add-trusted-cert -d -r trustRoot -k /Library/Keychains/System.keychain certificato.pem || true
if vale; then touch fidato; echo "certificato di prova: vale"; else echo "certificato di prova: NON VALE, la memoria di chi riapre si misura in http e non fa testo"; fi
