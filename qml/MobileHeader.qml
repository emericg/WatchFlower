import QtQuick
import QtQuick.Layouts

import ComponentLibrary
import AppUtils

Rectangle {
    id: appHeader

    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right

    height: (statusbarHeight + contentHeight)

    color: Theme.colorHeader
    clip: true
    z: 10

    ////////////////////////////////////////////////////////////////////////////

    property string headerTitle: UtilsApp.appName()
    property string headerSubTitle: ""

    property int headerHeight: 56 // vertical
    property int headerPosition: 56 // horizontal

    property bool headerCompact: headerUnicolor
    property bool headerUnicolor: (Theme.colorHeader === Theme.colorStatusbar)

    readonly property bool hideInLandscape: (Theme.isPhone && Theme.screenOrientation !== Qt.PortraitOrientation)

    readonly property int contentHeight: hideInLandscape ? 0 : (headerHeight - (headerCompact ? 12 : 0))
    readonly property int statusbarHeight: Math.max(Theme.screenPaddingStatusbar, Theme.screenPaddingTop)

    ////////////////////////////////////////////////////////////////////////////

    property string leftMenuMode: "drawer" // drawer / back / close
    signal leftMenuClicked()

    property string rightMenuMode: "off" // on / off
    signal rightMenuClicked()

    function rightMenuIsOpen() { return actionMenu.visible; }
    function rightMenuClose() { actionMenu.close(); }

    ////////////////////////////////////////////////////////////////////////////

    signal deviceRebootButtonClicked()
    signal deviceCalibrateButtonClicked()
    signal deviceWateringButtonClicked()
    signal deviceWateringSettingsButtonClicked()
    signal deviceLedButtonClicked()
    signal deviceRefreshButtonClicked()
    signal deviceRefreshRealtimeButtonClicked()
    signal deviceRefreshHistoryButtonClicked()
    signal deviceClearButtonClicked()
    signal deviceDataButtonClicked() // desktop header compatibility
    signal deviceHistoryButtonClicked() // desktop header compatibility
    signal devicePlantButtonClicked() // desktop header compatibility
    signal deviceSettingsButtonClicked() // desktop header compatibility

    function setActiveDeviceData() { } // desktop header compatibility
    function setActiveDeviceHistory() { } // desktop header compatibility
    function setActiveDevicePlant() { } // desktop header compatibility
    function setActiveDeviceSettings() { } // desktop header compatibility

    ////////////////////////////////////////////////////////////////////////////

    // prevent clicks below this area
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; }

    // Action menu
    ActionMenuFixed { id: actionMenu }

    ////////////////////////////////////////////////////////////////////////////

    Rectangle { // OS statusbar area
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right

        height: appHeader.statusbarHeight
        color: Theme.colorStatusbar
        visible: !appHeader.headerCompact
    }

    Item {
        anchors.left: parent.left
        anchors.leftMargin: Theme.screenPaddingLeft
        anchors.right: parent.right
        anchors.rightMargin: Theme.screenPaddingRight
        anchors.bottom: parent.bottom
        anchors.bottomMargin: appHeader.headerCompact ? -4 : 0

        height: appHeader.headerHeight
        visible: !appHeader.hideInLandscape

        ////////////

        Row { // left area
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.bottom: parent.bottom

            spacing: 4

            ////

            MouseArea { // left button
                width: appHeader.headerHeight
                height: appHeader.headerHeight

                visible: true
                onClicked: appHeader.leftMenuClicked()

                RippleThemed {
                    anchors.centerIn: parent
                    width: rippleSize
                    height: rippleSize
                    clipRadius: (rippleSize / 2)

                    property int rippleSize: appHeader.headerHeight + 8

                    pressed: parent.pressed
                    color: Qt.alpha(Theme.colorHeaderHighlight, 0.33)
                }

                IconSvg {
                    anchors.centerIn: parent
                    width: (appHeader.headerHeight / 2)
                    height: (appHeader.headerHeight / 2)

                    source: {
                        if (appHeader.leftMenuMode === "drawer") return "qrc:/IconLibrary/material-symbols/menu.svg"
                        if (appHeader.leftMenuMode === "close") return "qrc:/IconLibrary/material-symbols/close.svg"
                        return "qrc:/IconLibrary/material-symbols/arrow_back.svg"
                    }
                    color: Theme.colorHeaderContent
                }
            }

            ////
        }

        RowLayout {
            anchors.left: parent.left
            anchors.leftMargin: appHeader.headerPosition
            anchors.right: rightArea.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter

            Text { // header title
                Layout.alignment: Qt.AlignVCenter

                text: appHeader.headerTitle
                textFormat: Text.PlainText
                font.bold: false
                font.pixelSize: Theme.fontSizeHeader
                color: Theme.colorHeaderContent
                elide: Text.ElideRight
            }

            Text { // separator
                Layout.alignment: Qt.AlignVCenter

                visible: appHeader.headerSubTitle

                text: "/"
                textFormat: Text.PlainText
                font.pixelSize: Theme.fontSizeHeader - 2
                color: Theme.colorHeaderContent
                opacity: 0.66
            }

            Text { // header subtitle
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter

                visible: appHeader.headerSubTitle

                text: appHeader.headerSubTitle
                textFormat: Text.PlainText
                font.pixelSize: Theme.fontSizeHeader - 2
                color: Theme.colorHeaderContent
                opacity: 0.88
                elide: Text.ElideRight
            }
        }

        ////////////

        Row { // right area
            id: rightArea
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.bottom: parent.bottom

            spacing: 4

            ////

            Item { // right indicator
                anchors.verticalCenter: parent.verticalCenter
                width: appHeader.headerHeight
                height: appHeader.headerHeight

                visible: (appContent.state !== "ScreenTutorial" &&
                          appContent.state !== "DevicePlantSensor" &&
                          appContent.state !== "DeviceThermometer" &&
                          appContent.state !== "DeviceEnvironmental")

                IconSvg {
                    id: workingIndicator
                    anchors.centerIn: parent
                    width: 24; height: 24;

                    source: {
                        if (DeviceManager.scanning)
                            return "qrc:/IconLibrary/material-symbols/search.svg"
                        else if (DeviceManager.syncing)
                            return "qrc:/assets/gfx/icons/duotone-date_all-24px.svg"
                        else if (DeviceManager.listening)
                            return "qrc:/IconLibrary/material-symbols/autorenew.svg"
                        else
                            return "qrc:/IconLibrary/material-symbols/autorenew.svg"
                    }
                    color: Theme.colorHeaderContent
                    opacity: 0
                    Behavior on opacity { OpacityAnimator { duration: 333 } }

                    NumberAnimation on rotation { // refreshAnimation (rotate)
                        from: 0
                        to: 360
                        duration: 2000
                        loops: Animation.Infinite
                        easing.type: Easing.Linear
                        running: (DeviceManager.updating && !DeviceManager.scanning && !DeviceManager.syncing)
                        alwaysRunToEnd: true
                        onStarted: workingIndicator.opacity = 1
                        onStopped: workingIndicator.opacity = 0
                    }
                    SequentialAnimation on opacity { // scanAnimation (fade)
                        loops: Animation.Infinite
                        running: (DeviceManager.scanning || DeviceManager.listening || DeviceManager.syncing)
                        onStopped: workingIndicator.opacity = 0
                        PropertyAnimation { to: 1; duration: 750; }
                        PropertyAnimation { to: 0.33; duration: 750; }
                    }
                }
            }

            ////

            MouseArea { // filter button
                width: appHeader.headerHeight
                height: appHeader.headerHeight

                visible: (appContent.state === "DeviceList")

                onClicked: screenDeviceList.filterView = !screenDeviceList.filterView

                RippleThemed {
                    anchors.centerIn: parent
                    width: rippleSize
                    height: rippleSize
                    clipRadius: (rippleSize / 2)

                    property int rippleSize: appHeader.headerHeight + 8

                    pressed: parent.pressed
                    color: Qt.alpha(Theme.colorHeaderHighlight, 0.33)
                }

                IconSvg {
                    anchors.centerIn: parent
                    width: (appHeader.headerHeight / 2)
                    height: (appHeader.headerHeight / 2)

                    source: "qrc:/IconLibrary/material-symbols/search.svg"
                    color: Theme.colorHeaderContent
                }
            }

            ////

            MouseArea { // right button
                width: appHeader.headerHeight
                height: appHeader.headerHeight

                visible: (DeviceManager.bluetooth &&
                          ((appContent.state === "DevicePlantSensor" && selectedDevice.hasBluetoothConnection) ||
                           appContent.state === "DeviceThermometer" ||
                           appContent.state === "DeviceEnvironmental"))

                onClicked: {
                    appHeader.rightMenuClicked()
                    actionMenu.open()
                }

                RippleThemed {
                    anchors.centerIn: parent
                    width: rippleSize
                    height: rippleSize
                    clipRadius: (rippleSize / 2)

                    property int rippleSize: appHeader.headerHeight + 8

                    pressed: parent.pressed
                    color: Qt.alpha(Theme.colorHeaderHighlight, 0.33)
                }

                IconSvg {
                    anchors.centerIn: parent
                    width: (appHeader.headerHeight / 2)
                    height: (appHeader.headerHeight / 2)

                    source: "qrc:/IconLibrary/material-symbols/more_vert.svg"
                    color: Theme.colorHeaderContent
                }
            }

            ////
        }

        ////////////
    }

    ////////////////////////////////////////////////////////////////////////////
}
