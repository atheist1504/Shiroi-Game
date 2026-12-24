// Dựng báo cáo đồ án chuyên ngành theo hướng dẫn của Khoa CNTT (Times New Roman 13, giãn 1.5, lề 2/2.5/3/2 cm).
const fs = require("fs");
const path = require("path");
const {
  Document, Packer, Paragraph, TextRun, HeadingLevel, AlignmentType, ImageRun, Table, TableRow, TableCell,
  WidthType, BorderStyle, ShadingType, PageBreak, Footer, PageNumber, TableOfContents, StyleLevel,
  LevelFormat, TabStopType, VerticalAlign, SectionType, PageNumberSeparator,
  HorizontalPositionRelativeFrom, VerticalPositionRelativeFrom, TextWrappingType,
} = require("docx");

const HERE = __dirname;
const SHOT = "D:/shiroi-the-lost-heir/docs/screenshots/";
const OUT = process.argv[2] || path.join(HERE, "BaoCao_DACN_Shiroi.docx");
const INFO = JSON.parse(fs.readFileSync(path.join(HERE, "info.json"), "utf8"));
const FONT = "Times New Roman";
const TEXT_W = 9072; // 16 cm vùng chữ (A4 21 cm − lề trái 3 − lề phải 2)

function imgSize(file) {
  const b = fs.readFileSync(file);
  if (b[0] === 0x89) return { w: b.readUInt32BE(16), h: b.readUInt32BE(20), type: "png", data: b };
  // JPEG: tìm khung SOF
  let i = 2;
  while (i < b.length) {
    if (b[i] !== 0xff) { i++; continue; }
    const m = b[i + 1];
    const len = b.readUInt16BE(i + 2);
    if (m >= 0xc0 && m <= 0xcf && m !== 0xc4 && m !== 0xc8 && m !== 0xcc) {
      return { h: b.readUInt16BE(i + 5), w: b.readUInt16BE(i + 7), type: "jpg", data: b };
    }
    i += 2 + len;
  }
  throw new Error("không đọc được kích thước " + file);
}

function cmToPx(cm) { return Math.round(cm / 2.54 * 96); }

function runs(text, opts = {}) {
  // **đậm** trong chữ thường
  const parts = text.split(/(\*\*[^*]+\*\*)/);
  return parts.filter(p => p.length).map(p => p.startsWith("**")
    ? new TextRun({ text: p.slice(2, -2), bold: true, ...opts })
    : new TextRun({ text: p, ...opts }));
}

const body = (text) => new Paragraph({ children: runs(text), alignment: AlignmentType.JUSTIFIED, indent: { firstLine: 567 } });
const center = (text, o = {}) => new Paragraph({ alignment: AlignmentType.CENTER, spacing: { before: o.before || 0, after: o.after || 0, line: o.line || 276 }, children: [new TextRun({ text, bold: o.bold, size: o.size, italics: o.italics, allCaps: o.caps })] });
const blank = (n = 1) => Array.from({ length: n }, () => new Paragraph({ spacing: { line: 276 }, children: [] }));

function heading(level, text, extra = {}) {
  const map = { 1: HeadingLevel.HEADING_1, 2: HeadingLevel.HEADING_2, 3: HeadingLevel.HEADING_3, 4: HeadingLevel.HEADING_4 };
  return new Paragraph({ heading: map[level], children: [new TextRun({ text })], ...extra });
}

function caption(kind, text) {
  return new Paragraph({ style: kind === "hinh" ? "HinhCaption" : "BangCaption", children: [new TextRun(text)] });
}

function image(file, widthCm, cap) {
  const s = imgSize(file);
  const w = cmToPx(widthCm);
  const h = Math.round(w * s.h / s.w);
  return [
    new Paragraph({ alignment: AlignmentType.CENTER, keepNext: true, spacing: { before: 120, after: 0, line: 240 },
      children: [new ImageRun({ type: s.type, data: s.data, transformation: { width: w, height: h }, altText: { title: cap, description: cap, name: path.basename(file) } })] }),
    caption("hinh", cap),
  ];
}

