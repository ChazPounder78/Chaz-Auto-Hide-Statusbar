import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui
import "lang.js" as L10n

BarWidget {
  id: root
  moduleName: "chaz.bar-autohide"

  readonly property string ctlPathDefault: (Quickshell.env("HOME") || "/home/chaz") + "/.local/bin/omarchy-bar-autohide-ctl"
  property string ctlPath: ""
  readonly property bool ctlResolved: ctlPath !== ""
  readonly property var strings: L10n.pick(Quickshell.env("LANG"))
  readonly property bool enabled: status === "on" || status === "starting"
  property string status: "off"
  property bool probing: false
  property var cfg: ({})
  property bool cfgProbing: false

  readonly property bool opened: panelLoader.item ? panelLoader.item.opened === true : false

  function probe() {
    if (probing || !root.ctlResolved) return
    probing = true
    statusProc.running = true
  }

  function refresh() {
    probe()
  }

  function injectPanel() {
    var target = panelLoader.item
    if (!target) return
    if ("bar" in target) target.bar = root.bar
    if ("anchorItem" in target) target.anchorItem = button
    if ("hostWidget" in target) target.hostWidget = root
  }

  function open() { if (panelLoader.item) panelLoader.item.open() }
  function close() { if (panelLoader.item) panelLoader.item.close() }
  function toggle() { if (panelLoader.item) panelLoader.item.toggle() }
  function closeForPopoutSwitch() {
    if (panelLoader.item && panelLoader.item.closeForPopoutSwitch)
      panelLoader.item.closeForPopoutSwitch()
  }

  function setEnabled(want) {
    var action = want ? "on" : "off"
    Quickshell.execDetached([ctlPath, action])
    Qt.callLater(probe)
  }

  function refreshConfig() {
    if (cfgProbing) return
    cfgProbing = true
    configProc.running = true
  }

  function applyConfig(strip, grace, showdelay) {
    Quickshell.execDetached([ctlPath, "config", "set", "strip=" + strip, "grace=" + grace, "showdelay=" + showdelay])
    root.cfg = {strip: strip, grace: grace, showdelay: showdelay}
    Qt.callLater(refreshConfig)
  }

  // Hide/show animation, applied live to the bar instance the shell hands us
  // (patched Bar.qml exposes hideAnimation / hideAnimationStyle /
  // hideAnimationMs). Wherever the bar isn't patched the writes are a no-op.
  property bool animEnabled: false
  property int animStyle: 0
  property int animMs: 220

  function pushAnimToBar() {
    var b = root.bar
    if (!b) return
    if ("hideAnimation" in b) b.hideAnimation = root.animEnabled
    if ("hideAnimationStyle" in b) b.hideAnimationStyle = root.animStyle
    if ("hideAnimationMs" in b) b.hideAnimationMs = root.animMs
  }

  function fromCfg(c) {
    var anim = c && c.anim ? c.anim : {}
    root.animEnabled = anim.enabled === true
    root.animStyle = (anim.style !== undefined && anim.style !== null) ? anim.style : 0
    root.animMs = (anim.ms !== undefined && anim.ms !== null) ? anim.ms : 220
  }

  function applyAnim(enabled, style, ms) {
    root.animEnabled = enabled
    root.animStyle = style
    root.animMs = ms
    Quickshell.execDetached([ctlPath, "config", "set",
      "anim.on=" + (enabled ? 1 : 0),
      "anim.style=" + style,
      "anim.ms=" + ms])
    root.pushAnimToBar()
  }

  // "Sticky hold": while the pointer is over the bar surface (icons included)
  // or the menu is open, tell the daemon to pause the hide countdown. Only
  // execDetached on state changes so it stays quiet in between.
  property bool holdActive: false
  function updateHold() {
    if (!root.ctlResolved) return
    var want = (bar && bar.barHovered === true) || root.opened
    if (want !== root.holdActive) {
      root.holdActive = want
      Quickshell.execDetached([root.ctlPath, "hold", want ? "on" : "off"])
    }
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  onBarChanged: { injectPanel(); updateHold(); pushAnimToBar() }
  onSettingsChanged: injectPanel()
  onOpenedChanged: updateHold()
  Component.onDestruction: if (root.ctlResolved) Quickshell.execDetached([root.ctlPath, "hold", "off"])

  Loader {
    id: panelLoader
    active: true
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
    onLoaded: {
      root.injectPanel()
      Qt.callLater(root.injectPanel)
    }
  }

  IpcHandler {
    target: root.moduleName
    function open() { root.open() }
    function close() { root.close() }
    function show() { root.open() }
    function hide() { root.close() }
    function toggle() { root.toggle() }
    function refresh() { root.refresh() }
  }

  Process {
    id: statusProc
    command: [root.ctlPath, "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        root.status = String(text || "off").trim().toLowerCase()
        root.probing = false
      }
    }
  }

  Process {
    id: configProc
    command: [root.ctlPath, "config", "get"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var raw = String(text || "{}").trim()
        try { root.cfg = JSON.parse(raw) } catch (e) { /* keep last good */ }
        root.fromCfg(root.cfg)
        root.pushAnimToBar()
        root.cfgProbing = false
      }
    }
  }

  // Safety net: if a status/config command never produces output (missing
  // helper, shell reload), don't let `probing`/`cfgProbing` block probes.
  // Locate ctl at runtime: the plugin dir's own bin/ takes priority
  // (marketplace install), ~/.local/bin is the install.sh-style fallback.
  // Once resolved, self-start the daemon if the user has it enabled and run
  // an initial probe.
  Process {
    id: ctlResolveProc
    command: ["bash", "-lc",
      'home="$HOME"; c="$home/.config/omarchy/plugins/chaz.bar-autohide/bin/omarchy-bar-autohide-ctl"; if [ -x "$c" ]; then echo "$c"; else echo "$home/.local/bin/omarchy-bar-autohide-ctl"; fi']
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var p = String(text || "").trim()
        if (p && root.ctlPath === "") {
          root.ctlPath = p
          Quickshell.execDetached([root.ctlPath, "ensure"])
          Qt.callLater(root.probe)
          Qt.callLater(root.refreshConfig)
        }
      }
    }
  }

  Timer {
    interval: 800
    repeat: true
    running: root.probing || root.cfgProbing
    onTriggered: {
      root.probing = false
      root.cfgProbing = false
    }
  }

  Timer {
    interval: 5000
    repeat: true
    running: true
    triggeredOnStart: true
    onTriggered: root.probe()
  }

  Timer {
    interval: 250
    repeat: true
    running: true
    onTriggered: root.updateHold()
  }

  Component.onCompleted: ctlResolveProc.running = true

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.enabled ? "" : ""
    tooltipText: root.enabled ? strings.tooltipOn : strings.tooltipOff
    active: root.enabled
    useActiveColor: true
    activeColor: Color.accent

    onPressed: function(buttonCode) {
      if (buttonCode === Qt.RightButton) root.setEnabled(!root.enabled)
      else root.toggle()
    }
  }
}