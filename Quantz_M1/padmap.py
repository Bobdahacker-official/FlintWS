"""Extract component-side land rectangles for the assembly drawing, in millimetres."""
import pcbnew as p,json
b=p.LoadBoard('quantz_m1.kicad_pcb')
out={}
for f in b.GetFootprints():
 a=[]
 for q in f.Pads():
  bb=q.GetBoundingBox()
  a.append([q.GetNumber(),*[round(v/1e6,5) for v in (bb.GetX(),bb.GetY(),bb.GetWidth(),bb.GetHeight())]])
 out[f.GetReference()]=a
json.dump(out,open('docs/lands.json','w'),sort_keys=True)
