"""Draws the ER diagram of the project as an SVG file.

Notation: Silberschatz, Korth, Sudarshan - Database System Concepts, 7th ed.
  rectangle with attribute list   entity set (primary key underlined)
  double rectangle                weak entity set (discriminator: dashed underline)
  diamond / double diamond        relationship set / identifying relationship set
  arrow into an entity            "one" side of the relationship
  plain line                      "many" side
  double line                     total participation
  hollow arrow                    specialization (one shared arrow = disjoint)

This is diagram B of the documents (book notation). Diagram A, in the Visual
Paradigm look, is built from er_model.json with tools/vp_diagram/build.py.

Usage:  python er_diagram.py er_diagram_book_notation.svg
The PNG in docs/ is a screenshot of this SVG (the command is in the README).
"""
import sys

W, H = 2000, 1350
INK = "#16140d"
PAPER = "#ffffff"
HEAD = "#e9e6dd"
FONT = "Liberation Sans, Arial, Helvetica, sans-serif"
ROW = 26
HEADER = 34
PAD = 10

out = []


def add(svg):
    out.append(svg)


def text(x, y, s, size=17, anchor="middle", weight="400", style="", fill=INK):
    add(f'<text x="{x}" y="{y}" font-family="{FONT}" font-size="{size}" text-anchor="{anchor}" '
        f'font-weight="{weight}" fill="{fill}" {style}>{s}</text>')


def entity_height(attrs):
    return HEADER + ROW * len(attrs) + PAD