// Hai ảnh cạnh nhau, mỗi ảnh có chú thích riêng (bảng không viền).
function image2(f1, c1, f2, c2, widthCm) {
  const nb = { style: BorderStyle.NONE, size: 0, color: "FFFFFF" };
  const nbs = { top: nb, bottom: nb, left: nb, right: nb };
  const half = TEXT_W / 2;
  const cell = (file, cap) => {
    const s = imgSize(file);
    const w = cmToPx(widthCm);
    const h = Math.round(w * s.h / s.w);
    return new TableCell({ borders: nbs, width: { size: half, type: WidthType.DXA }, children: [
      new Paragraph({ alignment: AlignmentType.CENTER, spacing: { before: 120, after: 0, line: 240 },
        children: [new ImageRun({ type: s.type, data: s.data, transformation: { width: w, height: h }, altText: { title: cap, description: cap, name: path.basename(file) } })] }),
      caption("hinh", cap)] });
  };
  return [new Table({ width: { size: TEXT_W, type: WidthType.DXA }, columnWidths: [half, half],
    borders: { top: nb, bottom: nb, left: nb, right: nb, insideHorizontal: nb, insideVertical: nb },
    rows: [new TableRow({ cantSplit: true, children: [cell(f1, c1), cell(f2, c2)] })] })];
}

const border = { style: BorderStyle.SINGLE, size: 4, color: "000000" };
const borders = { top: border, bottom: border, left: border, right: border };

function table(cap, weights, rows) {
  const total = weights.reduce((a, b) => a + b, 0);
  const widths = weights.map(w => Math.floor(TEXT_W * w / total));
  widths[widths.length - 1] += TEXT_W - widths.reduce((a, b) => a + b, 0);
  const trs = rows.map((r, ri) => new TableRow({
    tableHeader: ri === 0, cantSplit: true,
    children: r.map((c, ci) => new TableCell({
      borders, width: { size: widths[ci], type: WidthType.DXA }, verticalAlign: VerticalAlign.CENTER,
      shading: ri === 0 ? { fill: "E7E6E6", type: ShadingType.CLEAR, color: "auto" } : undefined,
      margins: { top: 40, bottom: 40, left: 90, right: 90 },
      children: [new Paragraph({ alignment: ri === 0 ? AlignmentType.CENTER : AlignmentType.LEFT, spacing: { line: 276, before: 0, after: 0 },
        children: [new TextRun({ text: c, bold: ri === 0, size: 24 })] })],
    })),
  }));
  return [caption("bang", cap), new Table({ width: { size: TEXT_W, type: WidthType.DXA }, columnWidths: widths, rows: trs }), new Paragraph({ spacing: { after: 60, line: 240 }, children: [] })];
}

function equation(expr, num) {
  return new Paragraph({
    tabStops: [{ type: TabStopType.CENTER, position: TEXT_W / 2 }, { type: TabStopType.RIGHT, position: TEXT_W }],
    spacing: { before: 60, after: 60 },
    children: [new TextRun({ text: "\t" + expr, italics: true }), new TextRun({ text: "\t(" + num + ")" })],
  });
}

function code(lines) {
  return lines.map((l, i) => new Paragraph({
    shading: { fill: "F2F2F2", type: ShadingType.CLEAR, color: "auto" },
    spacing: { line: 240, before: i === 0 ? 120 : 0, after: i === lines.length - 1 ? 120 : 0 },
    indent: { left: 284 },
    children: [new TextRun({ text: l.replace(/\t/g, "    ") || " ", font: "Consolas", size: 19 })],
  }));
}

function bullet(text) {
  return new Paragraph({ numbering: { reference: "dash", level: 0 }, alignment: AlignmentType.JUSTIFIED, children: runs(text) });
}

