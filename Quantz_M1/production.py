"""Group the BOM and check the placement data against the part database."""
import csv,json,collections,re,sys
from pathlib import Path
D=Path('docs')
db=json.load(open('parts.json')); rows=list(csv.DictReader(open(D/'kicad_positions.csv')))
pos={r['Ref']:r for r in rows};mounted={r for r,a in db.items() if a['mpn']}
assert set(pos)==mounted|{'FID1','FID2','FID3'} and len(rows)==len(pos)
groups=collections.defaultdict(list)
with open(D/'placement.csv','w') as fo:
 w=csv.writer(fo);w.writerow([*rows[0],'Mount','Manufacturer','MPN'])
 for r,a in db.items():
  if r not in mounted:continue
  q=pos[r];assert abs(a['x']-float(q['PosX']))<.001 and abs(a['y']+float(q['PosY']))<.001 and a['val']==q['Val'] and q['Package']==a['fp'].split(':')[1],r
  mount='THT' if r in ('J3','J5','J6','J7','JH1','JH2','J10','A1') else 'SMD'
  w.writerow([*q.values(),mount,a['mfr'],a['mpn']])
  groups[a['val'],q['Package'],a['mfr'],a['mpn'],mount].append(r)
with open(D/'bom.csv','w') as fo:
 w=csv.writer(fo);w.writerow('Item Qty Value Footprint Manufacturer MPN Mount References'.split())
 for i,(k,refs) in enumerate(groups.items(),1):
  assert all(k);w.writerow([i,len(refs),*k,', '.join(refs)])
assert set(sum(groups.values(),[]))==mounted and sum(map(len,groups.values()))==len(mounted)
print(len(groups),'BOM groups,',len(mounted),'components,',sum(len(v) for k,v in groups.items() if k[-1]=='SMD'),'SMD')
