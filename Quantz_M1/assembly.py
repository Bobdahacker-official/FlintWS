"""Build an A3 assembly guide from the KiCad plot, footprint origins and pad envelopes."""
import json,re
from reportlab.pdfgen import canvas
from reportlab.lib.pagesizes import A3,landscape
from reportlab.lib.colors import HexColor as C
db=json.load(open('parts.json'));pads=json.load(open('docs/lands.json'))
d=canvas.Canvas('docs/assembly.pdf',pagesize=landscape(A3))
d.setTitle('Quantz M1 | Rev E | Assembly guide')
navy='#14283C';teal='#00695E';slate='#456173';amber='#D07616';ice='#EBF2F5'
def txt(x,y,s,size=12,color=navy,b=False,anchor='left'):
 d.setFillColor(C(color));d.setFont('Helvetica-Bold' if b else 'Helvetica',size)
 {'left':d.drawString,'right':d.drawRightString,'center':d.drawCentredString}[anchor](x,y,s)
def bar(x,y,w,h,c):
 d.setFillColor(C(c));d.rect(x,y,w,h,stroke=0,fill=1)
def head(w,h,title,num):
 bar(0,h-7,w,7,teal);txt(40,h-38,'QUANTZ   /   M1      +      REV E',11,teal,True)
 txt(w-40,h-38,'STM32H743VIT6      /      ASSEMBLY     %02d   OF   02'%num,10,slate,True,'right')
 txt(40,h-73,title,26,navy,True)
 bar(40,41,w-80,.8,slate);txt(40,23,'99 x 96 mm     /     1.60 mm FR-4     /     ENIG     /     COMPONENT SIDE',9,slate,True)
 txt(w-40,23,'DIMENSIONS IN mm     /     DO NOT SCALE',9,slate,True,'right')
w,h=landscape(A3);head(w,h,'Assembly & interface setup',1)
d.drawImage('docs/top.png',35,157,99*5.05,96*5.05,mask='auto')
txt(40,126,'USB3   /   XIAO ESP32C3',12,teal,True)
txt(40,105,'Mount USB-C facing left. Connect the external antenna. Fit J10 for J1 power.',11,slate)
txt(40,85,'Remove the J10 shunt before connecting USB3. TP9 is radio TX, TP10 is RX.',11,slate)
x=550
def section(y,title,lines):
 bar(x,y-6,w-x-40,27,ice);txt(x+10,y+2,title,13,teal,True)
 for j,(key,line) in enumerate(lines):
  yy=y-28-j*22;txt(x+10,yy,key,11,navy,True);txt(x+131,yy,line,11,slate)
section(725,'01    /    Populate the top side',[
 ('137 placements','129 SMT positions, including two USB-C receptacles with through-hole tabs.'),
 ('Through-hole','Fit J3, J5 - J7, JH1 - JH2, J10 and A1 on headers after reflow.'),
 ('Exposed pads','U2 and U6 each have two thermal vias. Specify filled, copper-capped vias.'),
 ('Mounting','Use six M2 fasteners. All plated mounting rings connect to circuit ground.')])
section(587,'02    /    Select the role of USB-C 2 with power removed',[
 ('Device default','Bridge pads 1-2 on both JP1 and JP2. Leave JP3 open. J1 or VSYS supplies power.'),
 ('Host option','Remove both 1-2 links. Bridge 2-3 on JP1 and JP2, then close JP3.'),
 ('Inspection','Check continuity on both selectors. Never short all three pads together.'),
 ('Host supply','Feed regulated 5 V at VSYS, assert PC6 and measure VBUS2 under load.'),
 ('Limits','Manual host bench mode only. No automatic attach detection or 5 V boost.')])
