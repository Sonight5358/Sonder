import QtQuick
import QtCore
import QtQuick.Controls.Basic
import "components"
import TCPChatClientQt
import QtQuick.Dialogs
import QtQuick.Effects

ApplicationWindow{
    id: appWindow

    width: 1280
    height: 720
    minimumWidth: 900
    minimumHeight: 500

    visible: false
    color: "transparent"
    title: "Sonder"
    font: appFont
    opacity: 1
    FontLoader{
        id: manrope
        source: "qrc:/qt/qml/TCPChatClientQt/fonts/Manrope-VariableFont_wght.ttf"
    }

    Settings{
        id: settings
        property string nickname: ""
    }

    property color panelsColor: "#0A0A0A"
    property color mainColor: "#171717"
    property color textColor:  "#E5E4E2"
    property color borderColor: "#686868"
    property color myBorderColor: "#484848"
    property color otherBorderColor: "#2E2E2E"
    property int marginEl: 2
    property int marginChatsField: 4
    property int marginTopBottom: 5
    property double opacityPanels: 0.6
    property double opacityMenu: 0.9
    property double borderIdleOpacity: 0.4
    property int windowsRadius: 8
    property bool isAppShown: false
    property int startupDuration: 750
    property string connectionStatus: "Connecting..."
    property font appFont: Qt.font({family: manrope.name, weight: 600, pixelSize: 22})
    property font appTextFont: Qt.font({family: manrope.name, weight: 500, pixelSize: 18})
    property font appSmallFont: Qt.font({family: manrope.name, weight: 500, pixelSize: 14})
    property font appTimeFont: Qt.font({family: manrope.name, weight: 500, pixelSize: 11, features: { "tnum": 1 }})
    property bool notified: false

    property Gradient defaultGrad: Gradient{
        GradientStop{
            position: 0.0
            color: Qt.alpha("#2E2E2E", appWindow.opacityPanels)
        }
        GradientStop{
            position: 1.0
            color: Qt.alpha("#0C0C0C", appWindow.opacityPanels)
        }
    }
    property Gradient defaultGradInverted: Gradient{
        GradientStop{
            position: 0.0
            color: Qt.alpha("#0C0C0C", appWindow.opacityPanels)
        }
        GradientStop{
            position: 1.0
            color: Qt.alpha("#2E2E2E", appWindow.opacityPanels)
        }
    }

    function enterApp(nickname){
        entryScreen.isShowed = false
        appWindow.isAppShown = true

        chatClient.connectToServer("127.0.0.1", nickname)
        messageSendArea.focusFieldChat()
        messageSendArea.resetScroll()
    }

    onActiveChanged: {
        if (appWindow.active)
        {
            appWindow.notified = false
        }
    }

    Component.onCompleted: {
        if (settings.nickname !== ""){
            enterApp(settings.nickname)
        }

        else{
            entryScreen.isShowed = true
        }
    }

    TapHandler{
        onTapped: {
            appWindow.contentItem.forceActiveFocus()
        }
    }

    Item{
        anchors.fill: parent

        layer.enabled: photoViewer.visible || videoViewer.visible
        layer.effect: MultiEffect{
            blurEnabled: true
            blurMax: 32
            autoPaddingEnabled: false
            blur: (photoViewer.showBack || videoViewer.showBack) ? 0.7 : 0

            Behavior on blur{
                NumberAnimation{
                    duration: 350
                    easing.type: Easing.OutCubic
                }
            }
        }

        BackDropper{
            id: rectChatBottom

            anchors.top: parent.top
            anchors.topMargin: appWindow.marginEl
            anchors.bottom: parent.bottom
            anchors.bottomMargin: appWindow.marginEl
            anchors.left: rectLeft.right
            anchors.leftMargin: marginEl
            anchors.right: parent.right
            anchors.rightMargin: appWindow.marginEl

            isAppShown: appWindow.isAppShown

            onFileDropped: function(fileUrl){
                chatClient.stageFile(fileUrl)
            }
        }

        // Field with messages
        Chat{
            id: rectChat

            anchors.top: parent.top
            anchors.topMargin: appWindow.marginEl
            anchors.bottom: parent.bottom
            anchors.bottomMargin: appWindow.marginEl
            anchors.left: rectLeft.right
            anchors.leftMargin: marginEl
            anchors.right: parent.right
            anchors.rightMargin: appWindow.marginEl

            panelsColor: appWindow.panelsColor
            mainColor: appWindow.mainColor
            textColor: appWindow.textColor
            borderColor: appWindow.borderColor
            myBorderColor: appWindow.myBorderColor
            otherBorderColor: appWindow.otherBorderColor
            opacityPanels: appWindow.opacityPanels
            borderIdleOpacity: appWindow.borderIdleOpacity
            opacityMenu: appWindow.opacityMenu
            appSmallFont: appWindow.appSmallFont
            appTextFont: appWindow.appTextFont
            appTimeFont: appWindow.appTimeFont
            defaultGrad: appWindow.defaultGrad
            windowsRadius: appWindow.windowsRadius
            marginChatsField: appWindow.marginChatsField
            sendAreaHeight: rectChat.y + rectChat.height - messageSendArea.y

            isAppShown: appWindow.isAppShown
            startupDuration: appWindow.startupDuration

            onOpenImageFromChat: function(source, origin, isFailed, timestamp, badgeColor){
                const rect = origin.mapToItem(photoViewer, 0, 0, origin.width, origin.height)

                photoViewer.opened = false
                photoViewer.startRect = rect
                photoViewer.origin = origin
                photoViewer.source = source
                photoViewer.isFailed = isFailed
                photoViewer.timestamp = timestamp
                photoViewer.badgeColor = badgeColor
                photoViewer.visible = true

                photoViewer.open()
            }

            onOpenVideoFromChat: function(source, origin){
                videoViewer.open(origin, origin.parent)
            }
        }

        // List of chats
        People{
            id: rectLeft

            anchors.left: parent.left
            anchors.leftMargin: appWindow.marginEl
            anchors.top: parent.top
            anchors.topMargin: appWindow.marginEl
            anchors.bottom: parent.bottom
            anchors.bottomMargin: appWindow.marginEl

            widthPanel: 300
            panelsColor: appWindow.panelsColor
            mainColor: appWindow.mainColor
            textColor: appWindow.textColor
            borderColor: appWindow.borderColor
            opacityPanels: appWindow.opacityPanels
            appTextFont: appWindow.appTextFont
            defaultGrad: appWindow.defaultGrad
            windowsRadius: appWindow.windowsRadius
            marginChatsField: appWindow.marginChatsField
            isAppShown: appWindow.isAppShown
            startupDuration: appWindow.startupDuration

            width: widthPanel

            transform: Translate{
                x: appWindow.isAppShown ? 0 : -(rectLeft.width + appWindow.marginEl)

                Behavior on x{
                    NumberAnimation{
                        duration:  appWindow.startupDuration
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }

        // Area of sending messages with a button
        MessageSendArea{
            id: messageSendArea

            onSendRequested: function(message){
                rectChat.addMessage(settings.nickname, message, Date.now(), true)
                chatClient.sendMessage(message)
            }

            anchors.bottom: parent.bottom
            anchors.bottomMargin: 27
            anchors.left: rectLeft.right
            anchors.leftMargin: 27
            anchors.right: parent.right
            anchors.rightMargin: 27

            panelsColor: appWindow.panelsColor
            mainColor: appWindow.mainColor
            textColor: appWindow.textColor
            borderColor: appWindow.borderColor
            opacityPanels: appWindow.opacityPanels
            borderIdleOpacity: appWindow.borderIdleOpacity
            appTextFont: appWindow.appTextFont
            appSmallFont: appWindow.appSmallFont
            rightContentMargin: 54
            marginChatsField: appWindow.marginChatsField
            opacityMenu: appWindow.opacityMenu
            isAppShown: appWindow.isAppShown
            startupDuration: appWindow.startupDuration
            windowsRadius: appWindow.windowsRadius

            transform: Translate{
                y: appWindow.isAppShown ? 0 : (messageSendArea.height * 2 + appWindow.marginEl)

                Behavior on y{
                    NumberAnimation{
                        duration: appWindow.startupDuration
                        easing.type: Easing.OutCubic
                    }
                }
            }

            onToButton: function(){
                sendButton.startSend()
            }

            onSendStagedRequested: function(url){
                chatClient.sendStaged()
            }

            SendButton{
                id: sendButton

                onClicked: {
                    messageSendArea.send()
                }

                anchors.bottom:messageSendArea.bottom
                anchors.bottomMargin: (messageSendArea.minHeight - height) / 2
                anchors.right: messageSendArea.right
                anchors.rightMargin: (messageSendArea.minHeight - height) / 2

                isEmpty: !messageSendArea.canSend
                mainColor: appWindow.mainColor
                textColor: appWindow.textColor
                opacityMenu: appWindow.opacityMenu
                appSmallFont: appWindow.appSmallFont
                borderColor: appWindow.borderColor
                borderIdleOpacity: appWindow.borderIdleOpacity

                size: 52 - appWindow.marginChatsField * 2
                radiusButton: size / 2
                iconName: "globe"
                tooltipText: isEmpty ? "Nothing to send" : "Send"
            }

            ElementButtonPaperclip{
                id: paperClip

                anchors.bottom: messageSendArea.bottom
                anchors.bottomMargin: (messageSendArea.minHeight - height) / 2
                anchors.left: messageSendArea.left
                anchors.leftMargin: (messageSendArea.minHeight - height) / 2

                mainColor: appWindow.mainColor
                textColor: appWindow.textColor
                opacityMenu: appWindow.opacityMenu
                appSmallFont: appWindow.appSmallFont
                borderColor: appWindow.borderColor
                borderIdleOpacity: appWindow.borderIdleOpacity

                opened: mediaMenu.visible

                size: 52 - appWindow.marginChatsField * 2
                radiusButton: size / 2
                iconName: "paperclip"
                tooltipText: "Add file"
                toolTipVisible: !mediaMenu.visible
                iconRot: mediaMenu.visible ? -75 : 0

                onClicked: {
                    if (mediaMenu.visible){
                        mediaMenu.close()
                    }
                    else{
                        mediaMenu.open()
                    }
                }

                ChatMenuMedia{
                    id: mediaMenu

                    startY: -height - 10
                    x: -4

                    mainColor: appWindow.mainColor
                    panelsColor: appWindow.panelsColor
                    textColor: appWindow.textColor
                    borderColor: appWindow.borderColor
                    opacityPanels: appWindow.opacityPanels
                    opacityMenu: appWindow.opacityMenu
                    appTextFont: appWindow.appTextFont
                    appSmallFont: appWindow.appSmallFont
                    borderIdleOpacity: appWindow.borderIdleOpacity
                    marginChatsField: appWindow.marginChatsField

                    implicitWidth: 200

                    Action{
                        text: "Photo"
                        enabled: true
                        onTriggered: imageDialog.open()

                        property string iconName: "image"
                    }
                    Action{
                        text: "Video"
                        enabled: true
                        onTriggered: videoDialog.open()
                        property string iconName: "video"
                    }
                    Action{
                        text: "Audio"
                        enabled: true
                        // onTriggered:
                        property string iconName: "headphones"
                    }
                    Action{
                        text: "File"
                        enabled: true
                        // onTriggered:
                        property string iconName: "file"
                    }

                    FileDialog{
                        id: imageDialog
                        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp *.bmp *.gif *.jfif *.tif *.tiff *.tga)"]

                        onAccepted: {
                            chatClient.stageImage(selectedFile)
                        }
                    }

                    FileDialog{
                        id: videoDialog
                        nameFilters: ["Videos (*.mp4 *.mov *.webm *.mkv *.flv *.avi *.wmv *.asf)"]

                        onAccepted: {
                            chatClient.stageVideo(selectedFile)
                        }
                    }
                }
            }
        }

        // Info about current chat
        ChatInformation{
            id: chatInformation

            anchors.top: parent.top
            anchors.topMargin: chatTopMargin
            anchors.left: rectLeft.right
            anchors.leftMargin: chatLeftMargin
            anchors.right: parent.right
            anchors.rightMargin: chatRightMargin

            marginChatsField: appWindow.marginChatsField
            panelsColor: appWindow.panelsColor
            mainColor: appWindow.mainColor
            textColor: appWindow.textColor
            borderColor: appWindow.borderColor
            opacityPanels: appWindow.opacityPanels
            appTextFont: appWindow.appTextFont
            connectionStatus: appWindow.connectionStatus
            isAppShown: appWindow.isAppShown
            startupDuration: appWindow.startupDuration

            transform: Translate{
                y: appWindow.isAppShown ? 0 : -(chatInformation.height * 2 + appWindow.marginEl)

                Behavior on y{
                    NumberAnimation{
                        duration: appWindow.startupDuration
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }
    }

    PhotoViewer{
        id: photoViewer
    }

    VideoViewer{
        id: videoViewer
    }

    // Entry screen
    EntryScreen{
        id: entryScreen

        anchors.fill: parent
        anchors.margins: 100

        panelsColor: appWindow.panelsColor
        mainColor: appWindow.mainColor
        textColor: appWindow.textColor
        borderColor: appWindow.borderColor
        opacityPanels: appWindow.opacityPanels
        borderIdleOpacity: appWindow.borderIdleOpacity
        opacityMenu: appWindow.opacityMenu
        appSmallFont: appWindow.appSmallFont
        appFont: appWindow.appFont
        appTextFont: appWindow.appTextFont
        defaultGrad: appWindow.defaultGrad
        windowsRadius: appWindow.windowsRadius
        marginChatsField: appWindow.marginChatsField
        startupDuration: appWindow.startupDuration

        onNicknameEntered: function(nickname){
            settings.nickname = nickname
            appWindow.enterApp(nickname)
        }
    }

    // Update screen
    UpdateScreen{
        id: updateScreen

        anchors.fill: parent
        anchors.margins: 100

        panelsColor: appWindow.panelsColor
        mainColor: appWindow.mainColor
        textColor: appWindow.textColor
        borderColor: appWindow.borderColor
        opacityPanels: appWindow.opacityPanels
        borderIdleOpacity: appWindow.borderIdleOpacity
        opacityMenu: appWindow.opacityMenu
        appSmallFont: appWindow.appSmallFont
        appFont: appWindow.appFont
        appTextFont: appWindow.appTextFont
        defaultGrad: appWindow.defaultGrad
        windowsRadius: appWindow.windowsRadius
        marginChatsField: appWindow.marginChatsField
        startupDuration: appWindow.startupDuration
    }


    ChatClient{
        id: chatClient
    }

    Connections{
        target: chatClient

        function onMessageReceived(sender, text, timestamp, isHistory){
            // sender, text, timestamp, mine
            rectChat.addMessage(sender, text, timestamp, settings.nickname === sender)

            if ((!appWindow.active) && appWindow.notified === false && isHistory === false)
            {
                appWindow.alert(0)

                Notification.notify(sender, text)

                appWindow.notified = true
            }
        }

        function onStageChanged(url, size){
            messageSendArea.stagedUrl = url
            if (messageSendArea.stagedUrl !== ""){
                messageSendArea.shownType = "photo"
                messageSendArea.shownUrl = messageSendArea.stagedUrl
            }
        }

        // Image
        function onImageReceived(sender, url, timestamp, isHistory, size){
            // sender, url, timestamp, mine, width, height
            rectChat.addImage(sender, url, timestamp, settings.nickname === sender, size.width, size.height, 0)

            if ((!appWindow.active) && appWindow.notified === false && isHistory === false)
            {
                appWindow.alert(0)

                Notification.notify(sender, "image")

                appWindow.notified = true
            }
        }
        function onImageSendStarted(url, size, total){
            rectChat.addImage(settings.nickname, url, Date.now(), true, size.width, size.height, total)
        }
        function onImageProgressChanged(sent){
            rectChat.updateImageProgress(sent);
        }
        function onImageFailed(){
            rectChat.finishImageSend(false)
        }
        function onImageSent(){
            rectChat.finishImageSend(true)
        }

        function onConnected() {
            appWindow.connectionStatus = "Connected"
        }
        function onDisconnected() {
            appWindow.connectionStatus = "Disconnected"
        }
        function onRejected(code, why){
            if (code === 0)
            {
                appWindow.isAppShown = false
                updateScreen.reason = why
                updateScreen.isShowed = true
            }
        }

        // Video
        function onVideoReceived(sender, url, timestamp, isHistory, size){
            // sender, url, timestamp, mine, width, height
            rectChat.addVideo(sender, url, timestamp, settings.nickname === sender, size.width, size.height, 0)

            if ((!appWindow.active) && appWindow.notified === false && isHistory === false)
            {
                appWindow.alert(0)

                Notification.notify(sender, "video")

                appWindow.notified = true
            }
        }
        function onVideoSendStarted(url, size, total){
            rectChat.addVideo(settings.nickname, url, Date.now(), true, size.width, size.height, total)
        }
        function onVideoStaged(url, size){
            messageSendArea.shownType = "video"
            messageSendArea.stagedUrl = url
            messageSendArea.shownUrl = url
        }
    }

    Connections{
        target: Notification

        function onTrayIconClicked() {
            appWindow.show()
            appWindow.raise()
            appWindow.requestActivate()
        }
    }
}