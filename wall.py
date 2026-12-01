"""The wall around a room: it sees its project, its own home and the system's programs. No other project, no home of the
owner, no network except the office's door. Uses bubblewrap (bwrap), which the installer puts on the computer."""
import functools, ipaddress, os, shutil, socket, subprocess, threading
from relay import both

ROOT = os.path.dirname(os.path.realpath(__file__))
ETC = ('ssl', 'ca-certificates', 'alternatives', 'ld.so.cache', 'localtime', 'mime.types')   # nothing that names people or keeps keys
DOORS, LOCK, MANY = {}, threading.Lock(), 64


def off(): return os.environ.get('CLAUDEOFFICE_WALL') == '0'   # the owner's explicit choice, only in the server's environment


@functools.lru_cache(1)
def works():
    if not shutil.which('bwrap'): return False
    try: return subprocess.run(['bwrap', *FENCE, '--ro-bind', '/usr', '/usr', *LINKS, '--proc', '/proc', '--dev', '/dev', '/bin/true'], capture_output=True, timeout=10).returncode == 0
    except (OSError, subprocess.SubprocessError): return False


FENCE = ['--unshare-user', '--disable-userns', '--unshare-pid', '--unshare-ipc', '--unshare-uts', '--unshare-net', '--unshare-cgroup-try', '--cap-drop', 'ALL', '--die-with-parent']
LINKS = [x for n in ('bin', 'sbin', 'lib', 'lib64') if os.path.islink('/' + n) for x in ('--symlink', 'usr/' + n, '/' + n)]


def node():
    """Node installed in the owner's home (nvm): only its programs and libraries, never its settings."""
    p = shutil.which('node'); base = os.path.dirname(os.path.dirname(os.path.realpath(p))) if p else '/usr'
    return None if base == '/usr' or base.startswith('/usr/') else base


def command(data, room, project, cmd):
    """The command wrapped by the wall. `project` was already checked by the caller: a real folder, not a link."""
    mine = {}
    for k in ('home', 'tmp', 'net'):
        mine[k] = os.path.join(data, k, room); os.makedirs(mine[k], mode=0o700, exist_ok=True)
        if os.path.realpath(mine[k]) != os.path.join(os.path.realpath(data), k, room): raise OSError('not a real folder')
    door(os.path.join(mine['net']), room)
    a = ['bwrap', *FENCE, '--ro-bind', '/usr', '/usr', *LINKS, '--proc', '/proc', '--dev', '/dev', '--dir', '/etc']
    for x in ETC: a += ['--ro-bind-try', '/etc/' + x, '/etc/' + x]
    n = node()
    if n: a += ['--ro-bind', n + '/bin', '/opt/node/bin', '--ro-bind', n + '/lib', '/opt/node/lib']
    a += ['--bind', mine['tmp'], '/tmp', '--bind', mine['home'], '/home/room', '--ro-bind', mine['net'], '/run/net', '--ro-bind', os.path.join(ROOT, 'relay.py'), '/office/relay.py',
          '--bind', project, project, '--remount-ro', '/', '--chdir', project]
    return [*a, '/usr/bin/python3', '-I', '/office/relay.py', *cmd]


def env():
    proxy = 'http://127.0.0.1:3128'
    e = {'HOME': '/home/room', 'PATH': '/opt/node/bin:/usr/local/bin:/usr/bin:/bin', 'TMPDIR': '/tmp', 'LANG': os.environ.get('LANG', 'C.UTF-8'), 'USER': 'room', 'LOGNAME': 'room', 'SHELL': '/bin/bash', 'NO_PROXY': 'localhost,127.0.0.1', 'no_proxy': 'localhost,127.0.0.1'}
    if 'TZ' in os.environ: e['TZ'] = os.environ['TZ']
    return e | {k: proxy for k in ('HTTP_PROXY', 'HTTPS_PROXY', 'http_proxy', 'https_proxy')}


def allowed(ip):
    ip = ipaddress.ip_address(ip)
    return ip.version == 4 and ip.is_global and not ip.is_multicast   # ponytail: IPv4 only; the many ways of writing an IPv4 inside IPv6 are not worth the risk


def door(folder, room):
    """The room's only way to the internet: encrypted sites (port 443), public addresses, never this computer or its network."""
    with LOCK:
        if room in DOORS: return
        fd = os.open(folder, os.O_PATH | os.O_DIRECTORY | os.O_NOFOLLOW); s = socket.socket(socket.AF_UNIX); p = os.path.join(folder, 's')
        try:
            if os.path.lexists(p): os.remove(p)
            s.bind(f'/proc/self/fd/{fd}/s'); os.chmod(p, 0o600)
        finally: os.close(fd)
        s.listen(MANY); DOORS[room] = s
    slots = threading.BoundedSemaphore(MANY)
    def loop():
        while True:
            try: c = s.accept()[0]
            except OSError: return
            if slots.acquire(blocking=False): threading.Thread(target=pass_, args=(c, slots), daemon=True).start()
            else: c.close()
    threading.Thread(target=loop, daemon=True).start()


def pass_(c, slots):
    try:
        with c:
            c.settimeout(10); raw = b''
            while b'\r\n\r\n' not in raw:
                x = c.recv(4096)
                if not x or len(raw) > 8192: return
                raw += x
            try:
                head, rest = raw.split(b'\r\n\r\n', 1); verb, where, _ = head.split(b'\r\n')[0].decode('ascii').split(' '); host, _, port = where.rpartition(':')
                if verb != 'CONNECT' or port != '443': raise ValueError
                ip = next(a[4][0] for a in socket.getaddrinfo(host, 443, socket.AF_INET, socket.SOCK_STREAM) if allowed(a[4][0]))   # connect to what was checked, not to the name again
                u = socket.create_connection((ip, 443), 15)
            except (ValueError, StopIteration, OSError): c.sendall(b'HTTP/1.1 403 Forbidden\r\nContent-Length: 0\r\n\r\n'); return
            with u:
                for s in (c, u): s.settimeout(3700)
                c.sendall(b'HTTP/1.1 200 OK\r\n\r\n'); u.sendall(rest); both(c, u)
    except OSError: pass
    finally: slots.release()
