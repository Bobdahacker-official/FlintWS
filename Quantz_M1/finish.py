import pcbnew as p
from ses_import import import_ses
from rebrand import brand
b=p.LoadBoard('pre.kicad_pcb')
print('Imported',import_ses(b,'quantz.ses'))
brand(b)
p.ZONE_FILLER(b).Fill(b.Zones());b.BuildConnectivity()
print('Unconnected',b.GetConnectivity().GetUnconnectedCount(False))
p.SaveBoard('quantz_m1.kicad_pcb',b)
import mkpro