// ---- Nội dung chương từ content.txt ----
function parseContent() {
  const raw = fs.readFileSync(path.join(HERE, "content.txt"), "utf8").replace(/\r/g, "").split("\n");
  const out = [];
  let i = 0;
  while (i < raw.length) {
    const line = raw[i];
    if (!line.trim()) { i++; continue; }
    if (line.startsWith("#C ") || line.startsWith("#U ")) { out.push(heading(1, line.slice(3))); i++; continue; }
    if (line.startsWith("#### ")) { out.push(heading(4, line.slice(5))); i++; continue; }
    if (line.startsWith("### ")) { out.push(heading(3, line.slice(4))); i++; continue; }
    if (line.startsWith("## ")) { out.push(heading(2, line.slice(3))); i++; continue; }
    if (line.startsWith("- ")) { out.push(bullet(line.slice(2))); i++; continue; }
    if (line.startsWith("> ")) {
      out.push(new Paragraph({ alignment: AlignmentType.LEFT, indent: { left: 284 }, spacing: { line: 300, before: 0, after: 60 },
        children: (() => {
          const t = line.slice(2);
          const mark = /TỰ VIẾT|^HƯỚNG DẪN|^Chương \d khoảng|^Kết luận khoảng/.test(t);
          return mark
            ? [new TextRun({ text: "[CẦN SỬA] ", bold: true }), new TextRun({ text: t.replace(/^TỰ VIẾT:\s*/, "") })]
            : [new TextRun({ text: "▸ " + t })];
        })() }));
      i++; continue;
    }
    if (line.startsWith("IMG|")) {
      const [, p, cap, w] = line.split("|");
      const file = p.startsWith("SHOT/") ? SHOT + p.slice(5) : path.join(HERE, p);
      out.push(...image(file, parseFloat(w), cap)); i++; continue;
    }
    if (line.startsWith("IMG2|")) {
      const [, p1, c1, p2, c2, w] = line.split("|");
      const fp = p => p.startsWith("SHOT/") ? SHOT + p.slice(5) : path.join(HERE, p);
      out.push(...image2(fp(p1), c1, fp(p2), c2, parseFloat(w))); i++; continue;
    }
    if (line.startsWith("EQ|")) { const [, e, n] = line.split("|"); out.push(equation(e, n)); i++; continue; }
    if (line.startsWith("REF|")) {
      out.push(new Paragraph({ alignment: AlignmentType.JUSTIFIED, indent: { left: 567, hanging: 567 }, children: [new TextRun(line.slice(4))] }));
      i++; continue;
    }
    if (line.startsWith("TABLE|")) {
      const parts = line.split("|");
      const cap = parts[1];
      const weights = parts.slice(2).map(Number);
      const rows = [];
      i++;
      while (i < raw.length && raw[i].trim()) { rows.push(raw[i].split(" | ").map(s => s.trim())); i++; }
      rows.forEach(r => { if (r.length !== weights.length) throw new Error("Sai số cột: " + cap + " :: " + r.join("|")); });
      out.push(...table(cap, weights, rows));
      continue;
    }
    if (line === "CODE") {
      const lines = [];
      i++;
      while (raw[i] !== "ENDCODE") { lines.push(raw[i]); i++; }
      i++;
      out.push(...code(lines));
      continue;
    }
    if (line === "TESTRESULT") { INFO.test_paragraphs.forEach(t => out.push(body(t))); i++; continue; }
    out.push(body(line)); i++;
  }
  return out;
}

