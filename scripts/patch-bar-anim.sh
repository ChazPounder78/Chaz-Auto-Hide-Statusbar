#!/usr/bin/env bash
# Patch the Omarchy bar to animate hide/show (slide and/or fade).
#
# Idempotent: runs only once per Bar.qml. Backs the file up to Bar.qml.orig.
# Re-run after an Omarchy upgrade replaces /usr/share/omarchy/shell.
#
# The patched Bar exposes three properties driven live by the bar-autohide
# widget: hideAnimation (bool), hideAnimationStyle (0 slide, 1 slide+fade,
# 2 fade) and hideAnimationMs. With hideAnimation off the bar keeps its
# original instant snap (no regression).
#
# Usage: sudo ./patch-bar-anim.sh
set -e

BAR_FILE="/usr/share/omarchy/shell/plugins/bar/Bar.qml"
MARKER="BAR-AUTO-HIDE ANIMATION"

if [ ! -f "$BAR_FILE" ]; then
  echo "error: $BAR_FILE not found" >&2
  exit 1
fi

if grep -q "$MARKER" "$BAR_FILE"; then
  echo "Bar.qml already patched — skipping base patch."
else
  if [ ! -f "$BAR_FILE.orig" ]; then
    cp "$BAR_FILE" "$BAR_FILE.orig"
    echo "backup -> $BAR_FILE.orig"
  fi

python3 - "$BAR_FILE" <<'PY'
import sys
path = sys.argv[1]
src = open(path).read()

old_a = "  property bool barHidden: false"
new_a = old_a + """

  // --- BAR-AUTO-HIDE ANIMATION (chaz.bar-autohide) -----------------------
  // Optional slide/fade when the bar hides/shows. Driven live by the
  // bar-autohide widget (these props are intentionally writable). When
  // hideAnimation is off, the bar keeps its original instant snap.
  property bool hideAnimation: false
  property int hideAnimationStyle: 0      // 0 slide, 1 slide+fade, 2 fade
  property int hideAnimationMs: 220
  // 0 = shown, 1 = hidden; the Behavior eases both slide and fade per frame.
  property real barHiddenProgress: barHidden ? 1.0 : 0.0
  Behavior on barHiddenProgress {
    enabled: root.hideAnimation && root.hideAnimationMs > 0
    NumberAnimation { duration: root.hideAnimationMs; easing.type: Easing.InOutCubic }
  }
  readonly property bool barUseSlide: root.hideAnimation && root.hideAnimationStyle !== 2
  readonly property bool barUseFade: root.hideAnimation && root.hideAnimationStyle !== 0
  // Margin multiplier: animated for slide styles, instant when animation is
  // off, and pinned to 0 for fade-only (the surface fades in place instead).
  property real hideSlideAmount: root.barUseSlide ? root.barHiddenProgress : (root.hideAnimation ? 0 : (root.barHidden ? 1 : 0))
  // Content opacity multiplier: 1 for slide-only or no animation.
  readonly property real hideFadeAmount: root.barUseFade ? (1 - root.barHiddenProgress) : 1
"""

old_b = """    margins {
      top: root.barHidden && root.position === "top" ? -root.barSize : 0
      bottom: root.barHidden && root.position === "bottom" ? -root.barSize : 0
      left: root.barHidden && root.position === "left" ? -root.barSize : 0
      right: root.barHidden && root.position === "right" ? -root.barSize : 0
    }"""
new_b = """    margins {
      top: root.position === "top" ? -root.barSize * root.hideSlideAmount : 0
      bottom: root.position === "bottom" ? -root.barSize * root.hideSlideAmount : 0
      left: root.position === "left" ? -root.barSize * root.hideSlideAmount : 0
      right: root.position === "right" ? -root.barSize * root.hideSlideAmount : 0
    }"""

old_c = """    Loader {
      anchors.fill: parent
      sourceComponent: root.vertical ? verticalBar : horizontalBar"""
new_c = """    Loader {
      anchors.fill: parent
      opacity: root.hideFadeAmount
      sourceComponent: root.vertical ? verticalBar : horizontalBar"""

count = 0
for old, new in ((old_a, new_a), (old_b, new_b), (old_c, new_c)):
    if old not in src:
        print("error: pattern not found:\n" + old[:80], file=sys.stderr)
        sys.exit(1)
    src = src.replace(old, new, 1)
    count += 1

open(path, "w").write(src)
print(f"patched {path} ({count}/3 applied)")
PY

fi

# Safety net for barHidden: the directory FileView can miss creation/removal
# of the `bar-off` flag file, leaving the bar stuck visible until a shell
# restart. Re-probe it on a slow timer so the flag always lands.
if ! grep -q "barHiddenSafetyProbe" "$BAR_FILE"; then
  python3 - "$BAR_FILE" <<'PY'
import sys
path = sys.argv[1]
src = open(path).read()

old = "  readonly property real hideFadeAmount: root.barUseFade ? (1 - root.barHiddenProgress) : 1"
new = old + """

  // Safety net: the directory watcher can miss creation/removal of the
  // bar-off flag file, so re-probe it on a slow timer to keep barHidden
  // honest. Cheap (~one bash test every 800 ms).
  Timer {
    id: barHiddenSafetyProbe
    interval: 800
    repeat: true
    running: true
    triggeredOnStart: true
    onTriggered: barHiddenProbe.running = true
  }
"""
if old not in src:
    print("error: hideFadeAmount line not found", file=sys.stderr)
    sys.exit(1)
src = src.replace(old, new, 1)
open(path, "w").write(src)
print("applied barHidden safety-net probe")
PY
fi

# The bar's visible rectangle is the PanelWindow's own `color`, so fading only
# the content Loader never faded the bar. Fade the window background alpha too
# (in place for fade-only style, during the slide for slide+fade).
if ! grep -q "Qt.alpha(root.background" "$BAR_FILE"; then
  python3 - "$BAR_FILE" <<'PY'
import sys
path = sys.argv[1]
src = open(path).read()

old = "    color: root.transparent ? \"transparent\" : root.background"
new = "    color: root.transparent ? \"transparent\" : Qt.alpha(root.background, root.barUseFade ? (1 - root.barHiddenProgress) : 1)"
if old not in src:
    print("error: bar window color line not found", file=sys.stderr)
    sys.exit(1)
src = src.replace(old, new, 1)
open(path, "w").write(src)
print("applied window-background fade")
PY
fi

echo "done — restart the shell (omarchy restart-shell) to load it."