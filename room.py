#!/usr/bin/env python3
"""The `office` command inside a room. It only knows the room's own socket: which room is asking is decided by the
office, from the socket the request arrived on, never by anything written here."""
import json, os, socket, stat, sys

MAX_FILE = 64 << 10   # same limit as the server


def main(a):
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
