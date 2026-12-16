#!/usr/bin/python3
"""Replace only free artwork in the two reserved silk panels."""
import pcbnew as p,sys,json,qrcode
from pathlib import Path
from pcbnew import FromMM as mm
V=lambda x,y:p.VECTOR2I(mm(x),mm(y))
F,B=p.F_SilkS,p.B_SilkS
base=Path(__file__).resolve().parent
def brand(b):
 offset = 34 if b.FindFootprintByReference("A1") else 0
 def V(x,y):return p.VECTOR2I(mm(x+offset),mm(y))
 cfg=json.loads((base/'brand.json').read_text())
 for d in list(b.GetDrawings()):
  a=d.GetPosition() if d.GetClass()=='PCB_TEXT' else d.GetStart()
  x,y=a.x/1e6-offset,a.y/1e6
  if (d.GetLayer()==B and 17<x<43 and (42<y<74 or 83<y<89)) or (d.GetLayer()==F and 21<x<39 and 54<y<72):b.Delete(d)
 def label(s,x,y,h,layer,maxw):
  t=p.PCB_TEXT(b);t.SetText(s);t.SetLayer(layer);t.SetPosition(V(x,y));t.SetMirrored(layer==B)
  while h>=.59:
   t.SetTextSize(p.VECTOR2I(mm(h), mm(h)));t.SetTextThickness(mm(max(.11,h*.15)))
   if t.GetBoundingBox().GetWidth()/1e6<maxw:break
   h-=.05
  else:raise ValueError('Text too long: '+s)
  b.Add(t)
 def raster(rows,x,y,px,l):
  for i,row in enumerate(rows):
   j=0
   while j<len(row):
    if not row[j]:j+=1;continue
    k=j+1
    while k<len(row) and row[k]:k+=1
    x0=x+(j-len(row)/2)*px;y0=y+(i-len(rows)/2)*px
    r=p.PCB_SHAPE(b);r.SetShape(p.SHAPE_T_RECT);r.SetLayer(l);r.SetWidth(0);r.SetFilled(True);r.SetStart(V(x0,y0));r.SetEnd(V(x0+px*(k-j),y0+px));b.Add(r);j=k
 name=cfg['name']+' '+cfg['model']
 label(name,30,51.85,1.25,B,17.5);label(cfg['tagline'],30,55.93,.72,B,23)
 label(cfg['url'],30,84.6,.98,B,23);label(cfg['rev']+'   '+cfg['year'],30,87.2,.82,B,24)
 if cfg['show_qr']:
  q=qrcode.QRCode(border=4,error_correction=qrcode.constants.ERROR_CORRECT_M);q.add_data(cfg['qr_text']);q.make(fit=True)
  a=q.get_matrix()
  if len(a)>33:raise ValueError('QR must fit version 2-M')
  raster([[not v for v in row[::-1]] for row in a],30,65,.5,B)
 label(name,30,68,1.55,F,16)
 if cfg['logo_png']:
  from PIL import Image
  im=Image.open(base/cfg['logo_png']).convert('RGBA');im.thumbnail((45,45));im=im.convert('LA')
  raster([[im.getpixel((x,y))[0]<128 and im.getpixel((x,y))[1]>127 for x in range(im.width)] for y in range(im.height)],30,60.5,.2,F)
 else:
  pts=[(-5,-1.2),(-2.8,-3.4),(2.8,-3.4),(5,-1.2),(0,4),(-1.8,-1.2),(1.8,-1.2),(0,-3.4)]
  for i,j in [(0,1),(1,2),(2,3),(3,4),(4,0),(0,3),(4,5),(4,6),(1,5),(5,7),(7,6),(6,2)]:
   t=p.PCB_SHAPE(b);t.SetLayer(F);t.SetShape(p.SHAPE_T_SEGMENT);t.SetWidth(mm(.23))
   t.SetStart(V(30+pts[i][0],60.5+pts[i][1]));t.SetEnd(V(30+pts[j][0],60.5+pts[j][1]));b.Add(t)
if __name__=='__main__':
 a,dst=sys.argv[1:];b=p.LoadBoard(a);brand(b);p.SaveBoard(dst,b)
