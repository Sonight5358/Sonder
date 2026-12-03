import QtQuick 2.15
import QtQuick.Controls.Basic
import QtQuick.Effects
import QtQuick.Layouts

Menu{
    id: root

    property color mainColor
    property color textColor
    property color borderColor
    property int marginChatsField
    property double opacityPanels
    property font appTextFont
    property double borderIdleOpacity
    property double opacityMenu
    property font appSmallFont
    property real textShifting: 0

    property string textSelected

    implicitWidth: 250

    topPadding: 6
    bottomPadding: 6

    background: Item{
        id: itemRoot

        RectangularShadow{
            id: menuShadow

            anchors.fill: backRect

            radius: backRect.radius
            blur: 25
            spread: 3
            color: Qt.rgba(0, 0, 0, opacityPanels - 0.1)
        }

        Rectangle{
            id: backRect

            anchors.fill: parent

            color: Qt.alpha(mainColor, opacityMenu)
            radius: 8

            border.width: 1
            border.color: Qt.alpha(borderColor, borderIdleOpacity)
        }
    }

    delegate: MenuItem{
        id: menuItem

        leftInset: 6
        rightInset: 6
        leftPadding: 12
        rightPadding: 12

        visible: enabled || !(action?.hideIt ?? false)
        height: visible ? implicitHeight : 0

        property color itemRed: highlighted && (action?.redIt ?? false) ? "#FF323C" : root.textColor

        Behavior on itemRed{
            ColorAnimation {
                duration: 500
                easing.type: Easing.OutCubic
            }
        }

        contentItem: RowLayout{
            opacity: enabled ? 1 : 0.35

            Image{
                readonly property string iconName: menuItem.action?.iconName ?? ""

                visible: iconName !== ""
                source: iconName !== "" ? "qrc:/qt/qml/TCPChatClientQt/assets/icons/" + iconName + ".svg" : ""
                sourceSize: Qt.size(16, 16)
                Layout.preferredWidth: 16
                Layout.preferredHeight: 16
                Layout.alignment: Qt.AlignVCenter

                layer.enabled: true
                layer.effect: MultiEffect{
                    contrast: -1
                    brightness: 0.5
                    colorization: 1
                    colorizationColor: menuItem.itemRed
                }
            }

            Text{
                text: menuItem.text
                font: appTextFont
                color: menuItem.itemRed
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignBaseline

                transformOrigin: Item.Left
                scale: menuItem.highlighted ? 1.05 : 1

                Behavior on scale{
                    NumberAnimation{
                        duration: 75
                        easing.type: Easing.OutCubic
                    }
                }

                transform: Translate{
                    x: menuItem.highlighted ? 3 : 0

                    Behavior on x{
                        NumberAnimation{
                            duration: 75
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }
            Text{
                text: menuItem.action?.shortcutText ?? ""
                font: appSmallFont
                color: Qt.alpha(textColor, 0.7)
                Layout.alignment: Qt.AlignBaseline
            }
        }

        background: Rectangle{
            color: Qt.alpha(textColor, 0.08)
            opacity: menuItem.highlighted ? 1 : 0
            radius: 6

            Behavior on opacity{
                NumberAnimation{
                    duration: 75
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    enter: Transition{
        NumberAnimation{
            property: "opacity"
            from: 0
            to: 1
            duration: 150
            easing.type: Easing.OutCubic
        }
    }

    exit: Transition{
        NumberAnimation{
            property: "opacity"
            from: 1
            to: 0
            duration: 100
            easing.type: Easing.InCubic
        }
    }
}