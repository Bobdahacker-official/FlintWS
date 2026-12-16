"""Extract manufacturability facts directly from the saved board."""
import pcbnew as p,collections,math,json
b=p.LoadBoard('quantz_m1.kicad_pcb')
assert b.GetCopperLayerCount()==4
print('KiCad',p.GetBuildVersion())
edge=[d for d in b.GetDrawings() if d.GetLayer()==p.Edge_Cuts]
xs,ys=zip(*[tuple(pt) for d in edge for pt in (d.GetStart(),d.GetEnd())])
print('Board',(max(xs)-min(xs))/1e6,(max(ys)-min(ys))/1e6,'mm')
print('Loaded connectivity',b.GetConnectivity().GetUnconnectedCount(False))
from shapely.geometry import Polygon, Point
boundary = Polygon(json.load(open('rev_e.json'))['outline']).boundary
for i in range(1,7):
 f=b.FindFootprintByReference('MH'+str(i));a=f.FindPadByNumber('1')
 x,y=(v/1e6 for v in a.GetPosition())
 d=boundary.distance(Point(x,y))
 print(f.GetReference(),x,y,'mm, edge distance',d,'mm, drill',a.GetDrillSize().x/1e6,'mm',a.GetNetname())
 assert a.GetAttribute()==p.PAD_ATTRIB_PTH and d>=3.4 and a.GetNetname()=='GND'
vs=[t for t in b.GetTracks() if t.GetClass()=='PCB_VIA']
print('Via dimensions (pad, drill)',dict(collections.Counter((q.GetWidth(p.F_Cu)/1e6,q.GetDrillValue()/1e6) for q in vs)))
for n in ['VSYS','VBAT','FUSED','SW_VBUS','VBUS1','VBUS2','3V3','GND','L1','L2','USB1_DM','USB1_DP','USB2_DM','USB2_DP']:
 widths=collections.Counter(q.GetWidth()/1e6 for q in b.GetTracks() if q.GetClass()=='PCB_TRACK' and q.GetNetname()==n)
 print(n,'width mm / segment count',sorted(widths.items()))
for f in b.GetFootprints():
 for a in f.Pads():
  if a.GetAttribute()!=p.PAD_ATTRIB_SMD:continue
  for t in vs:
   if a.HitTest(t.GetPosition()):print('Via centre within SMD pad',f.GetReference(),a.GetNumber(),t.GetNetname())
