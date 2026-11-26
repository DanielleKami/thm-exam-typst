#!/usr/bin/env python3
"""R070.2 – Konvertiert semantisches Klausur-HTML (R070.1) nach Markdown.

Nutzung:
  python scripts/html-to-md.py out/exam.html out/exam.md
  python scripts/html-to-md.py out/solution.html out/solution.md

Voraussetzung: beautifulsoup4 (pip install beautifulsoup4)
"""

from __future__ import annotations

import html as html_lib
import re
import sys
from pathlib import Path

try:
    from bs4 import BeautifulSoup, NavigableString, Tag
except ImportError:
    print(
        "FEHLER: beautifulsoup4 fehlt.\n"
        "  pip install beautifulsoup4\n"
        "  oder: tools\\.venv\\Scripts\\pip install beautifulsoup4",
        file=sys.stderr,
    )
    sys.exit(1)

BLOCK_TAGS = frozenset(
    {"p", "div", "ul", "ol", "pre", "table", "figure", "blockquote", "h1", "h2", "h3", "h4"}
)


def clean_ws(text: str) -> str:
    text = html_lib.unescape(text)
    text = text.replace("\xa0", " ")
    return re.sub(r"[ \t]+", " ", text).strip()


def join_inline(parts: list[str]) -> str:
    """Inline-Teile mit sinnvollen Leerzeichen verbinden."""
    out: list[str] = []
    for part in parts:
        if not part:
            continue
        if out and not out[-1].endswith((" ", "\n")) and not part.startswith(
            (" ", "\n", ",", ".", ";", ":", "?", "!", ")", "›", "„", "`")
        ):
            if not out[-1].endswith(("(", "„", "«")):
                out.append(" ")
        out.append(part)
    return "".join(out)


def join_blocks(parts: list[str]) -> str:
    """Block-Elemente mit Leerzeile trennen (wichtig für Code-Fences, Tabellen)."""
    cleaned = [p.strip() for p in parts if p and p.strip()]
    if not cleaned:
        return ""

    block_start = ("|", "#", "```", "- ", "*[", "**(")

    def keep_separate(s: str) -> bool:
        """Blöcke, die nie mit dem Nachbarn verschmolzen werden dürfen."""
        if s.startswith(block_start):
            return True
        if s.startswith("*[") and s.endswith("]*"):
            return True  # Platzhalter: Antwortfeld, Abbildung, Bild
        if re.fullmatch(r"\*\*[^*]+\*\*", s):
            return True  # Abschnittslabel: **Relevanz**
        return False

    merged: list[str] = [cleaned[0]]
    for part in cleaned[1:]:
        prev = merged[-1]
        if keep_separate(part) or keep_separate(prev):
            merged.append(part)
            continue
        # Kurze Textfragmente (z. B. getrennte <p> mit Inline-Code) zusammenführen
        if (
            not prev.startswith(("|", "```"))
            and len(part) < 120
            and len(prev) < 200
            and not prev.endswith(":")
        ):
            merged[-1] = prev + " " + part
        else:
            merged.append(part)
    return "\n\n".join(merged)


def inline_text(node) -> str:
    """Fließtext aus einem Knoten (ohne Block-Umbrüche)."""
    if isinstance(node, NavigableString):
        return str(node).replace("\xa0", " ")
    if not isinstance(node, Tag):
        return ""

    name = node.name
    if name == "br":
        return "\n"
    if name in ("strong", "b"):
        inner = join_inline([inline_text(c) for c in node.children])
        return f"**{clean_ws(inner)}**" if inner.strip() else ""
    if name in ("em", "i"):
        inner = join_inline([inline_text(c) for c in node.children])
        return f"*{clean_ws(inner)}*" if inner.strip() else ""
    if name == "code" and node.parent and node.parent.name != "pre":
        return f"`{node.get_text()}`"
    if name == "span":
        classes = node.get("class", [])
        style = node.get("style", "")
        if "exam-fillin" in classes:
            if "exam-fillin-filled" in classes:
                return f"**{clean_ws(node.get_text())}**"
            return "___"
        if "exam-choice-marker" in classes:
            return clean_ws(node.get_text())
        if "exam-choice-text" in classes:
            inner = join_inline([inline_text(c) for c in node.children])
            if "exam-choice-correct" in (node.parent.get("class", []) if node.parent else []):
                return f"**{inner}**"
            return inner
        if "exam-sol" in classes:
            return f"**{clean_ws(node.get_text())}**"
        if "display: inline-block" in style or "display:inline-block" in style.replace(" ", ""):
            return f"`{node.get_text()}`"
        if "white-space: pre-wrap" in style:
            return node.get_text().replace("\xa0", " ")
        return join_inline([inline_text(c) for c in node.children])
    if name == "img":
        return "*[Bild]*"

    return join_inline([inline_text(c) for c in node.children])


