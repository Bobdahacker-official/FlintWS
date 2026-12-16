#!/usr/bin/python3
"""Generate the Rev D core retained as the first stage of the Rev E replay."""
import pcbnew as p, json, math, os, collections, pathlib, dsj
from pcbnew import FromMM as mm
dsj.generate()
cfg=json.load(open('cfg.json')); W,H,ch=[cfg[x] for x in ('W','H','CH')]
b=p.BOARD(); b.SetCopperLayerCount(4)
F,B=p.F_SilkS,p.B_SilkS
V=lambda x,y:p.VECTOR2I(mm(x),mm(y))
N={}; parts={}; fps={}; libs=set(); nums=collections.Counter()
def net(n):
 if n not in N:
  N[n]=p.NETINFO_ITEM(b,n);b.Add(N[n])
 return N[n]
def line(a,c,l=p.Edge_Cuts,w=.1):
 t=p.PCB_SHAPE(b);t.SetShape(p.SHAPE_T_SEGMENT);t.SetStart(V(*a));t.SetEnd(V(*c));t.SetLayer(l);t.SetWidth(mm(w));b.Add(t)
def txt(s,x,y,h=.8,l=F):
 t=p.PCB_TEXT(b);t.SetText(s);t.SetPosition(V(x,y));t.SetLayer(l);t.SetTextSize(V(h,h));t.SetTextThickness(mm(max(.105,h*.16)));t.SetMirrored(l==B);b.Add(t)
outline=[(ch,0),(W-ch,0),(W,ch),(W,H-ch),(W-ch,H),(ch,H),(0,H-ch),(0,ch)]
for a,c in zip(outline,outline[1:]+outline[:1]):line(a,c)
def part(ref,val,fp,x,y,rot,pn,mpn='',mfr=''):
 if ref.isalpha():nums[ref]+=1;ref+=str(nums[ref])
 assert ref not in parts
 lib,name=fp.split(':');libs.add(lib)
 d=os.path.abspath('Quantz.pretty') if lib=='Quantz' else '/usr/share/kicad/footprints/'+lib+'.pretty'
 f=p.FootprintLoad(d,name)
 assert f,fp
 f.SetFPID(p.LIB_ID(lib,name));f.SetReference(ref);f.SetValue(val);f.SetPosition(V(x,y));f.SetOrientationDegrees(rot)
 f.Reference().SetVisible(False);f.Value().SetVisible(False);b.Add(f)
 if isinstance(pn,str):pn=pn.split()
 if isinstance(pn,list):pn={str(i+1):n for i,n in enumerate(pn)}
 assert set(pn)<=set(q.GetNumber() for q in f.Pads()),(ref,pn)
 for pad in f.Pads():
  n=pn.get(pad.GetNumber())
  if n and n!='-':pad.SetNet(net(n))
 parts[ref]=dict(val=val,fp=fp,mpn=mpn,mfr=mfr,group=group,pads=pn,x=x,y=y,angle=rot)
 fps[ref]=f
 return f
G='GND';P='3V3'
def R(v,x,y,a,d,rot=0):
 code={'10k':'10K','5k1':'5K1','56k':'56K','100k':'100K','1k':'1K','2k':'2K','1k5':'1K5','49R9':'49R9','12k4':'12K4','330':'330R','120':'120R','22':'22R','1M':'1M','4k7':'4K7'}[v]
 return part('R',v,'Resistor_SMD:R_0603_1608Metric',x,y,rot,[a,d],'RC0603FR-07'+code+'L','Yageo')
def C(v,x,y,a=P,rot=0):
 size,mpn={'100n':('0402','CL05B104KO5NNNC'),'1u':('0402','CL05A105KA5NQNC'),'2u2':('0603','GRM188R71A225KE15D'),'10u':('0805','CL21A106KOQNNNE'),'4u7':('0603','GRM188R60J475KE19D'),'10n':('0402','CL05B103KB5NNNC'),'470p':('0402','GRM1555C1H471JA01D'),'15p':('0402','GRM1555C1H150JA01D'),'22u':('0603','GRM188R60J226MEA0D'),'10u6':('0603','GRM188R60J106ME84D')}[v]
 return part('C',v.replace('10u6','10u')+'F','Capacitor_SMD:C_'+size+'_'+{'0402':'1005','0603':'1608','0805':'2012'}[size]+'Metric',x,y,rot,[a,G],mpn,'Murata' if mpn.startswith('GR') else 'Samsung')