// ---- Trang bìa theo mẫu [3] ----
function coverPage() {
  const logo = imgSize(path.join(HERE, "logo.jpg"));
  const lw = cmToPx(4.0);
  const lh = Math.round(lw * logo.h / logo.w);
  // Logo nổi bên trái, chữ căn giữa phần còn lại (không dùng bảng).
  const head = [
    new Paragraph({ alignment: AlignmentType.CENTER, spacing: { line: 300, before: 0, after: 0 }, indent: { left: 2600 },
      children: [
        new ImageRun({ type: "jpg", data: logo.data, transformation: { width: lw, height: lh },
          altText: { title: "Logo HUTECH", description: "Logo Trường Đại học Công nghệ TP.HCM", name: "logo" },
          floating: { horizontalPosition: { relative: HorizontalPositionRelativeFrom.MARGIN, offset: 0 },
            verticalPosition: { relative: VerticalPositionRelativeFrom.PARAGRAPH, offset: 0 },
            wrap: { type: TextWrappingType.NONE }, behindDocument: false, allowOverlap: true } }),
        new TextRun({ text: "BỘ GIÁO DỤC VÀ ĐÀO TẠO", size: 26 })] }),
    new Paragraph({ alignment: AlignmentType.CENTER, spacing: { line: 300, before: 0, after: 0 }, indent: { left: 2600 },
      children: [new TextRun({ text: "TRƯỜNG ĐẠI HỌC CÔNG NGHỆ TP. HỒ CHÍ MINH", bold: true, size: 26 })] }),
    new Paragraph({ alignment: AlignmentType.CENTER, spacing: { line: 300, before: 0, after: 0 }, indent: { left: 2600 },
      children: [new TextRun({ text: "KHOA CÔNG NGHỆ THÔNG TIN", bold: true, size: 26 })] }),
  ];
  const infoLine = (label, value) => new Paragraph({
    tabStops: [{ type: TabStopType.LEFT, position: 2700 }, { type: TabStopType.LEFT, position: 4700 }],
    indent: { left: 1400 }, spacing: { line: 360 },
    children: [new TextRun({ text: label, bold: true }), new TextRun({ text: "\t: " + value })],
  });
  return [
    ...head,
    ...blank(3),
    center("ĐỒ ÁN CHUYÊN NGÀNH", { bold: true, size: 40 }),
    ...blank(2),
    ...INFO.title_lines.map(t => center(t, { bold: true, size: 34, line: 360 })),
    ...blank(2),
    new Paragraph({ tabStops: [{ type: TabStopType.LEFT, position: 2900 }], indent: { left: 700 }, spacing: { line: 360 },
      children: [new TextRun({ text: "Ngành:", bold: true }), new TextRun("\t" + INFO.nganh)] }),
    new Paragraph({ tabStops: [{ type: TabStopType.LEFT, position: 2900 }], indent: { left: 700 }, spacing: { line: 360 },
      children: [new TextRun({ text: "Chuyên ngành:", bold: true }), new TextRun("\t" + INFO.chuyen_nganh)] }),
    ...blank(2),
    new Paragraph({ tabStops: [{ type: TabStopType.LEFT, position: 4900 }], indent: { left: 1400 }, spacing: { line: 360 },
      children: [new TextRun({ text: "Giảng viên hướng dẫn", bold: true }), new TextRun("\t: " + INFO.gvhd)] }),
    new Paragraph({ tabStops: [{ type: TabStopType.LEFT, position: 4900 }], indent: { left: 1400 }, spacing: { line: 360 },
      children: [new TextRun({ text: "Sinh viên thực hiện", bold: true }), new TextRun("\t: " + INFO.sinh_vien)] }),
    new Paragraph({ tabStops: [{ type: TabStopType.LEFT, position: 2600 }, { type: TabStopType.LEFT, position: 4900 }, { type: TabStopType.LEFT, position: 6400 }], indent: { left: 1400 }, spacing: { line: 360 },
      children: [new TextRun({ text: "MSSV:", bold: true }), new TextRun("\t" + INFO.mssv + "\t"), new TextRun({ text: "Lớp:", bold: true }), new TextRun("\t" + INFO.lop)] }),
    ...blank(3),
    center("TP. Hồ Chí Minh, " + INFO.nam, { bold: true, size: 26 }),
  ];
}

const frontPages = [
  new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 360 }, children: [new TextRun({ text: "LỜI CAM ĐOAN", bold: true, size: 32 })] }),
  ...INFO.cam_doan.map(body),
  new Paragraph({ alignment: AlignmentType.RIGHT, spacing: { before: 360 }, children: [new TextRun({ text: "TP. Hồ Chí Minh, ngày … tháng … năm " + INFO.nam, italics: true })] }),
  new Paragraph({ alignment: AlignmentType.RIGHT, indent: { right: 900 }, children: [new TextRun({ text: "Sinh viên thực hiện", bold: true })] }),
  new Paragraph({ alignment: AlignmentType.RIGHT, indent: { right: 900 }, children: [new TextRun({ text: "(Ký và ghi rõ họ tên)", italics: true })] }),
];

