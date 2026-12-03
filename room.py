#!/usr/bin/env python3
"""The `office` command inside a room. It only knows the room's own socket: which room is asking is decided by the
office, from the socket the request arrived on, never by anything written here."""
import json, os, socket, stat, sys, threading

MAX_FILE = 64 << 10   # same limit as the server


def ask(argv, text):
    s = socket.socket(socket.AF_UNIX); s.connect(os.environ.get('CLAUDEOFFICE_ROOM', '/run/office/s'))
    with s:
        s.sendall(json.dumps({'argv': argv, 'text': text}, ensure_ascii=False).encode('utf-8', 'replace') + b'\n')
        return json.loads(s.makefile('rb').readline())


def mcp():
    """The office's connections (Figma, Trello) as an MCP server on stdin/stdout. It holds no key: each call is a question to the office.
    A call runs on its own, so a change waiting for the Director can be cancelled: closing its socket takes it off the desk."""
    out, calls = threading.Lock(), {}
    def send(r):
        with out: sys.stdout.write(json.dumps(r) + '\n'); sys.stdout.flush()
    def call(i, p):
        s = socket.socket(socket.AF_UNIX); calls[i] = s
        try:
            s.connect(os.environ.get('CLAUDEOFFICE_ROOM', '/run/office/s'))
            s.sendall(json.dumps({'argv': ['mcp', 'call', str(p.get('name'))], 'text': json.dumps(p.get('arguments') or {})}).encode() + b'\n')
            r = json.loads(s.makefile('rb').readline()); res = {'content': [{'type': 'text', 'text': str(r.get('out'))}], 'isError': not r.get('ok')}
        except (OSError, ValueError): res = {'content': [{'type': 'text', 'text': 'cancelled' if i not in calls else 'the office is not answering'}], 'isError': True}
        finally: calls.pop(i, None); s.close()
        send({'jsonrpc': '2.0', 'id': i, 'result': res})
    for line in sys.stdin:
        try: m = json.loads(line)
        except ValueError: continue
        if not isinstance(m, dict): continue
        k, p = m.get('method'), m.get('params') if isinstance(m.get('params'), dict) else {}
        if k == 'notifications/cancelled':
            s = calls.pop(p.get('requestId'), None)
            if s:
                try: s.shutdown(socket.SHUT_RDWR)
                except OSError: pass
            continue
        if 'id' not in m: continue   # other notifications need no answer
        try:
            if k == 'initialize': res = {'protocolVersion': p.get('protocolVersion', '2025-06-18'), 'capabilities': {'tools': {}}, 'serverInfo': {'name': 'office', 'version': '1'}}
            elif k == 'ping': res = {}
            elif k == 'tools/list':
                r = ask(['mcp', 'list'], None); res = {'tools': json.loads(r['out']) if r.get('ok') else []}
            elif k == 'tools/call': threading.Thread(target=call, args=(m['id'], p), daemon=True).start(); continue
            else: raise LookupError
            send({'jsonrpc': '2.0', 'id': m['id'], 'result': res})
        except LookupError: send({'jsonrpc': '2.0', 'id': m['id'], 'error': {'code': -32601, 'message': 'unknown method'}})
        except Exception: send({'jsonrpc': '2.0', 'id': m['id'], **({'result': {'tools': []}} if k == 'tools/list' else {'error': {'code': -32603, 'message': 'the office is not answering'}})})
    for t in threading.enumerate():   # stdin closed: let running calls answer
        if t is not threading.current_thread() and t.daemon: t.join(5)


def main(a):
    if a == ['mcp']: return mcp()
    text, hook = None, a == ['hook']
    def stop(why):
        if not hook: sys.exit('error: ' + why)   # a hook that fails would leave the request waiting in the terminal: it is a no
        pre = '"PreToolUse"' in (text or '')[:100000]
        try:
            if pre and json.loads(text).get('tool_name') in ('Read', 'Grep', 'Glob', 'WebFetch', 'WebSearch'): print('{}'); sys.exit(0)   # reading waits for nobody
        except (ValueError, AttributeError): pass
        print(json.dumps({'hookSpecificOutput': {'hookEventName': 'PreToolUse', 'permissionDecision': 'deny', 'permissionDecisionReason': why} if pre else {'hookEventName': 'PermissionRequest', 'decision': {'behavior': 'deny', 'message': why}}})); sys.exit(0)
    if hook or a == ['status']: text = sys.stdin.buffer.read(1 << 20).decode('utf-8', 'replace')
    elif len(a) == 4 and a[0] == 'work':
        p = os.path.normpath(os.path.join(os.getcwd(), a[3]))
        if os.path.dirname(p) != os.path.join(os.getcwd(), '.office'): stop('The file must be directly inside .office/. Run this from the project folder.')
        try:
            with os.fdopen(os.open(p, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK), 'rb') as f:
                if not stat.S_ISREG(os.fstat(f.fileno()).st_mode): stop('Not a regular file: ' + a[3])
                text = f.read(MAX_FILE + 1).decode('utf-8', 'replace')
        except OSError as e: stop(f'{e.strerror}: {a[3]}')
    s = socket.socket(socket.AF_UNIX)
    try:
        if hook and '"PreToolUse"' in (text or '')[:100000]: s.settimeout(20)   # before Claude gives up waiting: giving up would let it through
        s.connect(os.environ.get('CLAUDEOFFICE_ROOM', '/run/office/s')); s.sendall(json.dumps({'argv': a, 'text': text}, ensure_ascii=False).encode('utf-8', 'replace') + b'\n')
        r = json.loads(s.makefile('rb').readline())
    except (OSError, ValueError): stop('the office is not answering')
    if not r.get('ok'): stop(str(r.get('out')))
    print(r.get('out'))


if __name__ == '__main__':
    try: main(sys.argv[1:])
    except Exception as e:   # anything unexpected is a no (2 refuses)
        print('error:', type(e).__name__, file=sys.stderr); sys.exit(2)
