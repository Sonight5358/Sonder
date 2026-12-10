import QtQuick
import QtQuick.Shapes

Rectangle{
    id: roundedProgress

    anchors.centerIn: parent

    width: 50
    height: 50
    radius: windowsRadius

    property real progress: delegateRoot.totalToSend > 0 ? Math.min(1, delegateRoot.sentBytes / delegateRoot.totalToSend) : 0

    color: "transparent"
    opacity: isSending === true ? 1 : 0
    visible: opacity > 0

    Behavior on opacity{
        NumberAnimation{
            duration: 150
            easing.type: Easing.OutCubic
        }
    }

    Shape{
        anchors.fill: parent

        preferredRendererType: Shape.CurveRenderer

        ShapePath{
            fillColor: "transparent"
            strokeColor: Qt.alpha(textColor, 0.25)
            strokeWidth: 8
            capStyle: ShapePath.RoundCap

            PathRectangle{
                x: 1.5
                y: 1.5
                width: roundedProgress.width - 3
                height: roundedProgress.height - 3
                radius: roundedProgress.radius - 1.5
            }
        }

        ShapePath{
            fillColor: "transparent"
            strokeColor: Qt.alpha(textColor, 0.85)
            strokeWidth: 7
            capStyle: ShapePath.RoundCap
            trim.end: roundedProgress.progress

            PathRectangle{
                x: 1.5
                y: 1.5
                width: roundedProgress.width - 3
                height: roundedProgress.height - 3
                radius: roundedProgress.radius - 1.5
            }
        }
    }
}
