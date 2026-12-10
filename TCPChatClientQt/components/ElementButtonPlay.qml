import QtQuick 2.15
import QtQuick.Controls.Basic
import QtQuick.Shapes
import QtQuick.Effects

Button{
    id: root

    property int size
    property int radiusButton
    property color mainColor
    property color textColor
    property string iconName
    property double opacityMenu
    property font appSmallFont
    property color borderColor
    property double borderIdleOpacity
    property real morphProgress: checked ? 1 : 0

    width: root.size
    height: root.size

    checkable: true

    Behavior on morphProgress{
        NumberAnimation{
            duration: 150
            easing.type: Easing.OutCubic
        }
    }

    Item{
        id: icon

        anchors.centerIn: parent
        //anchors.horizontalCenterOffset: 2 * (1 - root.morphProgress)

        width: 24
        height: 24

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

        Shape{
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath{
                strokeColor: root.textColor
                strokeWidth: 2
                fillColor: "transparent"

                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                startX: 5
                startY: 4

                PathLine{
                    x: 12 + (10 - 12) * root.morphProgress
                    y: 8 + (4 - 8) * root.morphProgress
                }

                PathMove{
                    x: 12 + (10 - 12) * root.morphProgress
                    y: 16 + (20 - 16) * root.morphProgress
                }

                PathLine{
                    x: 5 + (5 - 5) * root.morphProgress
                    y: 20 + (20 - 20) * root.morphProgress
                }

                PathLine{
                    x: 5
                    y: 4
                }
            }

            ShapePath{
                strokeColor: Qt.alpha(root.textColor, root.morphProgress)
                strokeWidth: 2
                fillColor: "transparent"

                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                startX: 12 + (10 - 12) * root.morphProgress
                startY: 8 + (4 - 8) * root.morphProgress

                PathLine{
                    x: 12 + (10 - 12) * root.morphProgress
                    y: 16 + (20 - 16) * root.morphProgress
                }
            }
        }

        Shape{
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath{
                strokeColor: root.textColor
                strokeWidth: 2
                fillColor: "transparent"

                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                startX: 12 + (14 - 12) * root.morphProgress
                startY: 8 + (4 - 8) * root.morphProgress

                PathLine{
                    x: 19 + (19 - 19) * root.morphProgress
                    y: 12 + (4 - 12) * root.morphProgress
                }

                PathLine{
                    x: 15.5 + (19 - 15.5) * root.morphProgress
                    y: 14 + (20 - 14) * root.morphProgress
                }

                PathLine{
                    x: 12 + (14 - 12) * root.morphProgress
                    y: 16 + (20 - 16) * root.morphProgress
                }
            }

            ShapePath{
                strokeColor: Qt.alpha(root.textColor, root.morphProgress)
                strokeWidth: 2
                fillColor: "transparent"

                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                startX: 12 + (14 - 12) * root.morphProgress
                startY: 16 + (20 - 16) * root.morphProgress

                PathLine{
                    x: 12 + (14 - 12) * root.morphProgress
                    y: 8 + (4 - 8) * root.morphProgress
                }
            }
        }
    }

    background: Rectangle{
        id: buttonRectangleBottom

        color: "transparent"
    }
}