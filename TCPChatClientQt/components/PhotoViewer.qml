import QtQuick 2.15
import QtQuick.Effects

Item{
    id: root

    anchors.fill: parent

    property string source
    property rect startRect
    property Item origin
    property bool opened: false
    property real progress: 0
    property bool showBack: false
    property int radius: 8
    property double timestamp
    property bool isFailed
    property color badgeColor
    readonly property real maximize: startRect.width > 0 && startRect.height > 0 ? Math.min((width - 102) / startRect.width, (height - 102) / startRect.height) : 1

    visible: false
    onOpenedChanged: {
        openAnim.to = root.opened ? 1 : 0
        root.showBack = true
        openAnim.restart()
    }

    function close(){
        root.opened = false
        root.showBack = false
    }

    function open(){
        if (image.status == Image.Ready){
            origin.inViewer = true
            root.opened = true
        }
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

        AnimatedImage{
            id: image

            anchors.fill: parent
            anchors.margins: 1

            readonly property real dpr: Screen.devicePixelRatio

            source: root.source

            layer.enabled: true
            layer.smooth: true
            layer.effect: MultiEffect{
                maskEnabled: true
                maskSource: roundedMask
            }

            onStatusChanged: {
                root.open()
                playing = (status === Image.Ready)
            }

            MouseArea{
                anchors.fill: parent
                onWheel: {}
            }

            NumberAnimation{
                id: openAnim
                target: root
                property: "progress"
                to: 0
                duration: 350
                easing.type: Easing.OutCubic

                onFinished: {
                    if (!root.opened){
                        root.visible = false
                        origin.inViewer = false
                    }
                }
            }
        }

        Rectangle{
            width: root.isFailed ? 54 : 35
            height: 15
            radius: 4

            opacity: 1 - root.progress

            color: root.badgeColor

            Behavior on color{
                ColorAnimation{
                    duration: 150
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on width{
                NumberAnimation{
                    duration: 150
                    easing.type: Easing.OutCubic
                }
            }

            anchors.bottom: parent.bottom
            anchors.bottomMargin: 4
            anchors.right: parent.right
            anchors.rightMargin: 4

            Row{
                anchors.centerIn: parent

                spacing: 4

                Image{
                    visible: opacity > 0
                    opacity: root.isFailed ? 1 : 0
                    source: "qrc:/qt/qml/TCPChatClientQt/assets/icons/square-exclamation-point.svg"
                    sourceSize: Qt.size(14, 14)

                    Behavior on opacity{
                        NumberAnimation{
                            duration: 150
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Text{
                    text: Qt.formatTime(new Date(root.timestamp), "hh:mm")

                    font: appTimeFont
                    color: Qt.alpha(textColor, 0.7)
                }
            }
        }

        Rectangle{
            anchors.fill: cont
            color: "transparent"
            border.width: 1
            border.color: root.badgeColor
            radius: root.radius
            opacity: 1 - root.progress
        }

        Rectangle{
            id: roundedMask

            anchors.fill: cont
            anchors.margins: 1

            radius: root.radius - 1
            color: "white"
            antialiasing: true

            layer.enabled: true
            layer.smooth: true

            visible: false
        }
    }
}