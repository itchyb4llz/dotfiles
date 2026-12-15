import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons

// Crypto ticker: coin in accent, USD price, dimmed PHP price, 24h change in the
// theme's green/red. Data comes from `crypto --bar` (Binance), polled on a
// timer. Hover for 1h/24h/7d, click for the full terminal screener.
//
// Holdings privacy: the eye icon next to the wallet total masks the value and
// the holdings table (remembered in ~/.local/state/crypto/hide-holdings), and
// they're masked automatically while an Omarchy screen recording is running.
//
// shell.json settings (all optional):
//   "exec":     command printing the --bar JSON (default: your held coins)
//   "interval": seconds between refreshes (default 5)
//   "onClick":  command run on left click
//   "fontSize": pin the text size in px (default: follows the shell's text
//               size, Style.font.body, like the built-in widgets)
Item {
  id: root

  property var bar
  property string moduleName
  property var settings

  function setting(name, fallback) {
    var v = settings ? settings[name] : undefined
    return v === undefined || v === null ? fallback : v
  }

  property var coins: []
  // {value, pnl, change} from ~/.config/crypto/holdings.toml, or null.
  property var portfolio: null
  // Per-coin [{coin, units, value, change}] for what you hold.
  property var holdings: []
  // Tickers, minus coins already shown (with their price) as holdings.
  readonly property var tickerCoins: {
    if (root.portfolio === null) return root.coins
    var held = root.holdings.map(function(h) { return h.coin })
    return root.coins.filter(function(c) { return held.indexOf(c.coin) < 0 })
  }
  property string priceTooltip: ""
  property string holdingsTooltip: ""
  property string footer: ""

  // Privacy. Start masked until the saved choice has been read, so a fresh
  // login during a screen share never flashes the real value.
  property bool hideChoiceLoaded: false
  property bool hideChosen: true
  property bool recording: false
  readonly property bool masked: !hideChoiceLoaded || hideChosen || recording

  readonly property string tooltip: {
    var parts = [root.priceTooltip]
    if (root.portfolio !== null) {
      if (root.masked)
        parts.push(root.recording ? "Holdings hidden while screen recording"
                                  : "Holdings hidden · click the eye to show")
      else
        parts.push(root.holdingsTooltip)
    }
    if (root.footer) parts.push(root.footer)
    return parts.filter(function(p) { return p !== "" }).join("\n\n")
  }
  property string status: "crypto…"
  // The bar only shows a tooltip while its target reports being hovered.
  readonly property bool tooltipHovered: mouse.containsMouse

  // Theme terminal colors, re-read on every theme switch.
  property color green: "#9ece6a"
  property color red: "#f7768e"

  readonly property color fg: bar ? bar.foreground : Color.foreground
  readonly property string font: bar ? bar.fontFamily : "monospace"
  // Follows the monitor panel's text size slider like the built-in widgets;
  // gaps scale with it so the ticker keeps its proportions.
  readonly property int fontSize: Number(setting("fontSize", Style.font.body))
  readonly property real sizeScale: fontSize / 12
  function px(n) { return Math.max(1, Math.round(n * root.sizeScale)) }

  implicitWidth: content.implicitWidth + px(15)
  implicitHeight: bar ? bar.barSize : 26

  function apply(raw) {
    try {
      var data = JSON.parse(raw)
      var list = Array.isArray(data.coins) ? data.coins.slice(0, 12) : []
      root.coins = list
      root.portfolio = data.portfolio && typeof data.portfolio === "object" ? data.portfolio : null
      root.holdings = root.portfolio && Array.isArray(data.holdings) ? data.holdings.slice(0, 12) : []
      root.status = list.length ? "" : String(data.text || "crypto: error").slice(0, 40)
      root.priceTooltip = root.clean(data.tooltip, 2000)
      root.holdingsTooltip = root.clean(data.holdingsTooltip, 3000)
      root.footer = root.clean(data.footer, 200)
    } catch (e) {
      root.coins = []
      root.status = "crypto: error"
    }
  }

  function clean(value, max) {
    return String(value || "").replace(/</g, "‹").slice(0, max)
  }

  function toggleHidden() {
    root.hideChosen = !root.hideChosen
    root.hideChoiceLoaded = true
    hideWrite.command = root.hideChosen
      ? ["bash", "-c", "mkdir -p \"$HOME/.local/state/crypto\" && touch \"$HOME/.local/state/crypto/hide-holdings\""]
      : ["bash", "-c", "rm -f \"$HOME/.local/state/crypto/hide-holdings\""]
    hideWrite.running = true
    // Refresh an open tooltip so the change shows right away.
    if (root.bar && root.tooltipHovered) root.bar.showTooltip(root, root.tooltip)
  }

  function readTheme(text) {
    var m = String(text).match(/^green\s*=\s*"(#[0-9a-fA-F]{6})"/m)
    if (m) root.green = m[1]
    m = String(text).match(/^red\s*=\s*"(#[0-9a-fA-F]{6})"/m)
    if (m) root.red = m[1]
  }

  FileView {
    id: themeColors
    path: Color.currentThemePath + "/colors.toml"
    watchChanges: true
    onFileChanged: reload()
    onLoaded: root.readTheme(text())
  }

  // The theme path is a symlink that gets repointed, so also reload whenever
  // the shell's own colors change.
  Connections {
    target: Color
    function onForegroundChanged() { themeColors.reload() }
  }

  Process {
    id: proc
    command: ["bash", "-lc", String(root.setting("exec", "~/.local/bin/crypto --bar"))]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.apply(text)
    }
  }

  // Saved hide/show choice.
  Process {
    running: true
    command: ["bash", "-c", "test -e \"$HOME/.local/state/crypto/hide-holdings\""]
    onExited: function(code) {
      root.hideChosen = code === 0
      root.hideChoiceLoaded = true
    }
  }

  Process { id: hideWrite }

  // Mask during Omarchy screen recordings (checked every second, ~30ms each).
  Process {
    id: recordingCheck
    command: ["omarchy-capture-screenrecording", "--status"]
    onExited: function(code) { root.recording = code === 0 }
  }

  Timer {
    interval: 1000
    running: root.portfolio !== null
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!recordingCheck.running) recordingCheck.running = true
  }

  Timer {
    interval: Math.max(2, Number(root.setting("interval", 5))) * 1000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!proc.running) proc.running = true
  }

  Row {
    id: content
    anchors.centerIn: parent
    spacing: root.px(14)

    Text {
      visible: root.status !== ""
      textFormat: Text.PlainText
      text: root.status
      color: root.fg
      opacity: 0.6
      font.family: root.font
      font.pixelSize: root.fontSize
    }

    // Portfolio total: wallet icon, value (/ paid and return when costs are set).
    Row {
      visible: root.portfolio !== null
      readonly property bool up: root.portfolio ? Number(root.portfolio.change) >= 0 : true
      spacing: root.px(5)

      Text {
        textFormat: Text.PlainText
        text: String.fromCodePoint(0xF0584)
        color: Color.accent
        font.family: root.font
        font.pixelSize: root.fontSize + 2
        anchors.verticalCenter: parent.verticalCenter
      }
      Text {
        textFormat: Text.PlainText
        // Current value / what you paid, once every holding has a cost.
        text: !root.portfolio ? "" : root.masked ? "••••••"
          : String(root.portfolio.value).slice(0, 20)
            + (root.portfolio.cost ? " / " + String(root.portfolio.cost).slice(0, 20) : "")
        color: root.fg
        font.family: root.font
        font.pixelSize: root.fontSize
        font.bold: true
      }
      // Your return, shown only when every holding has a cost: without one
      // the number would just be the market's 24h move, not your gain.
      Text {
        visible: !!root.portfolio && root.portfolio.basis === "total"
        textFormat: Text.PlainText
        text: root.portfolio
          ? (parent.up ? "▲" : "▼") + Math.abs(Number(root.portfolio.change)).toFixed(1) + "%"
          : ""
        color: parent.up ? root.green : root.red
        font.family: root.font
        font.pixelSize: root.fontSize
        font.bold: true
      }
      // Eye: click to hide/show the value (clicks are routed by the MouseArea below).
      Text {
        id: eye
        textFormat: Text.PlainText
        text: String.fromCodePoint(root.masked ? 0xF0209 : 0xF0208)  // eye-off / eye
        color: root.recording ? root.red : root.fg
        opacity: root.masked ? 0.9 : 0.5
        font.family: root.font
        font.pixelSize: root.fontSize + 1
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    // Each holding: coin, its market price (USD, then dimmed PHP), and its
    // return on cost when a cost is set. Units and peso value
    // are in the tooltip.
    Repeater {
      model: root.portfolio !== null ? root.holdings : []

      Row {
        required property var modelData
        readonly property bool up: Number(modelData.change) >= 0
        spacing: root.px(5)

        Text {
          textFormat: Text.PlainText
          text: String(modelData.coin).slice(0, 8)
          color: Color.accent
          font.family: root.font
          font.pixelSize: root.fontSize
          font.bold: true
        }
        Text {
          visible: !!modelData.price
          textFormat: Text.PlainText
          text: String(modelData.price || "").slice(0, 16)
          color: root.fg
          font.family: root.font
          font.pixelSize: root.fontSize
        }
        Text {
          visible: !!modelData.priceFiat
          textFormat: Text.PlainText
          text: String(modelData.priceFiat || "").slice(0, 16)
          color: root.fg
          opacity: 0.6
          font.family: root.font
          font.pixelSize: root.fontSize
        }
        // Your return on this coin, only when it has a cost: without one the
        // number would just be the market's 24h move, not your gain.
        Text {
          visible: modelData.basis === "total"
          textFormat: Text.PlainText
          text: (parent.up ? "▲" : "▼") + Math.abs(Number(modelData.change)).toFixed(1) + "%"
          color: parent.up ? root.green : root.red
          font.family: root.font
          font.pixelSize: root.fontSize
          Behavior on color { ColorAnimation { duration: Style.duration(200) } }
        }
      }
    }

    // Divider between the portfolio and the tickers.
    Rectangle {
      visible: root.portfolio !== null && root.tickerCoins.length > 0
      width: 1
      height: root.fontSize
      anchors.verticalCenter: parent.verticalCenter
      color: root.fg
      opacity: 0.25
    }

    Repeater {
      model: root.tickerCoins

      Row {
        required property var modelData
        readonly property bool up: Number(modelData.change) >= 0
        spacing: root.px(5)

        Text {
          textFormat: Text.PlainText
          text: String(modelData.coin).slice(0, 8)
          color: Color.accent
          font.family: root.font
          font.pixelSize: root.fontSize
          font.bold: true
        }
        Text {
          textFormat: Text.PlainText
          text: String(modelData.price).slice(0, 16)
          color: root.fg
          font.family: root.font
          font.pixelSize: root.fontSize
        }
        // Same price in your local currency (PHP by default), dimmed.
        Text {
          visible: !!modelData.priceFiat
          textFormat: Text.PlainText
          text: String(modelData.priceFiat || "").slice(0, 16)
          color: root.fg
          opacity: 0.6
          font.family: root.font
          font.pixelSize: root.fontSize
        }
        Text {
          textFormat: Text.PlainText
          text: (parent.up ? "▲" : "▼") + Math.abs(Number(modelData.change)).toFixed(1) + "%"
          color: parent.up ? root.green : root.red
          font.family: root.font
          font.pixelSize: root.fontSize
          font.bold: true
          Behavior on color { ColorAnimation { duration: Style.duration(200) } }
        }
      }
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onEntered: if (root.bar && root.tooltip) root.bar.showTooltip(root, root.tooltip)
    onExited: if (root.bar) root.bar.hideTooltip(root)
    onClicked: function(m) {
      if (root.portfolio !== null) {
        var p = eye.mapFromItem(mouse, m.x, m.y)
        // A little slack around the glyph so it's easy to hit.
        if (p.x >= -4 && p.x <= eye.width + 4 && p.y >= -8 && p.y <= eye.height + 8) {
          root.toggleHidden()
          return
        }
      }
      if (root.bar) root.bar.run(String(root.setting("onClick",
        "setsid uwsm-app -- xdg-terminal-exec --app-id=org.omarchy.terminal --title=Crypto -e ~/.local/bin/crypto")))
    }
  }
}
