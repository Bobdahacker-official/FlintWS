"""Generate sheet and local symbol library on a 50 mil grid. All terminals are passive netlist blocks."""
from pathlib import Path
import pcbnew as p, json, re,uuid,collections
b=p.LoadBoard('quantz_m1.kicad_pcb'); db=json.load(open('parts.json'));pins=json.load(open('pins.json'))
u=lambda:str(uuid.uuid4())
root=str(uuid.uuid5(uuid.NAMESPACE_URL,'quantzm1:F'));lib=[];objects=[];done=set()
def fx(h,extra=''):return f'(effects (font (size {h} {h})) {extra})'
def title(s,x,y,h=2):
 objects.append(f'(text "{s}" (at {x} {y} 0) {fx(h,"(justify left)")} (uuid {u()}))')
def box(x,y,w,h):
 objects.append(f'(rectangle (start {x} {y})(end {x+w} {y+h})(stroke (width 0.25)(type default)(color 78 115 129 1))(fill (type none))(uuid {u()}))')
def line(x,y,a,c):return f'(polyline (pts (xy {x} {y})(xy {a} {c}))(stroke (width 0.3)(type default))(fill (type none)))'
names={r:pins[k] for r,k in zip(['U1','U2','U5','U8','U9','D7','J4'],['STM32H743VITx','LAN8720A','MCP73831-2-OT','SN65HVD230','SN65HVD230','WS2812B-2020','Micro_SD_Card_Det2'])}
def pinlabels(refs,labels):
 for r in refs.split():names[r]=dict(enumerate(labels.split(),1));names[r]={str(k):v for k,v in names[r].items()}
pinlabels('A1','D0 D1 IO4_TX IO5_RX D4 D5 D6 D7 D8 D9 D10 3V3 GND 5V')
pinlabels('U11','B2 GND VCCA A2Y A1 OE VCCB B1Y')
pinlabels('D8','K A')
pinlabels('U12','TS BAT BAT /CE EN2 EN1 /PGOOD GND /CHG OUT OUT ILIM IN TMR ITERM ISET EP')
pinlabels('U13','GND /RESET VDD')
pinlabels('U14 U15','D2 CS CLK GND MOSI MISO D1 VDD')
pinlabels('U16','32KHZ VCC /INT /RST GND VBAT SDA SCL')
pinlabels('J11','POS NEG')
pinlabels('Q3 Q4 Q5','G S D')
pinlabels('D9 D10','K A')
pinlabels('U6','VINA GND FB VOUT VOUT L2 L2 L1 L1 VIN VIN EN PS/SYNC PG PGND')
pinlabels('U3 U4','IO1 GND IO2 IO2 VBUS IO1')
pinlabels('U7','IO3 VCC RESET NC NC NC CS IO1 IO2 GND NC NC NC NC IO0 CLK')
pinlabels('U10','RO /RE DE DI GND A B VCC')
pinlabels('J3','TD+ TD- RD+ TCT RCT RD- NC CHS GRN+ GRN- YEL- YEL+');names['J3']['SH']='SHIELD'
pinlabels('J5 J6','CANH CANL GND');pinlabels('J7','A B GND');pinlabels('J8','BAT+ BAT-')
pinlabels('J9','CLK GND IO');pinlabels('Y1 Y2','X1 CASE X2 CASE');pinlabels('Q1 Q2','G S D')
pinlabels('D1 D2 D3 D4 D5 D6','K A');pinlabels('JP1 JP2','RD CC RP')
for r in ('J1','J2'):
 names[r]={k:('SHIELD' if k=='S1' else {'1':'GND','4':'VBUS','5':'CC','6':'D+','7':'D-','8':'SBU','9':'VBUS','12':'GND'}[k[1:]]) for k in [a.GetNumber() for a in b.FindFootprintByReference(r).Pads() if a.GetNumber()]}
