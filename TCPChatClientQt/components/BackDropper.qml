import QtQuick 2.15

Rectangle{
    id: rectChatBottom

    signal photoDropped(url fileUrl)

    color: Qt.alpha(panelsColor, opacityPanels)
    radius: windowsRadius

    border.width: 1
    border.color: borderColor

    property bool isAppShown: appWindow.isAppShown

    opacity: isAppShown ? 1 : 0

    transform: Translate{
        x: appWindow.isAppShown ? 0 : 80

        Behavior on x{
            NumberAnimation{
                duration: appWindow.startupDuration
                easing.type: Easing.OutCubic
            }
        }
    }

    Behavior on opacity{
        NumberAnimation{
            duration: startupDuration
            easing.type: Easing.OutCubic
        }
    }

    Rectangle{
        id: rectChatTop

        anchors.fill: parent
        anchors.margins: marginChatsField

        gradient: defaultGrad
        radius: 4

        layer.enabled: true
        layer.format: ShaderEffectSource.RGBA16F
        layer.effect: ShaderEffect{
            fragmentShader: "qrc:/shaders/assets/DitheringShader.frag.qsb"
        }
    }

    DropArea{
        id: droper

        anchors.fill: parent
        enabled: isAppShown

        onDropped: function(drop){
            if (drop.hasUrls && drop.urls.length === 1){
                rectChatBottom.photoDropped(drop.urls[0])
            }
        }
    }

    ShaderEffect{
        id: droperShader

        anchors.fill: parent
        fragmentShader: "qrc:/shaders/assets/DroperShader.frag.qsb"

        opacity: droper.containsDrag ? 1 : 0

        Behavior on opacity{
            NumberAnimation{
                duration: 250
            }
        }

        property size size: Qt.size(width, height)
        property real progress: 0

        NumberAnimation on progress{
            duration: 2000
            from: 0
            to: 2
            loops: Animation.Infinite
            easing.type: Easing.Linear
            running: droper.containsDrag || droperShader.opacity > 0
        }
    }
}