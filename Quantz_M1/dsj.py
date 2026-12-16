"""TI 420895-2/E DSJ land pattern. EP follows the 1.58 x 2.85 slug."""
from pathlib import Path
def generate():
 s=['(footprint "DSJ-14" (version 20240108) (generator "quantz") (layer "F.Cu") (attr smd)']
 def pad(n,x,y,w,h,lay='"F.Cu" "F.Mask" "F.Paste"',shape='rect'):
  s.append(f'(pad "{n}" smd {shape} (at {x} {y}) (size {w} {h}) (layers {lay}))')
 for i in range(7):
  for a,n in [(-1,i+1),(1,14-i)]:pad(n,a*1.4,i*.5-1.5,.60,.24,shape='oval')
 pad(15,0,0,1.58,2.85,'"F.Cu" "F.Mask"')
 for a in [-1,1]:
  for b in [-1,0,1]:pad(15,.46*b,a*1.8,.23,.8,'"F.Cu" "F.Mask"')
  for b in [-1,1]:pad('',a*.392,b*.71,.66,1.25,'"F.Paste"')
 for l,w,h in [('F.CrtYd',2,2.5),('F.Fab',1.5,2)]:
  s.append(f'(fp_rect (start {-w} {-h}) (end {w} {h}) (stroke (width 0.05) (type solid)) (fill none) (layer "{l}"))')
 s.append('(fp_circle (center -1.43 -2.05) (end -1.30 -2.05) (stroke (width 0.1) (type solid)) (fill solid) (layer "F.SilkS")))')
 Path('Quantz.pretty/DSJ-14.kicad_mod').write_text('\n'.join(s))
