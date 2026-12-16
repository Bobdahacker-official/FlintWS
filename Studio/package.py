"""Package the single-file viewer and check its self-contained model against Rev F."""
import base64
import gzip
import hashlib
import json
import os
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED, ZipInfo

src = Path(os.getenv('M1_SOURCE', '../Quantz_M1'))
file = Path('Quantz-M1-Studio.html')
html = file.read_text()
assets = json.loads(html.split('<script id="data" type="application/json">',1)[1].split('</script>',1)[0])
assert gzip.decompress(base64.b64decode(assets['glb'])) == (src/'Full/Quantz-M1-Rev-F.glb').read_bytes()
for key, name in [('front','top.webp'),('back','bottom.webp')]:
    assert base64.b64decode(assets[key]) == Path(name).read_bytes()
archive = file.with_suffix('.zip')
with ZipFile(archive,'w') as z:
    z.writestr(ZipInfo(file.name,(2026,1,1,0,0,0)),file.read_bytes(),compress_type=ZIP_DEFLATED)
with ZipFile(archive) as z:
    assert z.read(file.name) == file.read_bytes()
print(hashlib.sha256(archive.read_bytes()).hexdigest(), archive)
