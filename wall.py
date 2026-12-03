"""The wall around a room: it sees its project, its own home and the system's programs. No other project, no home of the
owner, no network except the office's door. Uses bubblewrap (bwrap), which the installer puts on the computer."""
import glob, ipaddress, json, os, shutil, socket, stat, subprocess, sys, threading
from relay import both

ROOT = os.path.dirname(os.path.realpath(__file__))
ETC = ('ssl/certs', 'ssl/openssl.cnf', 'ca-certificates', 'alternatives', 'ld.so.cache', 'localtime', 'mime.types')   # nothing that names people or keeps keys
GUARD = ('.git', '.claude')
LATER = ('.husky', '.vscode', '.idea', '.devcontainer', '.cargo', '.mvn', '.mcp.json', '.envrc')
DOORS, LOCK, MANY = {}, threading.Lock(), 64


def off(): return os.environ.get('CLAUDEOFFICE_WALL') == '0'   # the owner's explicit choice, only in the server's environment


OK = []


def works():
    if OK: return True   # a failure is not remembered: it may pass
    if not shutil.which('bwrap'): return False
    try: OK[:] = [1] * (subprocess.run(['bwrap', *FENCE, '--ro-bind', '/usr', '/usr', *LINKS, '--proc', '/proc', '--dev', '/dev', '/bin/true'], capture_output=True, timeout=10).returncode == 0)
    except (OSError, subprocess.SubprocessError): pass
    return bool(OK)


FENCE = ['--unshare-user', '--disable-userns', '--unshare-pid', '--unshare-ipc', '--unshare-uts', '--unshare-net', '--unshare-cgroup-try', '--cap-drop', 'ALL', '--die-with-parent']
LINKS = [x for n in ('bin', 'sbin', 'lib', 'lib64') if os.path.islink('/' + n) for x in ('--symlink', 'usr/' + n, '/' + n)]


def node():
    """Node installed in the owner's home (nvm): only its programs and libraries, never its settings."""
    p = shutil.which('node'); base = os.path.dirname(os.path.dirname(os.path.realpath(p))) if p else '/usr'
    return None if base == '/usr' or base.startswith('/usr/') else base


KEEP = ('proc', 'sys', 'dev', 'tmp', 'run', 'home', 'office', 'claude', 'mnt', 'media', 'boot')   # the wall's own


def box_root(r):
    """A tool box (the files of an image) in the place of the system's programs."""
    a = []
    for n in sorted(os.listdir(r)):
        p = os.path.join(r, n)
        if n not in KEEP: a += ['--symlink', os.readlink(p), '/' + n] if os.path.islink(p) else ['--ro-bind', p, '/' + n]
    return a


def starter(box):
    """How to run relay.py: with the system's Python, which a tool box may not have (what it starts uses the box's own programs)."""
    if not box: return ['/usr/bin/python3', '-I', '/office/relay.py']
    ld = os.path.realpath(glob.glob('/usr/lib*/ld-linux*.so.*')[0])[4:]; h = '/office/host'
    return [h + ld, '--library-path', h + os.path.dirname(ld), h + '/bin/python3', '-I', '/office/relay.py']


def command(data, room, project, cmd, guard=GUARD, extra=(), src=None, box=None, svc=None):
    """The command wrapped by the wall. `project` was already checked by the caller: a real folder, not a link."""
    mine = {}
    for k in ('home', 'tmp', 'net'):
        mine[k] = os.path.join(data, k, room); os.makedirs(mine[k], mode=0o700, exist_ok=True)
        if os.path.realpath(mine[k]) != os.path.join(os.path.realpath(data), k, room): raise OSError('not a real folder')
    a = ['bwrap', *FENCE, *(box_root(box) if box else ['--ro-bind', '/usr', '/usr', *LINKS]), '--proc', '/proc', '--dev', '/dev', *(['--ro-bind', '/usr', '/office/host'] if box else ['--dir', '/etc'])]
    if svc: a += ['--ro-bind', svc, '/run/svc']
    for x in [] if box else [*ETC, *(d[5:] for k in ('cli', 'mods-available') for d in glob.glob('/etc/php/*/' + k))]: a += ['--ro-bind-try', '/etc/' + x, '/etc/' + x]   # PHP's extensions are switched on there
    n = None if box else node()
    if n: a += ['--ro-bind', n + '/bin', '/opt/node/bin', '--ro-bind', n + '/lib', '/opt/node/lib']
    a += ['--bind', mine['tmp'], '/tmp', '--bind', mine['home'], '/home/room', '--ro-bind', mine['net'], '/run/net', '--ro-bind', os.path.join(ROOT, 'relay.py'), '/office/relay.py',
          *(['--ro-bind', src] if src else ['--bind', project]), project]   # `src`: the approved copy, read only, in the project's place
    for x in () if src else guard:   # what they hold runs later, outside the wall: hooks, settings
        p = os.path.join(project, x); empty = os.path.join(data, 'empty')
        try: m = os.lstat(p).st_mode
        except FileNotFoundError: os.makedirs(empty, mode=0o700, exist_ok=True); a += ['--ro-bind', empty, p]; continue   # nor create one (bwrap leaves an empty folder there)
        if not stat.S_ISDIR(m) and not stat.S_ISREG(m): raise OSError(x + ' is not a real folder')
        a += ['--ro-bind', p, p]
    for x in () if src else LATER:   # the same for tools that run what these hold; only if they exist
        p = os.path.join(project, x)
        if os.path.exists(p) and not os.path.islink(p): a += ['--ro-bind', p, p]
    a += [*extra, '--remount-ro', '/', '--chdir', project]
    return [*a, *starter(box), *cmd]


