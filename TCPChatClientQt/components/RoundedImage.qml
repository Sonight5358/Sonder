import QtQuick 2.15
import QtQuick.Effects

Item{
    id: photoFrame

    property string source
    property int radius
    property bool isShadow: false

    readonly property real dpr: Screen.devicePixelRatio

    RectangularShadow{
        id: rectShadow

        anchors.fill: photoFrame
        visible: isShadow

        radius: photoFrame.radius
        blur: 20
        spread: 1
        color: Qt.rgba(0, 0, 0, opacityPanels - 0.15)
    }

    AnimatedImage{
        id: photo

        anchors.fill: parent
        anchors.margins: 1

        source: photoFrame.source

        layer.enabled: true
        layer.smooth: true
        layer.effect: MultiEffect{
                maskEnabled: true
                maskSource: roundedMask
        }

        onStatusChanged: playing = (status === Image.Ready)

        visible: true
    }

    Rectangle{
        id: roundedMask

        anchors.fill: parent
        anchors.margins: 1

        radius: photoFrame.radius - 1
        color: "white"
        antialiasing: true

        layer.enabled: true
        layer.smooth: true

        visible: false
    }
}