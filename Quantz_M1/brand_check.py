"""Compare two KiCad export trees, ignoring timestamps only."""
import hashlib,sys
from pathlib import Path
other=Path(sys.argv[1])
def normalized(p):
 return b'\n'.join(s for s in p.read_bytes().splitlines() if not s.startswith((b'G04 #@! TF.CreationDate',b'G04 Created by KiCad',b'** Created on ')))
files=sorted(p for p in Path('gerbers').glob('*.g*') if not p.name.endswith('.gbrjob'))
assert len(files)==11
for f in files:
 a,b=normalized(f),normalized(other/f)
 equal=a==b
 assert equal==('Silkscreen' not in f.name),f
 print(f.name,'same' if equal else 'changed',hashlib.sha256(a).hexdigest(),hashlib.sha256(b).hexdigest() if not equal else '')
p=Path('docs/drc.txt')
assert normalized(p)==normalized(other/p)
print('Same DRC after filtering generation times')
p=Path('docs/qr_decode.txt')
assert p.read_text()!=(other/p).read_text()
print('QR decoded',p.read_text().strip(),'->',(other/p).read_text().strip())
