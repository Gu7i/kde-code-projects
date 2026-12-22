import QtQuick
import QtQuick.Controls as QQC2

// Outlined chip that opens a drop-down list. With a single option it is just
// the text. The list floats in the window overlay, so before opening it asks
// `host` (the popup) how much room there is: below the chip if the whole list
// fits, above otherwise, and scrolling inside whichever side is larger.
MouseArea {
    id: pick
    required property QtObject pal
    required property Item host
    property var options: []            // strings
    property int currentIndex: -1
    property string text: options[currentIndex] ?? "—"
    property int menuWidth: 200
    property bool locked: false
    signal picked(int index)

    readonly property bool choosable: options.length > 1
    readonly property int itemH: 28
    function close() { menu.close() }

    implicitWidth: label.implicitWidth + (choosable ? 32 : 0)
    implicitHeight: 22
    enabled: choosable && !locked
    hoverEnabled: true
    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: menu.open()
    activeFocusOnTab: enabled
    Accessible.role: Accessible.ComboBox
    Accessible.name: text
    Accessible.onPressAction: menu.open()
    Keys.onReturnPressed: menu.open()
    Keys.onEnterPressed: menu.open()
    Keys.onSpacePressed: menu.open()

    Rectangle {
        anchors.fill: parent
        visible: pick.choosable
        color: pick.containsMouse ? pick.pal.hover : "transparent"
        border.width: pick.activeFocus ? 2 : 1
        border.color: menu.visible ? pick.pal.accent : pick.activeFocus ? pick.pal.text : pick.containsMouse ? pick.pal.muted : pick.pal.edge
    }
    Text {
        id: label
        x: pick.choosable ? 8 : 0
        width: parent.width - (pick.choosable ? 28 : 0)
        anchors.verticalCenter: parent.verticalCenter
        text: pick.text
        textFormat: Text.PlainText
        elide: Text.ElideMiddle
        font { family: pick.pal.mono; pixelSize: 11 }
        color: pick.choosable ? pick.pal.text : pick.pal.muted
    }
    Glyph {
        visible: pick.choosable
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        name: "down"
        width: 10; height: 10
        color: pick.pal.muted
    }

    QQC2.Popup {
        id: menu
        width: pick.menuWidth
        padding: 1
        focus: true
        onOpened: { list.currentIndex = Math.max(0, pick.currentIndex); list.forceActiveFocus() }
        onClosed: pick.forceActiveFocus()
        onAboutToShow: {
            const need  = pick.options.length * pick.itemH + 2
            const top   = pick.mapToItem(pick.host, 0, 0).y
            const below = pick.host.height - (top + pick.height) - 8
            const above = top - 8
            const down  = need <= below || below >= above
            height = Math.max(Math.min(need, down ? below : above), pick.itemH + 2)
            y = down ? pick.height + 2 : -height - 2
        }
        background: Rectangle { color: pick.pal.footer; border.width: 1; border.color: pick.pal.line }
        contentItem: ListView {
            id: list
            function choose() { const i = currentIndex; menu.close(); if (i !== pick.currentIndex) pick.picked(i) }
            Keys.onReturnPressed: choose()
            Keys.onEnterPressed: choose()
            Keys.onSpacePressed: choose()
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: pick.options
            delegate: MouseArea {
                id: item
                required property var modelData
                required property int index
                readonly property bool current: index === pick.currentIndex
                width: ListView.view.width
                height: pick.itemH
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                Accessible.role: Accessible.ListItem
                Accessible.name: modelData
                Accessible.onPressAction: clicked(null)
                onClicked: { menu.close(); if (!current) pick.picked(index) }
                Rectangle {
                    anchors.fill: parent
                    color: item.containsMouse || item.ListView.isCurrentItem ? pick.pal.hover : "transparent"
                }
                Rectangle { visible: item.current; width: 2; height: parent.height; color: pick.pal.accent }
                Text {
                    anchors { left: parent.left; right: parent.right; leftMargin: 12; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    text: item.modelData
                    textFormat: Text.PlainText
                    elide: Text.ElideMiddle
                    font { family: pick.pal.mono; pixelSize: 11; bold: item.current }
                    color: item.current ? pick.pal.text : pick.pal.muted
                }
            }
        }
    }
}