def li_content(li: Tag, depth: int = 0) -> tuple[str, list[str]]:
    """Direkter Li-Inhalt + verschachtelte Listen als separate Blöcke."""
    inline_parts: list[str] = []
    nested_blocks: list[str] = []
    for child in li.children:
        if isinstance(child, NavigableString):
            t = inline_text(child)
            if t.strip():
                inline_parts.append(t)
        elif isinstance(child, Tag):
            if child.name in ("ul", "ol"):
                nested_blocks.append(list_to_md(child, depth + 1))
            elif child.name == "p":
                t = inline_text(child)
                if t.strip():
                    inline_parts.append(t)
            elif child.name not in BLOCK_TAGS:
                t = inline_text(child)
                if t.strip():
                    inline_parts.append(t)
    return join_inline(inline_parts), nested_blocks


def list_to_md(node: Tag, depth: int = 0) -> str:
    ordered = node.name == "ol"
    indent = "   " * depth
    lines: list[str] = []
    for i, li in enumerate(node.find_all("li", recursive=False), 1):
        prefix = f"{i}. " if ordered else "- "
        text, nested = li_content(li, depth)
        line = f"{indent}{prefix}{text}".rstrip() if text else f"{indent}{prefix}".rstrip()
        lines.append(line)
        for block in nested:
            for subline in block.split("\n"):
                if subline.strip():
                    lines.append(subline if depth == 0 else "   " + subline)
    return "\n".join(lines)


def pre_to_md(node: Tag) -> str:
    code = node.find("code")
    lang = code.get("data-lang", "") if code else ""
    target = code if code else node
    for br in target.find_all("br"):
        br.replace_with(NavigableString("\n"))
    text = target.get_text()
    text = text.replace("\r\n", "\n").strip("\n")
    fence = f"```{lang}" if lang else "```"
    return f"{fence}\n{text}\n```"


def table_cell_text(td: Tag) -> str:
    """Zelltext für Markdown-Tabellen: eine Zeile, <br> → Leerzeichen."""
    for br in td.find_all("br"):
        br.replace_with(NavigableString(" "))
    text = inline_text(td)
    text = re.sub(r"\s*\n\s*", " ", text)
    return clean_ws(text)


def table_to_md(table: Tag) -> str:
    rows = table.find_all("tr")
    if not rows:
        return ""

    data = []
    for tr in rows:
        cells = tr.find_all(["td", "th"])
        row = [table_cell_text(td) for td in cells]
        data.append(row)

    if not data:
        return ""

    header = data[0]
    sep = ["---"] * len(header)
    lines = [
        "| " + " | ".join(header) + " |",
        "| " + " | ".join(sep) + " |",
    ]
    for row in data[1:]:
        while len(row) < len(header):
            row.append("")
        lines.append("| " + " | ".join(row[: len(header)]) + " |")
    return "\n".join(lines)


def body_blocks(node: Tag) -> str:
    """Inhalt eines exam-part-body / exam-subpart-body."""
    parts: list[str] = []
    for child in node.children:
        if isinstance(child, NavigableString):
            t = inline_text(child)
            if t.strip():
                parts.append(t.strip())
        elif isinstance(child, Tag):
            if child.name == "div" and "exam-subpart" in child.get("class", []):
                parts.append(block_text(child).strip())
            elif child.name in BLOCK_TAGS:
                if child.name == "p":
                    md = inline_text(child).strip()
                else:
                    md = block_text(child).strip()
                if md:
                    parts.append(md)
            else:
                t = inline_text(child)
                if t.strip():
                    parts.append(t.strip())
    return join_blocks(parts)


