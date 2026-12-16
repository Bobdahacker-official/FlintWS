"""Bond JST hold-downs and add grounded guard copper around both clocks."""
import pcbnew as p,json
from close import route,save
from pathlib import Path
b=p.LoadBoard('quantz_m1.kicad_pcb');db=json.load(open('parts.json'))
for r in ['J8','J9']:
 f=b.FindFootprintByReference(r)
 for a in f.Pads():
  if a.GetNumber()=='MP':a.SetNet(b.FindNet('GND'))
 db[r]['pads']['MP']='GND'
for x,y,xx,yy in [(2.3,11.75,8.05,16.1),(2.3,18.45,8.05,16.1),(58.8,83.55,61.325,85.85),(58.8,88.15,61.325,85.85)]:
 assert route(b,'GND',(x,y,0),(xx,yy,0),2,.25)
for x,y,w,h in [(43.6,39,10.5,10.5),(38.9,27.5,9,10)]:
 z=p.ZONE(b);z.SetLayer(p.F_Cu);z.SetNet(b.FindNet('GND'));z.SetMinThickness(p.FromMM(.2));z.SetLocalClearance(p.FromMM(.26));z.SetPadConnection(p.ZONE_CONNECTION_FULL);z.SetIslandRemovalMode(p.ISLAND_REMOVAL_MODE_ALWAYS)
 o=z.Outline();o.NewOutline()
 for a,c in [(-1,-1),(-1,1),(1,1),(1,-1)]:o.Append(p.FromMM(x+a*w/2),p.FromMM(y+c*h/2))
 b.Add(z)
Path('parts.json').write_text(json.dumps(db,indent=1))
save(b)
