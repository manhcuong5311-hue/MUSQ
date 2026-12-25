#!/usr/bin/env python3
"""patch_mirror.py <mirror> : the tour (many views in one launch) in the lab's MIRROR of the app, never in the repo.
build.sh runs it when TOUR=1 is set. Each replacement must find its line exactly as often as it says; when the app's code has
moved on, the assert names the line to look for."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(sys.argv[1], "GymWorkout")
assert os.path.realpath(ROOT) != os.path.realpath(os.path.join(HERE, "../../../GymWorkout")), "that is the repo, not a mirror"


def patch(path, *changes, tail=""):
    p = os.path.join(ROOT, path)
    s = open(p, encoding="utf-8").read()
    for old, new, times in changes:
        assert s.count(old) == times, f"{path}: {s.count(old)} times, not {times}: {old!r}"
        s = s.replace(old, new)
    open(p, "w", encoding="utf-8").write(s + tail)


patch("ContentView.swift",
      ('        if let name = env["HARNESS_VIEW"] ?? env["HARNESS_PHOTO"],',
       '        if let tour = env["HARNESS_TOUR"] {\n            TourHarness(path: tour)\n'
       '        } else if let name = env["HARNESS_VIEW"] ?? env["HARNESS_PHOTO"],', 1),
      tail=open(os.path.join(HERE, "TourHarness.swift.txt"), encoding="utf-8").read())
patch("Features/Exercise3DView.swift",
      ("    @State private var stance = 0\n", "    @State private var stance = HarnessTour.stance\n", 1),
      ("    @State private var setupExpanded = false\n", "    @State private var setupExpanded = HarnessTour.setup\n", 1),
      # The debug guides menu takes 44 pt of the title: judge the header a release build has.
      ("            #if DEBUG\n            if content != nil {\n                Menu {\n",
       "            #if HARNESS_GUIDES\n            if content != nil {\n                Menu {\n", 2))
patch("Features/ExerciseLibraryView.swift",
      ('    @State private var query = ""\n', "    @State private var query = HarnessTour.query\n", 1),
      ("    @State private var stretchOnly = false\n", "    @State private var stretchOnly = HarnessTour.stretches\n", 1))
patch("Features/Stretch/StretchPlayerView.swift",
      ("USDZViewport(resource: stretch.resource, framing: framing, look: look,",
       "USDZViewport(resource: stretch.resource, framing: framing, still: HarnessTour.still, look: look,", 1))
patch("Components/USDZViewport.swift",
      ("                    loadedResource = resource\n                    status = .ready\n",
       "                    loadedResource = resource\n                    status = .ready\n"
       "                    HarnessTour.ready()\n", 1))
print("tour patched into", ROOT)
