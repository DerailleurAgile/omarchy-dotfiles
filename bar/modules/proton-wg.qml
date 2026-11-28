import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui

// Proton VPN (WireGuard via NetworkManager) on/off toggle for the Omarchy bar.
//
// ~/.local/bin/proton-wg does the work. `proton-wg status` prints Waybar-style
// JSON with an icon, a tooltip, a class ("active" when connected, "warning"
// when connected but the server isn't answering), and a theme color for that
// state. Left-click runs `proton-wg toggle`.
//
// This is a QML module rather than a plain "command" module so that the
// connected state can be green. The command module always colors "active"
// with the theme's urgent color (red), which reads as an error.
WidgetButton {
  id: root

  // Injected by the bar host.
  property string moduleName: "proton-wg"
  property var settings: ({})

  readonly property string script: Quickshell.env("HOME") + "/.local/bin/proton-wg"

  property string icon: ""
  property string tip: "Proton VPN"
  property bool connected: false
  property color onColor: "#76946a"

  // The JSON comes from our own script, but bound and validate it anyway.
  function update(raw) {
    var d = {}
    try { d = JSON.parse(String(raw || "").trim()) } catch (e) { d = {} }
    icon = typeof d.text === "string" ? d.text.slice(0, 4) : ""
    tip = typeof d.tooltip === "string" ? d.tooltip.slice(0, 200) : "Proton VPN"
    // "active" = connected and answering (green); "warning" = connected but
    // the server isn't answering (amber). Both use the color the script sends.
    connected = d["class"] === "active" || d["class"] === "warning"
    if (typeof d.color === "string" && /^#[0-9a-fA-F]{6}$/.test(d.color))
      onColor = d.color
  }

  function refresh() {
    if (!statusProc.running) statusProc.running = true
  }

  text: icon
  tooltipText: tip
  active: connected
  activeColor: onColor
  horizontalMargin: 7.5
  verticalPadding: 6
  fontSize: 12

  onPressed: function(button) {
    if (button === Qt.LeftButton && !toggleProc.running)
      toggleProc.running = true
  }

  Process {
    id: statusProc
    command: [root.script, "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.update(text)
    }
  }

  // Refresh as soon as a toggle finishes, without waiting for the next poll.
  Process {
    id: toggleProc
    command: [root.script, "toggle"]
    onExited: root.refresh()
  }

  // Poll so changes made elsewhere (nmcli, the network menu) also show up.
  Timer {
    interval: 2000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }
}