def sj(x,y,ns):
 return part('JP','SELECT' if len(ns)==3 else 'OPEN','Jumper:SolderJumper-%d_P1.3mm_Open_Pad1.0x1.5mm'%len(ns),x,y,0,ns)
def led(x,y,a,d,red=False):
 part('D','RED' if red else 'GREEN','LED_SMD:LED_0603_1608Metric',x,y,0,[d,a],'APT1608SURCK' if red else 'APT1608SGC','Kingbright')
def trace(n,pts,w=.18,layer=p.F_Cu):
 for a,c in zip(pts,pts[1:]):
  if a==c:continue
  t=p.PCB_TRACK(b);t.SetStart(V(*a));t.SetEnd(V(*c));t.SetLayer(layer);t.SetNet(net(n));t.SetWidth(mm(w));b.Add(t)
def via(n,x,y):
 v=p.PCB_VIA(b);v.SetPosition(V(x,y));v.SetWidth(p.F_Cu,mm(.5));v.SetDrill(mm(.3));v.SetNet(net(n));b.Add(v)
def pos(r,n):
 a=fps[r].FindPadByNumber(str(n)).GetPosition();return a.x/1e6,a.y/1e6
group='Mechanics'
for x,y in [(4,4),(61,4),(4,92),(61,92)]:part('MH','M2','MountingHole:MountingHole_2.2mm_M2_Pad',x,y,0,[G])
for x,y in [(2,8),(62,9),(4,86)]:part('FID','FID','Fiducial:Fiducial_1mm_Mask2mm',x,y,0,{})
group='Processor'
pins=json.load(open('pins.json'))['STM32H743VITx']
m={}; 
def assign(io,names):
 for k,n in zip(io.split(),names.split(),strict=True):
  assert k in pins.values() and k not in m,k
  m[k]=n
assign('VDD VBAT VSS VSSA VREF+ VDDA','3V3 3V3 GND GND 3V3 3V3')
assign('PA11 PA12 PB14 PB15 PC6','USB1_DM USB1_DP USB2_DM USB2_DP HOST_EN')
assign('PA1 PA2 PC1 PA7 PC4 PC5 PB11 PB12 PB13 PA3','REF_CLK MDIO MDC CRS_DV RXD0 RXD1 TX_EN TXD0 TXD1 PHY_RST')
assign('PD0 PD1 PB5 PB6 PD8 PD9 PD10','CAN1_RX CAN1_TX CAN2_RX CAN2_TX RS_TX RS_RX RS_DE')
assign('PC8 PC9 PC10 PC11 PC12 PD2 PD3','SD_D0 SD_D1 SD_D2 SD_D3 SD_CLK SD_CMD SD_CD')
assign('PB2 PB10 PD11 PD12 PE2 PD13','QS_CLK QS_CS QS_D0 QS_D1 QS_D2 QS_D3')
assign('PA13 PA14 PH0 PH1 PA0 PA8 PD4 PD5 PC0 PE3','SWDIO SWCLK HSE_IN HSE_OUT USER RGB LED_A LED_B BAT_ADC CHARGE')
pn={i:m.get(k,k) for i,k in pins.items()}
part('U1','STM32H743VIT6','Package_QFP:LQFP-100_14x14mm_P0.5mm',29,39,180,pn,'STM32H743VIT6','STMicroelectronics')
free=[k for k in pins.values() if k.startswith('P') and k not in m]
print('Free GPIO',len(free),free)
C('100n',38.9,40);C('100n',34.6,29.2);C('100n',23,29.2);C('100n',19.4,45.6,rot=90);C('100n',35,48.8)
C('100n',38.9,42.5);C('10u',39.7,46.2)
C('2u2',24.1,27.6, 'VCAP');C('2u2',18,45.6,'VCAP',90)
for y in (35,36.3):
 C('100n',38.9,y);C('1u',41,y)
