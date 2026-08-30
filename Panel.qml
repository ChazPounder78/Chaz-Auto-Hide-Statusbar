import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Commons
import qs.Ui
import "lang.js" as L10n

Panel {
  id: root
  moduleName: "chaz.bar-autohide"
  manageIpc: false

  // Auto-close the menu after a period with no interaction, so it never stays
  // up to block the system's idle/screensaver when the user walks away.
  readonly property int autoCloseMs: 60000

  property var anchorItem: null
  property var hostWidget: null
  property color foreground: bar ? bar.barForeground : Color.foreground
  property color background: Color.menu.background
  readonly property var strings: L10n.pick(Quickshell.env("LANG"))

  function open() { controller.show() }
  function close() { controller.hide() }
  function toggle() { opened ? close() : open() }
  function closeForPopoutSwitch() {
    popoutSwitchClosing = true
    close()
    Qt.callLater(function() { popoutSwitchClosing = false })
  }

  readonly property bool autoHideOn: hostWidget ? hostWidget.enabled === true : false

  function toggleAutoHide() {
    if (hostWidget && typeof hostWidget.setEnabled === "function")
      hostWidget.setEnabled(!autoHideOn)
  }

  function applyConfig(strip, grace, showdelay) {
    if (hostWidget && typeof hostWidget.applyConfig === "function")
      hostWidget.applyConfig(strip, grace, showdelay)
  }

  readonly property bool animEnabled: hostWidget ? hostWidget.animEnabled === true : false
  readonly property int animStyle: hostWidget ? hostWidget.animStyle : 0
  readonly property int animMs: hostWidget ? hostWidget.animMs : 0

  function applyAnim(enabled, style, ms) {
    if (hostWidget && typeof hostWidget.applyAnim === "function")
      hostWidget.applyAnim(enabled, style, ms)
  }

  function _animBase() {
    var a = (currentCfg.anim || {})
    return {
      style: (a.style !== undefined && a.style !== null) ? a.style : root.animStyle,
      ms: (a.ms !== undefined && a.ms !== null) ? a.ms : root.animMs
    }
  }

  function setAnimEnabled(on) { var b = _animBase(); applyAnim(on, b.style, b.ms) }
  function setAnimStyle(style) { var b = _animBase(); applyAnim(root.animEnabled, style, b.ms) }
  function setAnimMs(ms) { var b = _animBase(); applyAnim(root.animEnabled, b.style, ms) }

  readonly property var currentCfg: hostWidget && hostWidget.cfg ? hostWidget.cfg : ({})
  readonly property int cfgStrip: (currentCfg.strip !== undefined && currentCfg.strip !== null) ? currentCfg.strip : 2
  readonly property int cfgGrace: (currentCfg.grace !== undefined && currentCfg.grace !== null) ? currentCfg.grace : 400
  readonly property int cfgShowDelay: (currentCfg.showdelay !== undefined && currentCfg.showdelay !== null) ? currentCfg.showdelay : 0

  onOpenedChanged: {
    if (!root.opened) return
    idleCloseTimer.restart()
    if (hostWidget && typeof hostWidget.refreshConfig === "function")
      hostWidget.refreshConfig()
  }

  Timer {
    id: idleCloseTimer
    interval: root.autoCloseMs
    repeat: false
    running: root.opened
    onTriggered: root.close()
  }

  KeyboardPanel {
    id: popup
    anchorItem: root.anchorItem
    owner: root.hostWidget || root
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: fittedContentWidth(Style.space(340))
    // Fixed generous window height so the whole menu (edge + hide delay +
    // show delay + animation) fits without scrolling. Sized in Style.space so
    // it follows font scaling like the content does.
    contentHeight: Style.space(700)

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onReturnRequested: { idleCloseTimer.restart(); root.toggleAutoHide() }
      onActivateRequested: { idleCloseTimer.restart(); root.toggleAutoHide() }
      onCloseRequested: root.close()

      Flickable {
        id: contentFlick
        anchors.fill: parent
        contentWidth: width
        contentHeight: contentRoot.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        Item {
          id: contentRoot
          width: contentFlick.width
          height: contentColumn.implicitHeight + Style.spacing.popupPadding * 2

          // Any pointer movement over the menu counts as activity and resets
          // the auto-close timer. declared before the content so the sliders
          // and toggles stay on top; never accepts buttons, so it cannot steal
          // clicks or block the flick/scroll.
          MouseArea {
            id: idleActivityArea
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onPositionChanged: idleCloseTimer.restart()
            onWheel: idleCloseTimer.restart()
          }

          ColumnLayout {
            id: contentColumn
            anchors.fill: parent
            anchors.margins: Style.spacing.popupPadding
            spacing: Style.space(8)

            Text {
              Layout.fillWidth: true
              text: strings.title
              color: root.foreground
              font.family: Style.font.family
              font.pixelSize: Style.font.subtitle
              font.bold: true
            }

            Text {
              Layout.fillWidth: true
              Layout.topMargin: Style.space(4)
              text: strings.section
              color: root.foreground
              font.family: Style.font.family
              font.pixelSize: Style.font.subtitle
              font.bold: true
            }

            RowLayout {
              Layout.fillWidth: true
              Layout.preferredHeight: Style.spacing.controlHeight

              Text {
                text: strings.toggle
                color: root.foreground
                font.family: Style.font.family
                font.pixelSize: Style.font.body
              }

              Item { Layout.fillWidth: true }

              ToggleSwitch {
                Layout.preferredWidth: implicitWidth
                Layout.preferredHeight: implicitHeight
                checked: root.autoHideOn
                foreground: root.foreground
                accent: Color.accent
                onToggled: root.toggleAutoHide()
              }
            }

            Text {
              Layout.fillWidth: true
              text: autoHideOn ? strings.statusOn : strings.statusOff
              color: autoHideOn ? Color.accent : Qt.alpha(root.foreground, 0.68)
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
            }

            RowLayout {
              Layout.fillWidth: true
              Layout.topMargin: Style.space(4)

              Text {
                text: strings.edgeLabel
                color: root.foreground
                font.family: Style.font.family
                font.pixelSize: Style.font.body
              }

              Item { Layout.fillWidth: true }

              Text {
                text: Math.round(stripSlider.liveValue) + " " + strings.edgeUnit
                color: Color.accent
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                font.bold: true
              }
            }

            PanelSlider {
              id: stripSlider
              Layout.fillWidth: true
              bar: root.bar
              minimum: 1
              maximum: 80
              step: 1
              integer: true
              value: root.cfgStrip
              onReleased: function(v) { root.applyConfig(v, graceSlider.value, showSlider.value) }
            }

            Text {
              Layout.fillWidth: true
              Layout.topMargin: Style.space(2)
              text: strings.edgeDesc
              color: Qt.alpha(root.foreground, 0.54)
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              wrapMode: Text.WordWrap
            }

            RowLayout {
              Layout.fillWidth: true
              Layout.topMargin: Style.space(4)

              Text {
                text: strings.graceLabel
                color: root.foreground
                font.family: Style.font.family
                font.pixelSize: Style.font.body
              }

              Item { Layout.fillWidth: true }

              Text {
                text: Math.round(graceSlider.liveValue) + " " + strings.graceUnit
                color: Color.accent
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                font.bold: true
              }
            }

            PanelSlider {
              id: graceSlider
              Layout.fillWidth: true
              bar: root.bar
              minimum: 100
              maximum: 2000
              step: 50
              integer: true
              value: root.cfgGrace
              onReleased: function(v) { root.applyConfig(stripSlider.value, v, showSlider.value) }
            }

            Text {
              Layout.fillWidth: true
              Layout.topMargin: Style.space(2)
              text: strings.graceDesc
              color: Qt.alpha(root.foreground, 0.54)
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              wrapMode: Text.WordWrap
            }

            RowLayout {
              Layout.fillWidth: true
              Layout.topMargin: Style.space(4)

              Text {
                text: strings.showLabel
                color: root.foreground
                font.family: Style.font.family
                font.pixelSize: Style.font.body
              }

              Item { Layout.fillWidth: true }

              Text {
                text: Math.round(showSlider.liveValue) + " " + strings.showUnit
                color: Color.accent
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                font.bold: true
              }
            }

            PanelSlider {
              id: showSlider
              Layout.fillWidth: true
              bar: root.bar
              minimum: 0
              maximum: 1000
              step: 25
              integer: true
              value: root.cfgShowDelay
              onReleased: function(v) { root.applyConfig(stripSlider.value, graceSlider.value, v) }
            }

            Text {
              Layout.fillWidth: true
              Layout.topMargin: Style.space(2)
              text: strings.showDesc
              color: Qt.alpha(root.foreground, 0.54)
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              wrapMode: Text.WordWrap
            }

            Text {
              Layout.fillWidth: true
              Layout.topMargin: Style.space(4)
              text: strings.animSection
              color: root.foreground
              font.family: Style.font.family
              font.pixelSize: Style.font.subtitle
              font.bold: true
            }

            RowLayout {
              Layout.fillWidth: true
              Layout.preferredHeight: Style.spacing.controlHeight

              Text {
                text: strings.animToggle
                color: root.foreground
                font.family: Style.font.family
                font.pixelSize: Style.font.body
              }

              Item { Layout.fillWidth: true }

              ToggleSwitch {
                Layout.preferredWidth: implicitWidth
                Layout.preferredHeight: implicitHeight
                checked: root.animEnabled
                foreground: root.foreground
                accent: Color.accent
                onToggled: root.setAnimEnabled(!root.animEnabled)
              }
            }

            Text {
              Layout.fillWidth: true
              text: strings.animToggleDesc
              color: Qt.alpha(root.foreground, 0.54)
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              wrapMode: Text.WordWrap
            }

            RowLayout {
              Layout.fillWidth: true
              Layout.topMargin: Style.space(2)
              spacing: Style.space(6)

              Rectangle {
                id: chipSlide
                Layout.fillWidth: true
                Layout.preferredHeight: Style.spacing.controlHeight
                radius: Style.cornerRadius
                opacity: root.animEnabled ? 1.0 : 0.5
                color: root.animStyle === 0 ? Color.accent : Qt.alpha(root.foreground, 0.06)
                MouseArea {
                  anchors.fill: parent
                  enabled: root.animEnabled
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.setAnimStyle(0)
                  Text {
                    anchors.centerIn: parent
                    text: root.strings.animStyle0
                    color: root.animStyle === 0 ? "#ffffff" : root.foreground
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    font.bold: root.animStyle === 0
                  }
                }
              }

              Rectangle {
                id: chipMixed
                Layout.fillWidth: true
                Layout.preferredHeight: Style.spacing.controlHeight
                radius: Style.cornerRadius
                opacity: root.animEnabled ? 1.0 : 0.5
                color: root.animStyle === 1 ? Color.accent : Qt.alpha(root.foreground, 0.06)
                MouseArea {
                  anchors.fill: parent
                  enabled: root.animEnabled
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.setAnimStyle(1)
                  Text {
                    anchors.centerIn: parent
                    text: root.strings.animStyle1
                    color: root.animStyle === 1 ? "#ffffff" : root.foreground
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    font.bold: root.animStyle === 1
                  }
                }
              }

              Rectangle {
                id: chipFade
                Layout.fillWidth: true
                Layout.preferredHeight: Style.spacing.controlHeight
                radius: Style.cornerRadius
                opacity: root.animEnabled ? 1.0 : 0.5
                color: root.animStyle === 2 ? Color.accent : Qt.alpha(root.foreground, 0.06)
                MouseArea {
                  anchors.fill: parent
                  enabled: root.animEnabled
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.setAnimStyle(2)
                  Text {
                    anchors.centerIn: parent
                    text: root.strings.animStyle2
                    color: root.animStyle === 2 ? "#ffffff" : root.foreground
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    font.bold: root.animStyle === 2
                  }
                }
              }
            }

            RowLayout {
              Layout.fillWidth: true
              Layout.topMargin: Style.space(4)
              opacity: root.animEnabled ? 1.0 : 0.5

              Text {
                text: strings.animLenLabel
                color: root.foreground
                font.family: Style.font.family
                font.pixelSize: Style.font.body
              }

              Item { Layout.fillWidth: true }

              Text {
                text: Math.round(animSlider.liveValue) + " " + strings.animUnit
                color: Color.accent
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                font.bold: true
              }
            }

            PanelSlider {
              id: animSlider
              Layout.fillWidth: true
              enabled: root.animEnabled
              opacity: root.animEnabled ? 1.0 : 0.5
              bar: root.bar
              minimum: 0
              maximum: 500
              step: 25
              integer: true
              value: root.animMs
              onReleased: function(v) { root.setAnimMs(v) }
            }

            Text {
              Layout.fillWidth: true
              text: strings.shortcut
              color: Qt.alpha(root.foreground, 0.54)
              font.family: "monospace"
              font.pixelSize: Style.font.caption
              wrapMode: Text.WordWrap
            }
          }
        }
      }
    }
  }
}