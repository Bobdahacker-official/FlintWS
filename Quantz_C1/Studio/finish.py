"""Apply Intel Open Image Denoise's ray tracing filter to Cycles' studio renders."""
import sys
import numpy as np
import pyoidn
from pathlib import Path
from PIL import Image

for path in map(Path,sys.argv[1:]):
    with Image.open(path) as im:
        pixels=np.asarray(im.convert('RGB'),dtype='float32')/255
    rgb=pyoidn.denoise(pixels,quality='high')
    # A small fraction of the original sample resolves the matte surface at macro scale.
    output=Image.fromarray(np.uint8(np.clip(255*(.952*rgb+.048*pixels)+.5,0,255)))
    output.save(path.with_suffix('.webp'),method=5,quality=96)
