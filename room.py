#!/usr/bin/env python3
"""The `office` command inside a room. It only knows the room's own socket: which room is asking is decided by the
office, from the socket the request arrived on, never by anything written here."""
import json, os, socket, sys

MAX_FILE = 64 << 10   # same limit as the server


def main(a):
    text = None
    if a == ['hook']: text = sys.stdin.read(1 << 20)
    elif len(a) == 4 and a[0] == 'work':
        p = os.path.normpath(os.path.join(os.getcwd(), a[3]))
        if os.path.basename(os.path.dirname(p)) != '.office': sys.exit('error: The file must be directly inside .office/.')
        try:
            with open(p, encoding='utf-8', errors='replace') as f: text = f.read(MAX_FILE + 1)
        except OSError as e: sys.exit(f'error: {e.strerror}: {a[3]}')
    s = socket.socket(socket.AF_UNIX)
    try:
        s.connect(os.environ.get('CLAUDEOFFICE_ROOM', '/run/office/s')); s.sendall(json.dumps({'argv': a, 'text': text}).encode() + b'\n')
        r = json.loads(s.makefile('rb').readline())
    except (OSError, ValueError): sys.exit('error: the office is not answering')
    if not r.get('ok'): sys.exit('error: ' + str(r.get('out')))
    print(r.get('out'))


if __name__ == '__main__': main(sys.argv[1:])
