"""Denoise transparent linear camera plates and set labels in the margins."""
from PIL import Image,ImageDraw,ImageFont
import numpy as np, pyoidn,sys
from pathlib import Path
path=Path(sys.argv[1])
im=Image.open(path).convert('RGBA')
bg=Image.new('RGB',im.size,'#eff2f2')
bg.paste(im,mask=im.getchannel('A'))
filtered=pyoidn.denoise(np.asarray(bg,dtype=np.float32)/255,quality='high')
bg=Image.fromarray(np.uint8(np.clip(filtered*255,0,255)))
draw=ImageDraw.Draw(bg)
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',18)
for i,title in enumerate(('TOP','UNDERSIDE','FRONT','REAR','RIGHT','LEFT')):
    x,y=38+(i%2)*780,[14,644,1030][i//2]
    draw.text((x,y),'0'+str(i+1)+'    /    '+title,font=font,fill='#245e5c')
for y in (625,1011):draw.line((32,y,1528,y),fill='#c8d6d6',width=2)
draw.line((780,18,780,1370),fill='#c8d6d6',width=2)
bg.save(path.with_suffix('.webp'),quality=96,method=5)
