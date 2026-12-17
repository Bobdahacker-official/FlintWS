"""Package the single-file viewer and check its self-contained model against C1 Rev A."""
import base64
import gzip
import hashlib
import json
import re
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED, ZipInfo

file = Path('Quantz-C1-Studio.html')
html = file.read_text()
assets = json.loads(html.split('<script id="data" type="application/json">',1)[1].split('</script>',1)[0])
assert gzip.decompress(base64.b64decode(assets['glb'])) == Path('C1-detail.glb').read_bytes()
assert base64.b64decode(assets['light']) == Path('studio.exr').read_bytes()
renders = re.findall(r'<img src="data:image/webp;base64,([^"]+)"',html)
names = ['full-photo', 'ports-photo','rear-photo','exploded-photo', 'full-six', 'case-photo', 'case-six', 'bare-photo','silicon-photo','storage-photo', 'bare-six']
assert len(renders)==len(names)
for image, name in zip(renders,names):
    assert base64.b64decode(image)==Path('../Hardware/gallery',name+'.webp').read_bytes(), name
archive = file.with_suffix('.zip')
with ZipFile(archive,'w') as z:
    z.writestr(ZipInfo(file.name,(2026,1,1,0,0,0)),file.read_bytes(),compress_type=ZIP_DEFLATED)
with ZipFile(archive) as z:
    assert z.read(file.name) == file.read_bytes()
print(hashlib.sha256(archive.read_bytes()).hexdigest(), archive)
