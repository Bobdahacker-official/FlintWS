"""Produce a pin ledger from a KiCad netlist with separately specified MCU mux entries."""
import csv,json,sexpdata as sx,collections
def group(t,n):
 return [a for a in t if isinstance(a,list) and str(a[0])==n]
def item(t,n):
 return group(t,n)[0][1] if group(t,n) else ''
a=sx.loads(open('docs/schematic.net').read());parts=json.load(open('parts.json'));mux={}
for sel,names in [
 ('AF0','SWDIO SWCLK'),('AF1','RGB'),('AF7','RS_TX RS_RX'),
 ('AF9','CAN1_TX CAN1_RX CAN2_TX CAN2_RX QS_D0 QS_D1 QS_D2 QS_D3 QS_CLK QS_CS'),
 ('AF10','USB1_DM USB1_DP'),
 ('AF11','REF_CLK MDIO MDC CRS_DV RXD0 RXD1 TX_EN TXD0 TXD1'),
 ('AF12','USB2_DM USB2_DP SD_D0 SD_D1 SD_D2 SD_D3 SD_CMD SD_CLK'),
 ('analog ADC123_INP10','BAT_ADC'),('oscillator','HSE_IN HSE_OUT'),
 ('input','USER CHARGE SD_CD'),('output','HOST_EN PHY_RST RS_DE LED_A LED_B')]:
 for n in names.split():
  assert n not in mux
  mux[n]=sel
rows=[];seen=set();gpios=set();headers=set()
for net in group(group(a,'nets')[0],'net'):
 for node in group(net,'node'):
  r=item(node,'ref');pin=item(node,'pin');fn=item(node,'pinfunction')
  n=item(net,'name');n='NC' if n.startswith('unconnected-') else n;sel=''
  if r=='U1' and fn.startswith('P'):
   assert fn not in gpios
   gpios.add(fn)
   if n==fn:sel='expansion'
   else:
    assert n in mux and n not in seen,n
    seen.add(n);sel=mux[n]
  if r.startswith('JH') and n.startswith('P'):headers.add(n)
  rows.append([r,parts[r]['val'],pin,fn,n,sel])
assert seen==set(mux) and len(headers)==37 and len(headers|set())+len(seen)==len(gpios)
assert len(rows) == 703
extra=dict(zip(['PE'+str(i) for i in range(15,6,-1)],['HOLD','POWER_N','FLASH_CS0','FLASH_CS1','FLASH_SCK','FLASH_MOSI','FLASH_MISO','RTC_SDA','RTC_SCL']))
for row in rows:
 if row[0]=='U1' and row[4] in extra:row[5]=extra[row[4]]
 if row[0]=='U1' and row[4] in ('PC7','PA9','PA10'):
  row[5]={'PC7':'output / radio enable','PA9':'AF7 USART1_TX','PA10':'AF7 USART1_RX'}[row[4]]
with open('docs/pinout.csv','w') as f:
 w=csv.writer(f);w.writerow(['Ref','Device','Pin','Function','Net','STM32 selection'])
 for row in sorted(rows,key=lambda t:(int(t[0][1:]) if t[0].startswith('U') else 100,t[0],int(t[2]) if t[2].isdigit() else 999,t[2])):
  w.writerow(row)
print(len(rows),'terminal records,',len(gpios),'port pins,',len(headers),'on headers,',len(seen),'dedicated')
