import Foundation

enum XLSXWriter {
    struct ExportRow {
        var text: String
        var sales: String
        var kind: String
        var red: Bool
        var isNewDay: Bool
        var serial: Int?
        var weekend: Bool = false
    }

    static func rows(for data: AppData, year: Int, month: Int) -> [ExportRow] {
        var result: [ExportRow] = []
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = 1
        guard let first = cal.date(from: comps),
              let count = cal.range(of: .day, in: .month, for: first)?.count else {
            return result
        }

        for d in 1...count {
            let key = dayKey(year: year, month: month, day: d)
            let rec = data.days[key]
            func slot(_ p: Period) -> Slot {
                rec?.slots.first { $0.period == p } ?? Slot(period: p)
            }
            let m = slot(.morning)
            let a = slot(.afternoon)
            let e = slot(.evening)

            let mOut = m.isOut
            let aOut = a.isOut
            let eOut = e.isOut
            let serial = excelSerial(year: year, month: month, day: d)
            let wd = cal.component(.weekday, from: cal.date(from: DateComponents(year: year, month: month, day: d))!)
            let isWeekend = (wd == 1 || wd == 7) // 周日=1 周六=7

            var dayRows: [(text: String, sales: String, kind: String, red: Bool)] = []

            if !mOut && !aOut && !eOut {
                dayRows.append((isWeekend ? "" : "公司", "", "", false))
            } else if mOut && aOut {
                if m.display == a.display && m.sales == a.sales && m.kind == a.kind {
                    dayRows.append(("上午：\(m.display)  下午：\(a.display)", m.sales, m.kind, true))
                } else {
                    dayRows.append(("上午：\(m.display)", m.sales, m.kind, true))
                    dayRows.append(("下午：\(a.display)", a.sales, a.kind, true))
                }
            } else if mOut || aOut {
                let out = mOut ? m : a
                dayRows.append(("上午：\(m.display)  下午：\(a.display)", out.sales, out.kind, true))
            } else {
                dayRows.append((isWeekend ? "" : "公司", "", "", false))
            }

            if eOut {
                dayRows.append(("晚上：\(e.display)", e.sales, e.kind, true))
            }

            for (i, r) in dayRows.enumerated() {
                result.append(ExportRow(text: r.text,
                                        sales: r.sales,
                                        kind: r.kind,
                                        red: r.red,
                                        isNewDay: i == 0,
                                        serial: i == 0 ? serial : nil,
                                        weekend: isWeekend))
            }
        }
        return result
    }

    static func makeXLSX(rows: [ExportRow]) -> Data {
        let files: [(String, String)] = [
            ("[Content_Types].xml", contentTypes),
            ("_rels/.rels", rootRels),
            ("xl/workbook.xml", workbook),
            ("xl/_rels/workbook.xml.rels", workbookRels),
            ("xl/styles.xml", styles),
            ("xl/worksheets/sheet1.xml", worksheet(rows))
        ]
        let entries = files.map { ZipEntry(path: $0.0, data: Data($0.1.utf8)) }
        return ZipWriter.make(entries)
    }

    private static func excelSerial(year: Int, month: Int, day: Int) -> Int {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = day
        guard let d = cal.date(from: comps) else { return 0 }
        return Int(floor(d.timeIntervalSince1970 / 86400.0)) + 25569
    }

    private static func escape(_ s: String) -> String {
        var out = ""
        for ch in s {
            switch ch {
            case "&": out += "&amp;"
            case "<": out += "&lt;"
            case ">": out += "&gt;"
            case "\"": out += "&quot;"
            case "'": out += "&apos;"
            default: out.append(ch)
            }
        }
        return out
    }

    private static let header = "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>"

    private static let contentTypes = header + """
    <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
    <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
    <Default Extension="xml" ContentType="application/xml"/>
    <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
    <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
    <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
    </Types>
    """

    private static let rootRels = header + """
    <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
    <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
    </Relationships>
    """