C('100n',38.9,37.4,'NRST')
R('10k',31.9,49.3,'BOOT0',G)
def crystal(r,x,y,n1,n2):
 part(r,'25MHz','Crystal:Crystal_SMD_3225-4Pin_3.2x2.5mm',x,y,0,[n1,G,n2,G],'ECS-250-10-33B-CKY-TR3','ECS Inc.')
 C('15p',x-1.1,y+2.38,n1);C('15p',x+1.1,y-2.38,n2)
crystal('Y1',43.7,39.1,'HSE_IN','HSE_OUT')
group='Ethernet'
rj={'1':'TXP','2':'TXN','3':'RXP','4':P,'5':P,'6':'RXN','8':G,'9':'LINK_K','10':G,'12':'SPD_K','11':G,'SH':G}
part('J3','HR911105A','Connector_RJ:RJ45_Hanrun_HR911105A_Horizontal',52.44,15.5,180,rj,'HR911105A','HanRun')
part('U2','LAN8720A','Package_DFN_QFN:VQFN-24-1EP_4x4mm_P0.5mm_EP2.5x2.5mm',46,27.5,0,'3V3 SPEED LINK ETH_OUT ETH_IN VDDCR RXD1 RXD0 3V3 PHYAD CRS_DV MDIO MDC REF_CLK PHY_RST TX_EN TXD0 TXD1 3V3 TXN TXP RXN RXP RBIAS GND','LAN8720A-CP-TR','Microchip')
for i,n in enumerate(['RXP','RXN','TXP','TXN']):R('49R9',44.6+1.62*i,22.85,n,P,90)
R('12k4',41.8,22.5,'RBIAS',G,90)
C('100n',51.65,21.15);C('10n',51.2,23.05);C('100n',49.6,25.2)
C('100n',42,25.1);C('10n',42,26.35);C('10u',54.8,23)
C('100n',45.5,31);C('10n',45.5,32.25)
C('470p',42.15,29,'VDDCR');C('4u7',41.85,30.5,'VDDCR')
crystal('Y2',38.8,27.7,'ETH_IN','ETH_OUT')
for y,n,z in [(25.8,'SPEED','SPD_K'),(27.45,'LINK','LINK_K')]:
 R('10k',52.3,y,n,G);R('330',55.8,y,n,z)
R('10k',48.5,31,'PHYAD',G);R('1k5',48.5,32.65,'MDIO',P)
R('10k',52.3,29.1,'PHY_RST',P);C('100n',52.3,30.7,'PHY_RST')
group='USB'
sot='Package_TO_SOT_SMD:SOT-23'
for i,x in enumerate([14,25],1):
 u='USB%d_'%i;v='VBUS%d'%i
 j='J%d'%i;es='U%d'%(i+2)
 pn={z:G for z in 'A1 B12 A12 B1 S1'.split()};pn.update({z:v for z in 'A4 B9 A9 B4'.split()})
 pn.update(A5=u+'CC1',B5=u+'CC2',A6=u+'DP',B6=u+'DP',A7=u+'DM',B7=u+'DM')
 part(j,'USB-C %d'%i,'Connector_USB:USB_C_Receptacle_HRO_TYPE-C-31-M-12',x,4.14,180,pn,'TYPE-C-31-M-12','Hroparts')
 part(es,'USBLC6-2SC6',sot+'-6',x,12,-90,[u+'DM',G,u+'DP',u+'DP',v,u+'DM'],'USBLC6-2SC6','STMicroelectronics')
 # Opposite-face contacts fan in above and below the pad row.
 trace(u+'DP',[(x+.25,8.185),(x+.25,7.21),(x+.02,6.98),(x-.52,6.98),(x-.75,7.21),(x-.75,9.25),(x-.95,9.45),pos(es,3)])
 trace(u+'DM',[(x-.25,8.185),(x-.25,9.04),(x,9.29),(x+.7,9.29),(x+.95,9.54),pos(es,1)])
 trace(u+'DM',[(x+.75,8.185),(x+.75,9.34)])
 for dx,z in [(-.95,'DP'),(.95,'DM')]:
  side=-1 if dx<0 else 1
  xx=x+side*.24
  yy=(43 if i==1 else 34.5)-(0 if dx<0 else .5)
  turn=(36 if i==1 else 25)+(.2 if dx<0 else 0)
  end=21.325
  if i==2:
   # move the pair west before the controller
   xx2=16.5+side*.24
   pts=[(xx,15.3+side*.1),(xx2,23.8+side*.1),(xx2,yy-(19.25-xx2)),(19.25,yy)]
  else:pts=[(xx,yy-(19.5-xx)),(19.5,yy)]
  trace(u+z,[(x+dx,10.8625),(x+dx,14.15),(xx,14.86)]+pts+[(end,yy)])
 via(v,x,13.95);trace(v,[pos(es,5),(x,13.95)],.4)
