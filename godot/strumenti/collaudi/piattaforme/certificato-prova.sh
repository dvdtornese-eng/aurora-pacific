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
sudo security authorizationdb write com.apple.trust-settings.admin allow > /dev/null
sudo security add-trusted-cert -d -r trustRoot -p ssl -k /Library/Keychains/System.keychain certificato.pem
echo "certificato di prova pronto"
