import QtQuick 2.15
import QtQuick.Effects
import QtMultimedia

Item{
    id: videoFrame

    property string source
    property int radius
    property bool isShadow: false
    property alias volumeControl: video.volume

    readonly property bool playing: video.playbackState === MediaPlayer.PlayingState
    readonly property real dpr: Screen.devicePixelRatio
    readonly property double position: video.position
    readonly property double duration: video.duration
    readonly property bool seekable: video.seekable

    function togglePlayback(){
        if (playing === true){
            video.pause()
        }
        else{
            video.play()
        }
    }

    function seek(position){
        video.seek(position)
    }

    function formatTime(milisec){
        var seconds = Math.floor(milisec / 1000)
        var minutes = Math.floor(seconds / 60)
        seconds = seconds % 60
        return String(minutes) + ":" + String(seconds).padStart(2, "0")
    }

    RectangularShadow{
        id: rectShadow

        anchors.fill: videoFrame
        visible: isShadow

        radius: videoFrame.radius
        blur: 20
        spread: 1
        color: Qt.rgba(0, 0, 0, opacityPanels - 0.15)
    }

    Video{
        id: video

        anchors.fill: parent
        anchors.margins: 1

        source: videoFrame.source
        volume: 0.5

        layer.enabled: true
        layer.smooth: true
        layer.effect: MultiEffect{
            maskEnabled: true
            maskSource: roundedMask
        }

        fillMode: VideoOutput.PreserveAspectCrop

        visible: true
    }

    Rectangle{
        id: roundedMask

        anchors.fill: parent
        anchors.margins: 1

        radius: videoFrame.radius - 1
        color: "white"
        antialiasing: true

        layer.enabled: true
        layer.smooth: true

        visible: false
    }
}