R('5k1',11.3,11.5,'USB1_CC2',G,90);R('5k1',17.4,10.9,'USB1_CC1',G,90)
for i,x in enumerate([20.7,30],1):
 k=str(i)
 sj(x,10.95,['RD'+k,'USB2_CC'+str(3-i),'RP'+k])
 R('5k1',x-1,14,'RD'+k,G,90);R('56k',x+1,14,'RP'+k,'VBUS2',90)
# JPx closed 1-2 in assembly, never bridge both sides.
part('Q1','AO3401A',sot,32.8,4,0,'P_GATE VSYS SW_VBUS','AO3401A','Alpha & Omega')
part('Q2','2N7002',sot,32,18,0,'HOST_EN GND P_GATE','2N7002,215','Nexperia')
R('100k',32.7,7,'P_GATE','VSYS');R('100k',32,21,'HOST_EN',G)
part('F1','0.5A PTC','Fuse:Fuse_1206_3216Metric',36.4,4,90,'SW_VBUS FUSED','MF-NSMF050-2','Bourns')
sj(36.2,8.2,['FUSED','VBUS2'])
group='Power'
part('J8','LiPo','Connector_JST:JST_PH_S2B-PH-SM4-TB_1x02-1MP_P2.00mm_Horizontal',5.2,15.1,-90,'VBAT GND','S2B-PH-SM4-TB','JST')
part('U5','MCP73831',sot+'-5',8,23.2,180,'STAT GND VBAT VBUS1 PROG','MCP73831T-2ACI/OT','Microchip')
C('4u7',5.15,22.8,'VBUS1',90); C('4u7',11,22.7,'VBAT',90)
R('2k',7,27.8,'PROG',G)
R('1k',10.2,26.3,'VBUS1','CHG_A');led(5.67,26.15,'CHG_A','STAT',True)
R('100k',22,23,'STAT','CHARGE')
# STAT reaches VDD in standby. Use a divider to avoid powering a GPIO from VBUS.
part('R','150k','Resistor_SMD:R_0603_1608Metric',25.4,23,0,['CHARGE',G],'RC0603FR-07150KL','Yageo')
R('100k',15,18.5,'VBAT','BAT_ADC',90);R('100k',16.8,18.5,'BAT_ADC',G,90);C('100n',18.3,18.5,'BAT_ADC',90)
for x,n in [(6.8,'VBUS1'),(10.65,'VBAT')]:
 part('D','SS34','Diode_SMD:D_SMA',x,32.1,90,['VSYS',n],'SS34-E3/57T','Vishay')
