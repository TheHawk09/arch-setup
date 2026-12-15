import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

QtObject {
    id: sys

    property string activePopup: "" // "", "start", "search", "quick", "calendar", "tray", "context"
    property string _returnPopup: ""

    // Shared right-click ContextMenu state
    property var ctxMenuItems: []
    property int ctxMenuX: 200
    property int ctxMenuY: -1

    function openContextMenu(xPos, items, yPos) {
        if (activePopup !== "context") _returnPopup = activePopup
        ctxMenuItems = items || []
        ctxMenuX = Math.round(xPos)
        ctxMenuY = (yPos !== undefined && yPos !== null) ? Math.round(yPos) : -1
        activePopup = "context"
    }

    // Automatic per-computer DPI scaling (1.0x - 2.0x in 0.25 steps)
    property real uiScale: 1.5
    function s(px) { return Math.round(px * uiScale) }

    // Dynamic user info
    property string userName: "User"
    property string userInitial: "U"

    // Dynamic hardware capability flags
    property bool hasBattery: false
    property bool hasBrightness: false
    property bool hasBluetooth: false
    property bool hasPowerProfiles: false

    // Live hardware/system state
    property int batCap: 100
    property string batStatus: "Unknown"
    property string powerProfile: "balanced"
    property int brightness: 80
    property int volPct: 50
    property bool volMuted: false
    property bool wifiConnected: true
    property string wifiSsid: "Wi-Fi"
    property bool btPowered: false
    property bool nightLight: false

    // Live Media Player (playerctl)
    property bool mediaActive: false
    property string mediaStatus: "Paused"
    property string mediaPlayer: ""
    property string mediaTitle: ""

    // Live Hyprland window tracking
    property var openClients: []
    property string _clientsKey: ""
    property string activeClass: ""
    property string activeAddress: ""
    property int activeWorkspaceId: 1

    readonly property var defaultPinnedApps: [
        { name: "File Explorer", icon: Qt.resolvedUrl("assets/explorer.png"), cmd: "thunar", match: "thunar" },
        { name: "Terminal",      icon: Quickshell.iconPath("kitty", "utilities-terminal"), cmd: "kitty", match: "kitty" },
        { name: "LibreWolf",     icon: Quickshell.iconPath("librewolf", "web-browser"), cmd: "librewolf", match: "librewolf" },
        { name: "VS Code",       icon: Quickshell.iconPath("vscode-insiders", Quickshell.iconPath("vscode", "text-editor")), cmd: "code-insiders", match: "VSCodeInsiders" },
        { name: "Vesktop",       icon: Qt.resolvedUrl("file:///usr/share/icons/hicolor/scalable/apps/vesktop.svg"), cmd: "vesktop", match: "vesktop" }
    ]

    property var pinnedApps: defaultPinnedApps

    property Process loadTaskbarPinsProc: Process {
        command: ["sh", "-c", "cat ~/.cache/quickshell-taskbar-pins.json 2>/dev/null || true"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var raw = text.trim()
                if (raw !== "") {
                    try {
                        var parsed = JSON.parse(raw)
                        if (Array.isArray(parsed) && parsed.length > 0) {
                            sys.pinnedApps = parsed
                        }
                    } catch (e) {}
                }
            }
        }
    }

    function saveTaskbarPins() {
        var json = JSON.stringify(pinnedApps)
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" > ~/.cache/quickshell-taskbar-pins.json", "sh", json])
    }

    function isTaskbarPinned(matchStr) {
        var m = (matchStr || "").toLowerCase()
        if (m === "") return false
        for (var i = 0; i < pinnedApps.length; i++) {
            if ((pinnedApps[i].match || "").toLowerCase() === m) return true
        }
        return false
    }

    function pinTaskbarApp(name, iconUrl, cmdStr, matchStr) {
        var m = (matchStr || "").toLowerCase()
        for (var i = 0; i < pinnedApps.length; i++) {
            if ((pinnedApps[i].match || "").toLowerCase() === m) return
        }
        var next = pinnedApps.slice(0)
        next.push({ name: name, icon: iconUrl, cmd: cmdStr || m, match: matchStr })
        pinnedApps = next
        saveTaskbarPins()
    }

    function unpinTaskbarApp(matchStr) {
        var m = (matchStr || "").toLowerCase()
        var next = []
        for (var i = 0; i < pinnedApps.length; i++) {
            if ((pinnedApps[i].match || "").toLowerCase() !== m) next.push(pinnedApps[i])
        }
        pinnedApps = next
        saveTaskbarPins()
    }

    function togglePopup(name) {
        if (activePopup === name) {
            activePopup = ""
        } else {
            activePopup = name
            refreshStatus()
            refreshWindows()
        }
    }

    function closePopup() {
        activePopup = ""
    }

    function refreshStatus() {
        if (!statusProc.running) statusProc.running = true
    }

    function refreshWindows() {
        if (!winProc.running) winProc.running = true
    }

    function resolveIcon(cls) {
        var c = (cls || "").toLowerCase()
        if (c.indexOf("thunar") !== -1) return Qt.resolvedUrl("assets/explorer.png")
        if (c.indexOf("kitty") !== -1) return Quickshell.iconPath("kitty", "utilities-terminal")
        if (c.indexOf("librewolf") !== -1) return Quickshell.iconPath("librewolf", "web-browser")
        if (c.indexOf("vscodeinsiders") !== -1 || c.indexOf("code-insiders") !== -1) return Quickshell.iconPath("vscode-insiders", Quickshell.iconPath("vscode", "text-editor"))
        if (c.indexOf("vesktop") !== -1) return Qt.resolvedUrl("file:///usr/share/icons/hicolor/scalable/apps/vesktop.svg")
        if (c.indexOf("antigravity") !== -1) return Qt.resolvedUrl("file:///usr/share/icons/Papirus/48x48/apps/antigravity.svg")
        if (c.indexOf("pavucontrol") !== -1) return Quickshell.iconPath("org.pulseaudio.pavucontrol", "audio-card")
        if (c.indexOf("blueman") !== -1) return Quickshell.iconPath("blueman", "bluetooth")
        return Quickshell.iconPath(cls, "application-x-executable")
    }

    function isAppRunning(match) {
        var m = match.toLowerCase()
        for (var i = 0; i < openClients.length; i++) {
            if ((openClients[i].class || "").toLowerCase().indexOf(m) !== -1) return true
        }
        return false
    }

    function isAppActive(match) {
        if (!activeClass) return false
        return activeClass.toLowerCase().indexOf(match.toLowerCase()) !== -1
    }

    function focusOrLaunch(match, cmd) {
        var m = match.toLowerCase()
        var matches = []
        for (var i = 0; i < openClients.length; i++) {
            if ((openClients[i].class || "").toLowerCase().indexOf(m) !== -1) {
                matches.push(openClients[i].address)
            }
        }
        if (matches.length > 0) {
            var idx = matches.indexOf(activeAddress)
            var targetAddr = (idx !== -1 && matches.length > 1)
                             ? matches[(idx + 1) % matches.length]
                             : matches[0]
            focusAddress(targetAddr)
        } else {
            Quickshell.execDetached(["sh", "-c", cmd])
            closePopup()
        }
    }

    function focusAddress(addr) {
        if (addr) {
            Quickshell.execDetached([
                "sh", "-c",
                "hyprctl eval \"local p=hl.get_config('cursor:no_warps'); hl.config({cursor={no_warps=true}}); hl.dispatch(hl.dsp.focus({window='address:" + addr + "'})); hl.config({cursor={no_warps=p}})\" >/dev/null 2>&1 || hyprctl --batch \"keyword cursor:no_warps true ; dispatch focuswindow address:" + addr + " ; keyword cursor:no_warps false\""
            ])
            refreshWindows()
        }
        closePopup()
    }

    function countRunning(match) {
        var m = (match || "").toLowerCase()
        var n = 0
        for (var i = 0; i < openClients.length; i++) {
            if ((openClients[i].class || "").toLowerCase().indexOf(m) !== -1) n++
        }
        return n
    }

    function _closeAddresses(addrs) {
        if (!addrs || addrs.length === 0) return
        var quoted = addrs.map(function(a) { return "'address:" + a + "'" }).join(",")
        var lua = "local p=hl.get_config('cursor:no_warps'); hl.config({cursor={no_warps=true}}); for _,w in ipairs({" + quoted + "}) do hl.dispatch(hl.dsp.focus({window=w})); hl.dispatch(hl.dsp.window.close()) end; hl.config({cursor={no_warps=p}})"
        var fallback = addrs.map(function(a) { return "hyprctl dispatch closewindow address:" + a }).join("; ")
        Quickshell.execDetached([
            "sh", "-c",
            "hyprctl eval \"" + lua + "\" >/dev/null 2>&1 || (" + fallback + ")"
        ])
    }

    function closeWindow(addr) {
        if (addr) {
            _closeAddresses([addr])
            refreshWindows()
        }
        closePopup()
    }

    function countRunningOnDesktop(match) {
        var m = (match || "").toLowerCase()
        var n = 0
        for (var i = 0; i < openClients.length; i++) {
            var c = openClients[i]
            if ((c.class || "").toLowerCase().indexOf(m) !== -1 && c.workspace && c.workspace.id === activeWorkspaceId) n++
        }
        return n
    }

    function closeAllWindowsOnDesktop(match) {
        var m = (match || "").toLowerCase()
        var addrs = []
        for (var i = 0; i < openClients.length; i++) {
            var c = openClients[i]
            var cls = (c.class || "").toLowerCase()
            var addr = c.address || ""
            if (cls.indexOf(m) !== -1 && addr !== "" && c.workspace && c.workspace.id === activeWorkspaceId) {
                addrs.push(addr)
            }
        }
        _closeAddresses(addrs)
        refreshWindows()
        closePopup()
    }

    function closeAllWindows(match) {
        var m = (match || "").toLowerCase()
        var addrs = []
        for (var i = 0; i < openClients.length; i++) {
            var cls = (openClients[i].class || "").toLowerCase()
            var addr = openClients[i].address || ""
            if (cls.indexOf(m) !== -1 && addr !== "") {
                addrs.push(addr)
            }
        }
        _closeAddresses(addrs)
        refreshWindows()
        closePopup()
    }

    function launch(cmd) {
        if (cmd) Quickshell.execDetached(["sh", "-c", cmd])
        closePopup()
    }

    function setVolume(pct) {
        var p = Math.max(0, Math.min(100, Math.round(pct)))
        volPct = p
        if (p > 0) volMuted = false
        Quickshell.execDetached(["sh", "-c", "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0 && wpctl set-volume @DEFAULT_AUDIO_SINK@ " + (p / 100.0).toFixed(2)])
    }

    function toggleMute() {
        volMuted = !volMuted
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
        refreshTimer.restart()
    }

    function setBrightness(pct) {
        if (!hasBrightness) return
        var p = Math.max(5, Math.min(100, Math.round(pct)))
        brightness = p
        Quickshell.execDetached(["brightnessctl", "set", p + "%"])
    }

    function toggleWifi() {
        var next = wifiConnected ? "off" : "on"
        wifiConnected = !wifiConnected
        Quickshell.execDetached(["nmcli", "radio", "wifi", next])
    }

    function toggleBluetooth() {
        if (!hasBluetooth) return
        var next = btPowered ? "off" : "on"
        btPowered = !btPowered
        Quickshell.execDetached(["bluetoothctl", "power", next])
    }

    function toggleEnergySaver() {
        if (!hasPowerProfiles) return
        var next = (powerProfile === "power-saver") ? "balanced" : "power-saver"
        powerProfile = next
        Quickshell.execDetached(["powerprofilesctl", "set", next])
    }

    function togglePerformance() {
        if (!hasPowerProfiles) return
        var next = (powerProfile === "performance") ? "balanced" : "performance"
        powerProfile = next
        Quickshell.execDetached(["powerprofilesctl", "set", next])
    }

    function toggleNightLight() {
        if (nightLight) {
            nightLight = false
            Quickshell.execDetached(["pkill", "-x", "hyprsunset"])
        } else {
            nightLight = true
            Quickshell.execDetached(["hyprsunset", "-t", "4500"])
        }
    }

    function mediaPlayPause() {
        mediaStatus = (mediaStatus === "Playing") ? "Paused" : "Playing"
        Quickshell.execDetached(["playerctl", "play-pause"])
    }

    function mediaNext() {
        Quickshell.execDetached(["playerctl", "next"])
        refreshStatus()
    }

    function mediaPrev() {
        Quickshell.execDetached(["playerctl", "previous"])
        refreshStatus()
    }

    property Process dpiProc: Process {
        command: ["hyprctl", "monitors", "-j"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var mons = JSON.parse(text.trim() || "[]")
                    if (!Array.isArray(mons) || mons.length === 0) return
                    var mon = mons[0]
                    for (var i = 0; i < mons.length; i++) {
                        if (mons[i].focused) {
                            mon = mons[i]
                            break
                        }
                    }
                    var mm = mon.physicalWidth || 0
                    var px = mon.width || 0
                    var hyprScale = mon.scale || 1.0
                    if (mm > 0 && px > 0) {
                        var effDpi = (px / hyprScale) / (mm / 25.4)
                        var raw = Math.round((effDpi / 108.0) * 4) / 4
                        sys.uiScale = Math.max(1.0, Math.min(2.0, raw))
                    }
                } catch (e) {}
            }
        }
    }

    property Process userProc: Process {
        command: ["sh", "-c", "name=$(getent passwd \"$USER\" 2>/dev/null | cut -d: -f5 | cut -d, -f1); [ -n \"$name\" ] && echo \"$name\" || echo \"$USER\""]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var n = text.trim()
                if (n !== "") {
                    sys.userName = n
                    sys.userInitial = n.charAt(0).toUpperCase()
                }
            }
        }
    }

    property Process statusProc: Process {
        running: true
        command: [
            "sh", "-c",
            "bat=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -n 1);" +
            "if [ -n \"$bat\" ]; then hasbat=1; cap=$(cat \"$bat/capacity\" 2>/dev/null || echo 100); st=$(cat \"$bat/status\" 2>/dev/null || echo Unknown); else hasbat=0; cap=100; st=AC; fi;" +
            "if command -v powerprofilesctl >/dev/null 2>&1; then haspp=1; pp=$(powerprofilesctl get 2>/dev/null || echo balanced); else haspp=0; pp=balanced; fi;" +
            "br=$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%');" +
            "if [ -n \"$br\" ]; then hasbr=1; else hasbr=0; br=80; fi;" +
            "vol=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || echo 'Volume: 0.50');" +
            "wstate=$(nmcli -t -f WIFI general 2>/dev/null || echo enabled);" +
            "ssid=$(nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | awk -F: '$1==\"yes\"{print $2; exit}');" +
            "if command -v bluetoothctl >/dev/null 2>&1; then bt=$(bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2; exit}'); [ -n \"$bt\" ] && hasbt=1 || hasbt=0; else hasbt=0; bt=no; fi;" +
            "nl=$(pgrep -x hyprsunset >/dev/null 2>&1 && echo 1 || echo 0);" +
            "mstat=$(playerctl status 2>/dev/null || true);" +
            "mplay=$(playerctl metadata --format '{{playerName}}' 2>/dev/null || true);" +
            "mtitl=$(playerctl metadata --format '{{title}} - {{artist}}' 2>/dev/null | tr '|' '-' || true);" +
            "printf '%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s\\n' \"$hasbat\" \"$cap\" \"$st\" \"$haspp\" \"$pp\" \"$hasbr\" \"$br\" \"$vol\" \"$wstate\" \"$ssid\" \"$hasbt\" \"$bt\" \"$nl\" \"$mstat\" \"$mplay\" \"$mtitl\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                var line = text.trim()
                if (!line) return
                var p = line.split("|")
                if (p.length < 16) return

                sys.hasBattery = (p[0].trim() === "1")
                var cap = parseInt(p[1])
                if (!isNaN(cap)) sys.batCap = Math.max(0, Math.min(100, cap))
                sys.batStatus = p[2].trim()

                sys.hasPowerProfiles = (p[3].trim() === "1")
                sys.powerProfile = p[4].trim()

                sys.hasBrightness = (p[5].trim() === "1")
                var br = parseInt(p[6])
                if (!isNaN(br)) sys.brightness = Math.max(1, Math.min(100, br))

                var volStr = p[7]
                sys.volMuted = volStr.indexOf("MUTED") !== -1
                var m = volStr.match(/([0-9]+(?:\.[0-9]+)?)/)
                if (m) sys.volPct = Math.round(parseFloat(m[1]) * 100)

                var wstate = p[8].trim().toLowerCase()
                var ssid = p[9].trim()
                sys.wifiConnected = (wstate === "enabled" && ssid !== "")
                sys.wifiSsid = ssid !== "" ? ssid : (wstate === "enabled" ? "Not connected" : "Off")

                sys.hasBluetooth = (p[10].trim() === "1")
                sys.btPowered = (p[11].trim().toLowerCase() === "yes")
                sys.nightLight = (p[12].trim() === "1")

                var mstat = p[13].trim()
                sys.mediaActive = (mstat === "Playing" || mstat === "Paused")
                sys.mediaStatus = mstat || "Paused"
                sys.mediaPlayer = p[14].trim() || "Media"
                sys.mediaTitle = p[15].trim() || ""
            }
        }
    }

    property Process winProc: Process {
        running: true
        command: [
            "sh", "-c",
            "hyprctl activewindow -j 2>/dev/null; echo '---SPLIT---'; hyprctl clients -j 2>/dev/null; echo '---SPLIT---'; hyprctl activeworkspace -j 2>/dev/null"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                var chunks = text.split("---SPLIT---")
                if (chunks.length < 2) return
                try {
                    var aw = JSON.parse(chunks[0].trim() || "{}")
                    sys.activeClass = aw.class || ""
                    sys.activeAddress = aw.address || ""
                } catch (e) {
                    sys.activeClass = ""
                    sys.activeAddress = ""
                }
                try {
                    var parsed = JSON.parse(chunks[1].trim() || "[]")
                    var cl = Array.isArray(parsed) ? parsed : []
                    var key = cl.map(function(c) { return (c.address || "") + ":" + (c.class || "") }).join("|")
                    if (key !== sys._clientsKey) {
                        sys._clientsKey = key
                        sys.openClients = cl
                    }
                } catch (e) {
                    if (sys._clientsKey !== "") {
                        sys._clientsKey = ""
                        sys.openClients = []
                    }
                }
                if (chunks.length >= 3) {
                    try {
                        var aws = JSON.parse(chunks[2].trim() || "{}")
                        if (aws && aws.id !== undefined) sys.activeWorkspaceId = aws.id
                    } catch (e) {}
                }
            }
        }
    }

    property Connections hyprConn: Connections {
        target: Hyprland
        function onRawEvent(event) {
            sys.refreshWindows()
        }
    }

    property Timer refreshTimer: Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            sys.refreshStatus()
            sys.refreshWindows()
        }
    }
}
