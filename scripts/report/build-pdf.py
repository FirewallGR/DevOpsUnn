#!/usr/bin/env python3
"""Собрать PDF отчёта из report/draft.md (кириллица, несколько страниц)."""
from __future__ import annotations

import datetime
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[2]
DRAFT = ROOT / "report" / "draft.md"
OUT = ROOT / "report" / "project-team.pdf"
FONT_REG = pathlib.Path(r"C:\Windows\Fonts\arial.ttf")
FONT_BOLD = pathlib.Path(r"C:\Windows\Fonts\arialbd.ttf")


def build_with_reportlab(md: str) -> None:
    from reportlab.lib.pagesizes import A4
    from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
    from reportlab.lib.units import mm
    from reportlab.pdfbase import pdfmetrics
    from reportlab.pdfbase.ttfonts import TTFont
    from reportlab.platypus import (
        ListFlowable,
        ListItem,
        Paragraph,
        Preformatted,
        SimpleDocTemplate,
        Spacer,
        Table,
        TableStyle,
    )
    from reportlab.lib import colors
    from xml.sax.saxutils import escape

    if not FONT_REG.is_file():
        raise FileNotFoundError(FONT_REG)
    pdfmetrics.registerFont(TTFont("CourseSans", str(FONT_REG)))
    pdfmetrics.registerFont(TTFont("CourseSansBold", str(FONT_BOLD if FONT_BOLD.is_file() else FONT_REG)))

    styles = getSampleStyleSheet()
    body = ParagraphStyle(
        "CourseBody",
        parent=styles["BodyText"],
        fontName="CourseSans",
        fontSize=10,
        leading=14,
        spaceAfter=4,
    )
    h1 = ParagraphStyle("CourseH1", parent=body, fontName="CourseSansBold", fontSize=16, leading=20, spaceBefore=10, spaceAfter=8)
    h2 = ParagraphStyle("CourseH2", parent=body, fontName="CourseSansBold", fontSize=13, leading=17, spaceBefore=10, spaceAfter=6)
    h3 = ParagraphStyle("CourseH3", parent=body, fontName="CourseSansBold", fontSize=11, leading=15, spaceBefore=8, spaceAfter=4)
    code = ParagraphStyle("CourseCode", parent=body, fontName="Courier", fontSize=8, leading=10, spaceAfter=6)
    cell = ParagraphStyle("CourseCell", parent=body, fontSize=8, leading=11)

    def inline(text: str) -> str:
        text = escape(text)
        text = re.sub(r"`([^`]+)`", r"<font face='Courier' size='8'>\1</font>", text)
        text = re.sub(r"\*\*([^*]+)\*\*", r"<b>\1</b>", text)
        return text

    story = []
    in_code = False
    code_buf: list[str] = []
    table_buf: list[str] = []

    def flush_code() -> None:
        nonlocal code_buf
        if code_buf:
            story.append(Preformatted("\n".join(code_buf)[:4000], code))
            code_buf = []

    def flush_table() -> None:
        nonlocal table_buf
        if not table_buf:
            return
        rows = []
        for raw in table_buf:
            cols = [c.strip() for c in raw.strip().strip("|").split("|")]
            if all(re.fullmatch(r":?-{3,}:?", c.replace(" ", "")) for c in cols):
                continue
            rows.append([Paragraph(inline(c), cell) for c in cols])
        if rows:
            story.append(
                Table(
                    rows,
                    colWidths=None,
                    repeatRows=1,
                    hAlign="LEFT",
                    style=TableStyle(
                        [
                            ("FONTNAME", (0, 0), (-1, 0), "CourseSansBold"),
                            ("FONTSIZE", (0, 0), (-1, -1), 8),
                            ("GRID", (0, 0), (-1, -1), 0.3, colors.grey),
                            ("BACKGROUND", (0, 0), (-1, 0), colors.Color(0.93, 0.93, 0.93)),
                            ("VALIGN", (0, 0), (-1, -1), "TOP"),
                            ("LEFTPADDING", (0, 0), (-1, -1), 3),
                            ("RIGHTPADDING", (0, 0), (-1, -1), 3),
                            ("TOPPADDING", (0, 0), (-1, -1), 2),
                            ("BOTTOMPADDING", (0, 0), (-1, -1), 2),
                        ]
                    ),
                )
            )
            story.append(Spacer(1, 6))
        table_buf = []

    stamp = datetime.datetime.now(datetime.UTC).strftime("%Y-%m-%d %H:%M UTC")
    story.append(Paragraph(escape(f"Сгенерировано {stamp}. Секреты в файл не входят."), body))

    for raw in md.splitlines():
        line = raw.rstrip()
        if line.startswith("```"):
            if in_code:
                flush_code()
                in_code = False
            else:
                flush_table()
                in_code = True
            continue
        if in_code:
            code_buf.append(line[:200])
            continue
        if line.startswith("|"):
            table_buf.append(line)
            continue
        flush_table()
        if not line.strip():
            story.append(Spacer(1, 6))
            continue
        if line.startswith("# "):
            story.append(Paragraph(inline(line[2:]), h1))
        elif line.startswith("## "):
            story.append(Paragraph(inline(line[3:]), h2))
        elif line.startswith("### "):
            story.append(Paragraph(inline(line[4:]), h3))
        elif line.startswith("- "):
            story.append(Paragraph("• " + inline(line[2:]), body))
        else:
            story.append(Paragraph(inline(line), body))
    flush_code()
    flush_table()

    OUT.parent.mkdir(parents=True, exist_ok=True)
    doc = SimpleDocTemplate(
        str(OUT),
        pagesize=A4,
        leftMargin=16 * mm,
        rightMargin=16 * mm,
        topMargin=14 * mm,
        bottomMargin=14 * mm,
        title="Семестровый проект: доставка и эксплуатация Memos",
        author="course-team",
    )
    doc.build(story)


def main() -> None:
    md = DRAFT.read_text(encoding="utf-8")
    build_with_reportlab(md)
    print(f"wrote {OUT} ({OUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