    private static let workbook = header + """
    <workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
    <sheets><sheet name="Sheet1" sheetId="1" r:id="rId1"/></sheets>
    </workbook>
    """

    private static let workbookRels = header + """
    <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
    <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
    <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
    </Relationships>
    """

    private static let styles = header + """
    <styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
    <numFmts count="1"><numFmt numFmtId="164" formatCode="yyyy/m/d;@"/></numFmts>
    <fonts count="2">
    <font><sz val="11"/><color theme="1"/><name val="Calibri"/><family val="2"/></font>
    <font><sz val="11"/><color rgb="FFFF0000"/><name val="Calibri"/><family val="2"/></font>
    </fonts>
    <fills count="3"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill><fill><patternFill patternType="solid"><fgColor rgb="FFFFFF00"/><bgColor indexed="64"/></patternFill></fill></fills>
    <borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>
    <cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
    <cellXfs count="8">
    <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>
    <xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>
    <xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/>
    <xf numFmtId="164" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1" applyNumberFormat="1"/>
    <xf numFmtId="0" fontId="0" fillId="2" borderId="0" xfId="0" applyFill="1"/>
    <xf numFmtId="164" fontId="0" fillId="2" borderId="0" xfId="0" applyFill="1" applyNumberFormat="1"/>
    <xf numFmtId="0" fontId="1" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1"/>
    <xf numFmtId="164" fontId="1" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1" applyNumberFormat="1"/>
    </cellXfs>
    <cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>
    </styleSheet>
    """

    private static func cell(_ ref: String, _ value: String, style: Int) -> String {
        if value.isEmpty {
            return "<c r=\"\(ref)\" s=\"\(style)\"/>"
        }
        return "<c r=\"\(ref)\" s=\"\(style)\" t=\"inlineStr\"><is><t xml:space=\"preserve\">\(escape(value))</t></is></c>"
    }

    private static func worksheet(_ rows: [ExportRow]) -> String {
        var starts: [Int] = []
        for (i, r) in rows.enumerated() where r.isNewDay { starts.append(i) }
        starts.append(rows.count)
        var merges: [String] = []
        if rows.count > 0 {
            for k in 0..<(starts.count - 1) {
                let s = starts[k] + 1
                let e = starts[k + 1]
                if e > s { merges.append("A\(s):A\(e)") }
            }
        }

        var body = ""
        for (i, r) in rows.enumerated() {
            let n = i + 1
            var line = "<row r=\"\(n)\">"
            if let serial = r.serial, r.isNewDay {
                line += "<c r=\"A\(n)\" s=\"1\"><v>\(serial)</v></c>"
            } else {
                line += "<c r=\"A\(n)\" s=\"1\"/>"
            }
            let txtStyle = r.weekend ? (r.red ? 6 : 4) : (r.red ? 2 : 0)
            line += cell("B\(n)", r.text, style: txtStyle)
            line += cell("C\(n)", r.sales, style: txtStyle)
            line += cell("D\(n)", r.kind, style: txtStyle)
            line += "</row>"
            body += line
        }

        let dimension = rows.isEmpty ? "A1:D1" : "A1:D\(rows.count)"
        var mergeXML = ""
        if !merges.isEmpty {
            mergeXML = "<mergeCells count=\"\(merges.count)\">"
            for m in merges { mergeXML += "<mergeCell ref=\"\(m)\"/>" }
            mergeXML += "</mergeCells>"
        }

        return header + """
        <worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
        <dimension ref="\(dimension)"/>
        <sheetViews><sheetView workbookViewId="0"/></sheetViews>
        <sheetFormatPr defaultRowHeight="15.75"/>
        <cols>
        <col min="1" max="1" width="14" customWidth="1"/>
        <col min="2" max="2" width="50" customWidth="1"/>
        <col min="3" max="3" width="13" customWidth="1"/>
        <col min="4" max="4" width="8" customWidth="1"/>
        </cols>
        <sheetData>\(body)</sheetData>
        \(mergeXML)
        </worksheet>
        """
    }
}
