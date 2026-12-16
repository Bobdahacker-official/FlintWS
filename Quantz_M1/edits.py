import re,pathlib
def edit():
 f=pathlib.Path('quantz_m1.kicad_pcb')
 s=f.read_text()
 for a,b in [('43.18 26.35','42.48 25.1'),('45.02 30.3','45.75 30.2375')]:
  s,n=re.subn(r'\n\t\(via\s*\(at '+re.escape(a)+r'\).*?\n\t\)','',s,flags=re.S)
  assert n==1
  s=s.replace('(end '+a+')','(end '+b+')')
 f.write_text(s)
 s=f.read_text().replace('(start 45.02 31)\n\t\t(end 45.75 30.2375)','(start 45.23 31)\n\t\t(end 45.75 30.2375)')
 f.write_text(s)
