"""Knowledge-base validator for Blood & Sovereignty (KB governance plan, agent D3, 2026-11-11).

Read-only: it reports and never rewrites anything. Python 3 standard library only.

    python tools/docs/check_kb.py [--root <repo>] [--quiet] [--no-warnings]

Exit 0 when there are no findings (warnings don't count), 1 when there are findings, 2 on bad arguments.

Files checked: docs/**/*.md, CLAUDE.md and .claude/plans/kb-*.md. Checks:
  links      relative Markdown links and #anchors resolve (GitHub-style heading anchors; code is skipped)
  dup-id     a Q-xx row twice in GDD §17; an ADR, REQ or ISS id defined twice in its register
  header     docs/**: an `Authority:`, a `Status:` (current / historical / proposal / reference) and a
             `Last reviewed: YYYY-MM-DD` near the top. Exempt: docs/owner-briefs/OB-*.md (verbatim archives),
             docs/templates/**, any TEMPLATE.md, and docs/engine-reference/** (third-party engine notes)
  milestone  docs/** and CLAUDE.md: milestone references outside M1–M18 and M18A, unless the line marks old
             numbering ("old", "earlier", "previous", "former", "superseded", "renumbered", "numbering").
             Not after a hyphen ("A-M19" is an audit item id)
  vocab      status and provenance cells in the register tables use the plan §3 vocabularies
  undefined  ISS-, REQ- and ADR- ids cited anywhere but not defined in their registers
  stale      WARNING only: a system sheet's `Last reviewed` date is older than the newest modification time of
             the repository paths it cites; or a cited path doesn't exist
Owner briefs are archived verbatim, so only their links are checked.
"""
import argparse
import datetime
import os
import re
import sys
import urllib.parse
from pathlib import Path

STATUS_VALUES = {"current", "historical", "proposal", "reference"}
DECISION_STATUS = ["Proposed", "Accepted", "Rejected", "Superseded", "Deferred", "Open"]
PROVENANCE = ["Owner instructed", "Owner approved", "Claude proposed", "Claude decided (delegated)"]
IMPLEMENTATION_STATUS = ["Not started", "Planned", "Implemented", "Verified", "Owner accepted"]
MILESTONE_STATUS = ["Planned", "In progress", "Implemented", "Verified", "Handed off", "Owner accepted", "Closed"]
ISSUE_STATUS = ["Open", "In progress", "Fixed (awaiting verification)", "Verified", "Accepted limitation",
                "Deferred", "Rejected"]
# Register file -> the vocabulary of its plain "Status" column.
REGISTERS = {
    "docs/decisions/README.md": DECISION_STATUS,
    "docs/project/MILESTONES.md": MILESTONE_STATUS,
    "docs/project/REQUIREMENTS.md": IMPLEMENTATION_STATUS,
    "docs/project/ISSUES.md": ISSUE_STATUS,
}
HEADER_EXEMPT = (re.compile(r"^docs/owner-briefs/OB-.*\.md$"), re.compile(r"^docs/templates/"),
                 re.compile(r"(^|/)TEMPLATE\.md$"), re.compile(r"^docs/engine-reference/"))
OLD_NUMBERING = re.compile(r"\b(old|earlier|previous|former|superseded|renumbered|numbering)\b", re.I)
# Not after a hyphen or a word character: "A-M19" is audit A's item 19, "P-M3" the M3 plan.
MILESTONE = re.compile(r"(?<![-\w])M(\d{1,3})([A-Z]?)\b")
ID_PATTERNS = {"ISS": re.compile(r"\bISS-\d{3}\b"), "REQ": re.compile(r"\bREQ-[A-Z][A-Z0-9]*-\d{2,}\b"),
               "ADR": re.compile(r"\bADR-\d{4}\b")}
LINK = re.compile(r"!?\[(?:[^\[\]]|\[[^\[\]]*\])*\]\(\s*(<[^>]*>|[^)\s]+)(?:\s+\"[^\"]*\")?\s*\)")
INLINE_CODE = re.compile(r"(`+)(.+?)\1")
HEADING = re.compile(r"^(#{1,6})\s+(.*?)\s*#*\s*$")
HTML_ANCHOR = re.compile(r"<a\s+(?:id|name)=\"([^\"]+)\"", re.I)
DATE = re.compile(r"Last reviewed:\**\s*(\d{4}-\d{2}-\d{2})")
CODE_PATH = re.compile(r"`([A-Za-z0-9_.][A-Za-z0-9_./-]*)`")
REPO_DIRS = ("core/", "systems/", "ui/", "tools/", "tests/", "content/", "actors/", "world/", "assets/",
             "art_source/", "addons/", "export_presets.cfg", "project.godot", "default_bus_layout.tres")


