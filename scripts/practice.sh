#!/usr/bin/env bash
# Create a blank practice workspace for one LLD problem.
#
#   scripts/practice.sh parkinglot      # set up src/main/java/com/you/lld/practice/parkinglot/
#   scripts/practice.sh                 # list the problems you can practise
#
# The workspace gets PROBLEM.md (clarifying questions + requirements from the
# problem's INTERVIEW.md, cut before "Core entities" so there is no solution in it),
# empty model/ service/ service/impl/ folders, and a <Name>Demo with an empty main().
# practice/ is gitignored: nothing you write there is ever committed.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROBLEMS="$ROOT/src/main/java/com/you/lld/problems"
PRACTICE="$ROOT/src/main/java/com/you/lld/practice"
SITE="https://dlkr18.github.io/lld-playbook/cheatsheets"

if [ $# -lt 1 ]; then
  echo "usage: scripts/practice.sh <problem>"
  echo
  echo "problems:"
  for d in "$PROBLEMS"/*/; do [ -f "$d/INTERVIEW.md" ] && basename "$d"; done | column -c 100
  exit 1
fi

name="$1"
case "$name" in               # cheat-sheet names that share another package
  loggingframework|loggingsystem) pkg=logging ;;
  searchengine) pkg=simplesearch ;;
  *) pkg="$name" ;;
esac

src="$PROBLEMS/$pkg"
if [ ! -f "$src/INTERVIEW.md" ]; then
  echo "unknown problem: $name (run scripts/practice.sh with no argument for the list)" >&2
  exit 1
fi

dest="$PRACTICE/$pkg"
if [ -d "$dest" ] && [ -n "$(ls -A "$dest" 2>/dev/null)" ]; then
  echo "$dest already has files. Delete it yourself if you want a fresh start." >&2
  exit 1
fi

demo_file="$(ls "$src"/*Demo.java 2>/dev/null | head -1 || true)"
demo="$(basename "${demo_file:-${pkg}Demo.java}" .java)"
title="$(head -1 "$src/INTERVIEW.md" | sed -E 's/^# *//; s/ *(—|-) *SDE.*//; s/^INTERVIEW\.md *(—|-) *//')"
sheet="$name"
[ "$pkg" = logging ] && [ "$name" = logging ] && sheet=loggingframework
[ "$pkg" = simplesearch ] && [ "$name" = simplesearch ] && sheet=simplesearch

mkdir -p "$dest/model" "$dest/service/impl"

# Problem statement: everything after the title, up to the non-functional requirements
# (they name the implementation, e.g. "CAS on tryOccupy()") or "Core entities", whichever
# comes first. Trailing separators are dropped.
statement="$(awk 'NR>1 && (/^#+ .*[Nn]on-?[Ff]unctional/ || /^## [0-9]+\. Core [Ee]ntit/){exit} NR>1{print}' "$src/INTERVIEW.md" \
  | awk '{l[NR]=$0} END{n=NR; while(n>0 && (l[n]=="---" || l[n]=="")) n--; for(i=1;i<=n;i++) print l[i]}')"

cat > "$dest/PROBLEM.md" <<EOF
# Practice: $title

**Time box: 75 minutes.** Start a timer before you read the requirements.

1. Clarify (5 min): answer the clarifying questions below for yourself, write the answers down.
2. Entities and interfaces (10 min): \`model/\` for entities, \`service/\` for interfaces, \`service/impl/\` for implementations.
3. Runnable main flow by minute 40, in \`$demo.java\`.
4. Then concurrency, edge cases, one test or demo scenario per requirement.
5. Only after the timer: compare with the reference (bottom of this file).

Run:
\`\`\`bash
mvn -q compile
mvn -q exec:java -Dexec.mainClass="com.you.lld.practice.$pkg.$demo"
\`\`\`

---
$statement

## Non-functional requirements: decide them yourself

Write 3-5 before coding. Typical ones: what happens when two callers hit the same
resource at once, which part is likely to change (and needs an interface), what must
never be lost or double-counted, and rough scale (how many entities, how many calls).

---

## Compare after the timer, not before

- Reference code: \`src/main/java/com/you/lld/problems/$pkg/\`
- Walkthrough from "Core entities" on: \`src/main/java/com/you/lld/problems/$pkg/INTERVIEW.md\`
- Cheat sheet: $SITE/$sheet.html

Questions to ask yourself when comparing: what is shared state, what must be atomic,
and what guards it? Which change would hurt your design most, and is there a seam for it?
EOF

cat > "$dest/$demo.java" <<EOF
package com.you.lld.practice.$pkg;

public class $demo {
    public static void main(String[] args) {
        // Build the main flow here. One scenario per requirement in PROBLEM.md.
        System.out.println("TODO: $title");
    }
}
EOF

echo "Ready: ${dest#$ROOT/}"
echo "  1. Read ${dest#$ROOT/}/PROBLEM.md (start a 75-minute timer first)"
echo "  2. Code in model/, service/, service/impl/ and $demo.java"
echo "  3. mvn -q compile && mvn -q exec:java -Dexec.mainClass=\"com.you.lld.practice.$pkg.$demo\""
