"""Prepare lightweight KiCad texture maps before embedding them in the viewer."""
import os
from pathlib import Path
from PIL import Image
src=Path(os.getenv('M1_SOURCE','../Quantz_M1'))
for name in ['top','bottom']:
 with Image.open(src/'docs'/(name+'.png')) as texture:
  texture.resize((2376,2304), Image.Resampling.LANCZOS).save(name+'.webp',quality=94,method=5)

# Standalone gallery for offline use and devices with no 3D context.
for name in ['lineup', 'full-six', 'case-six', 'bare-six']:
 with Image.open(name+'.png') as sheet:
  sheet.convert('RGB').save(name+'.webp', quality=90, method=5)