class Report:
    def __init__(self):
        self.findings = []  # (check, path, line, message)
        self.warnings = []

    def add(self, check, path, line, message):
        self.findings.append((check, path, line, message))

    def warn(self, check, path, line, message):
        self.warnings.append((check, path, line, message))


class Doc:
    """One Markdown file: its lines with code blanked out, and its heading anchors."""

    def __init__(self, root, rel):
        self.rel = rel
        self.path = root / rel
        self.raw = self.path.read_text(encoding="utf-8", errors="replace").splitlines()
        self.lines = []  # code fences blanked, inline code removed
        in_fence = False
        fence = ""
        for line in self.raw:
            stripped = line.lstrip()
            if not in_fence and (stripped.startswith("```") or stripped.startswith("~~~")):
                in_fence, fence = True, stripped[:3]
                self.lines.append("")
                continue
            if in_fence:
                if stripped.startswith(fence):
                    in_fence = False
                self.lines.append("")
                continue
            self.lines.append(INLINE_CODE.sub(lambda m: " " * len(m.group(0)), line))
        self.anchors = set()
        counts = {}
        for i, line in enumerate(self.lines):
            m = HEADING.match(self.raw[i]) if line else None
            if m:
                base = slug(m.group(2))
                n = counts.get(base, 0)
                counts[base] = n + 1
                self.anchors.add(base if n == 0 else f"{base}-{n}")
            for a in HTML_ANCHOR.findall(self.raw[i]):
                self.anchors.add(a)


def slug(text):
    """GitHub's heading anchor: link text kept, markup and punctuation dropped, lower case, spaces to hyphens."""
    text = re.sub(r"!?\[([^\]]*)\]\([^)]*\)", r"\1", text)
    text = re.sub(r"<[^>]+>", "", text).strip().lower()
    text = re.sub(r"[^\w\- ]", "", text)
    return text.replace(" ", "-")


def rel_of(root, path):
    return path.relative_to(root).as_posix()


def collect(root):
    files = sorted(p for p in (root / "docs").rglob("*.md") if p.is_file())
    for extra in [root / "CLAUDE.md"] + sorted((root / ".claude" / "plans").glob("kb-*.md")):
        if extra.is_file():
            files.append(extra)
    return [rel_of(root, p) for p in files]


def check_links(root, docs, report):
    cache = {d.rel: d for d in docs}
    for doc in docs:
        for i, line in enumerate(doc.lines, 1):
            for m in LINK.finditer(line):
                target = m.group(1).strip("<>")
                if re.match(r"^[a-z][a-z0-9+.-]*:", target, re.I) or target.startswith("//"):
                    continue  # http:, mailto: and the like
                path_part, _, anchor = target.partition("#")
                path_part = urllib.parse.unquote(path_part)
                if path_part:
                    dest = (doc.path.parent / path_part).resolve()
                    try:
                        dest_rel = rel_of(root, dest)
                    except ValueError:
                        report.add("links", doc.rel, i, f"link leaves the repository: {target}")
                        continue
                    if not dest.exists():
                        report.add("links", doc.rel, i, f"broken link: {target}")
                        continue
                else:
                    dest, dest_rel = doc.path, doc.rel
                if anchor and dest.suffix.lower() == ".md" and dest.is_file():
                    if dest_rel not in cache:
                        cache[dest_rel] = Doc(root, dest_rel)
                    if urllib.parse.unquote(anchor).lower() not in cache[dest_rel].anchors:
                        report.add("links", doc.rel, i, f"missing anchor: {target}")


def table_rows(doc):
    """Yields (line number, header cells, row cells) for every Markdown table row."""
    header = None
    for i, raw in enumerate(doc.raw, 1):
        line = doc.lines[i - 1] if doc.lines[i - 1] or not raw.strip() else ""
        if not raw.lstrip().startswith("|") or not line:
            header = None
            continue
        cells = [c.strip() for c in raw.strip().strip("|").replace("\\|", "\x00").split("|")]
        cells = [c.replace("\x00", "|") for c in cells]
        if header is None:
            header = cells
        elif all(re.fullmatch(r":?-{2,}:?", c) for c in cells if c):
            continue
        else:
            yield i, header, cells


def plain(cell):
    cell = re.sub(r"!?\[([^\]]*)\]\([^)]*\)", r"\1", cell)
    return cell.replace("**", "").replace("`", "").replace("*", "").strip()


