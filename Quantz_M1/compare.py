"""Compare all numbered schematic terminals including no-connects and repeated physical pads."""
import pcbnew as p,sexpdata as sx,json,collections,sys,csv
b=p.LoadBoard('quantz_m1.kicad_pcb');tree=sx.loads(open('docs/schematic.net').read())
def sub(node,key):return [x for x in node if isinstance(x,list) and str(x[0])==key]
def one(node,key):return sub(node,key)[0]
board={};sch={};db=json.load(open('parts.json'))
refs=set();allnets=collections.Counter()
for f in b.GetFootprints():
 r=f.GetReference();refs.add(r)
 for a in f.Pads():
  if not a.GetNumber():continue
  k=(r,a.GetNumber());v=a.GetNetname();v='' if v.startswith('unconnected-') else v
  assert board.setdefault(k,v)==v,k
for x in sub(one(tree,'nets'),'net'):
 name=one(x,'name')[1]
 if name.startswith('unconnected-'):
  assert len(sub(x,'node'))==1 and 'no_connect' in one(one(x,'node'),'pintype')[1]
  name=''
 for t in sub(x,'node'):
  k=one(t,'ref')[1],one(t,'pin')[1]
  assert k not in sch
  sch[k]=name
srefs={one(x,'ref')[1] for x in sub(one(tree,'components'),'comp')}
print('References',len(refs),'reference differences',refs^srefs)
diff=[(k,sch.get(k),board.get(k)) for k in sch.keys()|board.keys() if sch.get(k)!=board.get(k)]
print('Logical pins',len(board),'nets',len(set(board.values())-{''}),'no-connects',list(board.values()).count(''),'differences',len(diff));print(diff)
assert not diff and refs==srefs==set(db)
for k,v in board.items():
 val=db[k[0]]['pads'].get(k[1],'-')
 assert (v or '-')==val,(k,v,val)
tr=b.GetTracks()
print('Tracks',sum(t.GetClass()=='PCB_TRACK' for t in tr),'vias',sum(t.GetClass()=='PCB_VIA' for t in tr),'footprints',len(refs))
print('Singletons',[k for k,v in collections.Counter(board.values()).items() if v==1])
with open('docs/net_lengths.csv','w') as out:
 w=csv.writer(out);w.writerow(['Net','Copper_mm','Through_vias','Layers'])
 for name in sorted(set(board.values())-{''}):
  a=[t for t in tr if t.GetNetname()==name]
  line=[t for t in a if t.GetClass()=='PCB_TRACK']
  w.writerow([name,round(sum(t.GetLength() for t in line)/1e6,3),len(a)-len(line),' '.join(sorted(set(b.GetLayerName(t.GetLayer()) for t in line)))])
