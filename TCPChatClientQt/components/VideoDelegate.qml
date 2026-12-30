import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import QtMultimedia
import QtQuick.Controls.Basic

Item{
    id: delegateRoot

    property double maxContentWidth: delegateRoot.width * 0.5 - 24

    required property string nick
    required property double timeStamp
    required property bool isMine
    required property int index
    required property string videoSource
    required property int videoWidth
    required property int videoHeight
    required property double totalToSend
    required property double sentBytes
    required property bool isSending
    required property bool isFailed
    readonly property bool highlighted: hoverHandler.hovered
        || (chatMenu.visible && root.menuIndex === index)

    signal openVideo(string source, Item origin, bool isFailed, double timestamp, color badgeColor)

    height: Math.ceil(column.implicitHeight)
    width: ListView.view.width

    Column{
        id: column

        width: parent.width

        spacing: 1

        Text{
            id: nickname

            x: 25

            text: delegateRoot.nick
            font: root.appSmallFont
            color: root.colorNick(delegateRoot.nick)

            width: Math.min(implicitWidth, delegateRoot.maxContentWidth)
            height: Math.ceil(implicitHeight)

            elide: Text.ElideRight

            visible: !delegateRoot.isMine
        }

        Item{
            id: slot

            width: Math.min(delegateRoot.videoWidth / videoFrame.dpr, delegateRoot.maxContentWidth)
            height:  delegateRoot.videoHeight * width / delegateRoot.videoWidth

            x: delegateRoot.isMine ? delegateRoot.width - width - 22 : 22

            RoundedVideo{
                id: videoFrame

                anchors.fill: parent

                source: delegateRoot.videoSource

                property real viewerProgress: 0

                radius: windowsRadius

                scale: isSending || delegateRoot.isFailed ? 0.95 : 1
                opacity: isSending || delegateRoot.isFailed ? 0.75 : 1

                Behavior on scale{
                    NumberAnimation{
                        duration: 150
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on opacity{
                    NumberAnimation{
                        duration: 150
                        easing.type: Easing.OutCubic
                    }
                }

                HoverHandler{
                    id: hoverHandler
                }

                Rectangle{
                    id: rectSmt

                    anchors.top: parent.top
                    anchors.topMargin: 4
                    anchors.right: parent.right
                    anchors.rightMargin: 4

                    width: delegateRoot.isFailed ? 54 : 35
                    height: 15

                    radius: 4
                    opacity: 1 - videoFrame.viewerProgress
                    color: Qt.alpha("#000000", 0.5) //delegateRoot.isMine ? delegateRoot.highlighted ? Qt.lighter(myBorderColor, 1.5) : myBorderColor : delegateRoot.highlighted ? Qt.lighter(otherBorderColor, 1.5) : otherBorderColor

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

                    Row{
                        anchors.centerIn: parent

                        spacing: 4

                        Image{
                            visible: opacity > 0
                            opacity: delegateRoot.isFailed ? 1 : 0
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
                            text: Qt.formatTime(new Date(timeStamp), "hh:mm")

                            font: appTimeFont
                            color: Qt.alpha(textColor, 0.7)
                        }
                    }
                }

                Rectangle{
                    id: delegateBottom

                    TapHandler{
                        acceptedButtons: Qt.RightButton
                        onTapped: {
                            root.menuIndex = delegateRoot.index
                            chatMenu.popup()
                            chatMenu.textSelected = ""
                        }
                    }
                    TapHandler{
                        acceptedButtons: Qt.LeftButton
                        onTapped: {
                            delegateRoot.openVideo(delegateRoot.videoSource, videoFrame, delegateRoot.isFailed, delegateRoot.timeStamp, rectSmt.color)
                        }
                    }

                    anchors.fill: videoFrame

                    color: "transparent"
                    radius: windowsRadius
                    opacity: 1 - videoFrame.viewerProgress

                    border.width: 1
                    border.color: delegateRoot.isMine ? delegateRoot.highlighted ? Qt.lighter(myBorderColor, 1.5) : myBorderColor
                                            : delegateRoot.highlighted ? Qt.lighter(otherBorderColor, 1.5) : otherBorderColor

                    Behavior on border.color{
                        ColorAnimation{
                            duration: 150
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                ElementButtonPlay{
                    anchors.centerIn: parent

                    mainColor: appWindow.mainColor
                    textColor: appWindow.textColor
                    opacityMenu: appWindow.opacityMenu
                    appSmallFont: appWindow.appSmallFont
                    borderColor: appWindow.borderColor
                    borderIdleOpacity: appWindow.borderIdleOpacity

                    size: 52 - appWindow.marginChatsField * 2
                    radiusButton: size / 2

                    opacity: !delegateRoot.isSending && !delegateRoot.isFailed && delegateRoot.highlighted ? 1 : 0
                    visible: opacity > 0
                    enabled: opacity === 1

                    checkable: false
                    checked: videoFrame.playing

                    onClicked: videoFrame.togglePlayback()

                    Behavior on opacity{
                        NumberAnimation{
                            duration: 150
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Rectangle{
                    id: rectPlayer

                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 4
                    anchors.left: parent.left
                    anchors.leftMargin: 4
                    anchors.right: parent.right
                    anchors.rightMargin: 4

                    height: 24 + 8
                    radius: 4

                    color: Qt.alpha("#000000", 0.5)
                    opacity: videoSlider.opacity
                }

                Slider{
                    id: videoSlider

                    anchors.bottom: rectPlayer.bottom
                    anchors.bottomMargin: 4
                    anchors.left: rectPlayer.left
                    anchors.leftMargin: 4
                    anchors.right: rectPlayer.right
                    anchors.rightMargin: 4

                    height: 24
                    padding: 0

                    from: 0
                    to: videoFrame.duration

                    enabled: videoFrame.duration > 0 && !delegateRoot.isSending && !delegateRoot.isFailed
                    hoverEnabled: true

                    opacity: enabled && delegateRoot.highlighted ? 1 : 0
                    visible: opacity > 0

                    layer.enabled: true
                    layer.effect: MultiEffect{
                        shadowEnabled: true
                        shadowColor: "#000000"

                        shadowOpacity: 1
                        blurMax: 8
                        shadowBlur: 0.3

                        shadowHorizontalOffset: 0
                        shadowVerticalOffset: 0
                    }

                    onMoved: {
                        videoFrame.seek(videoSlider.value)
                    }

                    Behavior on opacity{
                        NumberAnimation{
                            duration: 150
                            easing.type: Easing.OutCubic
                        }
                    }

                    Binding{
                        target: videoSlider
                        property: "value"
                        value: videoFrame.position
                        when: !videoSlider.pressed
                        restoreMode: Binding.RestoreNone
                    }

                    background: Rectangle{
                        height: 2
                        width: videoSlider.availableWidth
                        radius: height / 2

                        x: videoSlider.leftPadding
                        y: videoSlider.height - height - 4

                        color: Qt.alpha(textColor, 0.25)

                        Rectangle{
                            height: 2
                            width: parent.width * videoSlider.visualPosition
                            radius: height / 2

                            color: textColor
                        }
                    }

                    handle: Rectangle{
                        height: 8
                        width: 8
                        radius: height / 2

                        x: videoSlider.leftPadding + videoSlider.visualPosition * (videoSlider.availableWidth - width)
                        y: videoSlider.background.y + (videoSlider.background.height - height) / 2

                        color: textColor

                        border.width: 1
                        border.color: textColor

                        opacity: videoSlider.hovered || videoSlider.pressed ? 1 : 0

                        Behavior on opacity{
                            NumberAnimation{
                                duration: 150
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }

                Slider{
                    id: volumeSlider

                    anchors.bottom: vidLength.bottom
                    anchors.bottomMargin: 7
                    anchors.right: rectPlayer.right
                    anchors.rightMargin: 4

                    height: 24
                    width: 100
                    padding: 0

                    from: 0
                    to: 1
                    value: videoFrame.volumeControl

                    enabled: videoFrame.duration > 0 && !delegateRoot.isSending && !delegateRoot.isFailed
                    hoverEnabled: true

                    opacity: enabled && delegateRoot.highlighted ? 1 : 0
                    visible: opacity > 0

                    layer.enabled: true
                    layer.effect: MultiEffect{
                        shadowEnabled: true
                        shadowColor: "#000000"

                        shadowOpacity: 1
                        blurMax: 8
                        shadowBlur: 0.3

                        shadowHorizontalOffset: 0
                        shadowVerticalOffset: 0
                    }

                    onMoved: {
                        videoFrame.volumeControl = volumeSlider.value
                    }

                    Behavior on opacity{
                        NumberAnimation{
                            duration: 150
                            easing.type: Easing.OutCubic
                        }
                    }

                    background: Rectangle{
                        height: 2
                        width: volumeSlider.availableWidth
                        radius: height / 2

                        x: volumeSlider.leftPadding
                        y: volumeSlider.height - height - 4

                        color: Qt.alpha(textColor, 0.25)

                        Rectangle{
                            height: 2
                            width: parent.width * volumeSlider.visualPosition
                            radius: height / 2

                            color: textColor
                        }
                    }

                    handle: Rectangle{
                        height: 8
                        width: 8
                        radius: height / 2

                        x: volumeSlider.leftPadding + volumeSlider.visualPosition * (volumeSlider.availableWidth - width)
                        y: volumeSlider.background.y + (volumeSlider.background.height - height) / 2

                        color: textColor

                        border.width: 1
                        border.color: textColor

                        opacity: volumeSlider.hovered || volumeSlider.pressed ? 1 : 0

                        Behavior on opacity{
                            NumberAnimation{
                                duration: 150
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }

                Text{
                    id: vidLength

                    anchors.bottom: rectPlayer.bottom
                    anchors.bottomMargin: 8
                    anchors.left: rectPlayer.left
                    anchors.leftMargin: 4

                    text: videoFrame.formatTime(videoFrame.position) + " / " + videoFrame.formatTime(videoFrame.duration)

                    font: appTimeFont
                    color: textColor

                    opacity: videoSlider.enabled && delegateRoot.highlighted ? 1 : 0
                    visible: opacity > 0

                    Behavior on opacity{
                        NumberAnimation{
                            duration: 150
                            easing.type: Easing.OutCubic
                        }
                    }

                    width: 20
                    height: 20
                }

                ProgressLoad{
                    id: roundedProgress
                }
            }
        }
    }
}