const listPages = [
  heading(1, "MỤC LỤC"),
  new TableOfContents("Mục lục", { hyperlink: true, headingStyleRange: "1-3" }),
  heading(1, "DANH MỤC CÁC KÝ HIỆU, CÁC CHỮ VIẾT TẮT"),
  ...table("Bảng chữ viết tắt", [3, 9], [["Chữ viết tắt", "Ý nghĩa"], ...INFO.viet_tat]).slice(1),
  heading(1, "DANH MỤC CÁC BẢNG"),
  new TableOfContents("Danh mục bảng", { hyperlink: true, stylesWithLevels: [new StyleLevel("BangCaption", 1)] }),
  heading(1, "DANH MỤC CÁC HÌNH VẼ, ĐỒ THỊ"),
  new TableOfContents("Danh mục hình", { hyperlink: true, stylesWithLevels: [new StyleLevel("HinhCaption", 1)] }),
];

const margins = { top: 1134, bottom: 1417, left: 1701, right: 1134 };
const pageFooter = new Footer({ children: [new Paragraph({ alignment: AlignmentType.CENTER, children: [new TextRun({ children: [PageNumber.CURRENT] })] })] });

const doc = new Document({
  creator: INFO.sinh_vien,
  title: "Đồ án chuyên ngành - " + INFO.title_lines.join(" "),
  features: { updateFields: true },
  styles: {
    default: { document: { run: { font: FONT, size: 26 }, paragraph: { spacing: { line: 360, before: 0, after: 60 } } } },
    paragraphStyles: [
      { id: "Heading1", name: "Heading 1", basedOn: "Normal", next: "Normal", quickFormat: true,
        run: { font: FONT, size: 32, bold: true, allCaps: false, color: "000000" },
        paragraph: { alignment: AlignmentType.CENTER, pageBreakBefore: true, keepNext: true, spacing: { before: 0, after: 360, line: 360 }, outlineLevel: 0 } },
      { id: "Heading2", name: "Heading 2", basedOn: "Normal", next: "Normal", quickFormat: true,
        run: { font: FONT, size: 28, bold: true, color: "000000" },
        paragraph: { keepNext: true, spacing: { before: 240, after: 120, line: 360 }, outlineLevel: 1 } },
      { id: "Heading3", name: "Heading 3", basedOn: "Normal", next: "Normal", quickFormat: true,
        run: { font: FONT, size: 28, italics: true, bold: false, color: "000000" },
        paragraph: { keepNext: true, spacing: { before: 180, after: 60, line: 360 }, outlineLevel: 2 } },
      { id: "Heading4", name: "Heading 4", basedOn: "Normal", next: "Normal", quickFormat: true,
        run: { font: FONT, size: 26, underline: {}, color: "000000" },
        paragraph: { keepNext: true, spacing: { before: 120, after: 60, line: 360 }, outlineLevel: 3 } },
      { id: "HinhCaption", name: "HinhCaption", basedOn: "Normal", next: "Normal",
        run: { font: FONT, size: 26, italics: true },
        paragraph: { alignment: AlignmentType.CENTER, spacing: { before: 60, after: 200, line: 300 } } },
      { id: "BangCaption", name: "BangCaption", basedOn: "Normal", next: "Normal",
        run: { font: FONT, size: 26, italics: true },
        paragraph: { alignment: AlignmentType.CENTER, keepNext: true, spacing: { before: 120, after: 80, line: 300 } } },
    ],
  },
  numbering: { config: [{ reference: "dash", levels: [{ level: 0, format: LevelFormat.BULLET, text: "-", alignment: AlignmentType.LEFT,
    style: { paragraph: { indent: { left: 851, hanging: 284 } } } }] }] },
  sections: process.env.ONLY_COVER ? [{ properties: { page: { margin: margins } }, children: coverPage() }] : [
    { properties: { page: { margin: margins } }, children: coverPage() },
    { properties: { type: SectionType.NEXT_PAGE, page: { margin: margins } }, children: [...frontPages] },
    { properties: { type: SectionType.NEXT_PAGE, page: { margin: margins, pageNumbers: { start: 1 } } }, footers: { default: pageFooter },
      children: [...listPages, ...parseContent()] },
  ],
});

Packer.toBuffer(doc).then(buf => { fs.writeFileSync(OUT, buf); console.log("wrote", OUT, buf.length); });