def first_cell_ids(doc, pattern):
    for i, _, cells in table_rows(doc):
        if cells:
            for found in pattern.findall(plain(cells[0])):
                yield found, i


def check_ids(root, docs, report):
    defined = {"ISS": set(), "REQ": set(), "ADR": set()}
    present = {}
    by_rel = {d.rel: d for d in docs}
    # Q-xx rows in GDD §17.
    gdd = by_rel.get("docs/GAME_DESIGN_DOCUMENT.md")
    if gdd:
        start = next((i for i, l in enumerate(gdd.raw) if re.match(r"^##\s+17\.", l)), None)
        if start is not None:
            end = next((i for i in range(start + 1, len(gdd.raw)) if re.match(r"^##\s", gdd.raw[i])), len(gdd.raw))
            seen = {}
            for i in range(start, end):
                raw = gdd.raw[i]
                if raw.lstrip().startswith("|"):
                    first = plain(raw.strip().strip("|").split("|")[0])
                    if re.fullmatch(r"Q-\d+", first):
                        if first in seen:
                            report.add("dup-id", gdd.rel, i + 1, f"{first} has a row twice in GDD §17 (first at line {seen[first]})")
                        else:
                            seen[first] = i + 1
    registers = {"ISS": "docs/project/ISSUES.md", "REQ": "docs/project/REQUIREMENTS.md",
                 "ADR": "docs/decisions/README.md"}
    for kind, rel in registers.items():
        doc = by_rel.get(rel)
        present[kind] = doc is not None
        if not doc:
            continue
        seen = {}
        for found, line in first_cell_ids(doc, ID_PATTERNS[kind]):
            if found in seen:
                report.add("dup-id", rel, line, f"{found} is defined twice (first at line {seen[found]})")
            else:
                seen[found] = line
            defined[kind].add(found)
    adr_files = {}
    for p in sorted((root / "docs" / "decisions").glob("ADR-*.md")):
        m = re.match(r"(ADR-\d{4})", p.name)
        if not m:
            continue
        if m.group(1) in adr_files:
            report.add("dup-id", rel_of(root, p), 1, f"{m.group(1)} has two files (also {adr_files[m.group(1)]})")
        adr_files[m.group(1)] = p.name
        defined["ADR"].add(m.group(1))
        present["ADR"] = True
    # Citations.
    cited = {"ISS": {}, "REQ": {}, "ADR": {}}
    for doc in docs:
        if doc.rel.startswith("docs/owner-briefs/"):
            continue
        for i, line in enumerate(doc.raw, 1):
            for kind, pattern in ID_PATTERNS.items():
                for found in pattern.findall(line):
                    cited[kind].setdefault(found, []).append(f"{doc.rel}:{i}")
    for kind, ids in cited.items():
        missing = sorted(i for i in ids if i not in defined[kind])
        if not missing:
            continue
        if not present[kind]:
            report.add("undefined", registers[kind], 0,
                       f"register missing: {len(missing)} {kind} id(s) cited but nothing defines them")
            continue
        for found in missing:
            where = ids[found]
            more = f" and {len(where) - 3} more" if len(where) > 3 else ""
            report.add("undefined", where[0].split(":")[0], int(where[0].split(":")[1]),
                       f"{found} is cited but not defined ({', '.join(where[:3])}{more})")


def check_headers(docs, report):
    for doc in docs:
        if not doc.rel.startswith("docs/") or any(p.search(doc.rel) for p in HEADER_EXEMPT):
            continue
        top = "\n".join(doc.raw[:15])
        problems = []
        if not re.search(r"^\**Authority:", top, re.M):
            problems.append("no `Authority:`")
        m = re.search(r"Status:\**\s*([A-Za-z]+)", top)
        if not m:
            problems.append("no `Status:`")
        elif m.group(1).lower() not in STATUS_VALUES:
            problems.append(f"Status `{m.group(1)}` is not current / historical / proposal / reference")
        if not DATE.search(top):
            problems.append("no `Last reviewed: YYYY-MM-DD`")
        if problems:
            report.add("header", doc.rel, 1, "; ".join(problems))


def check_milestones(docs, report):
    for doc in docs:
        if doc.rel.startswith(("docs/owner-briefs/", "docs/engine-reference/", ".claude/")):
            continue  # verbatim briefs, third-party notes, and the audits' own item ids (M1-M20 in audit A)
        for i, line in enumerate(doc.lines, 1):
            for m in MILESTONE.finditer(line):
                number, suffix = int(m.group(1)), m.group(2)
                ok = (1 <= number <= 18 and not suffix) or (number == 18 and suffix == "A")
                if not ok and not OLD_NUMBERING.search(line):
                    report.add("milestone", doc.rel, i, f"{m.group(0)} is not a milestone (M1-M18, M18A)")


