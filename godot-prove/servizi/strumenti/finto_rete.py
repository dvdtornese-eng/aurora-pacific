#!/usr/bin/env python3
"""Due trappole locali per prove/rete.gd: un sito che rimanda altrove, e uno in https con certificato non valido.
Uso: finto_rete.py <porta_rimando> <porta_altrove> <porta_tls> <certificato> <chiave> <registro>"""
import http.server, ssl, sys, threading

p_rimando, p_altrove, p_tls = map(int, sys.argv[1:4])
cert, chiave, registro = sys.argv[4:7]


def gestore(nome):
    class G(http.server.BaseHTTPRequestHandler):
        def log_message(self, *a):
            pass

        def do_GET(self):
            with open(registro, 'a') as f:
                f.write(nome + (' con-cookie' if self.headers.get('Cookie') else '') + '\n')
            if nome == 'rimando':
                self.send_response(302)
                self.send_header('Set-Cookie', 'S=finto; path=/')
                self.send_header('Location', f'http://127.0.0.1:{p_altrove}/')
                self.end_headers()
                return
            self.send_response(200)
            self.send_header('Content-Type', 'application/json')
            self.end_headers()
            self.wfile.write(b'{"autenticato":false,"csrf":"x"}')
    return G


servitori = [http.server.ThreadingHTTPServer(('127.0.0.1', p), gestore(n))
             for n, p in (('rimando', p_rimando), ('altrove', p_altrove), ('tls', p_tls))]
contesto = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
contesto.load_cert_chain(cert, chiave)
servitori[2].socket = contesto.wrap_socket(servitori[2].socket, server_side=True)
servitori[2].handle_error = lambda *a: None
for s in servitori:
    threading.Thread(target=s.serve_forever, daemon=True).start()
print('pronti', flush=True)
threading.Event().wait()
