"""Map KiCad NC nets, symbol identities and component metadata back to PCB footprints."""
import pcbnew as p,sexpdata as sx,json,uuid,re
from pathlib import Path
b=p.LoadBoard('quantz_m1.kicad_pcb')
db=json.load(open('parts.json'));tree=sx.loads(open('docs/schematic.net').read())
def sub(x,k):return [a for a in x if isinstance(a,list) and str(a[0])==k]
def one(x,k):return sub(x,k)[0]
for x in sub(one(tree,'nets'),'net'):
 n=one(x,'name')[1]
 if not n.startswith('unconnected-'):continue
 node=one(x,'node');ref=one(node,'ref')[1];num=one(node,'pin')[1]
 f=b.FindFootprintByReference(ref)
 item=p.NETINFO_ITEM(b,n);b.Add(item)
 for pad in f.Pads():
  if pad.GetNumber()==num:pad.SetNet(item);pad.SetPinType('passive+no_connect')
for f in b.GetFootprints():
 r=f.GetReference()
 path=p.KIID_PATH()
 for tag in ['E',r]:path.push_back(p.KIID(str(uuid.uuid5(uuid.NAMESPACE_URL,'quantzm1:'+tag))))
 f.SetPath(path)
p.ZONE_FILLER(b).Fill(b.Zones());b.BuildConnectivity()
print('Final unconnected',b.GetConnectivity().GetUnconnectedCount(False))
p.SaveBoard('quantz_m1.kicad_pcb',b)
import mkpro
