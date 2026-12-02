"""用与原表相同的数据生成一份样例 XLSX，用于核对导出格式。"""
from datetime import date
from pathlib import Path

from openpyxl import Workbook
from openpyxl.styles import Font

ROWS = [
    (1, []), (2, [("公司", "", "", False)]),
    (3, [("上午：公司  下午：智子", "侯彦廷", "售前", True)]),
    (4, [("公司", "", "", False)]),
    (5, [("上午：公司  下午：双深科技", "侯彦廷", "售前", True)]),
    (6, [("上午：公司  下午：韬睿生物", "侯彦廷", "售前", True)]),
    (7, []), (8, []), (9, [("公司", "", "", False)]),
    (10, [("上午：公司  下午：光擎源", "侯彦廷", "售前", True)]),
    (11, [("公司", "", "", False)]),
    (12, [("上午：公司  下午：虎扑", "韩坦", "售前", True)]),
    (13, [("上午：公司  下午：碧澄能源", "侯彦廷", "售前", True)]),
    (14, []), (15, []),
    (16, [("上午：航天AC", "郑晶宇", "售后", True), ("下午：智子光恒", "侯彦廷", "售后", True)]),
    (17, [("上午：写亿电通方案", "侯彦廷", "售前", True), ("下午：智子光恒", "侯彦廷", "售后", True)]),
    (18, [("上午：公司  下午：阿牛信息", "侯彦廷", "售后", True)]),
    (19, [("公司", "", "", False)]), (20, [("公司", "", "", False)]),
    (21, []), (22, []), (23, [("公司", "", "", False)]),
    (24, [("公司", "", "", False), ("晚上：中联惠捷", "侯彦廷", "售后", True)]),
    (25, [("流程智造", "侯彦廷", "售前", True)]),
    (26, [("上午：拓杰网络", "刘川", "售前", True), ("下午：智子光恒", "侯彦廷", "售后", True)]),
    (27, [("中南置地", "邢剑舞", "售前", True)]),
    (28, []), (29, []), (30, [("公司", "", "", False)]),
]

wb = Workbook()
ws = wb.active
ws.title = "Sheet1"
ws.column_dimensions["A"].width = 14
ws.column_dimensions["B"].width = 50
ws.column_dimensions["C"].width = 13
ws.column_dimensions["D"].width = 8
red = Font(name="Calibri", size=11, color="FF0000")
black = Font(name="Calibri", size=11)

r = 1
for day, entries in ROWS:
    start = r
    for i, (text, sales, kind, is_red) in enumerate(entries):
        if i == 0:
            c = ws.cell(r, 1, date(2026, 11, day))
            c.number_format = "yyyy/m/d;@"
            c.font = black
        for col, value in ((2, text), (3, sales), (4, kind)):
            cell = ws.cell(r, col, value)
            cell.font = red if is_red else black
        r += 1
    if r - start > 1:
        ws.merge_cells(start_row=start, start_column=1, end_row=r - 1, end_column=1)

out = Path(__file__).resolve().parent.parent / "sample_2026-11.xlsx"
wb.save(out)
print("saved", out)
