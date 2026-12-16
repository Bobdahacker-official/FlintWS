import re, pcbnew
from pcbnew import FromMM as mm, VECTOR2I

def parse(txt):
    toks = re.findall(r'\(|\)|"[^"]*"|[^\s()]+', txt)
    pos = 0
    def rd():
        nonlocal pos
        assert toks[pos] == '('; pos += 1
        node = []
        while toks[pos] != ')':
            if toks[pos] == '(': node.append(rd())
            else: node.append(toks[pos].strip('"')); pos += 1
        pos += 1
        return node
    return rd()

LAYERS = {'F.Cu': pcbnew.F_Cu, 'In1.Cu': pcbnew.In1_Cu, 'In2.Cu': pcbnew.In2_Cu, 'B.Cu': pcbnew.B_Cu}
def import_ses(board, path):
    tree = parse(open(path).read())
    routes = [c for c in tree if isinstance(c, list) and c[0] == 'routes'][0]
    nout = [c for c in routes if isinstance(c, list) and c[0] == 'network_out'][0]
    nets = {n.GetNetname(): n for n in board.GetNetInfo().NetsByNetcode().values()}
    existing = {(v.GetPosition().x, v.GetPosition().y) for v in board.GetTracks() if v.GetClass() == 'PCB_VIA'}
    ex_t=set()
    for t in board.GetTracks():
        if t.GetClass()!='PCB_VIA':
            a,e=(t.GetStart().x,t.GetStart().y),(t.GetEnd().x,t.GetEnd().y); ex_t.add((t.GetLayer(),a,e)); ex_t.add((t.GetLayer(),e,a))
    U = 10000.0  # SES units per mm (resolution um 10)
    nt = nv = 0
    for net in nout:
        if not (isinstance(net, list) and net[0] == 'net'): continue
        ni = nets[net[1]]
        for item in net[2:]:
            if item[0] == 'wire':
                path_ = [c for c in item if isinstance(c, list) and c[0] == 'path'][0]
                layer, w = LAYERS[path_[1]], float(path_[2]) / U
                pts = [(float(path_[i]) / U, -float(path_[i + 1]) / U) for i in range(3, len(path_), 2)]
                for a, b in zip(pts, pts[1:]):
                    if a == b: continue
                    if (layer,(mm(a[0]),mm(a[1])),(mm(b[0]),mm(b[1]))) in ex_t: continue
                    t = pcbnew.PCB_TRACK(board)
                    t.SetStart(VECTOR2I(mm(a[0]), mm(a[1]))); t.SetEnd(VECTOR2I(mm(b[0]), mm(b[1])))
                    t.SetWidth(mm(w)); t.SetLayer(layer); t.SetNet(ni)
                    board.Add(t); nt += 1
            elif item[0] == 'via':
                m = re.search(r'_(\d+):(\d+)_um', item[1])
                dia, drl = int(m.group(1)) / 1000, int(m.group(2)) / 1000
                x, y = float(item[2]) / U, -float(item[3]) / U
                p = (mm(x), mm(y))
                if any(abs(p[0]-e[0])<20000 and abs(p[1]-e[1])<20000 for e in existing): continue
                existing.add(p)
                v = pcbnew.PCB_VIA(board)
                v.SetPosition(VECTOR2I(*p)); v.SetWidth(pcbnew.F_Cu,mm(dia)); v.SetDrill(mm(drl))
                v.SetViaType(pcbnew.VIATYPE_THROUGH); v.SetNet(ni)
                board.Add(v); nv += 1
    return nt, nv