def add(ref,X,Y):
 assert ref not in done;done.add(ref)
 data=db[ref];f=b.FindFootprintByReference(ref);val=f.GetValue();fp=data['fp'];mpn=data['mpn']
 pads={a.GetNumber():('' if a.GetNetname().startswith('unconnected-') else a.GetNetname()) for a in f.Pads() if a.GetNumber()}
 keys=sorted(pads,key=lambda k:(k[0] if k.isalpha() else '',int(''.join(a for a in k if a.isdigit()) or 99)))
 k=(len(keys)+1)//2; halves=[keys[:k],keys[k:]]
 short=len(keys)<=2
 w=2.54 if short else (17.78 if ref.startswith('U') else 10.16)
 h=1.27 if short else (k+0.5)*1.27
 pref=re.match('[A-Z]+',ref)[0]
 props=[('Reference',pref),('Value',val),('Footprint',fp),('MPN',mpn)]
 symbol=f'(symbol "{ref}" (pin_names (offset 0.7)) (in_bom yes)(on_board yes)'
 for i,(a,v) in enumerate(props):symbol+=f'(property "{a}" "{v}" (at 0 0 0) {fx(1.27,"hide" if i>=2 else "")})'
 if pref=='C':
  draw=line(-.5,-1.55,-.5,1.55)+line(.5,-1.55,.5,1.55)+line(-w,0,-.5,0)+line(.5,0,w,0)
 else:draw=f'(rectangle (start {-w} {h})(end {w} {-h})(stroke (width 0.22)(type default))(fill (type background)))'
 symbol+=f'(symbol "{ref}_0_1" {draw})(symbol "{ref}_1_1"'
 x,y=round(X/1.27)*1.27,round(Y/1.27)*1.27
 uid=str(uuid.uuid5(uuid.NAMESPACE_URL,'quantzm1:'+ref))
 inst=f'(symbol (lib_id "Quantz:{ref}") (at {x:.2f} {y:.2f} 0) (unit 1)(in_bom yes)(on_board yes)(dnp no)(uuid {uid})'
 for i,(a,v) in enumerate(props):
  ty=y-h-2.2 if i==0 else y+h+2.2
  inst+=f'(property "{a}" "{ref if i==0 else v}" (at {x:.2f} {ty:.2f} 0) {fx(1.27,"hide" if i>=2 else "")})'
 for side,ks in enumerate(halves):
  for row,num in enumerate(ks):
   xx=(w+3.81)*(2*side-1);yy=(k-1-2*row)*1.27
   nm=names.get(ref,{}).get(num,'~')
   symbol+=f'(pin passive line (at {xx:.2f} {yy:.2f} {side*180})(length 3.81)(name "{nm}" {fx(1.05)})(number "{num}" {fx(.95)}))'
   inst+=f'(pin "{num}" (uuid {u()}))'
   at=f'{x+xx:.2f} {y-yy:.2f}'
   if pads[num]:
    j="right" if side==0 else "left"
    objects.append(f'(global_label "{pads[num]}" (shape bidirectional) (at {at} {180-side*180})(effects(font(size 1.27 1.27))(justify {j}))(uuid {u()}))')
   else:objects.append(f'(no_connect (at {at})(uuid {u()}))')
 lib.append(symbol+'))')
 inst=inst.replace('(in_bom yes)','(in_bom no)') if not mpn else inst
 objects.append(inst+f'(instances(project "quantz_m1"(path "/{root}"(reference "{ref}")(unit 1)))))')
