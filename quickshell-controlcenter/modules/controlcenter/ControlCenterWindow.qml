import QtQuick 6.10
import QtQuick.Layouts 6.10
import QtQuick.Controls 6.10
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../../services" as QsServices
import "../../config" as QsConfig
import "../../components"
import "../../components/effects"
import "components"

PanelWindow {
    id: root

    readonly property var pywal: QsServices.Pywal
    readonly property var network: QsServices.Network
    readonly property var bluetooth: QsServices.Bluetooth
    readonly property var audio: QsServices.Audio
    readonly property var brightness: QsServices.Brightness
    readonly property var notifs: QsServices.Notifs
    readonly property var systemUsage: QsServices.SystemUsage
    readonly property var idleInhibitor: QsServices.IdleInhibitor
    readonly property var gamingMode: QsServices.GamingMode
    readonly property var settings: QsServices.Settings
    readonly property var screenshot: QsServices.Screenshot

    property bool shouldShow: false

    // Opening the panel counts as reading its notifications, so the bell's
    // unread dot clears once the user has looked at the list. Also keep the
    // notify daemon informed of our open state so it suppresses popup toasts
    // while the list shows them live.
    onShouldShowChanged: {
        if (shouldShow) {
            root.notifs.markAllRead()
            root.notifs.setPanelOpen(true)
        } else {
            root.notifs.setPanelOpen(false)
            // Ephemeral process: quit after the close animation finishes so
            // waybar/notify can relaunch a fresh instance next time.
            quitTimer.restart()
        }
    }

    Timer {
        id: quitTimer
        interval: 400  // let the close animation + panelOpen IPC flush
        onTriggered: Qt.quit()
    }

    screen: Quickshell.screens[0]
    anchors { top: true; right: true }
    margins { right: 12; top: 12 }

    implicitWidth: 440
    implicitHeight: Math.min(780, screen.height - 40)
    color: "transparent"
    visible: shouldShow || panelContent.opacity > 0

    WlrLayershell.namespace: "quickshell:controlcenter"
    WlrLayershell.keyboardFocus: shouldShow ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    Process { id: settingsProcess; command: ["nmgui"] }
    Process { id: lockProcess; command: ["loginctl", "lock-session"] }
    Process { id: powerProcess; command: ["wlogout"] }
    Process {
        id: screenshotsProcess
        command: ["xdg", root.screenshot.screenshotsDir]
        onStarted: root.shouldShow = false
    }
    Process { id: nightlightProc; command: ["sh", "-c", "G_MESSAGES_DEBUG=none G_LOG_LEVEL=0 hyprsunset >/dev/null 2>&1 &"] }
    Process { id: nightlightKill; command: ["killall", "hyprsunset"] }

    // M3 Solid Color Tokens
    readonly property color cSurface: pywal.surface
    readonly property color cSurfaceContainer: pywal.surfaceContainer
    readonly property color cSurfaceContainerHigh: pywal.surfaceContainerHigh
    readonly property color cPrimary: pywal.primary
    readonly property color cSecondary: pywal.secondary
    readonly property color cOnSurface: pywal.foreground
    readonly property color cOnSurfaceVariant: pywal.onSurfaceMuted
    readonly property color cActive: pywal.primary

    FocusScope {
        id: panelContent
        anchors.fill: parent

        transformOrigin: Item.TopRight
        scale: root.shouldShow ? 1.0 : 0.75
        opacity: root.shouldShow ? 1.0 : 0.0

        focus: true
        Keys.onEscapePressed: root.shouldShow = false

        HoverHandler {
            id: hoverHandler
            onHoveredChanged: {
                if (hovered) closeTimer.stop()
                else if (root.shouldShow) closeTimer.restart()
            }
        }

        Timer { id: closeTimer; interval: 600; onTriggered: if (!hoverHandler.hovered) root.shouldShow = false }

        MouseArea { anchors.fill: parent; z: -1; onClicked: root.shouldShow = false }

        Behavior on scale { NumberAnimation { duration: 350; easing.bezierCurve: Material3Anim.springBounce } }
        Behavior on opacity { NumberAnimation { duration: 200; easing.bezierCurve: Material3Anim.standard } }

        Rectangle {
            id: panel
            anchors.fill: parent
            radius: 28
            color: Qt.rgba(root.cSurface.r, root.cSurface.g, root.cSurface.b, 0.2)
            border.width: 1
            border.color: Qt.rgba(root.cPrimary.r, root.cPrimary.g, root.cPrimary.b, 0.45)
            clip: true

            MouseArea { anchors.fill: parent; onClicked: (mouse) => mouse.accepted = true }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 24

                // Header - M3 Expressive Typography
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 16

                    ColumnLayout {
                        spacing: 0
                        Text {
                            id: timeText
                            text: Qt.formatTime(new Date(), "hh:mm AP")
                            font.family: "Inter"
                            font.pixelSize: 42
                            font.weight: Font.Black
                            color: root.cOnSurface
                            lineHeight: 0.9
                        }
                        Text {
                            text: Qt.formatDate(new Date(), "dddd, MMMM d").toUpperCase()
                            font.family: "Inter"
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: root.cOnSurfaceVariant
                            font.letterSpacing: 1.5
                        }
                        Timer { interval: 1000; running: true; repeat: true; onTriggered: timeText.text = Qt.formatTime(new Date(), "hh:mm AP") }
                    }
                    Item { Layout.fillWidth: true }
                }

                StyledFlickable {
                    id: contentFlick
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: contentColumn.height
                    clip: true

                    ColumnLayout {
                        id: contentColumn
                        width: contentFlick.width
                        spacing: 20

                        // Quick Toggles Grid
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            rowSpacing: 12
                            columnSpacing: 12

                            QuickToggle { Layout.fillWidth: true; icon: "󰖩"; label: "Wi-Fi"; subLabel: root.network.connected ? root.network.ssid : "Off"; active: root.network.wifiEnabled; activeColor: root.cActive; onClicked: root.network.toggleWifi() }
                            QuickToggle { Layout.fillWidth: true; icon: "󰂯"; label: "Bluetooth"; subLabel: root.bluetooth.powered ? "On" : "Off"; active: root.bluetooth.powered; activeColor: root.cActive; onClicked: root.bluetooth.togglePower() }
                            QuickToggle {
                                Layout.fillWidth: true
                                icon: "󰔎"
                                label: "Do Not Disturb"
                                subLabel: root.notifs.dnd ? "On" : "Off"
                                active: root.notifs.dnd
                                activeColor: root.cActive

                                onClicked: root.notifs.toggleDnd()
                            }
                            QuickToggle { Layout.fillWidth: true; icon: root.screenshot.isRecording ? "󰛿" : "󰻃"; label: root.screenshot.isRecording ? "Stop Recording" : "Record Screen"; subLabel: root.screenshot.isRecording ? "Recording in progress" : "Start wf-recorder"; active: root.screenshot.isRecording; activeColor: root.cActive; onClicked: { if (root.screenshot.isRecording) root.screenshot.stopRecording(); else root.screenshot.startRecording() } }
                            QuickToggle { Layout.fillWidth: true; icon: "󰅶"; label: "Caffeine"; subLabel: root.idleInhibitor.inhibited ? "Active" : "Off"; active: root.idleInhibitor.inhibited; activeColor: root.cActive; onClicked: root.idleInhibitor.inhibited = !root.idleInhibitor.inhibited }
                            QuickToggle {
                                Layout.fillWidth: true
                                icon: "󰖨"
                                label: "Nightlight"
                                subLabel: root.settings.nightlightEnabled ? "On" : "Off"
                                active: root.settings.nightlightEnabled
                                activeColor: root.cActive
                                onClicked: {
                                    root.settings.nightlightEnabled = !root.settings.nightlightEnabled
                                    if (root.settings.nightlightEnabled) {
                                        nightlightProc.running = true
                                    } else {
                                        nightlightKill.running = true
                                    }
                                }
                            }
                            QuickToggle { Layout.fillWidth: true; Layout.columnSpan: 2; icon: "󰹑"; label: "Screenshot"; subLabel: "Capture Screen"; active: false; activeColor: root.cActive; onClicked: root.screenshot.takeScreenshot("screen") }
                        }

                        // Sliders Container
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            VolumeSlider { Layout.fillWidth: true; audio: root.audio; pywal: root.pywal }
                            Rectangle { Layout.fillWidth: true; height: 1; color: Qt.rgba(root.cOnSurface.r, root.cOnSurface.g, root.cOnSurface.b, 0.05) }
                            BrightnessSlider { Layout.fillWidth: true; brightness: root.brightness; pywal: root.pywal }
                        }

                        SystemStats { Layout.fillWidth: true; systemUsage: root.systemUsage; pywal: root.pywal }
                        NotificationList { Layout.fillWidth: true; notifs: root.notifs; pywal: root.pywal }

                        Item { Layout.preferredHeight: 4 }
                    }
                }
            }
        }
    }
}
