"""Builds the PDF documents in docs/ from the Markdown sources in docs/src/.

    pip install markdown pygments
    python tools/build_docs.py                 (all documents)
    python tools/build_docs.py report          (one document)

Markdown is turned into HTML and printed to PDF with a headless Chrome or
Chromium. Set CHROME=/path/to/chrome if it is not found automatically.

Extra directives inside the Markdown files (paths are relative to docs/):
    {{sql path}}        the file as a highlighted SQL listing
    {{term path}}       the file as captured terminal output
                        (add "half" after the path for a half-width column)
    {{shot path caption}}             a terminal screenshot with a caption
    {{crop path 2000/900 | caption}}  the upper part of an application screenshot
    {{pagebreak}}       start a new page
"""
import html
import os
import re
import shutil
import struct
import subprocess
import sys

import markdown
from pygments import highlight
from pygments.formatters import HtmlFormatter
from pygments.lexers import PythonLexer, SqlLexer

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DOCS = os.path.join(ROOT, "docs")
SRC = os.path.join(DOCS, "src")

DOCUMENTS = {
    "phase1_proposal_er": "phase1_proposal_er.md",
    "phase2_schema_normalization": "phase2_schema_normalization.md",
    "phase3_sql_layer": "phase3_sql_layer.md",
    "report": "report.md",
}

FORMATTER = HtmlFormatter(style="bw", nowrap=False, cssclass="code")

CSS = """
@page { size: A4; margin: 17mm 16mm 18mm 16mm;
        @bottom-center { content: counter(page); font: 8.5pt 'Liberation Sans', Arial, sans-serif; color: #555; } }
@page wide { size: A4 landscape; margin: 12mm; }
* { box-sizing: border-box; }
body { font: 10pt/1.42 'Liberation Sans', Arial, Helvetica, sans-serif; color: #111; margin: 0; }
h1 { font-size: 19pt; margin: 0 0 2pt; line-height: 1.15; }
h2 { font-size: 13pt; margin: 15pt 0 5pt; padding-bottom: 2pt; border-bottom: 0.8pt solid #111; break-after: avoid; }
h3 { font-size: 10.8pt; margin: 11pt 0 3pt; break-after: avoid; }
h4 { font-size: 10pt; margin: 8pt 0 2pt; break-after: avoid; }
p { margin: 0 0 6pt; }
ul, ol { margin: 0 0 6pt; padding-left: 16pt; }
li { margin-bottom: 1.5pt; }
.meta { color: #333; font-size: 9.5pt; margin-bottom: 8pt; }
table { border-collapse: collapse; width: 100%; margin: 4pt 0 8pt; font-size: 8.8pt; }
th { text-align: left; border-bottom: 0.9pt solid #111; padding: 2.5pt 6pt 2.5pt 0; vertical-align: bottom; }
td { border-bottom: 0.4pt solid #bbb; padding: 2.5pt 6pt 2.5pt 0; vertical-align: top; }
code { font: 8.6pt 'DejaVu Sans Mono', Menlo, Consolas, monospace; }
pre, .code pre { font: 7.6pt/1.33 'DejaVu Sans Mono', Menlo, Consolas, monospace; margin: 3pt 0 8pt;
      padding: 5pt 7pt; border: 0.5pt solid #999; background: #f7f7f5; white-space: pre-wrap;
      word-break: break-word; }
pre.term { background: #fff; border: 0.7pt solid #333; white-space: pre; overflow: hidden; }
pre.term span.l { display: block; white-space: pre; }
pre.term span.l.w { white-space: pre-wrap; word-break: break-word; }
.tiny table { font-size: 7.1pt; }
.tiny td:nth-child(2) { min-width: 82pt; }
.code .k, .code .kn, .code .kd { font-weight: bold; }
.code .c1, .code .cm, .code .c { color: #555; font-style: italic; }
.ra { font: 10pt/1.6 'DejaVu Sans', 'Liberation Sans', sans-serif; margin: 2pt 0 8pt 10pt; }
.ra sub { font-size: 7.6pt; }
img { max-width: 100%; }
figure { margin: 4pt 0 8pt; break-inside: avoid; }
figure img { border: 0.5pt solid #999; display: block; }
figcaption { font-size: 8.4pt; color: #333; margin-top: 2pt; }
.crop { overflow: hidden; border: 0.5pt solid #999; }
.crop img { border: none; width: 100%; }
.cols { display: flex; gap: 8pt; align-items: flex-start; break-inside: avoid; }
.cols > * { flex: 1; min-width: 0; }
.pagebreak { break-after: page; }
.wide { page: wide; break-before: page; }
.wide img { width: 100%; border: none; }
.wide img.tall { width: auto; height: 166mm; display: block; margin: 0 auto; }
.figrow { display: flex; gap: 7mm; align-items: flex-start; }
.figrow img.tall { margin: 0; }
.legend { flex: 1; font-size: 8.6pt; line-height: 1.38; }
.legend li { margin-bottom: 4pt; }
.figtitle { font-weight: bold; font-size: 10pt; margin: 0 0 4pt; }
.keep { break-inside: avoid; }
.small { font-size: 8.8pt; }
u.dash { text-decoration: underline dashed; }
"""


def find_chrome():
    candidates = [
        os.environ.get("CHROME"),
        shutil.which("chromium"), shutil.which("chromium-browser"),
        shutil.which("google-chrome"), shutil.which("chrome"),
        "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
        "/Applications/Chromium.app/Contents/MacOS/Chromium",
        os.path.expanduser("~/.cache/ms-playwright/chromium-1248/chrome-linux64/chrome"),
    ]
    for path in candidates:
        if path and os.path.exists(path):
            return path
    sys.exit("No Chrome or Chromium found. Set the CHROME environment variable.")