def block_text(node) -> str:
    """Absätze und Blöcke rekursiv nach Markdown."""
    if isinstance(node, NavigableString):
        t = clean_ws(str(node))
        return f"{t}\n\n" if t else ""

    if not isinstance(node, Tag):
        return ""

    name = node.name
    classes = node.get("class", [])

    if name == "h1":
        return f"# {clean_ws(node.get_text())}\n\n"
    if name == "h2":
        return f"## {clean_ws(node.get_text())}\n\n"
    if name == "h3":
        return f"### {clean_ws(node.get_text())}\n\n"

    if name == "header" and "exam-front" in classes:
        return "".join(block_text(c) for c in node.children)

    if name == "div" and "exam-fields" in classes:
        lines = []
        for field in node.find_all("div", class_="exam-field"):
            label = field.find("span", class_="exam-field-label")
            lbl = clean_ws(label.get_text()) if label else ""
            lines.append(f"- {lbl} ________________")
        return "\n".join(lines) + "\n\n"

    if name == "ul" and "exam-instructions" in classes:
        lines = [f"- {inline_text(li)}" for li in node.find_all("li", recursive=False)]
        return "\n".join(lines) + "\n\n"

    if name == "h2" and "exam-question" in classes:
        return f"## {clean_ws(node.get_text())}\n\n"

    if name == "div" and "exam-part" in classes:
        label = node.find("span", class_="exam-part-label")
        body = node.find("span", class_="exam-part-body")
        points = node.find("span", class_="exam-part-points")
        lbl = clean_ws(label.get_text()) if label else ""
        pts = clean_ws(points.get_text()) if points else ""
        body_md = body_blocks(body) if body else ""
        header = f"**{lbl}**"
        if pts:
            header += f" *{pts}*"
        return f"{header}\n\n{body_md}\n\n" if body_md else f"{header}\n\n"

    if name == "div" and "exam-subpart" in classes:
        label = node.find("span", class_="exam-subpart-label")
        body = node.find("span", class_="exam-subpart-body")
        points = node.find("span", class_="exam-part-points")
        lbl = clean_ws(label.get_text()) if label else ""
        pts = clean_ws(points.get_text()) if points else ""
        body_md = body_blocks(body) if body else ""
        header = f"**{lbl}**"
        if pts:
            header += f" *{pts}*"
        return f"{header}\n\n{body_md}\n\n" if body_md else f"{header}\n\n"

    if name == "ul" and "exam-choices" in classes:
        items = []
        for li in node.find_all("li", recursive=False):
            marker = li.find("span", class_="exam-choice-marker")
            text = li.find("span", class_="exam-choice-text")
            m = clean_ws(marker.get_text()) if marker else "○"
            if text:
                t = inline_text(text)
            else:
                t = clean_ws(li.get_text()).lstrip("○●✓ ").strip()
            if "exam-choice-correct" in li.get("class", []):
                t = f"**{t}**"
            items.append(f"- {m} {t}")
        return "\n".join(items) + "\n\n"

    if name == "div" and "exam-answerbox" in classes:
        content = clean_ws(node.get_text())
        if content:
            return "\n".join(f"> {line}" for line in content.split("\n") if line.strip()) + "\n\n"
        return "*[Antwortfeld]*\n\n"

    if name == "div" and "exam-solution" in classes:
        content = inline_text(node)
        return f"> **Lösung:** {content}\n\n"

    if name == "div" and "exam-image-row" in classes:
        cells = []
        for cell in node.find_all("span", class_="exam-image-cell"):
            label = cell.find("span", class_="exam-image-label")
            lbl = inline_text(label) if label else ""
            has_img = cell.find("img") is not None
            img = " *[Bild]*" if has_img else ""
            cells.append(f"{lbl}{img}".strip())
        return "\n\n".join(cells) + "\n\n"

    if name == "figure" and "exam-figure" in classes:
        cap = node.find("figcaption")
        caption = f"\n*{clean_ws(cap.get_text())}*" if cap else ""
        has_img = node.find("img") is not None
        return f"*[Abbildung]*{caption}\n\n" if has_img else ""

    if name == "pre":
        return pre_to_md(node) + "\n\n"

    if name == "table":
        return table_to_md(node) + "\n\n"

    if name == "p":
        text = inline_text(node)
        return f"{text}\n\n" if text else ""

    if name == "main" and "exam-body" in classes:
        return "".join(block_text(c) for c in node.children)

    if name == "style":
        return ""

    if name == "body":
        return "".join(block_text(c) for c in node.children)

    if name == "ul":
        return list_to_md(node) + "\n\n"

    if name == "ol":
        return list_to_md(node) + "\n\n"

    if name in ("div", "span", "section", "article", "header", "footer", "main", "figure", "figcaption"):
        parts = [block_text(c).strip() for c in node.children]
        return join_blocks(parts) + "\n\n" if any(parts) else ""

    return ""


def postprocess(md: str) -> str:
    # Artefakte aus altem Blockquote-Export entfernen
    md = re.sub(r" +\n", "\n", md)
    md = re.sub(r" +$", "", md, flags=re.MULTILINE)
    md = re.sub(r"\n{3,}", "\n\n", md)
    return md.strip() + "\n"


def convert(html: str) -> str:
    soup = BeautifulSoup(html, "html.parser")
    body = soup.find("body")
    if not body:
        return ""
    return postprocess(block_text(body))


def main() -> int:
    if len(sys.argv) != 3:
        print(f"Nutzung: {sys.argv[0]} <input.html> <output.md>", file=sys.stderr)
        return 1

    src = Path(sys.argv[1])
    dst = Path(sys.argv[2])

    if not src.exists():
        print(f"FEHLER: Datei nicht gefunden: {src}", file=sys.stderr)
        return 1

    html = src.read_text(encoding="utf-8")
    md = convert(html)
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_text(md, encoding="utf-8")
    print(f"OK: {dst}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
