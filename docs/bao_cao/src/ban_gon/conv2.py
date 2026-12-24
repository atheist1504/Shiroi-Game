# Chuyển file Word của chủ dự án sang content.txt + info.json cho build.js, giữ nguyên chữ.
import sys, zipfile, re, json, html
src, outdir, oldcontent = sys.argv[1], sys.argv[2], sys.argv[3]
x = zipfile.ZipFile(src).read('word/document.xml').decode('utf8')
body = x[x.index('<w:body>'):]
blocks = re.findall(r'<w:tbl>.*?</w:tbl>|<w:p[ >].*?</w:p>|<w:p/>', body, re.S)
U = html.unescape
def ptext(p, keep_bold=True):
    out = []
    for r in re.findall(r'<w:r[ >].*?</w:r>', p, re.S):
        rpr = re.search(r'<w:rPr>.*?</w:rPr>', r, re.S); rpr = rpr.group(0) if rpr else ''
        b = bool(re.search(r'<w:b/>|<w:b w:val="(true|1)"/>', rpr))
        t = ''
        for m in re.finditer(r'<w:t[^>]*>([^<]*)</w:t>|<w:br/>|<w:tab/>', r):
            t += U(m.group(1)) if m.group(1) is not None else ('\n' if 'br' in m.group(0) else '\t')
        out.append((t, b))
    s = ''
    for t, b in out:
        s += f'**{t}**' if (b and keep_bold and t.strip()) else t
    return s.replace('****', '')
def style(p):
    m = re.search(r'<w:pStyle w:val="([^"]+)"', p); return m.group(1) if m else ''
def cells(tbl):
    rows = []
    for tr in re.findall(r'<w:tr[ >].*?</w:tr>', tbl, re.S):
        rows.append([' '.join(ptext(p, False).strip() for p in re.findall(r'<w:p[ >].*?</w:p>', tc, re.S)).strip()
                     for tc in re.findall(r'<w:tc>.*?</w:tc>', tr, re.S)])
    return rows
old = open(oldcontent, encoding='utf8').read().splitlines()
imgmap, img2map, wmap = {}, {}, {}
for l in old:
    if l.startswith('IMG|'):
        _, p, c, w = l.split('|'); imgmap[c.split()[1]] = (p, w)
    if l.startswith('IMG2|'):
        _, p1, c1, p2, c2, w = l.split('|'); imgmap[c1.split()[1]] = (p1, w); imgmap[c2.split()[1]] = (p2, w)
    if l.startswith('TABLE|'):
        ps = l.split('|'); wmap[ps[1].split()[1].rstrip(':')] = ps[2:]
info = json.load(open(outdir + '/../info.json', encoding='utf8'))
# --- phần đầu: bìa, cam đoan, chữ viết tắt
texts = [(style(b), ptext(b, False).strip(), b) for b in blocks]
def find(s):
    return next(i for i, t in enumerate(texts) if t[1].startswith(s))
for _, t, _ in texts[:15]:
    if t.startswith('Chuyên ngành:'): info['chuyen_nganh'] = t.split(':', 1)[1].strip().upper()
    if t.startswith('Giảng viên hướng dẫn:'): info['gvhd'] = t.split(':', 1)[1].strip()
    if t.startswith('Sinh viên:'): info['sinh_vien'] = t.split(':', 1)[1].strip()
    if t.startswith('MSSV:'):
        m = re.match(r'MSSV:\s*(\S+),\s*Lớp:\s*(\S+)', t); info['mssv'], info['lop'] = m.group(1), m.group(2)
i0 = find('LỜI CAM ĐOAN'); i1 = find('TP. Hồ Chí Minh, ngày')
info['cam_doan'] = [t for _, t, _ in texts[i0 + 1:i1] if t]
vt = next(b for b in blocks if b.startswith('<w:tbl>') and 'Chữ viết tắt' in b)
info['viet_tat'] = cells(vt)[1:]
json.dump(info, open(outdir + '/info.json', 'w', encoding='utf8'), ensure_ascii=False, indent=2)
# --- thân bài từ LỜI MỞ ĐẦU
start = next(i for i, (s, t, _) in enumerate(texts) if s == 'Heading1' and t == 'LỜI MỞ ĐẦU')
out = []; i = start; code = []
def flush_code():
    global code
    if code: out.append('CODE'); out.extend('\n'.join(code).split('\n')); out.append('ENDCODE'); code = []
while i < len(blocks):
    b = blocks[i]
    if b.startswith('<w:tbl>'):
        flush_code(); rows = cells(b)
        if len(rows) == 1 and all(c.startswith('Hình ') for c in rows[0]):
            (c1, c2) = rows[0]; p1, w = imgmap[c1.split()[1]]; p2, _ = imgmap[c2.split()[1]]
            out.append(f'IMG2|{p1}|{c1}|{p2}|{c2}|{w}')
        else:
            cap = out.pop() if out and out[-1].startswith('Bảng ') else None
            assert cap, rows[0]
            key = cap.split()[1].rstrip(':'); ws = wmap[key]
            assert len(ws) == len(rows[0]), (cap, ws, rows[0])
            out.append('TABLE|' + cap + '|' + '|'.join(ws))
            for r in rows: out.append(' | '.join(c.replace('|', '/') or ' ' for c in r))
            out.append('')
        i += 1; continue
    s = style(b); t = ptext(b).strip(); plain = ptext(b, False).strip()
    if 'Courier New' in b:
        code.append(ptext(b, False)); i += 1; continue
    flush_code()
    if not plain: i += 1; continue
    if s == 'Heading1': out.append(('#C ' if plain.startswith('Chương') else '#U ') + plain)
    elif s == 'Heading2': out.append('## ' + plain)
    elif s == 'Heading3': out.append('### ' + plain)
    elif plain.startswith('[') and re.match(r'\[\d+\] ', plain) and any(l.startswith('#U TÀI LIỆU') for l in out[-12:]):
        out.append('REF|' + plain)
    elif re.match(r'^Hình \d\.\d ', plain) and len(plain) < 80:
        p, w = imgmap[plain.split()[1]]; out.append(f'IMG|{p}|{plain}|{w}')
    elif re.match(r'^Bảng [\dA]\.\d', plain) and i + 1 < len(blocks) and blocks[i + 1].startswith('<w:tbl>'):
        out.append(plain)
    elif (m := re.match(r'^(.{5,60}\S)\s+\((\d\.\d)\)$', plain)):
        out.append(f'EQ|{m.group(1)}|{m.group(2)}')
    else:
        t = re.sub(r'^▸\s*', '', t).replace('\n', ' ')
        out.append(t)
    i += 1
flush_code()
open(outdir + '/content.txt', 'w', encoding='utf8').write('\n'.join(out) + '\n')
print('lines', len(out))
