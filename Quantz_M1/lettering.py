import pcbnew as p, math
from rebrand import brand,V,F,B
b=p.LoadBoard('quantz_m1.kicad_pcb')
brand(b)
V=lambda x,y:p.VECTOR2I(p.FromMM(x+34),p.FromMM(y))
def txt(s,x,y,h,l=F):
 t=p.PCB_TEXT(b);t.SetText(s);t.SetLayer(l);t.SetPosition(V(x,y));t.SetMirrored(l==B);t.SetTextSize(p.VECTOR2I(p.FromMM(h),p.FromMM(h)));t.SetTextThickness(p.FromMM(max(.11,h*.16)));b.Add(t)
for s,x,y,h in [('+',10.75,14.1,.78),('-',10.75,16.3,.78),('CHG',10.1,27.85,.66),('ETH',58.95,14,.9),('JP3',36.35,10.15,.66),('JP1',20.3,16.6,.64),('JP2',29.4,16.6,.64),('C1',31.5,83,.62),('C2',42.5,83,.62),('485',53.7,83,.62),('RGB',45,51.6,.7),('microSD',15.4,70,.85)]:
 txt(s,x,y,h)
txt('JP1 + JP2    1-2 DEV    2-3 HOST',29,15.75,.69,B)
txt('JP3    HOST VBUS',29,18,.69,B)
pts=[(t.GetPosition().x/1e6-34,t.GetPosition().y/1e6) for t in b.GetTracks() if t.GetClass()=='PCB_VIA']
for t in list(b.GetDrawings()):
 if t.GetClass()!='PCB_TEXT':continue
 x,y=(t.GetPosition().x/1e6-34,t.GetPosition().y/1e6)
 if t.GetLayer()==B and (abs(x-5.8)<.01 or abs(x-59.2)<.01):
  for _,i,dy in sorted((i+abs(dy)*3,i,dy) for dy in [0,.15,-.15,.3,-.3,.45,-.45,.58,-.58] for i in [0,.25,-.25,.5,-.5,.75,1,1.25,1.5,1.75,2,2.25,2.5,2.75,3,3.5,4,4.5,5,6]):
   t.SetPosition(V(x+(i if x<10 else -i),y+dy))
   box=t.GetBoundingBox();box.Inflate(p.FromMM(.16))
   if not any(box.Contains(V(a,c)) for a,c in pts):break
 if t.GetText()=='IO' and y==63:t.SetText('TEST POINTS');t.SetPosition(V(50.5,63))
 if t.GetText()=='120R':t.SetText('120R  /  TERM');t.SetPosition(V(50.5,70.9))
p.SaveBoard('quantz_m1.kicad_pcb',b)
import mkpro