def panel(i,label,caption):
 global x,y
 x=15+270*(i%3);y=30+172*(i//3)
 box(x,y,265,166);title('%02d   /   '%(i+1)+label,x+6,y+7,2.65);title(caption,x+6,y+15,1.55)
def at(r,dx,dy):add(r,x+dx,y+dy)
def cells(refs,X,Y,cols,dx=51,dy=17):
 for i,r in enumerate(refs.split()):at(r,X+(i%cols)*dx,Y+(i//cols)*dy)
title('QUANTZ   /   M1     •     STM32H743VIT6',15,18,4.5)
title('REV F     /     PIN CONNECTIONS     /     4 LAYERS',639,18,2.7)
panel(0,'PROCESSOR','25 MHz HSE    /    internal LDO    /    3.3 V analog reference')
at('U1',48,92);at('Y1',154,34);cells('C15 C16',151,56,2,65)
cells('C1 C2 C3 C4 C5 C6 C7 C8 C9 C10 C11 C12 C13 C14 R1',112,85,3,59,16)
panel(1,'ETHERNET','RMII    /    50 MHz clock from PHY    /    address 0    /    10 and 100 Mb/s')
at('U2',51,47);at('J3',145,44);at('Y2',222,43)
cells('R2 R3 R4 R5 R6 R7 R8 R9 R10 R11 R12 R13 C17 C18 C19 C20 C21 C22 C23 C24 C25 C26 C27 C28 C29',30,83,5,51,17)
panel(2,'USB TYPE-C','Full speed on both controllers    /    JP1 and JP2 close 1–2 for device mode    /    JP3 open')
for j in range(2):
 at('J'+str(j+1),45,45+52*j);at('U'+str(j+3),132,45+52*j)
cells('R14 R15 F1 JP3',192,36,2,46,22)
cells('JP1 JP2',190,99,2,48);cells('Q1 Q2 R20 R21',35,130,4,65);cells('R16 R17 R18 R19',35,151,4,65)
panel(3,'POWER PATH','One protected cell    /    500 mA input limit    /    fixed 3.3 V buck-boost')
at('U12',47,45);at('J8',123,43);at('U6',203,46)
cells('D1 R23 R24 R25 R26 R27 R28 C30 C31 C32 C33 C34 C35 C36 C37 C38 L1',31,83,5,51,21)
panel(4,'STORAGE','1 Gbit serial NOR    /    SDMMC1 in 4-bit mode    /    card detect active low')
at('U7',68,51);at('J4',196,51)
cells('R29 R30 R31 C39 R32 R33 R34 R35 R36 R37 C40 C41',42,93,4,61,26)
panel(5,'FIELD BUSES','Classic CAN physical layer    /    half-duplex RS-485    /    close only end terminations')
for i in range(3):
 a=45+87*i
 for k,r in enumerate([['U8','U9','U10'],['J5','J6','J7'],['JP4','JP5','JP6'],['R39','R41','R43'],['R38','R40','R42'],['C42','C43','C44']]):at(r[i],a,[40,70,93,112,131,150][k])
panel(6,'CONTROLS AND DEBUG','SWD    /    active-low reset and user input    /    hold BOOT during reset for boot selection')
cells('SW1 SW2 SW3 R44',36,42,4,64);cells('R45 R46 R47',40,77,3,63);cells('D4 D5 D6',40,101,3,63);at('D7',66,136);at('C45',130,136);at('J9',209,136)
panel(7,'EXPANSION AND TEST','Header order follows the board, starting at the USB end. VBUS1 is the input from J1.')
at('JH1',63,56);at('JH2',193,56)
cells('TP1 TP2 TP3 TP4 TP5 TP6 TP7',38,105,4,60,29)
panel(8,'WIRELESS AND MOUNTING','TP12 to modified A1 BAT+. A1 USB3 has priority. PC7 high enables data.')
at('A1',43,38)
at('U11',137,38)
at('TP12',222,38)
cells('C46 C47 R48 C48',28,65,5,52)
cells('TP8 TP9 TP10 TP11',36,87,4,62)
cells('MH1 MH2 MH3 MH4 MH5 MH6',21,110,6,44)
cells('FID1 FID2 FID3',42,132,3,79)
title('A1 left-facing USB-C   /   USART1 PA9 to IO5, PA10 from IO4   /   external 2.4 GHz antenna',x+9,y+154,1.75)
panel(9,'POWER CONTROL','PE15 power hold   /   PE14 button active low   /   U13 clamps DRIVE below 3.08 V')
cells('U13 Q3 Q4 Q5',35,36,4,64)
cells('SW4 D9 D10 R49 R50 R51 R52 R53 R54 R55 R56 R57 C49 C50 C51 C58',35,69,4,63,24)
panel(10,'ONBOARD FLASH','Shared SPI clock and data   /   separate active-low selects')
at('U14',66,47);at('U15',186,47)
cells('R58 R59 R60 C52 C53 C54 C55',35,95,4,62,33)
panel(11,'TIMEKEEPING','Independent 3 V primary cell   /   open-drain bus on PE7 and PE8')
at('U16',64,45);at('J11',176,45)
cells('R61 R62 C56 C57',35,92,4,62)
assert done==set(db),set(db)-done
Path('Quantz.kicad_sym').write_text('(kicad_symbol_lib (version 20231120)(generator quantz)\n'+'\n'.join(lib)+')')
sheet=f'(kicad_sch (version 20231120)(generator quantz)(uuid {root})(paper "A0")(title_block(title "Quantz M1   /   STM32H743")(rev "F")(company "QUANTZ"))(lib_symbols '
sheet+='\n'.join(v.replace('(symbol "','(symbol "Quantz:',1) for v in lib)+')\n'+'\n'.join(objects)+'\n(sheet_instances(path "/"(page "1"))))'
Path('quantz_m1.kicad_sch').write_text(sheet)
