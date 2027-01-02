import QtQuick 2.15
import QtQuick.Effects

Item{
    id: root

    anchors.fill: parent

    property rect startRect
    property Item origin
    property Item slot
    property bool opened: false
    property real progress: 0
    property bool showBack: false
    property int radius: 8
    readonly property real maximize: startRect.width > 0 && startRect.height > 0 ? Math.min((width - 102) / startRect.width, (height - 102) / startRect.height) : 1

    visible: false

    Binding{
        target: root.origin
        property: "viewerProgress"
        value: root.progress
        when: root.origin !== null
    }

    onOpenedChanged: {
        openAnim.to = root.opened ? 1 : 0
        root.showBack = root.opened
        openAnim.restart()
    }

    function close(){
        root.opened = false
    }

    function open(mediaItem, mediaSlot){
        if (root.visible){
            return
        }

        root.origin = mediaItem
        root.slot = mediaSlot
        root.startRect = slot.mapToItem(root, 0, 0, slot.width, slot.height)
        root.progress = 0
        root.visible = true
        root.origin.parent = cont
        root.opened = true
    }

    Rectangle{
        anchors.fill: parent

        color: "#000000"
        opacity: root.showBack ? 0.15 : 0

        Behavior on opacity{
            NumberAnimation{
                duration: 350
                easing.type: Easing.OutCubic
            }
        }
    }

    MouseArea{
        anchors.fill: parent
        onClicked: root.close()

        onWheel: {}
    }

    Item{
        id: cont

        x: root.startRect.x + ((root.width - width) / 2 - root.startRect.x) * root.progress
        y: root.startRect.y + ((root.height - height) / 2 - root.startRect.y) * root.progress
        width: root.startRect.width * (1 + (root.maximize - 1) * root.progress)
        height: root.startRect.height * (1 + (root.maximize - 1) * root.progress)

        NumberAnimation{
            id: openAnim
            target: root
            property: "progress"
            to: 0
            duration: 350
            easing.type: Easing.OutCubic

            onFinished: {
                if (!root.opened){
                    root.origin.parent = root.slot
                    root.visible = false
                    root.origin = null
                    root.slot = null
                }
            }
        }
    }
}