part('U6','TPS63021','Quantz:DSJ-14',8.75,38.9,0,'VINA GND 3V3 3V3 3V3 L2 L2 L1 L1 VSYS VSYS VSYS GND PG GND','TPS63021DSJR','Texas Instruments')
part('L1','1.5uH','Inductor_SMD:L_Coilcraft_XxL4020',8.75,44.7,180,'L1 L2','XFL4020-152MEC','Coilcraft')
for y in [37.5,40.75]:C('10u6',12.1,y,'VSYS',90)
for y in [37.65,40.95,44.25]:C('22u',4.85,y,P,90)
C('100n',6.15,37.7,'VINA',90)
R('1M',20.75,26,'PG',P)
# Fixed part has internal VIN to VINA bias. Join each duplicated switch terminal.
for n,s in [('L2',-1),('L1',1)]:
 for i in [0,1]:
  trace(n,[(8.75+s*1.4,40.4-i*.5),(8.75+s*1.87,40.4-i*.5)],.26)
 trace(n,[(8.75+s*1.87,39.9),(8.75+s*1.87,41.45),(8.75+s*1.185,42.135),(8.75+s*1.185,44.1)],.55)
for x in [8.75,46]:
 for dy in [-.65,.65]:
  via(G,x, (38.9 if x==8.75 else 27.5)+dy)
group='Storage'
part('U7','W25Q01JVSFIQ','Package_SO:SOIC-16W_7.5x10.3mm_P1.27mm',13,55,180,'QS_D3 3V3 - - - - QS_CS QS_D1 QS_D2 GND - - - - QS_D0 QS_CLK','W25Q01JVSFIQ','Winbond')
C('100n',20.4,58.2,P,90);R('10k',20.4,51.4,'QS_CS',P,90);R('10k',18,62.1,'QS_D3',P);R('10k',7.9,47.7,'QS_D2',P)
part('J4','microSD','Connector_Card:microSD_HC_Hirose_DM3AT-SF-PEJM5',16,87.05,0,'SD_D2 SD_D3 SD_CMD 3V3 SD_CLK GND SD_D0 SD_D1 SD_CD GND GND','DM3AT-SF-PEJM5','Hirose')
for i,n in enumerate(['SD_CD','SD_D1','SD_D0','SD_CMD','SD_D3','SD_D2']): R('10k',10+i*1.75,74.25,n,P,90)
C('100n',15.5,77.1,P,90);C('10u',18.35,77.1)
group='Field buses'
for i,(x,kind) in enumerate([(30,'CAN1'),(41,'CAN2'),(52,'RS')]):
 can=i<2
 a,d=(kind+'_H',kind+'_L') if can else ('RS_A','RS_B')
 ns=[kind+'_TX',G,P,kind+'_RX','-',d,a,G] if can else ['RS_RX','RS_DE','RS_DE','RS_TX',G,a,d,P]
 part('U'+str(8+i),'SN65HVD230' if can else 'MAX3485','Package_SO:SOIC-8_3.9x4.9mm_P1.27mm',x,79,-90,ns,'SN65HVD230DR' if can else 'MAX3485ESA+','Texas Instruments' if can else 'Analog Devices')
 C('100n',x-4.25,76 if can else 82,P,90)
 if can:R('10k',x+1.2,73.6,kind+'_TX',P)
 else:R('10k',x,73.6,'RS_DE',G)
 R('120',x-2.05,85.25,a,kind+'_TERM');sj(x+1.9,85.25,[kind+'_TERM',d])
 part('J'+str(5+i),kind,'TerminalBlock_Phoenix:TerminalBlock_Phoenix_MPT-0,5-3-2.54_1x03_P2.54mm_Horizontal',x-2.54,91.65,0,[a,d,G],'1725669','Phoenix Contact')
 txt(('CAN 1' if i==0 else 'CAN 2' if i==1 else 'RS485'),x,87.25,.8)
 for j,s in enumerate(['H','L','G'] if can else ['A','B','G']):txt(s,x-2.54+j*2.54,90,.75,B)
