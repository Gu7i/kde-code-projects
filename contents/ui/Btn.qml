import QtQuick
import org.kde.plasma.components 3.0 as PlasmaComponents

// Square outlined button: optional line icon, mono caps label.
// primary = solid accent; danger = red outline, solid red while `on`.
// With `confirm`, the first click only arms it ("¿Seguro?") and the second one,
// within 3 s, emits activated().
MouseArea {
    id: btn
    required property QtObject pal
    property string text
    property string icon
    property string tip
    property bool primary: false
    property bool danger: false
    property bool on: false
    property bool confirm: false
    property bool armed: false
    signal activated()

    implicitHeight: 26
    readonly property real contentWidth: label.implicitWidth + iconRoom
    implicitWidth: contentWidth + (text ? 18 : 12)
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    Accessible.role: Accessible.Button
    Accessible.name: (armed ? "¿Seguro? " : "") + (text || tip)
    activeFocusOnTab: true
    Accessible.onPressAction: clicked(null)
    Keys.onReturnPressed: clicked(null)
    Keys.onEnterPressed: clicked(null)
    Keys.onSpacePressed: clicked(null)
    onActiveFocusChanged: if (!activeFocus) armed = false

    onClicked: {
        if (confirm && !armed) { armed = true; disarm.restart(); return }
        armed = false
        activated()
    }
    onExited: armed = false
    Timer { id: disarm; interval: 3000; onTriggered: btn.armed = false }

    readonly property int iconRoom: icon === "" ? 0 : text === "" ? 12 : 18
    readonly property bool lit: primary || on || pressed || armed
    readonly property color tint: danger ? pal.negative : pal.accent
    readonly property color inkColor: lit ? pal.ink : danger ? pal.negative : pal.text

    Rectangle {
        anchors.fill: parent
        color: btn.lit ? btn.tint : btn.containsMouse ? btn.pal.hover : "transparent"
        border.width: btn.activeFocus ? 2 : 1
        border.color: btn.activeFocus ? btn.pal.text : btn.lit || btn.danger ? btn.tint
                    : btn.containsMouse ? btn.pal.muted : btn.pal.edge
    }
    Row {
        anchors.centerIn: parent
        spacing: 6
        Glyph {
            visible: btn.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            name: btn.icon || "x"
            width: 12; height: 12
            color: btn.inkColor
        }
        Text {
            id: label
            width: Math.min(implicitWidth, btn.width - btn.iconRoom - 10)
            elide: Text.ElideRight
            visible: btn.text !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: (btn.armed ? "¿Seguro?" : btn.text).toUpperCase()
            textFormat: Text.PlainText
            font { family: btn.pal.mono; pixelSize: 11; bold: true }
            color: btn.inkColor
        }
    }
    PlasmaComponents.ToolTip { text: btn.tip; visible: (btn.containsMouse || btn.activeFocus) && btn.tip !== "" }
}