def entity(x, y, w, name, attrs, weak=False):
    """attrs: list of (name, kind) with kind '' | 'pk' | 'disc'."""
    h = entity_height(attrs)
    if weak:
        add(f'<rect x="{x - 6}" y="{y - 6}" width="{w + 12}" height="{h + 12}" fill="{PAPER}" '
            f'stroke="{INK}" stroke-width="2"/>')
    add(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{PAPER}" stroke="{INK}" stroke-width="2"/>')
    add(f'<rect x="{x}" y="{y}" width="{w}" height="{HEADER}" fill="{HEAD}" stroke="{INK}" stroke-width="2"/>')
    text(x + w / 2, y + 24, name, size=19, weight="700")
    for i, (attr, kind) in enumerate(attrs):
        ty = y + HEADER + ROW * i + 22
        text(x + 14, ty, attr, size=16, anchor="start")
        if kind:
            length = len(attr) * 8.6
            dash = ' stroke-dasharray="5 3"' if kind == "disc" else ""
            add(f'<line x1="{x + 14}" y1="{ty + 4}" x2="{x + 14 + length}" y2="{ty + 4}" '
                f'stroke="{INK}" stroke-width="1.4"{dash}/>')
    return h


def diamond(cx, cy, label, double=False, w=140, h=70):
    def pts(dw, dh):
        return f"{cx - dw},{cy} {cx},{cy - dh} {cx + dw},{cy} {cx},{cy + dh}"
    if double:
        add(f'<polygon points="{pts(w / 2 + 9, h / 2 + 6)}" fill="{PAPER}" stroke="{INK}" stroke-width="2"/>')
    add(f'<polygon points="{pts(w / 2, h / 2)}" fill="{PAPER}" stroke="{INK}" stroke-width="2"/>')
    text(cx, cy + 6, label, size=16)


def line(points, double=False, arrow=False):
    """Polyline through the points. arrow=True puts an arrowhead at the LAST point."""
    path = " ".join(f"{x},{y}" for x, y in points)
    if double:
        add(f'<polyline points="{path}" fill="none" stroke="{INK}" stroke-width="7"/>')
        add(f'<polyline points="{path}" fill="none" stroke="{PAPER}" stroke-width="3"/>')
    else:
        add(f'<polyline points="{path}" fill="none" stroke="{INK}" stroke-width="2"/>')
    if arrow:
        (x1, y1), (x2, y2) = points[-2], points[-1]
        arrow_head(x1, y1, x2, y2)


def arrow_head(x1, y1, x2, y2, size=15, hollow=False):
    dx, dy = x2 - x1, y2 - y1
    length = (dx * dx + dy * dy) ** 0.5
    ux, uy = dx / length, dy / length
    bx, by = x2 - ux * size, y2 - uy * size
    px, py = -uy * size * 0.5, ux * size * 0.5
    fill = PAPER if hollow else INK
    add(f'<polygon points="{x2},{y2} {bx + px},{by + py} {bx - px},{by - py}" fill="{fill}" '
        f'stroke="{INK}" stroke-width="2"/>')


def rel_attribute(x, y, w, label, to):
    """Attribute of a relationship: a small box tied to the diamond with a dashed line."""
    add(f'<line x1="{to[0]}" y1="{to[1]}" x2="{to[2]}" y2="{to[3]}" stroke="{INK}" stroke-width="1.6" '
        f'stroke-dasharray="6 4"/>')
    add(f'<rect x="{x}" y="{y}" width="{w}" height="28" fill="{PAPER}" stroke="{INK}" stroke-width="1.6"/>')
    text(x + w / 2, y + 20, label, size=16)


def role(x, y, label):
    text(x, y, label, size=15, style='font-style="italic"')


# ---------------------------------------------------------------- canvas
add(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">')
add(f'<rect width="{W}" height="{H}" fill="{PAPER}"/>')
text(40, 52, "Blogging platform (project 9.1): entity-relationship diagram", size=26, anchor="start", weight="700")
text(40, 80, "SE 2230 Database Systems · Doğukan Mete Ürker · 24070006082 · Section 2", size=16, anchor="start")

# ---------------------------------------------------------- relationships
# drawn first, so that the entity boxes cover the line ends

# concerns : audit_log (many, total) -> user (one)
line([(300, 230), (530, 230)], double=True)
line([(530, 230), (760, 230)], arrow=True)
diamond(530, 230, "concerns")

# performed_by : audit_log (many) -> administrator (one)
line([(120, 372), (120, 510)])
line([(120, 510), (120, 650)], arrow=True)
diamond(120, 510, "performed_by", w=150)

# written_by : comment (many, total) -> user (one)
line([(1760, 1080), (1900, 1080), (1900, 650)], double=True)
line([(1900, 650), (1900, 145), (1000, 145)], arrow=True)
diamond(1900, 650, "written_by")

# likes : user (many) - post (many), attribute liked_at
line([(1000, 250), (1600, 250), (1600, 570)])
rel_attribute(1150, 168, 100, "liked_at", (1200, 196, 1200, 215))
diamond(1200, 250, "likes")

# bookmarks : user (many) - post (many), attribute saved_at
line([(1000, 318), (1480, 318), (1480, 570)])
rel_attribute(1330, 378, 100, "saved_at", (1380, 353, 1380, 378))
diamond(1380, 318, "bookmarks")

# follows : user (many) - author (many), attribute followed_at
line([(980, 346), (980, 650)])
rel_attribute(1080, 476, 120, "followed_at", (1050, 490, 1080, 490))
diamond(980, 490, "follows")

# specialization: reader, author, administrator ISA user (disjoint, total)
line([(240, 650), (240, 585), (930, 585), (930, 650)])
line([(540, 650), (540, 585)])
line([(840, 585), (840, 362)])
arrow_head(840, 400, 840, 346, size=22, hollow=True)
text(856, 430, "total", size=16, anchor="start", style='font-style="italic"')
text(856, 452, "disjoint", size=16, anchor="start", style='font-style="italic"')

# writes : author (one) <- post (many, total)
line([(1280, 698), (1140, 698)], arrow=True)
line([(1280, 698), (1420, 698)], double=True)
diamond(1280, 698, "writes")

# filed_in : post (many, total) -> category (one)
line([(1420, 780), (800, 780), (800, 970)], double=True)
line([(800, 970), (800, 1180), (660, 1180)], arrow=True)
diamond(800, 970, "filed_in")

# tagged : post (many) - tag (many)
line([(1460, 796), (1460, 1070), (1280, 1070)])
diamond(1460, 880, "tagged")

# has : comment (many, total) -> post (one), identifying relationship
line([(1640, 1020), (1640, 920)], double=True)
line([(1640, 920), (1640, 796)], arrow=True)
diamond(1640, 920, "has", double=True, w=120, h=64)

# reply_to : comment (reply, many) -> comment (parent, one)
line([(1560, 1148), (1560, 1262), (1575, 1262)])
line([(1705, 1262), (1720, 1262), (1720, 1149)], arrow=True)
diamond(1640, 1262, "reply_to", w=130)
role(1524, 1210, "reply")
role(1758, 1210, "parent")

# prefers : reader (many) -> category (one)
line([(540, 720), (540, 910)])
line([(540, 910), (540, 1130)], arrow=True)
diamond(540, 910, "prefers")

# ---------------------------------------------------------------- entities
entity(60, 120, 240, "audit_log", [
    ("log_id", "pk"), ("logged_at", ""), ("action", ""), ("post_id", ""), ("comment_no", ""),
    ("reason", ""), ("snapshot", ""), ("db_user", "")])

entity(760, 120, 240, "user", [
    ("user_id", "pk"), ("username", ""), ("email", ""), ("password_hash", ""),
    ("display_name", ""), ("status", ""), ("created_at", "")])

entity(60, 650, 240, "administrator", [("staff_title", ""), ("appointed_on", "")])
entity(420, 650, 240, "reader", [("weekly_digest", "")])
entity(900, 650, 240, "author", [("bio", ""), ("website_url", "")])

entity(1420, 570, 240, "post", [
    ("post_id", "pk"), ("title", ""), ("body", ""), ("status", ""),
    ("created_at", ""), ("updated_at", ""), ("published_at", "")])

entity(420, 1130, 240, "category", [("category_id", "pk"), ("name", ""), ("description", "")])
entity(1040, 1020, 240, "tag", [("tag_id", "pk"), ("name", "")])
entity(1520, 1020, 240, "comment", [("comment_no", "disc"), ("body", ""), ("created_at", "")], weak=True)

# ------------------------------------------------------------------ legend
lx, ly = 40, 890
add(f'<rect x="{lx}" y="{ly}" width="350" height="420" fill="{PAPER}" stroke="{INK}" stroke-width="1.2"/>')
text(lx + 16, ly + 30, "Notation (Silberschatz, 7th edition)", size=17, anchor="start", weight="700")
rows = [
    "entity set: box, primary key underlined",
    "weak entity set: double box,",
    "    discriminator with dashed underline",
    "relationship set: diamond",
    "identifying relationship: double diamond",
    "arrow: at most one (the \"one\" side)",
    "plain line: many",
    "double line: total participation",
    "    (every entity takes part)",
    "dashed line to a box: attribute",
    "    of the relationship",
    "hollow arrow: specialization (ISA);",
    "    one shared arrow = disjoint",
]
for i, row in enumerate(rows):
    text(lx + 16, ly + 62 + i * 27, row.replace(" ", "&#160;") if row.startswith("    ") else row,
         size=15, anchor="start")

add("</svg>")

if __name__ == "__main__":
    target = sys.argv[1] if len(sys.argv) > 1 else "er_diagram_book_notation.svg"
    with open(target, "w", encoding="utf-8") as fh:
        fh.write("\n".join(out))
    print("wrote", target)