def read(rel_path):
    with open(os.path.join(DOCS, rel_path), encoding="utf-8") as fh:
        return fh.read()


def tidy_terminal(text):
    """Captured mysql output: one empty line before every prompt, none after the statement."""
    lines, out = text.rstrip().split("\n"), []
    for line in lines:
        if line.startswith("mysql> ") and out and out[-1].strip():
            out.append("")
        if not line.strip() and out and (out[-1].startswith("mysql> ") or out[-1].startswith("    -> ")):
            continue
        out.append(line)
    return "\n".join(out)


def terminal_block(text, options=""):
    """Captured output as a <pre>. Result tables keep their shape and set the
    font size (so the widest table fits the page); other long lines wrap."""
    lines = tidy_terminal(text).split("\n")
    widest = max([len(l) for l in lines if l.startswith(("+", "|"))] or [60])
    width_pt = 232 if "half" in options else 488
    size = max(4.6, min(7.4, width_pt / (0.603 * widest)))
    spans = []
    for line in lines:
        cls = "l" if line.startswith(("+", "|", "*")) or ": " in line[:16] else "l w"
        spans.append(f'<span class="{cls}">{html.escape(line) or "&#160;"}</span>')
    return f'<pre class="term" style="font-size:{size:.2f}pt">{"".join(spans)}</pre>'


def expand_directives(text):
    def sql(match):
        return highlight(read(match.group(1)).rstrip() + "\n", SqlLexer(), FORMATTER)

    def py(match):
        return highlight(read(match.group(1)).rstrip() + "\n", PythonLexer(), FORMATTER)

    def term(match):
        return terminal_block(read(match.group(1)), match.group(2) or "")

    def shot(match):
        """A screenshot of terminal output, scaled so that the text has the
        same size in every figure (1800 image pixels = the full page width)."""
        path, caption = match.group(1), match.group(2).strip()
        with open(os.path.join(DOCS, path), "rb") as fh:
            width_px = struct.unpack(">I", fh.read(24)[16:20])[0]
        width = min(100, round(width_px / 18))
        return (f'<figure><img src="{path}" style="width:{width}%">'
                f'<figcaption>{caption}</figcaption></figure>')

    def crop(match):
        """An application screenshot, cut to its upper part: {{crop path ratio caption}}."""
        path, ratio, caption = match.group(1), match.group(2), match.group(3).strip()
        return (f'<figure><div class="crop" style="aspect-ratio:{ratio}"><img src="{path}"></div>'
                f'<figcaption>{caption}</figcaption></figure>')

    text = re.sub(r"\{\{shot ([^ }]+) ([^}]*)\}\}", shot, text)
    text = re.sub(r"\{\{crop ([^ }]+) ([0-9./ ]+?) \| ([^}]*)\}\}", crop, text)
    text = re.sub(r"\{\{sql ([^ }]+)\}\}", sql, text)
    text = re.sub(r"\{\{py ([^ }]+)\}\}", py, text)
    text = re.sub(r"\{\{term ([^ }]+)(?: ([a-z ]+))?\}\}", term, text)
    text = text.replace("{{pagebreak}}", '<div class="pagebreak"></div>')
    return text


def highlight_fences(text):
    """```sql ... ``` and ```python ... ``` blocks -> highlighted HTML."""
    def repl(match):
        lang, code = match.group(1), match.group(2)
        if lang == "sql":
            return highlight(code, SqlLexer(), FORMATTER)
        if lang == "python":
            return highlight(code, PythonLexer(), FORMATTER)
        if lang == "term":
            return terminal_block(code)
        return f"<pre>{html.escape(code.rstrip())}</pre>"
    return re.sub(r"```(\w*)\n(.*?)```", repl, text, flags=re.S)


def build(name, source):
    with open(os.path.join(SRC, source), encoding="utf-8") as fh:
        text = fh.read()
    text = highlight_fences(expand_directives(text))
    body = markdown.markdown(text, extensions=["tables", "md_in_html", "sane_lists"])
    title = re.search(r"<h1[^>]*>(.*?)</h1>", body, flags=re.S)
    page = (f"<!doctype html><html lang='en'><head><meta charset='utf-8'>"
            f"<title>{re.sub('<[^>]+>', '', title.group(1)) if title else name}</title>"
            f"<style>{CSS}</style></head><body>{body}</body></html>")
    html_path = os.path.join(DOCS, name + ".html")
    pdf_path = os.path.join(DOCS, name + ".pdf")
    with open(html_path, "w", encoding="utf-8") as fh:
        fh.write(page)
    subprocess.run(
        [find_chrome(), "--headless", "--no-sandbox", "--disable-gpu", "--no-pdf-header-footer",
         f"--print-to-pdf={pdf_path}", "file://" + html_path],
        check=True, capture_output=True, timeout=180)
    os.remove(html_path)
    with open(pdf_path, "rb") as fh:
        pages = len(re.findall(rb"/Type\s*/Page[^s]", fh.read()))
    print(f"{name}.pdf  {pages} pages  {os.path.getsize(pdf_path) // 1024} KB")
    return pages


if __name__ == "__main__":
    wanted = sys.argv[1:] or list(DOCUMENTS)
    for doc in wanted:
        build(doc, DOCUMENTS[doc])
