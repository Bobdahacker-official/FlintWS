"""M1 Rev F. Reuse the routed H743 core, spread the USB pair and add the power and storage area."""
import pcbnew as p
from close import xy,V,mm,route,obstacles
from shapely.geometry import Point
from math import cos,sin,pi

def extend(b,parts,place,connect,pad,label):
    def shift(ref,dx):
        f=b.FindFootprintByReference(ref)
        parts[ref]['x']+=dx
        f.Move(V(dx,0))
    def line(name,points,layer=p.F_Cu,width=.2):
        for a,c in zip(points,points[1:]):
            t=p.PCB_TRACK(b)
            t.SetNet(b.FindNet(name))
            t.SetWidth(mm(width))
            t.SetLayer(layer)
            t.SetStart(V(*a))
            t.SetEnd(V(*c))
            b.Add(t)
    # Keep each connector's local D+/D- fanout and ESD device together.
    pitch=5.5
    host=-10.5
    for ref in 'J2 U4 JP1 JP2 R16 R17 R18 R19'.split():shift(ref,pitch)
    for ref in 'Q1 R20'.split():shift(ref,host)
    for r,x,y in [('F1',54.5,11),('JP3',56.7,14.6)]:
        b.FindFootprintByReference(r).SetPosition(V(x,y))
        parts[r].update(x=x,y=y)
    for d in b.GetDrawings():
        if d.GetClass()=='PCB_TEXT' and d.GetText()=='USB 2':d.Move(V(pitch,0))
    for t in list(b.GetTracks()):
        x,y=xy(t.GetStart())
        u,v=xy(t.GetEnd())
        net=t.GetNetname()
        if net in ('USB2_DP','USB2_DM') and max(y,v)>15.41:
            if min(y,v)<16:t.SetStart(V(57.96,16) if net=='USB2_DP' else V(58.09,16.55))
            continue
        if net in ('SW_VBUS','FUSED') or (net=='VBUS2' and max(x,u)>65.1):
            b.Delete(t)
        elif net=='P_GATE' and max(y,v)>8:
            b.Delete(t)
        elif net=='P_GATE':
            t.Move(V(host,0))
        elif net=='VSYS' and max(y,v)<8 and max(x,u)>63:
            if x<51:t.SetEnd(t.GetEnd()+V(host,0))
            else:t.Move(V(host,0))
        elif net in ('USB2_DP','USB2_DM','VBUS2','USB2_CC1','USB2_CC2','RD1','RD2','RP1','RP2') or (net=='GND' and 53.3<x<64 and y<15):
            t.Move(V(pitch,0))
        elif net=='PROG' or (net=='GND' and ((42<=x<44 and abs(y-23.2)<.01) or (41<x<43 and abs(y-27.8)<.01))):
            b.Delete(t)
        elif (net=='VBAT' and (abs(x-43.138)<.001 or abs(x-46.6654)<.001 or (y>25 or v>25) and x<47)) or (net=='VBUS1' and abs(x-40.862)<.001 and y<23):
            b.Delete(t)
    for r in ['U5','D2','D3','R22']:
        b.Delete(b.FindFootprintByReference(r))
        del parts[r]
    # Two matched bends rejoin the original diagonal runs.
    line('USB2_DP',[(64.26,15.2),(63.46,16),(57.96,16)])
    line('USB2_DM',[(64.74,15.4),(63.59,16.55),(58.09,16.55)])
    connect('Q1.3','F1.1',.35)
    connect('F1.2','JP3.1',.35)
    connect('Q2.3','R20.1',.16)
    assert route(b,'VBUS2',(57.35,14.6,0),(62.097,13.644,1),2,.32,wing='usb')

    first=set(parts)
    def cap(n,x,y,net,value=0,angle=0):
        base=parts['C46' if not value else 'C33']
        place('C'+str(n),base['val'],base['fp'],x,y,angle,net+' GND',base['mfr'],base['mpn'])
    def res(n,x,y,nets,value='10k',angle=0):
        code={'10k':'10KL','4k7':'4K7L','100k':'100KL','3k6':'3K6L','1k5':'1K5L','47k':'47KL','1k':'1KL'}[value]
        place('R'+str(n),value,parts['R48']['fp'],x,y,angle,nets,'Yageo','RC0603FR-07'+code)
    def sot(ref,number,x,y,nets,mfr='Alpha & Omega',ang=0):
        place(ref,number,parts['Q1']['fp'],x,y,ang,nets,mfr,number)
    # BQ24074, 500 mA input limit, 247 mA nominal charge current.
    place('U12','BQ24074','Package_DFN_QFN:QFN-16-1EP_3x3mm_P0.5mm_EP1.675x1.675mm',24,7,0,
          'TS VBAT VBAT GND GND PATH - GND STAT PATH PATH ILIM VBUS1 - - ISET GND','Texas Instruments','BQ24074RGTR')
    res(49,19.5,5.2,'TS GND',angle=180)
    res(50,22,2.0,'ISET GND','3k6',180)
    res(51,29,5.4,'ILIM GND','1k5')
    cap(48,26.3,2.2,'VBUS1',1,180)
    cap(49,19,8.1,'VBAT',1,180)
    cap(50,29,8.2,'PATH',1)
    # Open drain supervisor clamps the latch drive during undervoltage.
    sot('U13','TLV803EA30DBZR',6.5,5,'GND DRIVE PATH','Texas Instruments')
    cap(51,7,2,'PATH')
    place('C58','1uF','Capacitor_SMD:C_0603_1608Metric',16,15,0,'DRIVE GND','Murata','GRM188R71A105KA61D')
    sot('Q3','AO3401A',29,13,'GATE PATH VSYS',ang=180)
    sot('Q4','AO3400A',22,13,'DRIVE GND GATE')
    res(52,26,10.7,'GATE PATH','100k')
    res(53,16,12,'DRIVE GND','100k')
    res(54,12,8.5,'START DRIVE','10k')
    res(55,15.5,8.5,'HOLD DRIVE','10k',180)
    for r,x,n in [('D9',12,'START KEY'),('D10',16,'HOLD PE15')]:
        place(r,'BAT54H','Diode_SMD:D_SOD-323',x,5,90,n,'Nexperia','BAT54H,115')
    place('SW4','POWER',parts['SW3']['fp'],5,13,0,'PATH KEY','Omron','B3U-1000P')
    res(56,5,17,'KEY GND','100k')
    sot('Q5','AO3400A',11,14,'KEY GND PE14')
    res(57,11,18,'PE14 3V3','10k')
    # Two independent chip enables on one low-speed SPI bus.
    for i,y in enumerate([29,40]):
        place('U'+str(14+i),'MKDV64GCL-STP','Quantz:MK_STP',23,y,0,
              f'- PE{13-i} PE11 GND PE10 PE9 - 3V3','MK','MKDV64GCL-STP')
        cap(52+i*2,28.7,y-1.9,'3V3')
        cap(53+i*2,29,y+1,'3V3',1)
        res(58+i,16,y-.65,f'PE{13-i} 3V3',angle=180)
    res(60,29,34.5,'PE9 3V3')
    place('U16','DS3231MZ','Package_SO:SOIC-8_3.9x4.9mm_P1.27mm',8,39,0,'- 3V3 - - GND COIN PE8 PE7','Analog Devices','DS3231MZ+')
    cap(56,2,38,'3V3',angle=90)
    res(61,11,32,'PE8 3V3','4k7')
    res(62,11,34,'PE7 3V3','4k7')
    place('J11','RTC CELL','Connector_JST:JST_PH_B2B-PH-K_1x02_P2.00mm_Vertical',8,46,0,'COIN GND','JST','B2B-PH-K-S(LF)(SN)')
    # Flying lead to A1 BAT+ on the factory-modified module. USB3 VBUS is isolated.
    place('TP12','A1 BAT+','TestPoint:TestPoint_Pad_D2.0mm',30,49,0,'VSYS')
    cap(57,26,49,'VSYS',1)
    # Fan out plane terminals before routing. Keep via barrels off the paste lands
    # except the filled, capped thermal vias on U12.
    def via(name,x,y):
        t=p.PCB_VIA(b)
        t.SetNet(b.FindNet(name))
        t.SetPosition(V(x,y))
        t.SetDrill(mm(.3))
        t.SetWidth(p.F_Cu,mm(.5))
        b.Add(t)
    for dx in [-.35,.35]:
        for dy in [-.35,.35]:via('GND',24+dx,7+dy)
    for pin,target in [(4,(22,7.75)),(5,(23.25,9)),(8,(24.75,9))]:
        line('GND',[xy(pad('U12.'+str(pin)).GetPosition()),target],width=.19)
        via('GND',*target)
    obs=[w for w in obstacles(b) if w[0].bounds[0]<35]
    from shapely.geometry import LineString
    from shapely import STRtree
    tree=STRtree([w[0] for w in obs])
    drawn=[]
    groups={}
    for r in sorted(set(parts)-first):
        for num,name in parts[r]['pads'].items():
            if name=='-':continue
            key=f'{r}.{num}'
            if name not in ('3V3','GND'):
                groups.setdefault(name,[]).append(key)
                continue
            if r in ('J11','U12'):continue
            a=xy(pad(key).GetPosition())
            for radius in [1,1.25,1.5,1.8,2,2.5,3]:
                for i in [0,4,2,6,1,3,5,7]:
                    dest=tuple(round((v+radius*fn(pi*i/4))*20)/20 for v,fn in zip(a,[cos,sin]))
                    if min(dest)<.7:continue
                    shape=Point(dest).buffer(.42).union(LineString([a,dest]).buffer(.27))
                    if any(shape.intersects(t) for t in drawn):continue
                    if any(shape.intersects(obs[j][0]) and (obs[j][1]!=name or Point(dest).distance(obs[j][0])<.32)
                           for j in tree.query(shape)):continue
                    via(name,*dest)
                    line(name,[a,dest],width=.22)
                    drawn.extend([Point(dest).buffer(.25),LineString([a,dest]).buffer(.11)])
                    break
                else:continue
                break
            else:raise ValueError(key)
    for name,ref in [('VBUS1','JH1.1'),('VBAT','J8.1'),('STAT','D1.1'),('VSYS','JH1.2')]:
        groups[name].append(ref)
    for i in range(9):groups['PE'+str(15-i)].append('JH1.'+str(5+i))
    from math import dist
    def distance(a,c):return dist(xy(pad(a).GetPosition()),xy(pad(c).GetPosition()))
    paths=[]
    for net,points in groups.items():
        assert len(points)>1,net
        tree=[points.pop()]
        while points:
            length,a,c=min((distance(a,c),a,c) for a in tree for c in points)
            points.remove(c)
            tree.append(c)
            paths.append((length,a,c,net))
    for dist_mm,a,c,net in sorted(paths,key=lambda w:(w[0]>6,w[3] not in ['PATH','VBAT','VSYS','VBUS1'],w[0])):
        width=.5 if net in ['VSYS','VBAT','PATH','VBUS1'] else .18
        if a.startswith('U12') or c.startswith('U12'):width=.24 if width>.3 else .18
        print(a,c,flush=True)
        connect(a,c,width)
    label('PWR',4.5,9.7)
    label('RTC',4,46)
    label('SD NAND    /    2 x 64 Gb',21,22)
    label('BAT+',30,51)
