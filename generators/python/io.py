import sys, os, subprocess, tempfile, time, platform as _platform

class _Io:
    dq = '"'
    def argv(self, n): return sys.argv[n] if n < len(sys.argv) else ''
    def print(self, s): sys.stdout.write(str(s) + '\n'); return None
    def printErr(self, s): sys.stderr.write(str(s) + '\n'); return None
    def exec(self, cmd):
        r = subprocess.run(cmd, shell=True, stdout=subprocess.PIPE, stderr=None)
        return r.stdout.decode('utf-8').strip()
    def run(self, cmd):
        r = subprocess.run(cmd, shell=True)
        sys.exit(r.returncode if r.returncode is not None else 0)
        return None
    def exit(self, code): sys.exit(code); return None
    def readFile(self, p):
        with open(str(p)) as f: return f.read()
    def writeFile(self, p):
        def _w(c):
            with open(str(p), 'w') as f: f.write(str(c))
            return None
        return _w
    def tmpFile(self, c):
        p = os.path.join(tempfile.gettempdir(), 'nxsc-' + str(int(time.time() * 1000)))
        with open(p, 'w') as f: f.write(str(c))
        return p
    def system(self, _):
        m, s = _platform.machine(), _platform.system()
        if s == 'Linux' and m == 'x86_64': return 'x86_64-linux'
        if s == 'Linux' and m == 'aarch64': return 'aarch64-linux'
        if s == 'Darwin' and m == 'x86_64': return 'x86_64-darwin'
        if s == 'Darwin' and m == 'arm64': return 'aarch64-darwin'
        return 'x86_64-linux'

io = _Io()
