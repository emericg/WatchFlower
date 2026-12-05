import QtQuick
import QtQuick.Controls
import QtQuick.Window

import ComponentLibrary
import AppUtils

ApplicationWindow {
    id: appWindow

    flags: Qt.Window
    color: Theme.colorBackground

    // Setup ThemeEngine
    Binding { target: Theme; property: "appTheme";               value: SettingsManager.appTheme }
    Binding { target: Theme; property: "appThemeAuto";           value: SettingsManager.appThemeAuto }
    Binding { target: Theme; property: "appThemeAutoMethod";     value: SettingsManager.appThemeAutoMethod }
    Binding { target: Theme; property: "appWidth";               value: appWindow.width }
    Binding { target: Theme; property: "appHeight";              value: appWindow.height }
    Binding { target: Theme; property: "screenOrientation";      value: Screen.primaryOrientation }
    Binding { target: Theme; property: "screenDpiLogical";       value: UtilsScreen.screenDpiLogical }
    Binding { target: Theme; property: "screenDpi";              value: UtilsScreen.screenDpi }
    Binding { target: Theme; property: "screenPar";              value: UtilsScreen.screenPar }
    Binding { target: Theme; property: "screenSize";             value: UtilsScreen.screenSize }

    // Desktop stuff ///////////////////////////////////////////////////////////

    minimumWidth: Theme.isHdpi ? 400 : 480
    minimumHeight: Theme.isHdpi ? 480 : 560

    width: {
        if (SettingsManager.initialSize.width > 0)
            return SettingsManager.initialSize.width
        else
            return Theme.isHdpi ? 800 : 1280
    }
    height: {
        if (SettingsManager.initialSize.height > 0)
            return SettingsManager.initialSize.height
        else
            return Theme.isHdpi ? 560 : 720
    }
    x: SettingsManager.initialPosition.width
    y: SettingsManager.initialPosition.height
    visibility: SettingsManager.initialVisibility
    visible: true

    WindowGeometrySaver {
        windowInstance: appWindow
        Component.onCompleted: {
            // Make sure we handle window visibility correctly
            if (startMinimized) {
                visible = false
                if (SettingsManager.systray) {
                    visibility = Window.Hidden
                } else {
                    visibility = Window.Minimized
                }
            }
        }
    }

    // Mobile stuff ////////////////////////////////////////////////////////////

    Item { // compatibility
        id: mobileMenu
        signal deviceDataButtonClicked()
        signal deviceHistoryButtonClicked()
        signal devicePlantButtonClicked()
        signal deviceSettingsButtonClicked()
        function setActiveDeviceData() {}
    }

    // Events handling /////////////////////////////////////////////////////////

    Connections {
        target: appHeader
        function onBackButtonClicked() {
            if (appContent.state === "ScreenTutorial") {
                appContent.state = screenTutorial.entryPoint
            } else if (appContent.state === "PlantBrowser") {
                appContent.state = screenPlantBrowser.entryPoint
            } else if (appContent.state !== "DeviceList") {
                screenDeviceList.loadScreen()
            }
        }

        function onDeviceLedButtonClicked() {
            if (selectedDevice) {
                selectedDevice.actionLedBlink()
            }
        }
        function onDeviceWateringButtonClicked() {
            if (selectedDevice) {
                selectedDevice.actionWatering()
            }
        }
        function onDeviceWateringSettingsButtonClicked() {
            if (selectedDevice) {
                popupParrotWatering.open()
            }
        }
        function onDeviceCalibrateButtonClicked() {
            if (selectedDevice) {
                popupCalibration.open()
            }
        }
        function onDeviceRebootButtonClicked() {
            if (selectedDevice) {
                selectedDevice.actionReboot()
            }
        }

        function onDeviceClearButtonClicked() {
            if (selectedDevice) {
                popupDeleteData.open()
            }
        }
        function onDeviceRefreshHistoryButtonClicked() {
            if (selectedDevice) {
                selectedDevice.refreshStartHistory()
            }
        }

        function onDeviceRefreshRealtimeButtonClicked() {
            if (selectedDevice) {
                selectedDevice.refreshStartRealtime()
            }
        }
        function onDeviceRefreshButtonClicked() {
            if (selectedDevice) {
                DeviceManager.updateDevice(selectedDevice.deviceAddress)
            }
        }
        function onRefreshButtonClicked() {
            if (!DeviceManager.scanning) {
                if (DeviceManager.updating) {
                    DeviceManager.refreshDevices_stop()
                } else {
                    DeviceManager.refreshDevices_start()
                }
            }
        }
        function onSyncButtonClicked() {
            if (!DeviceManager.scanning) {
                if (DeviceManager.syncing) {
                    DeviceManager.syncDevices_stop()
                } else {
                    DeviceManager.syncDevices_start()
                }
            }
        }
        function onScanButtonClicked() {
            if (DeviceManager.scanning) {
                DeviceManager.scanDevices_stop()
            } else {
                DeviceManager.scanDevices_start()
            }
        }

        function onPlantsButtonClicked() { screenDeviceList.loadScreen() }
        function onSettingsButtonClicked() { screenSettings.loadScreen() }
        function onAboutButtonClicked() { screenAbout.loadScreen() }
    }

    Connections {
        target: SystrayManager
        function onSensorsClicked() { screenDeviceList.loadScreen() }
        function onSettingsClicked() { screenSettings.loadScreen() }
    }

    Connections {
        target: MenubarManager
        function onSettingsClicked() { screenSettings.loadScreen() }
        function onAboutClicked() { screenAbout.loadScreen() }
        function onTutorialClicked() { screenTutorial.loadScreenFrom(appContent.state) }
        function onExportClicked() {
            if (DeviceManager.hasDevices && DeviceManager.exportDataSave()) {
                UtilsApp.openWith(DeviceManager.exportDataFolder())
            }
        }
        function onViewClicked(screen) {
            if (screen === 0) screenDeviceList.loadScreen()
            else if (screen === 1 && appContent.state !== "PlantBrowser") screenPlantBrowser.loadScreenFrom(appContent.state)
            else if (screen === 2) screenDeviceBrowser.loadScreen()
        }
    }

    Connections {
        target: Qt.application
        function onStateChanged() {
            switch (Qt.application.state) {
                case Qt.ApplicationInactive:
                    //console.log("Qt.ApplicationInactive")
                    break

                case Qt.ApplicationActive:
                    //console.log("Qt.ApplicationActive")

                    // Update sun position
                    if (sunAndMoon && SettingsManager.sunandmoon) {
                        sunAndMoon.update()
                    }

                    // Check if we need an 'automatic' theme change
                    Theme.loadTheme(SettingsManager.appTheme)

                    if (appContent.state === "DeviceBrowser") {
                        // Restart the device browser
                        DeviceManager.scanNearby_start()
                    } else {
                        // Listen for nearby devices
                        DeviceManager.refreshDevices_listen()
                    }

                    break
            }
        }
    }

    onVisibilityChanged: (visibility) => {
        //console.log("onVisibilityChanged(" + visibility + ")")

        if (visibility === Window.Hidden) {
            if (SettingsManager.systray && Qt.platform.os === "osx") {
                utilsDock.toggleDockIconVisibility(false)
            }
        }
        if (visibility === Window.AutomaticVisibility ||
            visibility === Window.Minimized || visibility === Window.Maximized ||
            visibility === Window.Windowed || visibility === Window.FullScreen) {
            if (SettingsManager.systray && Qt.platform.os === "osx") {
                utilsDock.toggleDockIconVisibility(true)
            }
         }

        if (visibility === Window.Hidden) {
            DeviceManager.disconnectDevices()
        }
    }

    Component.onCompleted: {
        //
    }

    // User generated events handling //////////////////////////////////////////

    function backAction() {
        if (appContent.state === "ScreenTutorial" && screenTutorial.entryPoint === "DeviceList") {
            return // do nothing
        }

        if (appContent.state === "DeviceList") {
            screenDeviceList.backAction()
        } else if (appContent.state === "DevicePlantSensor") {
            screenDevicePlantSensor.backAction()
        } else if (appContent.state === "DeviceThermometer") {
            screenDeviceThermometer.backAction()
        } else if (appContent.state === "DeviceEnvironmental") {
            screenDeviceEnvironmental.backAction()
        } else if (appContent.state === "DeviceBrowser") {
            screenDeviceBrowser.backAction()
        } else if (appContent.state === "PlantBrowser") {
            screenPlantBrowser.backAction()
        } else if (appContent.state === "ScreenTutorial") {
            appContent.state = screenTutorial.entryPoint
        } else { // default
            if (appContent.previousStates.length) {
                appContent.previousStates.pop()
                appContent.state = appContent.previousStates[appContent.previousStates.length-1]
            } else {
                screenDeviceList.loadScreen()
            }
        }
    }
    function forwardAction() {
        if (appContent.state === "DeviceList") {
            appContent.previousStates.pop()

            if (appContent.previousStates[appContent.previousStates.length-1] === "DevicePlantSensor")
                appContent.state = "DevicePlantSensor"
            else if (appContent.previousStates[appContent.previousStates.length-1] === "DeviceThermometer")
                appContent.state = "DeviceThermometer"
            else if (appContent.previousStates[appContent.previousStates.length-1] === "DeviceEnvironmental")
                appContent.state = "DeviceEnvironmental"
            else if (appContent.previousStates[appContent.previousStates.length-1] === "DeviceBrowser")
                appContent.state = "DeviceBrowser"
            else if (appContent.previousStates[appContent.previousStates.length-1] === "PlantBrowser")
                appContent.state = "PlantBrowser"
        } else if (appContent.state === "PlantBrowser") {
            screenPlantBrowser.forwardAction()
        }
    }

    MouseArea {
        anchors.fill: parent
        z: 99

        acceptedButtons: (Qt.BackButton | Qt.ForwardButton)
        onClicked: (mouse) => {
            if (mouse.button === Qt.BackButton) {
                appWindow.backAction()
            } else if (mouse.button === Qt.ForwardButton) {
                appWindow.forwardAction()
            }
        }
    }

    Shortcut {
        sequences: [StandardKey.Back, StandardKey.Backspace]
        onActivated: appWindow.backAction()
    }
    Shortcut {
        sequences: [StandardKey.Forward]
        onActivated: appWindow.forwardAction()
    }
    Shortcut {
        sequences: [StandardKey.Refresh]
        onActivated: DeviceManager.refreshDevices_check()
    }
    Shortcut {
        sequence: "Ctrl+F5"
        onActivated: DeviceManager.refreshDevices_start()
    }
    Shortcut {
        sequences: [StandardKey.Preferences]
        onActivated: screenSettings.loadScreen()
    }
    Shortcut {
        sequences: [StandardKey.Close]
        onActivated: appWindow.close()
    }
    Shortcut {
        sequences: [StandardKey.Quit]
        onActivated: UtilsApp.appExit()
    }

    // QML /////////////////////////////////////////////////////////////////////

    property var selectedDevice: null

    PopupCalibration {
        id: popupCalibration
    }
    PopupDeleteData {
        id: popupDeleteData
    }
    PopupParrotWatering {
        id: popupParrotWatering
        device: selectedDevice
    }
    PopupRestoreBackup {
        id: popupRestoreBackup
    }

    DesktopHeader {
        id: appHeader
    }

    Item {
        id: appContent

        anchors.top: appHeader.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        ScreenTutorial {
            anchors.fill: parent
            id: screenTutorial
        }

        DeviceList {
            anchors.fill: parent
            id: screenDeviceList
        }
        DevicePlantSensor {
            anchors.fill: parent
            id: screenDevicePlantSensor
        }
        DeviceThermometer {
            anchors.fill: parent
            id: screenDeviceThermometer
        }
        DeviceEnvironmental {
            anchors.fill: parent
            id: screenDeviceEnvironmental
        }
        ScreenSettings {
            anchors.fill: parent
            id: screenSettings
        }
        ScreenSettingsAdvanced {
            anchors.fill: parent
            id: screenSettingsAdvanced
        }
        ScreenAbout {
            anchors.fill: parent
            id: screenAbout
        }

        PlantBrowser {
            anchors.fill: parent
            id: screenPlantBrowser
        }
        DeviceBrowser {
            anchors.fill: parent
            id: screenDeviceBrowser
        }

        // Start on the device list or tutorial?
        Component.onCompleted: {
            if (DeviceManager.areDevicesAvailable()) {
                screenDeviceList.loadScreen()
            } else {
                screenTutorial.loadScreen()
            }
        }

        // Initial state
        state: "DeviceList"

        property var previousStates: []

        onStateChanged: {
            screenDeviceList.exitSelectionMode()
            appHeader.setActiveMenu()

            // Reflect the active screen as a checkmark in the macOS View menu
            if (state === "DeviceList" || state === "DevicePlantSensor" ||
                state === "DeviceThermometer" || state === "DeviceEnvironmental") MenubarManager.setCurrentView(0)
            else if (state === "PlantBrowser") MenubarManager.setCurrentView(1)
            else if (state === "DeviceBrowser") MenubarManager.setCurrentView(2)
            else MenubarManager.setCurrentView(-1)

            if (state === "ScreenTutorial") return
            if (previousStates[previousStates.length-1] !== state) previousStates.push(state)
            if (previousStates.length > 4) previousStates.splice(0, 1)
            //console.log("states > " + appContent.previousStates)
        }

        states: [
            State {
                name: "ScreenTutorial"
                PropertyChanges { target: screenTutorial; visible: true; enabled: true; focus: true; }
                PropertyChanges { target: screenDeviceList; visible: false; enabled: false; }
                PropertyChanges { target: screenDevicePlantSensor; visible: false; enabled: false }
                PropertyChanges { target: screenDeviceThermometer; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceEnvironmental; visible: false; enabled: false; }
                PropertyChanges { target: screenSettings; visible: false; enabled: false; }
                PropertyChanges { target: screenSettingsAdvanced; visible: false; enabled: false; }
                PropertyChanges { target: screenAbout; visible: false; enabled: false; }
                PropertyChanges { target: screenPlantBrowser; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceBrowser; visible: false; enabled: false; }
            },
            State {
                name: "DeviceList"
                PropertyChanges { target: screenTutorial; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceList; visible: true; enabled: true; focus: true; }
                PropertyChanges { target: screenDevicePlantSensor; visible: false; enabled: false }
                PropertyChanges { target: screenDeviceThermometer; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceEnvironmental; visible: false; enabled: false; }
                PropertyChanges { target: screenSettings; visible: false; enabled: false; }
                PropertyChanges { target: screenSettingsAdvanced; visible: false; enabled: false; }
                PropertyChanges { target: screenAbout; visible: false; enabled: false; }
                PropertyChanges { target: screenPlantBrowser; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceBrowser; visible: false; enabled: false; }
            },
            State {
                name: "DevicePlantSensor"
                PropertyChanges { target: screenTutorial; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceList; visible: false; enabled: false; }
                PropertyChanges { target: screenDevicePlantSensor; visible: true; enabled: true; focus: true; }
                PropertyChanges { target: screenDeviceThermometer; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceEnvironmental; visible: false; enabled: false; }
                PropertyChanges { target: screenSettings; visible: false; enabled: false; }
                PropertyChanges { target: screenSettingsAdvanced; visible: false; enabled: false; }
                PropertyChanges { target: screenAbout; visible: false; enabled: false; }
                PropertyChanges { target: screenPlantBrowser; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceBrowser; visible: false; enabled: false; }
            },
            State {
                name: "DeviceThermometer"
                PropertyChanges { target: screenTutorial; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceList; visible: false; enabled: false; }
                PropertyChanges { target: screenDevicePlantSensor; visible: false; enabled: false }
                PropertyChanges { target: screenDeviceThermometer; visible: true; enabled: true; focus: true; }
                PropertyChanges { target: screenDeviceEnvironmental; visible: false; enabled: false; }
                PropertyChanges { target: screenSettings; visible: false; enabled: false; }
                PropertyChanges { target: screenSettingsAdvanced; visible: false; enabled: false; }
                PropertyChanges { target: screenAbout; visible: false; enabled: false; }
                PropertyChanges { target: screenPlantBrowser; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceBrowser; visible: false; enabled: false; }
            },
            State {
                name: "DeviceEnvironmental"
                PropertyChanges { target: screenTutorial; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceList; visible: false; enabled: false; }
                PropertyChanges { target: screenDevicePlantSensor; visible: false; enabled: false }
                PropertyChanges { target: screenDeviceThermometer; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceEnvironmental; visible: true; enabled: true; focus: true; }
                PropertyChanges { target: screenSettings; visible: false; enabled: false; }
                PropertyChanges { target: screenSettingsAdvanced; visible: false; enabled: false; }
                PropertyChanges { target: screenAbout; visible: false; enabled: false; }
                PropertyChanges { target: screenPlantBrowser; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceBrowser; visible: false; enabled: false; }
            },
            State {
                name: "ScreenSettings"
                PropertyChanges { target: screenTutorial; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceList; visible: false; enabled: false; }
                PropertyChanges { target: screenDevicePlantSensor; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceThermometer; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceEnvironmental; visible: false; enabled: false; }
                PropertyChanges { target: screenSettings; visible: true; enabled: true; focus: true; }
                PropertyChanges { target: screenSettingsAdvanced; visible: false; enabled: false; }
                PropertyChanges { target: screenAbout; visible: false; enabled: false; }
                PropertyChanges { target: screenPlantBrowser; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceBrowser; visible: false; enabled: false; }
            },
            State {
                name: "ScreenSettingsAdvanced"
                PropertyChanges { target: screenTutorial; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceList; visible: false; enabled: false; }
                PropertyChanges { target: screenDevicePlantSensor; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceThermometer; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceEnvironmental; visible: false; enabled: false; }
                PropertyChanges { target: screenSettings; visible: false; enabled: false; }
                PropertyChanges { target: screenSettingsAdvanced; visible: true; enabled: true; focus: true; }
                PropertyChanges { target: screenAbout; visible: false; enabled: false; }
                PropertyChanges { target: screenPlantBrowser; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceBrowser; visible: false; enabled: false; }
            },
            State {
                name: "ScreenAbout"
                PropertyChanges { target: screenTutorial; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceList; visible: false; enabled: false; }
                PropertyChanges { target: screenDevicePlantSensor; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceThermometer; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceEnvironmental; visible: false; enabled: false; }
                PropertyChanges { target: screenSettings; visible: false; enabled: false; }
                PropertyChanges { target: screenSettingsAdvanced; visible: false; enabled: false; }
                PropertyChanges { target: screenAbout; visible: true; enabled: true; focus: true; }
                PropertyChanges { target: screenPlantBrowser; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceBrowser; visible: false; enabled: false; }
            },
            State {
                name: "PlantBrowser"
                PropertyChanges { target: screenTutorial; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceList; visible: false; enabled: false; }
                PropertyChanges { target: screenDevicePlantSensor; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceThermometer; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceEnvironmental; visible: false; enabled: false; }
                PropertyChanges { target: screenSettings; visible: false; enabled: false; }
                PropertyChanges { target: screenSettingsAdvanced; visible: false; enabled: false; }
                PropertyChanges { target: screenAbout; visible: false; enabled: false; }
                PropertyChanges { target: screenPlantBrowser; visible: true; enabled: true; focus: true; }
                PropertyChanges { target: screenDeviceBrowser; visible: false; enabled: false; }
            },
            State {
                name: "DeviceBrowser"
                PropertyChanges { target: screenTutorial; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceList; visible: false; enabled: false; }
                PropertyChanges { target: screenDevicePlantSensor; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceThermometer; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceEnvironmental; visible: false; enabled: false; }
                PropertyChanges { target: screenSettings; visible: false; enabled: false; }
                PropertyChanges { target: screenSettingsAdvanced; visible: false; enabled: false; }
                PropertyChanges { target: screenAbout; visible: false; enabled: false; }
                PropertyChanges { target: screenPlantBrowser; visible: false; enabled: false; }
                PropertyChanges { target: screenDeviceBrowser; visible: true; enabled: true; focus: true; }
            }
        ]
    }

    // Exit ////////////////////////////////////////////////////////////////////

    BannerButton {
        anchors.right: parent.right
        anchors.rightMargin: Theme.componentMarginXL
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.componentMarginXL

        visible: disconnectTimer.running
        opacity: disconnectTimer.running ? 1 : 0

        animation: "fade"
        animationRunning: visible

        text: qsTr("Disconnecting devices... Please Wait...")
        textButton: qsTr("Exit now")

        source: "qrc:/IconLibrary/material-icons/duotone/bluetooth_connected.svg"

        onClicked: {
            UtilsApp.appExit()
        }
    }

    Timer {
        id: disconnectTimer
        running: false
        repeat: true
        interval: 100
        onTriggered: {
            if (!DeviceManager.areDevicesConnected()) {
                appWindow.close()
            }
        }
    }
    onClosing: (close) => {
        //console.log("onClosing(" + close + ")")

        // macOS minimize to dock
        if (SettingsManager.systray || Qt.platform.os === "osx") {
            appWindow.hide()

            close.accepted = false
            return
        }

        // If BLE devices are still connected, disconnect them first
        if (DeviceManager.areDevicesConnected()) {
            DeviceManager.disconnectDevices()
            disconnectTimer.start()

            close.accepted = false
            return
        }
    }

    ////////////////////////////////////////////////////////////////////////////
}