section(426,'03    /    Wire the edge connectors in pin-number order',[
 ('J1   /   J2','USB-C 1 is the 5 V input and FS device. USB-C 2 uses the second FS PHY.'),
 ('J3   /   J4','10/100 Ethernet with integrated magnetics. Insert microSD at the opposite edge.'),
 ('J5   /   J6','CAN1 and CAN2 each use H, L, GND. Close JP4 or JP5 for 120 ohms at a bus end.'),
 ('J7','RS-485 uses A, B, GND. JP6 selects 120 ohms. PD10 high enables transmit.'),
 ('J8','Protected 1S LiPo only. Pin 1 is positive, pin 2 is ground. Check cable polarity.'),
 ('J9','SWCLK, ground, SWDIO. Connect reset separately at TP5. Use 3.3 V logic.')])
section(242,'04    /    First power-up',[
 ('Inspect','Remove the cell, card and peripheral cables. Check the power rails for shorts.'),
 ('Supply','Use a current-limited 5 V supply at J1. Check TP4, TP3, then TP1 against TP2.'),
 ('TP1 - TP7','3V3, GND, VSYS, VBUS1, NRST, SWDIO, SWCLK from left to right.'),
 ('Programming','Connect SWD and read the device ID. Hold BOOT while resetting for ROM boot.'),
 ('Functional test','Exercise each USB device separately, then Ethernet, storage and the field buses.'),
 ('Charging','Budget 500 mA for the cell in addition to the board load. Monitor U5 temperature.')])
d.showPage();d.setPageSize(A3);w,h=A3;head(w,h,'Placement map',2)
txt(40,h-96,'Component side up. Gold marks pad 1 or A1. Blue labels identify solder links. Pad shapes show bounding boxes.',11,slate)
k=7.78;x0=(w-k*99)/2;y0=h-180
def pt(x,y):return x0+k*x,y0-k*y
d.setStrokeColor(C(slate));d.setFillColor(C('#F6F9FB'));d.setLineWidth(1)
p=d.beginPath();p.moveTo(*pt(36,0))
for a in json.load(open('rev_e.json'))['outline'][1:]:p.lineTo(*pt(*a))
p.close();d.drawPath(p,stroke=1,fill=1)
for ref,lands in pads.items():
 for num,x,y,ww,hh in lands:
  color='#F2B354' if num in ('1','A1') and ref[0] in 'UQJYDS' else '#CAD8E0'
  if ref.startswith('MH'):
   xx,yy=pt(db[ref]['x'],db[ref]['y']);d.setFillColor(C('#CBD6DC'));d.circle(xx,yy,k*2.2,stroke=0,fill=1)
  else:bar(*pt(x,y+hh),ww*k,hh*k,color)
labels=[]
for ref,v in db.items():
 x,y=v['x'],v['y']
 if ref in ['J5','J6','J7']:x+=2.54;y-=2.2
 if ref.startswith('JH'):y-=2.2
 if ref=='J3':x-=4.45;y-=8
 if ref.startswith('TP'):y-=1.14
 if ref.startswith('JP'):y+=1.49
 if ref in ['D1','D4','D5','D6']:y-=.92
 if ref=='C38':x-=0.6
 if ref=='J9':x-=2.25
 if ref=='J8':x-=1.18
 if ref=='J4':x-=.7
 xx,yy=pt(x,y)
 size=11 if ref in ['U1','U7','J3','J4','J1','J2','J8'] else 7 if ref[0] in 'JUS' else 6.4
 color='#1261AA' if ref.startswith('JP') else teal if ref[0] in 'CRL' else navy
 for step in sorted(range(-17,18),key=abs):
  a=d.stringWidth(ref,'Helvetica-Bold',size)/2+1.2;b=size*.61
  r=(xx-a,yy+step-b,xx+a,yy+step+b)
  if not any(r[0]<u[2] and u[0]<r[2] and r[1]<u[3] and u[1]<r[3] for u in labels):break
 else:raise ValueError(ref)
 if abs(step)>4:print(ref,step)
 labels.append(r)
 bar(r[0],r[1],2*a,2*b,'#FFFFFF')
 txt(xx,yy+step-size*.35,ref,size,color,True,'center')
d.showPage();d.save()
