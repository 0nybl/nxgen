'use strict';
const _fs  = require('fs');
const _cp  = require('child_process');
const _os  = require('os');
const _pt  = require('path');
const io = {
  argv:      (n) => { const v = process.argv[n]; return v !== undefined ? v : ''; },
  print:     (s) => { process.stdout.write(String(s) + '\n'); return null; },
  printErr:  (s) => { process.stderr.write(String(s) + '\n'); return null; },
  exec:      (cmd) => _cp.execSync(cmd, { maxBuffer: 10*1024*1024, stdio: ['pipe','pipe','inherit'] }).toString().trim(),
  run:       (cmd) => { const r = _cp.spawnSync(cmd, { shell: true, stdio: 'inherit' }); process.exit(r.status != null ? r.status : 0); return null; },
  exit:      (code) => { process.exit(code); return null; },
  readFile:  (p) => _fs.readFileSync(String(p), 'utf8'),
  writeFile: (p) => (c) => { _fs.writeFileSync(String(p), String(c)); return null; },
  tmpFile:   (c) => { const p = _pt.join(_os.tmpdir(), 'nxsc-' + Date.now()); _fs.writeFileSync(p, String(c)); return p; },
  dq:        '"',
  system:    (_) => {
    const pf = process.platform, ar = process.arch;
    if (pf === 'linux'  && ar === 'x64')   return 'x86_64-linux';
    if (pf === 'linux'  && ar === 'arm64') return 'aarch64-linux';
    if (pf === 'darwin' && ar === 'x64')   return 'x86_64-darwin';
    if (pf === 'darwin' && ar === 'arm64') return 'aarch64-darwin';
    return 'x86_64-linux';
  },
};
