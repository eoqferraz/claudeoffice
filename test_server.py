"""python3 -m unittest -v   (não toca em sessões nem projetos reais: pastas temporárias e tmux próprio)"""
import http.client, json, os, subprocess, sys, tempfile, threading, time, unittest
T = tempfile.mkdtemp(prefix='escritorio-teste-')
os.environ.update(ESCRITORIO_DADOS=T + '/dados', ESCRITORIO_PROJETOS=T + '/proj', CLAUDE_CONFIG_DIR=T + '/claude', TMUX_TMPDIR=T)
os.environ.pop('TMUX', None)
import server as s

class Teste(unittest.TestCase):
    @classmethod
    def setUpClass(c):
        c.srv = s.servidor('127.0.0.1', 0); c.porta = c.srv.server_address[1]; c.host = f'127.0.0.1:{c.porta}'
        threading.Thread(target=c.srv.serve_forever, daemon=True).start()
    @classmethod
    def tearDownClass(c): c.srv.shutdown(); c.srv.server_close(); s.tmux('kill-server')

    def req(self, m, p, d=None, cookie=True, **h):
        k = http.client.HTTPConnection('127.0.0.1', self.porta, timeout=10)
        H = {'Host': self.host}
        if cookie: H['Cookie'] = 'escritorio=' + self.srv.token
        if m == 'POST': H.update({'Origin': 'http://' + self.host, 'Content-Type': 'application/json'})
        H.update({a.replace('_', '-'): b for a, b in h.items()})
        k.request(m, p, json.dumps(d) if d is not None else None, {a: b for a, b in H.items() if b is not None})
        r = k.getresponse(); t = r.read(); self.ult = r
        try: return r.status, json.loads(t)
        except ValueError: return r.status, t

    def test_porta_de_entrada(self):
        self.assertEqual(self.req('GET', '/api/office', cookie=False)[0], 401)
        self.assertEqual(self.req('GET', '/', cookie=False)[0], 401)
        self.assertEqual(self.req('GET', '/api/office', Cookie='escritorio=errado')[0], 401)
        self.assertEqual(self.req('GET', '/?token=errado', cookie=False)[0], 401)
        self.assertEqual(self.req('GET', '/?token=', cookie=False)[0], 401)
        self.assertEqual(self.req('GET', '/?token=' + self.srv.token, cookie=False)[0], 303)
        self.assertIn('HttpOnly; SameSite=Strict', self.ult.getheader('Set-Cookie'))
        self.assertEqual(self.req('GET', '/', Host='mal.example:80')[0], 403)
        for o in (None, 'null', 'http://mal.example', f'http://127.0.0.1:{self.porta + 1}'):
            self.assertEqual(self.req('POST', '/api/project', {'name': 'x'}, Origin=o)[0], 403, o)
        self.assertEqual(self.req('POST', '/api/project', {'name': 'x'}, Content_Type='text/plain')[0], 415)
        self.assertEqual(self.req('POST', '/api/project', {'name': 'x'}, Content_Length='99999999')[0], 413)
        self.assertEqual(self.req('POST', '/api/project', [])[0], 400)

    def test_estaticos_lista_fechada(self):
        for p in ('/', '/terminais', '/wiki.html'): self.assertEqual(self.req('GET', p)[0], 200, p)
        open(s.DADOS + '/wiki/ok.md', 'w').write('oi'); os.symlink(s.DADOS + '/token', s.DADOS + '/wiki/link.md')
        self.assertEqual(self.req('GET', '/wiki/ok.md')[0], 200)
        for p in ('/server.py', '/../server.py', '/wiki/..%2Ftoken', '/wiki/../token', '/wiki/link.md', '/kanban.json', '/.git/config'):
            self.assertEqual(self.req('GET', p)[0], 404, p)

    def test_projeto_e_agentes(self):
        for n in ('..', '.', 'a/b', 'a.b', 'a:b', '-x', '', 'x' * 41, 'plantao', 'a\n', None, 3):
            self.assertIn(self.req('POST', '/api/project', {'name': n})[0], (400, 409), n)
        self.assertEqual(self.req('POST', '/api/project', {'name': 'zzz', 'agentes': ['../x']})[0], 400)
        self.assertFalse(os.path.exists(s.PROJECTS + '/zzz'))
        self.assertEqual(self.req('POST', '/api/project', {'name': 'p1', 'agentes': ['chefe']})[0], 201)
        self.assertEqual(self.req('POST', '/api/project', {'name': 'p1'})[0], 409)
        d = s.PROJECTS + '/p1/.claude/agents/'; ag = lambda a, acao, p='p1': self.req('POST', '/api/agent', {'projeto': p, 'agente': a, 'acao': acao})[0]
        self.assertEqual(s.ler(d + 'chefe.md'), s.ler(s.AGENTES + '/chefe.md'))
        self.assertIn('--cartao p1', open(s.PROJECTS + '/p1/CLAUDE.md').read())
        self.assertEqual(ag('architect', 'instalar'), 200); self.assertEqual(ag('architect', 'remover'), 200)
        self.assertFalse(os.path.exists(d + 'architect.md'))
        open(d + 'chefe.md', 'a').write('editado')
        self.assertEqual(ag('chefe', 'remover'), 409); self.assertEqual(ag('chefe', 'instalar'), 409)
        self.assertTrue(open(d + 'chefe.md').read().endswith('editado'))
        fora = tempfile.mkdtemp(dir=T); os.symlink(fora, s.PROJECTS + '/atalho'); os.mkdir(s.PROJECTS + '/p2'); os.symlink(fora, s.PROJECTS + '/p2/.claude')
        self.assertEqual(ag('chefe', 'instalar', 'atalho'), 404); self.assertEqual(ag('chefe', 'instalar', 'p2'), 409)
        self.assertEqual(os.listdir(fora), [])
        self.assertEqual(self.req('GET', '/api/office')[0], 200)

    def test_base_valida(self):
        for a in s.base():
            self.assertIn(f"name: {a['id']}\n", s.ler(f"{s.AGENTES}/{a['id']}.md").decode().replace('\r\n', '\n')); self.assertTrue(a['desc'], a['id'])

    def test_cartoes(self):
        ps = [subprocess.Popen([sys.executable, 'server.py', '--cartao', 'p9', f'q{i}', 'A', 'B'], stdout=subprocess.PIPE, text=True) for i in range(8)]
        cod = [p.communicate()[0].strip() for p in ps]; self.assertEqual(len(set(cod)), 8)
        b = self.req('GET', '/api/kanban')[1]; c = next(x for x in b['cards'] if x['code'] == cod[0])
        self.assertEqual(self.req('POST', '/api/decide', {'id': c['id'], 'opt': 'C'})[0], 400)
        self.assertEqual(self.req('POST', '/api/decide', {'id': c['id'], 'opt': 'A'})[0], 200)
        self.assertEqual(self.req('POST', '/api/decide', {'id': c['id'], 'opt': 'B'})[0], 409)
        self.assertEqual(self.req('POST', '/api/kanban', b)[0], 409)   # quadro velho não apaga a decisão
        b = self.req('GET', '/api/kanban')[1]; self.assertEqual(self.req('POST', '/api/kanban', b)[1]['rev'], b['rev'] + 1)
        self.assertTrue(any(a['proj'] == 'p9' for a in s.load_board()['avisos']))

    def test_limpar(self):
        self.assertEqual(s.limpar('!rm -rf\n\x1b[A x\r'), 'rm -rf [A x'); self.assertEqual(s.limpar('/clear'), 'clear')

    def test_digitar_so_em_claude_ocioso(self):
        s.tmux('-f', '/dev/null', 'new-session', '-d', '-s', 'alvo', '-x', '200', 'exec cat')
        pane, pid, jan = s.tmux('display', '-p', '-t', 'alvo', '#{pane_id} #{pane_pid} #{window_id}').stdout.split()
        os.makedirs(s.CLAUDE_DIR + '/sessions', exist_ok=True)
        def grava(p, **k):
            with open(f'{s.CLAUDE_DIR}/sessions/{pid}.json', 'w') as f: json.dump({'pid': int(p), 'cwd': '/', 'status': 'idle', 'tmux': f'alvo:{jan}.{pane}', **k}, f)
        self.assertFalse(s.digitar('alvo', 'x'))   # sem arquivo de sessão (diálogo de confiança)
        for st in ('busy', 'waiting', 'shell', None): grava(pid, status=st); self.assertFalse(s.digitar('alvo', 'x'), st)
        grava(os.getpid()); self.assertFalse(s.digitar('alvo', 'x'))   # pid do painel não é o do Claude
        grava(pid); self.assertFalse(s.digitar('outra', 'x')); self.assertTrue(s.digitar('alvo', "oi $(id) `id` ; -x"))
        time.sleep(.3); self.assertIn("oi $(id) `id` ; -x", s.tmux('capture-pane', '-p', '-t', 'alvo').stdout)

if __name__ == '__main__': unittest.main()
