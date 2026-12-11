import QtQuick 2.15
import QtQuick.Effects
import QtQuick.Controls.Basic
import TCPChatClientQt
import QtQml.Models
import QtQuick.Dialogs

Item{
    id: root

    property color panelsColor
    property color mainColor
    property color textColor
    property color borderColor
    property color myBorderColor
    property color otherBorderColor
    property double opacityPanels
    property double borderIdleOpacity
    property font appTextFont
    property Gradient defaultGrad
    property int windowsRadius
    property int marginChatsField
    property double opacityMenu
    property font appSmallFont
    property font appTimeFont
    property real sendAreaHeight: 0
    property int menuIndex: -1
    property bool isAppShown
    property int startupDuration
    property string saveSource: ""
    property string saveType: "photo"
    readonly property var nickPalette: ["#8B7FD6", "#A47FCF", "#9A8FC7", "#6F8FE0",
        "#5A9BD5", "#4FA3A5", "#5FAE84", "#7FA866"]

    FileDialog{
        id: saveDialog
        title: "Save photo"
        fileMode: FileDialog.SaveFile

        onAccepted: {
            if (saveType === "photo")
            {
                if (!chatClient.saveImage(root.saveSource, selectedFile)){
                    console.warn("Failed to save photo")
                }
            }

            if (saveType === "video")
            {
                if (!chatClient.saveVideo(root.saveSource, selectedFile)){
                    console.warn("Failed to save video")
                }
            }
        }
    }

    opacity: isAppShown ? 1 : 0

    Behavior on opacity{
        NumberAnimation{
            duration: startupDuration
            easing.type: Easing.OutCubic
        }
    }

    ListModel{
        id: messageModel
    }

    function addMessage(sender, text, timestamp, mine){
        messageModel.insert(0, {nick: sender, messageText: text, timeStamp: timestamp, isMine: mine,
                                typeMedia: "text", imageWidth: 0, imageHeight: 0, imageSource: "", totalToSend: 0,
                            sentBytes: 0, isSending: false, isFailed: false, videoSource: "", videoWidth: 0, videoHeight: 0})
    }
    function addImage(sender, url, timestamp, mine, width, height, total){
        messageModel.insert(0, {nick: sender, imageSource: url, timeStamp: timestamp, isMine: mine,
                            messageText: "", typeMedia: "photo", imageWidth: width, imageHeight: height, totalToSend: total,
                            sentBytes: 0, isSending: total > 0, isFailed: false, videoSource: "", videoWidth: 0, videoHeight: 0})
    }
    function addVideo(sender, url, timestamp, mine, width, height, total){
        messageModel.insert(0, {nick: sender, videoSource: String(url), timeStamp: timestamp, isMine: mine,
                            messageText: "", typeMedia: "video", videoWidth: width, videoHeight: height, totalToSend: total,
                            sentBytes: 0, isSending: total > 0, isFailed: false, imageSource: "", imageWidth: 0, imageHeight: 0})
    }
    function updateImageProgress(sent){
        for (let i = 0; i < messageModel.count; ++i){
            if (messageModel.get(i).isSending){
                messageModel.setProperty(i, "sentBytes", sent)
                return
            }
        }
    }
    function finishImageSend(success){
        for (let i = 0; i < messageModel.count; ++i){
            if (messageModel.get(i).isSending){
                messageModel.setProperty(i, "isSending", false)
                messageModel.setProperty(i, "isFailed", !success)
                return
            }
        }
    }

    function deleteMessage(i){
        if(i >= 0 && i < messageModel.count){
            messageModel.remove(i)
        }
    }

    function colorNick(nick){
        let h = 0
        for (let i = 0; i < nick.length; i++){
            h = h * 31 + nick.charCodeAt(i) | 0
        }
        let ind = Math.abs(h) % root.nickPalette.length
        return nickPalette[ind]
    }

    signal openImageFromChat(string source, Item origin, bool isFailed, double timestamp, color badgeColor)
    signal openVideoFromChat(string source, Item origin, bool isFailed, double timestamp, color badgeColor)

    ChatMenu{
        id: chatMenu

        mainColor: root.mainColor
        textColor: root.textColor
        borderColor: root.borderColor
        marginChatsField: root.marginChatsField
        opacityPanels: root.opacityPanels
        borderIdleOpacity: root.borderIdleOpacity
        opacityMenu: root.opacityMenu
        appTextFont: root.appTextFont
        appSmallFont: root.appSmallFont

        implicitWidth: 200

        onClosed: {
            root.menuIndex = -1
            chatMenu.textSelected = ""
        }

        Action{
            text: chatMenu.textSelected !== "" ? "Copy selection" : "Copy"
            property bool hideIt: true
            enabled: {
                if (root.menuIndex < 0 || root.menuIndex >= messageModel.count){
                    return false
                }

                const item = messageModel.get(root.menuIndex)

                return item.typeMedia === "text" || item.typeMedia === "photo"
            }
            onTriggered: {
                const item = messageModel.get(root.menuIndex)

                if (item.typeMedia === "photo"){
                    Clipboard.setImage(item.imageSource)
                }

                else{
                    if (chatMenu.textSelected.length > 0){
                        Clipboard.setText(chatMenu.textSelected)
                    }

                    else{
                        Clipboard.setText(messageModel.get(root.menuIndex).messageText)
                    }
                }
            }

            property string iconName: "copy"
        }
        Action{
            text: "Download"
            onTriggered: {
                const item = messageModel.get(root.menuIndex)
                root.saveType = item.typeMedia

                if (root.saveType === "photo"){
                    root.saveSource = item.imageSource
                    const begin = "data:image/".length
                    const end = root.saveSource.indexOf(";")
                    const format = root.saveSource.substring(begin, end)
                    saveDialog.defaultSuffix = format
                    saveDialog.nameFilters = ["Image (*." + format + ")"]
                }

                if (root.saveType === "video"){
                    root.saveSource = item.videoSource
                    const format = chatClient.fileSuffix(root.saveSource)
                    saveDialog.defaultSuffix = format
                    saveDialog.nameFilters = ["Video (*." + format + ")"]
                }

                saveDialog.open()
            }
            property string iconName: "download"
            property bool hideIt: true
            enabled: {
                if (root.menuIndex < 0 || root.menuIndex >= messageModel.count){
                    return false
                }

                const item = messageModel.get(root.menuIndex)

                return item.typeMedia === "photo" || item.typeMedia === "video"
            }
        }
        Action{
            text: "Delete"
            onTriggered: root.deleteMessage(root.menuIndex)
            property string iconName: "trash"
            property bool redIt: true
        }
    }

    Item{
        anchors.fill: parent

        ListView{
            id: entireChat

            TapHandler{
                onTapped: {
                    appWindow.contentItem.forceActiveFocus()
                }
            }
            anchors.fill: parent
            anchors.margins: marginChatsField

            verticalLayoutDirection: ListView.BottomToTop
            clip: true
            spacing: 12

            model: messageModel
            delegate: chooser

            header: Item{
                width: entireChat.width
                height: root.sendAreaHeight + 12
            }

            footer: Item{
                width: entireChat.width
                height: marginChatsField * 2
            }

            add: Transition{
                ParallelAnimation{
                    NumberAnimation{
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: 250
                        easing.type: Easing.OutCubic
                    }

                    NumberAnimation{
                        property: "scale"
                        from: 0.75
                        to: 1
                        duration: 250
                        easing.type: Easing.OutCubic
                    }
                }
            }

            addDisplaced: Transition{
                ParallelAnimation{
                    NumberAnimation{
                        properties: "y"
                        duration: 250
                        easing.type: Easing.OutCubic
                    }

                    NumberAnimation{
                        property: "opacity"
                        to: 1
                        duration: 250
                        easing.type: Easing.OutCubic
                    }

                    NumberAnimation{
                        property: "scale"
                        to: 1
                        duration: 250
                        easing.type: Easing.OutCubic
                    }
                }
            }

            remove: Transition{
                ParallelAnimation{
                    NumberAnimation{
                        property: "opacity"
                        from: 1
                        to: 0
                        duration: 250
                        easing.type: Easing.OutCubic
                    }

                    NumberAnimation{
                        property: "scale"
                        from: 1
                        to: 0.75
                        duration: 250
                        easing.type: Easing.OutCubic
                    }
                }
            }

            removeDisplaced: Transition{
                NumberAnimation{
                    properties: "y"
                    duration: 250
                    easing.type: Easing.OutCubic
                }
            }

            ScrollBar.vertical: ScrollBar{
                id: sbar

                visible: sbar.size < 1.0

                contentItem: Rectangle{
                    implicitWidth: 4
                    radius: implicitWidth / 2
                    color: textColor
                    opacity: sbar.active ? 0.7 : 0

                    Behavior on opacity{
                        NumberAnimation{
                            duration: 150
                            easing.type: Easing.OutCubic
                        }
                    }
                }
                background: null
            }
        }
    }

    DelegateChooser{
        id: chooser

        role: "typeMedia"

        DelegateChoice{
            roleValue: "text"

            delegate: MessageDelegate {}
        }

        DelegateChoice{
            roleValue: "photo"

            delegate: ImageDelegate{
                onOpenImage: function(source, origin, isFailed, timestamp, badgeColor){
                    root.openImageFromChat(source, origin, isFailed, timestamp, badgeColor)
                }
            }
        }

        DelegateChoice{
            roleValue: "video"

            delegate: VideoDelegate{
                onOpenVideo: function(source, origin, isFailed, timestamp, badgeColor){
                    root.openVideoFromChat(source, origin, isFailed, timestamp, badgeColor)
                }
            }
        }
    }
}