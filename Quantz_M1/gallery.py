"""Render separate close-ups directly in KiCad. The step libraries and local models must be present."""
from pathlib import Path
import subprocess as sp,sys
dest=Path(sys.argv[1] if len(sys.argv)>1 else 'gallery');dest.mkdir(exist_ok=True)
views=[
('01-assembled-top','0,0,0',.865,'0,0,0',1300,1250),
('02-reverse','0,0,0',.865,'0,0,0',1300,1250),
('03-usb-pair','60,0,0',4.55,'1.73,-2.72,0',1280,820),
('04-rj45','60,0,0',3.12,'-1.85,-1.75,0',1140,920),
('05-field-buses','310,0,0',3.6,'-1.05,3.13,0',1340,850),
('06-microsd','316,0,0',4.9,'2.26,3.60,0',1200,940),
('07-debug-port','335,0,0',6.2,'-3.36,4.22,0',1240,900),
('08-battery','0,-45,0',5.15,'3.06,-4.30,0',1150,910),
('09-controller','0,0,0',3.1,'0.46,-1.12,0',1200,924),
('10-storage-flash','10,0,0',4.1,'2.55,0.83,0',1150,900),
('11-power','0,0,0',3.68,'2.87,-1.47,0',1150,960),
('12-controls','0,0,0',3.2,'-1.87,1.08,0',1260,900),
('13-ethernet-phy','0,0,0',4.65,'-1.65,-2.32,0',1210,910),
('14-connector-edge','52,0,0',1.9,'0,-1.68,0',1500,850),
('18-radio','0,0,0',2.7,'4.22,1.52,0',1150,900),
('15-underside','335,0,14',.815,'0,0,0',1280,1270)]
for name,rot,zoom,pan,w,h in views:
 if len(sys.argv)>2 and int(name[:2]) not in map(int,sys.argv[2:]):continue
 if 3 <= int(name[:2]) <= 14:
  # Translate close-ups by the change in centre and scale for the new outline.
  import math
  dx,dy,dz=map(float,pan.split(','))
  angle=math.radians(float(rot.split(',')[1]))
  pan=f'{(dx-17/8*math.cos(angle))*96/99},{dy*96/99},0'
  zoom*=99/96
 if 'preview' in str(dest):w,h=w//3,h//3
 print(name,flush=True)
 cmd=['kicad-cli','pcb','render','-w',str(w),'-h',str(h),'--rotate',' '+rot,'--zoom',str(zoom),'--pan',' '+pan,'--background','opaque','--light-camera','0.36','--light-top','0.58','--side','bottom' if name[:2] in ['02','15'] else 'top','--floor','-o',str(dest/(name+'.png')),'quantz_m1.kicad_pcb']
 sp.run(cmd,check=True,stdout=sp.DEVNULL)
# A disposable board copy hides only model references. It never overwrites the project.
import tempfile,re
with tempfile.TemporaryDirectory() as tmp:
 bare=Path(tmp)/'bare.kicad_pcb'
 board=Path('quantz_m1.kicad_pcb').read_text()
 bare.write_text(re.sub(r'\(model "[^"]+"',r'(model "absent.wrl"',board))
 for i,name,angle,side in [(16,'bare-front','27,0,-18','top'),(17,'bare-back','333,0,20','bottom')]:
  if len(sys.argv)>2 and i not in map(int,sys.argv[2:]):continue
  print(name,flush=True)
  sp.run(['kicad-cli','pcb','render','-w','1260','-h','1500','--rotate',angle,'--perspective','--zoom','.63','--light-camera','0.36','--light-top','0.58','--side',side,'--floor','--background','opaque','-o',str(dest/f'{i}-{name}.png'),str(bare)],check=True,stdout=sp.DEVNULL)