group='Controls'
part('J9','SWD','Connector_JST:JST_SH_BM03B-SRSS-TB_1x03-1MP_P1.00mm_Vertical',60,85.85,90,'SWCLK GND SWDIO','BM03B-SRSS-TB(LF)(SN)','JST')
for x,s,n in [(43,'BOOT','BOOT0'),(50,'RESET','NRST'),(57,'USER','USER')]:
 part('SW',s,'Button_Switch_SMD:SW_SPST_B3U-1000P',x,55.5,0,[n,P if n=='BOOT0' else G],'B3U-1000P','Omron')
 txt(s,x,58.2)
R('10k',57,52.4,'USER',P)
for y,n,s in [(45,'3V3','PWR'),(47.5,'LED_A','A'),(50,'LED_B','B')]:
 R('1k',49,y,n,'A_'+s);led(52.65,y,'A_'+s,G,s=='A');txt(s,56.5,y)
part('D7','WS2812B-2020','LED_SMD:LED_WS2812B-2020_PLCC4_2.0x2.0mm',45,49,0,'- GND RGB 3V3','WS2812B-2020-V6','Worldsemi')
C('100n',45,46.5)
group='Expansion'
left='VBUS1 VSYS 3V3 GND PE15 PE14 PE13 PE12 PE11 PE10 PE9 PE8 PE7 PD14 PD15 PC7 PA9 PA10 PA15 PD6 PD7 PB3 PB4 GND'.split()
right='GND PA4 PA5 PA6 PB0 PB1 PC2_C PC3_C PC13 PC14 PC15 PE6 PE5 PE4 PE0 PE1 PB7 PB8 PB9 NRST GND 3V3 VSYS GND'.split()
assert set(free)==set(left+right)-{'3V3','GND','NRST','VBUS1','VSYS'}
for i,(x,ns) in enumerate([(2.02,left),(62.98,right)]):
 part('JH'+str(i+1),'GPIO '+str(i+1),'Connector_PinHeader_2.54mm:PinHeader_1x24_P2.54mm_Vertical',x,22,0,ns,'PH1-24-UA','Adam Tech')
 for j,n in enumerate(ns):txt(n,5.8 if not i else 59.2,22+j*2.54,.77,B)
for i,n in enumerate('3V3 GND VSYS VBUS1 NRST SWDIO SWCLK'.split()):
 x=42+2.85*i
 part('TP',n,'TestPoint:TestPoint_Pad_D1.0mm',x,66,0,[n]);txt(['3V','G','SYS','5V','RST','IO','CK'][i],x,68,.65)
for s,x,y,h in [('USB 1',14,1.0,.75),('USB 2',25,1.0,.75),('SD',16,94,.9),('SWD',57,81.5,.75),('BAT +',6,9.45,.75),('120R',41,70.9,.8),('IO',52,63,.9)]:
 txt(s,x,y,h,B if s in ('USB 1','USB 2','SD') else F)
for n,l in [(G,p.In1_Cu),(P,p.In2_Cu)]:
 z=p.ZONE(b);z.SetLayer(l);z.SetNet(net(n));z.SetMinThickness(mm(.15));z.SetPadConnection(p.ZONE_CONNECTION_FULL);z.SetLocalClearance(mm(cfg['plane_clearance']));z.SetIslandRemovalMode(p.ISLAND_REMOVAL_MODE_ALWAYS);o=z.Outline();o.NewOutline()
 for x,y in outline:o.Append(mm(x),mm(y))
 b.Add(z)
d=pathlib.Path
d('parts.json').write_text(json.dumps(parts,indent=1))
d('fp-lib-table').write_text('(fp_lib_table\n'+'\n'.join('(lib (name "'+l+'")(type "KiCad")(uri "'+('${KIPRJMOD}' if l=='Quantz' else '/usr/share/kicad/footprints')+'/'+l+'.pretty")(options "")(descr ""))' for l in sorted(libs))+'\n)')
d('sym-lib-table').write_text('(sym_lib_table (lib (name "Quantz")(type "KiCad")(uri "${KIPRJMOD}/Quantz.kicad_sym")(options "")(descr "")))')
p.SaveBoard('quantz_m1.kicad_pcb',b)
import mkpro
