import QtQuick
import QtQuick.Effects
import QtQuick.Shapes

Item{
    id: delegateRoot

    property double maxContentWidth: delegateRoot.width * 0.5 - 24

    required property string nick
    required property double timeStamp
    required property bool isMine
    required property int index
    required property string imageSource
    required property int imageWidth
    required property int imageHeight
    required property double totalToSend
    required property double sentBytes
    required property bool isSending
    required property bool isFailed

    readonly property bool highlighted: hoverHandler.hovered
        || (chatMenu.visible && root.menuIndex === index)

    signal openImage(string source, Item origin, bool isFailed, double timestamp, color badgeColor)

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

            width: Math.min(delegateRoot.imageWidth / photoFrame.dpr, delegateRoot.maxContentWidth)
            height:  delegateRoot.imageHeight * width / delegateRoot.imageWidth

            x: delegateRoot.isMine ? delegateRoot.width - width - 22 : 22

            RoundedImage{
                id: photoFrame

                anchors.fill: parent

                property real viewerProgress: 0

                source: delegateRoot.imageSource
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

                Rectangle{
                    id: rectSmt

                    width: delegateRoot.isFailed ? 54 : 35
                    height: 15
                    radius: 4

                    opacity: 1 - photoFrame.viewerProgress
                    color: delegateRoot.isMine ? delegateRoot.highlighted ? Qt.lighter(myBorderColor, 1.5) : myBorderColor
                    : delegateRoot.highlighted ? Qt.lighter(otherBorderColor, 1.5) : otherBorderColor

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

                    anchors.top: parent.top
                    anchors.topMargin: 4
                    anchors.right: parent.right
                    anchors.rightMargin: 4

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

                    HoverHandler{
                        id: hoverHandler
                    }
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
                            delegateRoot.openImage(delegateRoot.imageSource, photoFrame, delegateRoot.isFailed, delegateRoot.timeStamp, rectSmt.color)
                        }
                    }

                    anchors.fill: photoFrame

                    color: "transparent"
                    radius: windowsRadius
                    opacity: 1 - photoFrame.viewerProgress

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

                ProgressLoad{
                    id: roundedProgress
                }
            }
        }
    }
}