def env():
    proxy = 'http://127.0.0.1:3128'
    e = {'HOME': '/home/room', 'PATH': '/opt/node/bin:/usr/local/bin:/usr/bin:/bin', 'TMPDIR': '/tmp', 'LANG': os.environ.get('LANG', 'C.UTF-8'), 'USER': 'room', 'LOGNAME': 'room', 'SHELL': '/bin/bash', 'NO_PROXY': 'localhost,127.0.0.1', 'no_proxy': 'localhost,127.0.0.1'}
    if 'TZ' in os.environ: e['TZ'] = os.environ['TZ']
    return e | {k: proxy for k in ('HTTP_PROXY', 'HTTPS_PROXY', 'http_proxy', 'https_proxy')}


def mine(path, n=4096):
    """A file only the owner can read. None if absent or if others could read it."""
    try: fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
    except OSError: return None
    with os.fdopen(fd) as f:
        st = os.fstat(fd)
        if not stat.S_ISREG(st.st_mode) or st.st_mode & 0o077 or st.st_uid != os.getuid(): return None
        return f.read(n).strip() or None


def key(data):
    """The room's Claude key."""
    return mine(os.path.join(data, 'claude-token'))


def gateway(data):
    """OmniRoute connected: the model chosen ('' for its own), else None. Its key stays with the office: the room talks to the office's door."""
    t = mine(os.path.join(data, 'keys', 'omniroute.json'), 65536)
    try: d = json.loads(t) if t else None
    except ValueError: return None
    return str(d.get('model') or '') if isinstance(d, dict) and isinstance(d.get('token'), str) else None


def session(data, room, project, args):
    """Claude's own command inside the wall. Its settings, rules and the office's command come from the server, read only."""
    r, exe = os.path.join(data, 'rooms', room), os.path.realpath(shutil.which('claude') or '/')
    with open(exe, 'rb') as f:
        if f.read(4) != b'\x7fELF': raise OSError('claude is not a single program')   # the npm kind would need its whole folder
    conf = os.path.join(data, 'claude', room)   # Claude's own folder: not in the room's home, where it could be swapped, and never seen by checks
    x = ['--ro-bind', exe, '/office/claude', '--ro-bind', os.path.join(ROOT, 'room.py'), '/office/office', '--ro-bind', r, '/office/room', '--ro-bind', os.path.join(data, 'gates', room), '/run/office']
    x += ['--bind', conf, '/claude', *[y for n in ('settings.json', 'settings.local.json') for y in ('--ro-bind', os.path.join(r, 'empty.json'), '/claude/' + n)],
          *[y for n in ('skills', 'commands', 'agents', 'plugins', 'hooks') for y in ('--ro-bind', os.path.join(r, 'empty'), '/claude/' + n)]]   # the room does not give itself permissions
    return command(data, room, project, ['/office/claude', *args], extra=x)


def enter(data, room, project, *args):
    """The room's pane. The key goes only in the environment: never in a file, an argument or a log."""
    g = gateway(data); k = None if g is not None else key(data)
    if g is None and not k or not works(): sys.exit('The wall or the key is missing.')
    who = {'CLAUDE_CODE_OAUTH_TOKEN': k} if k else {'ANTHROPIC_BASE_URL': f'http://127.0.0.1:{LLM_PORT}', 'ANTHROPIC_AUTH_TOKEN': 'office', **{f'ANTHROPIC_DEFAULT_{m}_MODEL': g for m in ('OPUS', 'SONNET', 'HAIKU') if g}}   # 'office' is no key: the office's door puts the real one
    e = env() | {n: os.environ[n] for n in ('TERM', 'COLORTERM', 'CLAUDEOFFICE_MARK') if n in os.environ} | who | {'CLAUDE_CONFIG_DIR': '/claude', 'DISABLE_AUTOUPDATER': '1', 'CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC': '1', 'MCP_TOOL_TIMEOUT': '3700000', 'GIT_CONFIG_GLOBAL': '/office/room/gitconfig'}
    os.execvpe('bwrap', session(data, room, project, args), e)


def allowed(ip):
    ip = ipaddress.ip_address(ip)
    if ip.version != 4 or not ip.is_global or ip.is_multicast: return False
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:   # sends nothing: only asks which address would be used to get there
        s.connect((str(ip), 443)); return s.getsockname()[0] != str(ip)   # this computer's own public address
    # ponytail: IPv4 only; the many ways of writing an IPv4 inside IPv6 are not worth the risk


LLM = None   # set by the server: answers the room's model requests (OmniRoute) with the key the room never sees
LLM_PORT = 4141


def door(folder, room):
    """The room's only way to the internet: encrypted sites (port 443), public addresses, never this computer or its network."""
    with LOCK:
        if room in DOORS: return
        fd = os.open(folder, os.O_PATH | os.O_DIRECTORY | os.O_NOFOLLOW); socks = []
        try:
            for n, fn in (('s', pass_), ('llm', LLM)):
                if not fn: continue
                s = socket.socket(socket.AF_UNIX); p = os.path.join(folder, n)
                if os.path.lexists(p): os.remove(p)
                s.bind(f'/proc/self/fd/{fd}/{n}'); os.chmod(p, 0o600); s.listen(MANY); socks.append((s, fn))
        finally: os.close(fd)
        DOORS[room] = socks[0][0]
    for s, fn in socks:
        slots = threading.BoundedSemaphore(MANY)
        def loop(s=s, fn=fn, slots=slots):
            while True:
                try: c = s.accept()[0]
                except OSError: return
                if slots.acquire(blocking=False): threading.Thread(target=fn, args=(c, slots), daemon=True).start()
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


if __name__ == '__main__': enter(*sys.argv[1:])
