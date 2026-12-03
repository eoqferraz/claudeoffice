#!/usr/bin/env python3
"""First process inside the wall: gives the room a local proxy whose only way out is the office's socket, then runs the command."""
import os, socket, subprocess, sys, threading


def pump(a, b):
    try:
        while d := a.recv(65536): b.sendall(d)
    except OSError: pass
    try: b.shutdown(socket.SHUT_WR)
    except OSError: pass


def both(a, b):
    t = threading.Thread(target=pump, args=(a, b), daemon=True); t.start(); pump(b, a); t.join()
    a.close(); b.close()


PORTS = {'/run/net/s': 3128, '/run/net/llm': 4141, '/run/svc/mysql.sock': 3306}   # what exists inside the wall becomes a local port


def out(c, path):
    u = socket.socket(socket.AF_UNIX)
    try: u.connect(path)
    except OSError: c.close(); return
    both(c, u)


def serve(l, path):
    while True: threading.Thread(target=out, args=(l.accept()[0], path), daemon=True).start()


if __name__ == '__main__':
    if not os.environ.get('CLAUDEOFFICE_MARK'): sys.exit('only the office opens a room')   # a tool that restores terminals would bring it back without key or mark
    for path, port in PORTS.items():
        if not os.path.exists(path): continue
        l = socket.socket(); l.bind(('127.0.0.1', port)); l.listen(64)
        threading.Thread(target=serve, args=(l, path), daemon=True).start()
    r = subprocess.call(sys.argv[1:]); sys.exit(128 - r if r < 0 else r)
