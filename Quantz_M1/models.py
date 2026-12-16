"""Small presentation models for parts without packaged STEP geometry, coordinates in mm."""
from pathlib import Path
import re
out=Path('models');out.mkdir(exist_ok=True)
silver=(.73,.76,.8);dark=(.085,.09,.1);black=(.025,.03,.04);gold=(.94,.66,.17);ivory=(.92,.9,.83)
def box(x,y,z,w,d,h,c):
 pts=[(x+i*w*.5,-y+j*d*.5,z+k*h) for k in [0,1] for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
 triples=', '.join(' '.join(f'{e/2.54:.5f}' for e in q) for q in pts)
 return 'Shape { appearance Appearance { material Material { diffuseColor %g %g %g specularColor 0.22 0.22 0.22 shininess 0.6 } } geometry IndexedFaceSet { solid FALSE coord Coordinate { point [ '%c+triples+' ] } coordIndex [ 0,3,2,1,-1, 4,5,6,7,-1, 0,1,5,4,-1, 1,2,6,5,-1, 2,3,7,6,-1, 3,0,4,7,-1 ] } }\n'
def model(k,g):
 (out/(k+'.wrl')).write_text('#VRML V2.0 utf8\n'+g)
def ic(w,d,n):
 g=box(0,0,.05,w,d,.9,dark)+box(-w*.36,-d*.33,.95,.27,.27,.01,(.38,.4,.42))
 for i in range(n):
  for j in [-1,1]:
   g+=box(j*w*.5,(i-(n-1)/2)*.5,0,.23,.23,.2,silver)
   if n==6:g+=box((i-2.5)*.5,j*d*.5,0,.23,.23,.2,silver)
 return g
model('PHY',ic(4,4,6));model('DSJ',ic(3,4,7))
model('RGB',box(0,0,0,2,2,.77,ivory)+box(0,0,.77,1.48,1.48,.06,(.9,.85,.69)))
model('XFL',box(0,0,0,4,4,2,(.19,.19,.2))+box(-1.2,0,0,1.1,3.9,.19,silver)+box(1.2,0,0,1.1,3.9,.19,silver))
g=box(0,1,.05,8.8,6.9,.2,silver)+box(0,1,3.04,8.8,6.9,.2,silver)+box(0,-2.02,.25,8.4,1.85,2.79,dark)
for j in [-1,1]:
 g+=box(j*4.32,1,.2,.22,6.9,2.9,silver)
 g+=box(j*2.84,.6,3.245,.5,1.8,.01,dark)
g+=box(0,1,1.37,6.5,5.1,.58,black)
for i in range(12):g+=box((i-5.5)*.49,1.25,1.95,.23,4.3,.025,gold)
model('USB',g)
g=box(4.44,6.45,13.18,16,21.4,.32,silver)+box(4.44,1.0,.2,15.85,10.5,13,dark)+box(4.44,6.45,.03,16,21.4,.35,silver)
for x in [-3.46,12.34]:g+=box(x,6.45,.18,.25,21.4,13.1,silver)
for j in [-1,1]:
 g+=box(4.44+j*7.13,14,.38,1.4,6.2,12.8,dark)+box(4.44+j*4.8,14,10.7,4.4,6,2.4,dark)
 g+=box(4.44+j*5.65,16.8,11,2.25,.9,1.65,(.2,.69,.32) if j<0 else (.99,.75,.17))
 for i in range(2):g+=box(4.44+j*(2.2+3*i),3.5,13.5,.53,4,.02,(.34,.36,.37))
for i in range(8):g+=box(4.44+(i-3.5)*1.02,11,2,.4,8,.38,gold)
model('MagJack',g)
g=box(0,-1.68,.12,7.9,2,4.22,ivory)+box(0,1.55,4.16,7.9,6.7,.5,ivory)+box(0,2,.1,7.9,6,.44,ivory)
for j in [-1,1]:
 g+=box(j*3.65,1.7,.2,.67,6.4,4.35,ivory)+box(j,1.4,2,.5,5,.48,silver)+box(j*3.5,2,.1,.85,3.7,.42,silver)
model('Battery',g)
g=box(0,0,.1,5.9,2.8,.45,ivory)
for j in [-1,1]:g+=box(0,j*1.25,.5,5.9,.35,2.27,ivory)+box(2.52*j,0,.5,.92,2.4,2.27,ivory)
for x in [-1,0,1]:g+=box(x,0,.4,.23,.32,1.99,silver)
model('SWD',g)
f=Path('quantz_m1.kicad_pcb');s=f.read_text()
for key,k in [('HR911105A','MagJack'),('S2B-PH-SM4','Battery'),('BM03B-SRSS','SWD'),('31-M-12','USB'),('XxL4020','XFL'),('WS2812B','RGB'),('VQFN-24-1EP','PHY')]:
 s=re.sub(r'\(model "[^"]*'+key+r'[^"]*\.step"',lambda m:'(model "${KIPRJMOD}/models/'+k+'.wrl"',s)
if 'models/DSJ.wrl' not in s:
 s=s.replace('(footprint "Quantz:DSJ-14"','(footprint "Quantz:DSJ-14"')
 i=s.index('\n\t)',s.index('(footprint "Quantz:DSJ-14"'))
 s=s[:i]+'\n\t\t(model "${KIPRJMOD}/models/DSJ.wrl" (offset (xyz 0 0 0))(scale (xyz 1 1 1))(rotate (xyz 0 0 0)))'+s[i:]
if '(stackup' not in s:
 s=s.replace('(setup\n','''(setup
        (stackup
            (layer "F.SilkS" (type "Top Silk Screen") (color "White"))
            (layer "F.Paste" (type "Top Solder Paste"))
            (layer "F.Mask" (type "Top Solder Mask") (color "Black") (thickness 0.01))
            (layer "F.Cu" (type "copper") (thickness 0.035))
            (layer "dielectric 1" (type "prepreg") (thickness 0.11) (material "FR4") (epsilon_r 4.2) (loss_tangent 0.02))
            (layer "In1.Cu" (type "copper") (thickness 0.0175))
            (layer "dielectric 2" (type "core") (thickness 1.255) (material "FR4") (epsilon_r 4.2) (loss_tangent 0.02))
            (layer "In2.Cu" (type "copper") (thickness 0.0175))
            (layer "dielectric 3" (type "prepreg") (thickness 0.11) (material "FR4") (epsilon_r 4.2) (loss_tangent 0.02))
            (layer "B.Cu" (type "copper") (thickness 0.035))
            (layer "B.Mask" (type "Bottom Solder Mask") (color "Black") (thickness 0.01))
            (layer "B.Paste" (type "Bottom Solder Paste"))
            (layer "B.SilkS" (type "Bottom Silk Screen") (color "White"))
            (copper_finish "ENIG") (dielectric_constraints no))
''')
f.write_text(s)
# Simplified pin-mounted XIAO carrier with the USB connector facing the left edge.
radio = box(0, 0, 3.5, 21, 17.8, 1.2, (.04, .19, .17))
radio += box(-7.9, 0, 4.7, 7, 8.9, 3.2, silver)
radio += box(-11.41, 0, 5, .04, 7.9, 2.5, dark)
radio += box(-11.45, 0, 6, .04, 6.5, .5, silver)
radio += box(3, 0, 4.7, 10.5, 11.5, 1.9, silver)
radio += box(9, 0, 4.7, 2, 2, 1, gold)
for side in (-1, 1):
 radio += box(0, side * 7.62, .5, 17.78, 2.5, 3, black)
 for i in range(-3, 4):
  radio += box(i * 2.54, side * 7.62, -1.8, .64, .64, 7.3, gold)
 radio += box(-5, side * 5.6, 4.7, 3.2, 1.6, 1.1, black)
model('XIAO_C3', radio)
if 'models/XIAO_C3.wrl' not in s:
 i = s.index('\n\t)',s.index('(footprint "Quantz:XIAO_C3_THT"'))
 s = s[:i]+'\n\t\t(model "${KIPRJMOD}/models/XIAO_C3.wrl" (offset (xyz 0 0 0))(scale (xyz 1 1 1))(rotate (xyz 0 0 0)))'+s[i:]
 f.write_text(s)
model('MK_STP',box(0,0,.05,8,6.6,.85,black)+box(-3.3,2.6,.90,.38,.38,.02,silver))
