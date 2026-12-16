"""Orthographic fabrication views composed from native KiCad SVG geometry."""
from pathlib import Path
import subprocess as sp, re, json, cairosvg, io, cv2,numpy as np,tempfile,sys
from PIL import Image,ImageFont,ImageDraw,ImageFilter
dest=Path(sys.argv[1]) if len(sys.argv)>1 else Path('docs')
dest.mkdir(exist_ok=True);board=dest.parent/'quantz_m1.kicad_pcb'
cfg=json.loads((dest.parent/"brand.json").read_text())
s=62;w,h=99*s,96*s
def layer(n):
 with tempfile.TemporaryDirectory() as td:
  f=Path(td)/'plot.svg'
  sp.run(['kicad-cli','pcb','export','svg','--mode-single','--black-and-white','--page-size-mode','1','--exclude-drawing-sheet','--subtract-soldermask','-l',n,'-o',str(f),str(board)],check=True,stdout=sp.DEVNULL)
  g=re.sub(r'width="[\d.]+mm" height="[\d.]+mm" viewBox="[^"]+"','width="99mm" height="96mm" viewBox="0 0 99 96"',f.read_text())
  a=Image.open(io.BytesIO(cairosvg.svg2png(bytestring=g.encode(),output_width=w,output_height=h))).convert('RGBA')
  return a.getchannel('A'),a.getchannel('R')
mask=Image.new('L',(w,h),0)
ImageDraw.Draw(mask).polygon([(s*x,s*y) for x,y in json.loads((dest.parent/"rev_e.json").read_text())["outline"]],fill=255)
imgs=[]
for i,name in [('F','top'),('B','bottom')]:
 a=Image.new('RGB',(w,h),'#21252c')
 copper,hole=layer(i+'.Cu')
 a.paste('#32363d',mask=copper)
 a.paste('#dca94c',mask=layer(i+'.Mask')[0])
 a.paste('#f3f4ec',mask=layer(i+'.Silkscreen')[0])
 a.paste('#080b10',mask=hole)
 a.putalpha(mask)
 if i=='B':
  a=a.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
 if i=="B" and cfg["show_qr"]:
  value,_,_=cv2.QRCodeDetector().detectAndDecode(np.array(a.crop((26*s,55*s,44*s,73*s)).resize((648,648)).convert('L')))
  print('QR decoded:',value,flush=True)
  assert value==json.loads((dest.parent/'brand.json').read_text())['qr_text']
  (dest/'qr_decode.txt').write_text(value+'\n')
 a.save(dest/(name+'.png'));imgs.append(a)
canvas=Image.new('RGB',(2*w+960,h+1040),'#e9edf0')
d=ImageDraw.Draw(canvas)
def text(x,y,msg,size,col,bold=False):
 font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans'+('-Bold' if bold else '')+'.ttf',size)
 d.text((x,y),msg,fill=col,font=font,anchor='lm')
text(335,289,cfg['name']+'   /   '+cfg['model'],217,'#141c27',True)
text(w+665,319,'STM32H743VIT6      •      '+cfg['rev']+'      /      99 × 96 mm',121,'#304050')
for j,img in enumerate(imgs):
 x=320+(w+320)*j;y=575
 shadow=Image.new('L',canvas.size);shadow.paste(mask,(x+10,y+50))
 canvas.paste('#899099',mask=shadow.filter(ImageFilter.GaussianBlur(57)))
 canvas.paste(img,(x,y),img)
 text(x+12,y+h+231,['01    /    COMPONENT SIDE','02    /    REVERSE SIDE'][j],109,'#21374a',True)
canvas.save(dest/'Quantz_M1.png')
