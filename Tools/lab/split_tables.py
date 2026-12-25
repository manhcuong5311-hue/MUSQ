#!/usr/bin/env python3
"""split_tables.py <root of a copy of the repo> [--check]
Cuts the app's longest tables into parts of a few entries each, each with its type written out (2026-12-25).

Swift checks a table written as one literal in one go. `FaultPoses.table` (513 lifts) alone took the compiler 32 GB of
memory in the step "Emitting module for GymWorkout"; in parts of six it takes 1.3 GB, and on a 16 GB Mac a lab build went
from eight minutes (or being killed "without specifying any errors") to two. build.sh runs this on the mirror, never on
the app's own source. The entries and their order stay as they are; --check only says what would be cut.
"""
import os
import re
import sys

# file, table, its type, what stands before "static let", is it a dictionary, entries in a part
TABLES = [
    ("Models/FaultPoses.swift", "table", "[String: [String: FaultPose]]", "private ", True, 6),
    ("Models/SampleData.swift", "exercises", "[Exercise]", "", False, 25),
    ("Models/SampleData.swift", "contentByExercise", "[String: ExerciseContent]", "private ", True, 40),
    ("Models/SampleData.swift", "modelByExercise", "[String: ExerciseModel]", "private ", True, 20),
    ("Models/SampleData.swift", "stancesByExercise", "[String: [ExerciseStance]]", "private ", True, 4),
]
JOIN = """    private static func joinedParts<T>(_ parts: [[T]]) -> [T] { Array(parts.joined()) }
    private static func mergedParts<V>(_ parts: [[String: V]]) -> [String: V] {
        parts.reduce(into: [:]) { all, part in all.merge(part) { first, _ in first } }
    }"""


def depth_after(line, depth, comment):
    """The bracket depth at the end of a line, strings and comments left out."""
    i = 0
    while i < len(line):
        if comment:
            if line.startswith("*/", i):
                comment, i = False, i + 2
            else:
                i += 1
            continue
        if line.startswith("//", i):
            break
        if line.startswith("/*", i):
            comment, i = True, i + 2
            continue
        c = line[i]
        if c == '"':
            i += 1
            while i < len(line) and line[i] != '"':
                i += 2 if line[i] == "\\" else 1
        elif c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
        i += 1
    return depth, comment


def cut(lines, name, kind, before, dictionary, size):
    """The table's lines replaced by its parts and the one line that joins them. Returns how many entries and parts."""
    opening = "    %sstatic let %s: %s = [" % (before, name, kind)
    if lines.count(opening) != 1:
        sys.exit("split_tables.py: no single line %r" % opening.strip())
    top = lines.index(opening)
    depth, comment, starts, lead = 1, False, [], top + 1
    for i in range(top + 1, len(lines)):
        text = lines[i].strip()
        real = bool(text) and not text.startswith("//") and not comment
        if depth == 1 and real and text != "]":
            starts.append(lead)
        depth, comment = depth_after(lines[i], depth, comment)
        if depth == 0:
            end = i
            break
        if depth == 1 and real:
            lead = i + 1      # the comments above an entry go with it
    if lines[end] != "    ]" or len(set(starts)) != len(starts):
        sys.exit("split_tables.py: %s is not laid out as expected near line %d" % (name, end + 1))
    parts = []
    for k in range(0, len(starts), size):
        last = starts[k + size] if k + size < len(starts) else end
        parts += ["    private static let %sPart%d: %s = [" % (name, k // size + 1, kind)] + lines[starts[k]:last] + ["    ]"]
    count = (len(starts) + size - 1) // size
    whole = "    %sstatic let %s: %s = %s([%s])" % (before, name, kind, "mergedParts" if dictionary else "joinedParts",
                                                    ", ".join("%sPart%d" % (name, n + 1) for n in range(count)))
    lines[top:end + 1] = [whole] + parts
    return len(starts), count


def main():
    root, check = sys.argv[1], "--check" in sys.argv
    for file in dict.fromkeys(t[0] for t in TABLES):
        path = os.path.join(root, "GymWorkout", file)
        lines = open(path, encoding="utf-8").read().split("\n")
        said = []
        for _, name, kind, before, dictionary, size in (t for t in TABLES if t[0] == file):
            said.append("%s %d in %d" % ((name,) + cut(lines, name, kind, before, dictionary, size)))
        first = re.compile(r"    (private )?static let \w+: .* = (joined|merged)Parts\(")
        at = next(i for i, line in enumerate(lines) if first.match(line))
        lines[at:at] = JOIN.split("\n")
        if not check:
            open(path, "w", encoding="utf-8").write("\n".join(lines))
        print("tables in parts:", os.path.basename(file), "·", ", ".join(said))


if __name__ == "__main__":
    main()
