"""Independent CAM re-import and artwork proof."""
import gerbonara as g, cairosvg, warnings
from pathlib import Path
with warnings.catch_warnings(record=True) as notes:
 stack=g.LayerStack.open('gerbers')
 out=[]
 for key,layer in sorted(stack.graphic_layers.items()):
  out.append(f"{key[0]} {key[1]}   {len(layer.objects)} objects")
  assert layer.objects or key==('bottom','paste')
 drills=list(stack.drill_layers)
 for dr in drills:out.append(f'{dr.original_path.name}   {len(dr.objects)} objects')
 assert len(stack.graphic_layers)==11 and len(drills)==2
 for side in ['top','bottom','inner_1','inner_2']:
  s=str(stack.graphic_layers[side,'copper'].to_svg(force_bounds=((0,-96),(99,0)),fg='#183047',bg='#f6f3ec'))
  cairosvg.svg2png(background_color='#f6f3ec',bytestring=s.encode(),write_to=f'docs/gerber_{side}.png',output_width=1584,output_height=1536)
 out.extend(str(w.message) for w in notes)
 Path('docs/cam_readback.txt').write_text('\n'.join(out)+'\n')
 print(*out,sep='\n')
