"""Finish remaining point-to-point escapes using a fine grid and shortest paths."""
import pcbnew as p,shapely as S,numpy as np,ctypes as ct,os,json,subprocess,sys
from shapely.geometry import LineString,Point,Polygon,box
from pcbnew import FromMM as mm
P=ct.c_void_p
solve=ct.CDLL(os.environ.get('QUANTZ_SOLVER','../path.so')).solve
solve.argtypes=[ct.c_int]*3+[P,ct.c_int,ct.c_int,P]
W,H=1981,1921
n=W*H
def xy(v):return v.x/1e6,v.y/1e6
def V(x,y):return p.VECTOR2I(mm(x),mm(y))
layers=[p.F_Cu,p.B_Cu,p.In2_Cu]
def obstacles(b, wing=False):
 obs=[]
 for f in b.GetFootprints():
  if wing and f.GetPosition().x>mm(80 if wing=='usb' else 50):continue
  for pad in f.Pads():
   a=pad.GetEffectivePolygon(p.F_Cu)
   if not a.OutlineCount():continue
   o=a.Outline(0);g=Polygon([xy(o.CPoint(j)) for j in range(o.PointCount())]).buffer(0)
   if g.is_empty:continue
   obs.append((g,pad.GetNetname(),[0,1,2] if pad.GetDrillSize().x else [0],'pad'))
 for t in b.GetTracks():
  if wing and min(t.GetStart().x,t.GetEnd().x)>mm(80 if wing=='usb' else 46):continue
  if t.GetClass()=='PCB_VIA':obs.append((Point(xy(t.GetPosition())).buffer(.25),t.GetNetname(),[0,1,2],'via'))
  else:obs.append((LineString([xy(t.GetStart()),xy(t.GetEnd())]).buffer(t.GetWidth()/2e6),t.GetNetname(),[layers.index(t.GetLayer())],'trace'))
 return obs
def block(mask,g,ls):
 if g.is_empty:return
 x,y,u,v=g.bounds;a=max(int(x*20),0);c=max(int(y*20),0);d=min(int(u*20)+2,W);e=min(int(v*20)+2,H)
 cells=S.intersects_xy(g,np.arange(a,d)[None,:]*.05,np.arange(c,e)[:,None]*.05)
 for i in ls:mask[i,c:e,a:d]|=cells
def route(b,net,src,dst,L,width,wing=False):
 mask=np.zeros((4,H,W),np.uint8)
 for g,k,ls,kind in obstacles(b,wing):
  if wing:
   lo,top,hi,bot=g.bounds
   if wing=='usb' and (lo>76 or hi<46 or top>24):continue
   if wing!='usb' and lo>45:continue
  if k!=net:
   block(mask,g.buffer(width/2+.156),ls)
   block(mask,g.buffer(.408),[3])
  elif kind!='trace':block(mask,g.buffer(.34),[3])
 for i in range(4):
  pad=13 if i==3 else 11
  mask[i,:pad,:]=mask[i,-pad:,:]=mask[i,:,:pad]=mask[i,:,-pad:]=1
  if wing:
   if wing=='usb':
    mask[i,:, :950]=mask[i,:,1500:]=mask[i,450:,:]=1
   else:
    mask[i,:,876:]=1
    for y in (0,96):block(mask,Point(0,y).buffer(3,quad_segs=1),[i])
   continue
  mask[i,:,1301-pad:]=1
  for x in [0,65]:
   for y in [0,96]:block(mask,Point(x,y).buffer(2.76,quad_segs=1),[i])
 block(mask,box(21.5,55.5,38.5,72.5),[3])
 def idx(a):return round(a[0]*20)+W*round(a[1]*20)+a[2]*n
 out=np.zeros(40000,np.int32);s,t=idx(src),idx(dst)
 if mask.ravel()[s] or mask.ravel()[t]:print('endpoint blocked',src,dst);return False
 count=solve(W,H,L,mask.ctypes.data,s,t,out.ctypes.data)
 if count<2:return False
 ids=out[:count].astype(int).tolist();ids=[v for j,v in enumerate(ids) if j==0 or j==count-1 or v-ids[j-1]!=ids[j+1]-v]
 path=[(i%W/20,i%n//W/20,i//n) for i in ids]
 print(net,'layers',sorted(set(z for x,y,z in path)),'mm',round(LineString([(x,y) for x,y,z in path]).length,2))
 for (x,y,z),(xx,yy,zz) in zip(path,path[1:]):
  if z!=zz:
   a=p.PCB_VIA(b);a.SetPosition(V(x,y));a.SetDrill(mm(.3));a.SetWidth(p.F_Cu,mm(.5))
  else:
   a=p.PCB_TRACK(b);a.SetLayer(layers[z]);a.SetWidth(mm(width));a.SetStart(V(x,y));a.SetEnd(V(xx,yy))
  a.SetNet(b.FindNet(net));b.Add(a)
 return True
def save(b):
 p.ZONE_FILLER(b).Fill(b.Zones());b.BuildConnectivity()
 p.SaveBoard('quantz_m1.kicad_pcb',b)
 import mkpro
if __name__=='__main__':
 import edits;edits.edit()
 b=p.LoadBoard('quantz_m1.kicad_pcb')
 for net,src,dst,L,w in json.load(open('escapes.json')):
  if not route(b,net,src,dst,L,w):print('FAILED',net)
 save(b)