def allowed(value, vocabulary):
    value = plain(value)
    if not value or value[0] in "—–-":
        return True  # empty, or a dash with an optional note: "– (no proposal)"
    return any(value == v or re.match(re.escape(v) + r"(\s*[(;,:]|\s+[—–-]\s)", value) for v in vocabulary)


def check_vocab(docs, report):
    by_rel = {d.rel: d for d in docs}
    for rel, status_vocab in REGISTERS.items():
        doc = by_rel.get(rel)
        if not doc:
            continue
        for i, header, cells in table_rows(doc):
            if cells and plain(cells[0]).lower() == "total":
                continue
            for col, name in enumerate(header):
                key = plain(name).lower()
                if col >= len(cells):
                    continue
                if key.startswith("provenance") or key == "decision provenance":
                    vocab = PROVENANCE
                elif "implementation" in key and "status" in key:
                    vocab = IMPLEMENTATION_STATUS
                elif "milestone" in key and "status" in key:
                    vocab = MILESTONE_STATUS
                elif key == "status" or key.endswith(" status"):
                    vocab = status_vocab
                else:
                    continue
                if not allowed(cells[col], vocab):
                    report.add("vocab", rel, i, f"`{plain(cells[col])}` in column '{plain(name)}' is not one of: "
                                                + ", ".join(vocab))


def newest_mtime(path):
    if path.is_file():
        return path.stat().st_mtime
    newest = 0.0
    for dirpath, dirnames, filenames in os.walk(path):
        dirnames[:] = [d for d in dirnames if not d.startswith(".") and d != "__pycache__"]
        for name in filenames:
            if not name.endswith(".uid"):
                newest = max(newest, (Path(dirpath) / name).stat().st_mtime)
    return newest


def check_staleness(root, docs, report):
    for doc in docs:
        if not doc.rel.startswith("docs/systems/") or doc.path.name == "README.md":
            continue
        m = DATE.search("\n".join(doc.raw[:15]))
        if not m:
            continue  # the header check reports it
        reviewed = datetime.date.fromisoformat(m.group(1))
        newest, newest_path = 0.0, ""
        for i, raw in enumerate(doc.raw, 1):
            for p in CODE_PATH.findall(raw):
                if not p.startswith(REPO_DIRS) or "*" in p:
                    continue
                target = root / p.rstrip("/")
                if not target.exists():
                    report.warn("stale", doc.rel, i, f"cited path does not exist: {p}")
                    continue
                t = newest_mtime(target)
                if t > newest:
                    newest, newest_path = t, p
        if newest and datetime.date.fromtimestamp(newest) > reviewed:
            changed = datetime.date.fromtimestamp(newest).isoformat()
            report.warn("stale", doc.rel, 1, f"Last reviewed {reviewed} but {newest_path} changed on {changed}")


def main(argv):
    parser = argparse.ArgumentParser(description="Check the knowledge base (read-only).")
    parser.add_argument("--root", default=str(Path(__file__).resolve().parents[2]), help="repository root")
    parser.add_argument("--quiet", action="store_true", help="print only the summary line")
    parser.add_argument("--no-warnings", action="store_true", help="skip the staleness warnings")
    try:
        args = parser.parse_args(argv)
    except SystemExit as e:
        return 2 if e.code else 0
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    root = Path(args.root).resolve()
    if not (root / "docs").is_dir():
        print(f"check_kb: no docs/ folder under {root}", file=sys.stderr)
        return 2
    docs = [Doc(root, rel) for rel in collect(root)]
    report = Report()
    check_links(root, docs, report)
    check_ids(root, docs, report)
    check_headers(docs, report)
    check_milestones(docs, report)
    check_vocab(docs, report)
    if not args.no_warnings:
        check_staleness(root, docs, report)
    if not args.quiet:
        for kind, items in (("FINDING", report.findings), ("WARNING", report.warnings)):
            for check, path, line, message in sorted(items, key=lambda f: (f[0], f[1], f[2])):
                where = f"{path}:{line}" if line else path
                print(f"{kind} [{check}] {where}: {message}")
    counts = {}
    for check, *_ in report.findings:
        counts[check] = counts.get(check, 0) + 1
    detail = ", ".join(f"{k} {v}" for k, v in sorted(counts.items())) or "none"
    print(f"check_kb: {len(docs)} files, {len(report.findings)} findings ({detail}), "
          f"{len(report.warnings)} warnings")
    return 1 if report.findings else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
