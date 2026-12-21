import QtQuick
import org.kde.kirigami as Kirigami

// Line icon from contents/icons, tinted. The gu7i- prefix keeps the icon theme
// from resolving a plain "edit" or "search" to its own icon.
Kirigami.Icon {
    required property string name
    implicitWidth: 16
    implicitHeight: 16
    roundToIconSize: false
    isMask: true
    source: Qt.resolvedUrl("../icons/gu7i-" + name + ".svg")
}
