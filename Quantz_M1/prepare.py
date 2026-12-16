import pcbnew as p, re, json, math
from shapely.geometry import Polygon,Point,LineString,box
from shapely.strtree import STRtree
from pcbnew import FromMM as mm
V=lambda x,y:p.VECTOR2I(mm(x),mm(y))
def xy(a):return (a.x/1e6,a.y/1e6)
b=p.LoadBoard('quantz_m1.kicad_pcb'); cfg=json.load(open('cfg.json'))
obs=[];vias=[];items=[];pads=[]
for f in b.GetFootprints():
 for pad in f.Pads():
  sh=pad.GetEffectivePolygon(p.F_Cu)
  if not sh.OutlineCount():continue
  o=sh.Outline(0);g=Polygon([xy(o.CPoint(i)) for i in range(o.PointCount())]).buffer(0)
  if g.is_empty:continue
  n=pad.GetNetname();obs.append((g,n));pads.append(g)
  if n in ['3V3','GND'] and not pad.GetDrillSize().x:items.append((f,pad,g,n))
for t in b.GetTracks():
 if t.GetClass()=='PCB_VIA':
  a=Point(xy(t.GetPosition()));vias.append(a);g=a.buffer(.25)
 else:g=LineString([xy(t.GetStart()),xy(t.GetEnd())]).buffer(t.GetWidth()/2e6)
 obs.append((g,t.GetNetname()))
tree=STRtree([g for g,n in obs]);ptree=STRtree(pads);more=[]
def hits(g,n):
 return any(obs[i][1]!=n and g.distance(obs[i][0])<.162 for i in tree.query(g.buffer(.17))) or any(g.distance(h)<.162 and nn!=n for h,nn in more if abs(h.bounds[0]-g.bounds[0])<6)
for f,pad,g,n in sorted(items,key=lambda e:(e[0].GetReference()!='U1',e[2].area,e[0].GetReference(),e[1].GetNumber())):
 x,y=xy(pad.GetPosition());cx,cy=xy(f.GetPosition());ref=f.GetReference()
 if any(g.intersects(a) for a in vias) or (ref=='U6' and pad.GetNumber()=='15'):continue
 if ref=='U1':start=round(math.atan2(cy-y,cx-x)/(math.pi/2))*90
 else:start=0
 a0=math.atan2(y-cy,x-cx)
 def opts():
  for i in range(6,29):
   for j in [0,90,-90,180,45,-45,135,-135,30,-30,60,-60,120,-120,150,-150]:
    a=math.radians(start+j)
    if ref=='U1' and math.cos(a-a0)>-.35:continue
    u=round(x+.1*i*math.cos(a),4);v=round(y+.1*i*math.sin(a),4)
    if not (.62<=u<=64.38 and .62<=v<=95.38):continue
    q=Point(u,v)
    if len(ptree.query(q,predicate='dwithin',distance=.337)) or any(q.distance(z)<.605 for z in vias):continue
    vg=q.buffer(.25)
    if hits(vg,n):continue
    w=.4 if ref=='U6' or ref in ('C35','C36','C37') else .2
    line=LineString([(x,y),(u,v)]).buffer(w/2)
    if hits(line,n):
     w=.2;line=LineString([(x,y),(u,v)]).buffer(.1)
     if hits(line,n):continue
    yield u,v,q,line,vg,w
 opt=next(opts(),None)
 if not opt:print('route plane escape',ref,pad.GetNumber(),n);continue
 u,v,q,line,vg,w=opt;vias.append(q);more.extend([(line,n),(vg,n)])
 t=p.PCB_TRACK(b);t.SetLayer(p.F_Cu);t.SetStart(V(x,y));t.SetEnd(V(u,v));t.SetWidth(mm(w));t.SetNet(pad.GetNet());b.Add(t)
 t=p.PCB_VIA(b);t.SetPosition(V(u,v));t.SetWidth(p.F_Cu,mm(.5));t.SetDrill(mm(.3));t.SetNet(pad.GetNet());b.Add(t)
print('Via count',len(vias))
p.SaveBoard('pre.kicad_pcb',b)
p.ExportSpecctraDSN(b,'quantz.dsn')
s=open('quantz.dsn').read()
s=re.sub(r'(\(layer In[12]\.Cu\s*\(type )signal',r'\1power',s)
s=re.sub(r'\(path pcb 0 [^)]*\)','(path pcb 0  2100 -250 62900 -250 64750 -2100 64750 -93900 62900 -95750 2100 -95750 250 -93900 250 -2100 2100 -250)',s,1)
s=s.replace('(type route)','(type protect)').replace('(clearance 150)','(clearance 155)')
s=s.replace('    (boundary','    (via_keepout qr (rect signal 21600 -72500 38400 -55500))\n    (boundary')
open('quantz.dsn','w').write(s)
