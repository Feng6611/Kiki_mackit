#!/bin/sh
# Dynamically lists every host-overridable localization key referenced in Kiki_mackit/Sources.
# Replaces manual Localization key tables in Docs/Kiki*.md.
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

python3 - <<'PY'
import pathlib, re
main = re.compile(r'(?:String\(localized:|Text\()\s*"([^"]+)"[^)]*bundle:\s*\.main')
fallback = re.compile(r'KikiLocalization\.string\("([^"]+)"')
hits = []
for p in sorted(pathlib.Path("Sources").rglob("*.swift")):
    text = p.read_text(encoding="utf-8")
    for m in sorted([*main.finditer(text), *fallback.finditer(text)], key=lambda m: m.start()):
        line = text[:m.start()].count("\n") + 1
        hits.append((p.parts[1], str(p), line, m.group(1)))
for mod, path, line, key in hits:
    print(f"{mod}\t{key}\t({path}:{line})")
PY
