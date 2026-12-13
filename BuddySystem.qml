import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic

Item {
    id: root
    property bool historyExpanded: false

    function readyQueueSummary() {
        var ids = []
        for (var i = 0; i < simulator.readyQueue.length; ++i)
            ids.push("P" + simulator.readyQueue[i].id)
        return ids.length > 0 ? ids.join("  →  ") : "Vacía"
    }
    function historyQueueSummary(queue) {
        var ids = []
        for (var i = 0; i < queue.length; ++i)
            ids.push("P" + queue[i].id)
        return ids.length > 0 ? ids.join(" → ") : "Vacía"
    }
    function historyProcessesSummary(processes) {
        var details = []
        for (var i = 0; i < processes.length; ++i) {
            var p = processes[i]
            details.push("P" + p.id + " · " + p.size + " KB · Q inicial " + p.initialQuantum
                         + " · restante " + p.remaining)
        }
        return details.length > 0 ? details.join("   |   ") : "Aún no ha llegado ningún proceso"
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 22
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
                spacing: 3
                Label {
                    text: "Buddy System + Round Robin"
                    font.pixelSize: 23
                    font.bold: true
                }
                Label {
                    text: "Memoria particionada y ejecución circular de procesos"
                    color: "#71819a"
                    font.pixelSize: 13
                }
            }
            Item { Layout.fillWidth: true }
            Label {
                text: simulator.paused ? "● En pausa"
                      : (simulator.running
                         ? (simulator.generating ? "● Generando procesos" : "● Terminando cola")
                         : "● Simulación detenida")
                color: simulator.paused ? "#d28a20" : (simulator.running ? "#198754" : "#71819a")
                font.pixelSize: 13
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Repeater {
                model: [
                    { title: "Memoria total", value: simulator.memoryTotalKb + " KB" },
                    { title: "Memoria libre", value: simulator.memoryFreeKb + " KB" }
                ]
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 62
                    radius: 12
                    color: "#f5f8fd"
                    border.color: "#e3eaf3"
                    Column {
                        anchors.centerIn: parent
                        spacing: 3
                        Label {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.title
                            color: "#71819a"
                            font.pixelSize: 11
                        }
                        Label {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.value
                            font.pixelSize: 16
                            font.bold: true
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 14

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 350
                radius: 14
                color: "white"
                border.color: "#e2eaf3"
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            text: "Memoria · Buddy System"
                            font.pixelSize: 16
                            font.bold: true
                        }
                        Item { Layout.fillWidth: true }
                        Label {
                            text: "Cada segmento es un bloque"
                            color: "#71819a"
                            font.pixelSize: 11
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: [
                                { title: "Proceso nuevo", value: simulator.processes.length > 0 ? "P" + simulator.processes[simulator.processes.length - 1].id : "Esperando" },
                                { title: "Memoria solicitada", value: simulator.processes.length > 0 ? simulator.processes[simulator.processes.length - 1].size + " KB" : "— KB" },
                                { title: "Quantum inicial (Q)", value: simulator.processes.length > 0 ? simulator.processes[simulator.processes.length - 1].initialQuantum + " ciclos" : "— ciclos" },
                                { title: "Estado de entrada", value: simulator.processes.length > 0 ? simulator.processes[simulator.processes.length - 1].status : "Sin procesos" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.preferredHeight: 58
                                radius: 9
                                color: "#f5f8fd"
                                border.color: "#e3eaf3"
                                Column {
                                    anchors.centerIn: parent
                                    width: parent.width - 12
                                    spacing: 3
                                    Label {
                                        width: parent.width
                                        text: modelData.title
                                        color: "#71819a"
                                        font.pixelSize: 10
                                        horizontalAlignment: Text.AlignHCenter
                                        elide: Text.ElideRight
                                    }
                                    Label {
                                        width: parent.width
                                        text: modelData.value
                                        color: "#26364c"
                                        font.pixelSize: 12
                                        font.bold: true
                                        horizontalAlignment: Text.AlignHCenter
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: "0 KB"; color: "#71819a"; font.pixelSize: 10 }
                        Item { Layout.fillWidth: true }
                        Label { text: simulator.memoryTotalKb + " KB"; color: "#71819a"; font.pixelSize: 10 }
                    }
                    Item {
                        id: memoryTrack
                        Layout.fillWidth: true
                        Layout.preferredHeight: 150
                        clip: true
                        Repeater {
                            model: simulator.memoryBlocks
                            delegate: Rectangle {
                                required property var modelData
                                x: simulator.memoryTotalKb > 0
                                   ? memoryTrack.width * modelData.address / simulator.memoryTotalKb : 0
                                width: simulator.memoryTotalKb > 0
                                       ? Math.max(1, memoryTrack.width * modelData.size / simulator.memoryTotalKb) : 0
                                height: memoryTrack.height
                                color: modelData.phase === "selected" || modelData.phase === "splitting"
                                       ? "#ffe3a3"
                                       : (modelData.phase === "target" ? "#ccebd9"
                                          : (modelData.occupied ? "#78a2dc"
                                             : (modelData.phase === "buddy" ? "#e8eef6" : "#f2f5f9")))
                                border.color: modelData.phase === "selected" || modelData.phase === "splitting"
                                              ? "#d99b29"
                                              : (modelData.phase === "target" ? "#58a77b"
                                                 : (modelData.occupied ? "#467bbd" : "#aebaca"))
                                border.width: 1.5
                                Behavior on x {
                                    NumberAnimation { duration: 450; easing.type: Easing.InOutCubic }
                                }
                                Behavior on width {
                                    NumberAnimation { duration: 450; easing.type: Easing.InOutCubic }
                                }
                                Behavior on color { ColorAnimation { duration: 300 } }
                                Text {
                                    anchors.centerIn: parent
                                    width: parent.width - 6
                                    visible: parent.width >= 62
                                    text: modelData.label
                                    color: modelData.occupied ? "white"
                                           : (modelData.phase === "selected" || modelData.phase === "splitting"
                                              ? "#754b08" : "#26364c")
                                    font.pixelSize: parent.width > 120 ? 14 : 10
                                    font.bold: modelData.occupied || modelData.phase === "target"
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    wrapMode: Text.WordWrap
                                }
                                ToolTip.visible: hoverHandler.hovered
                                ToolTip.text: modelData.occupied
                                    ? "P" + modelData.processId + " · pidió " + modelData.requested
                                      + " KB · bloque " + modelData.size + " KB · restan "
                                      + modelData.remaining + " ciclos"
                                    : modelData.label
                                HoverHandler { id: hoverHandler }
                            }
                        }
                        Rectangle {
                            anchors.fill: parent
                            color: "transparent"
                            border.color: "#8796aa"
                            border.width: 1
                            radius: 8
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        text: simulator.currentEvent
                        color: "#42546b"
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }
                    Item { Layout.fillHeight: true }
                    RowLayout {
                        spacing: 8
                        Rectangle { width: 11; height: 11; radius: 3; color: "#78a2dc" }
                        Label { text: "Ocupado"; color: "#71819a"; font.pixelSize: 11 }
                        Rectangle { width: 11; height: 11; radius: 3; color: "#f2f5f9"; border.color: "#aebaca" }
                        Label { text: "Libre"; color: "#71819a"; font.pixelSize: 11 }
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: 280
                Layout.minimumWidth: 245
                Layout.fillHeight: true
                radius: 14
                color: "white"
                border.color: "#e2eaf3"
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 10

                    Label { text: "Round Robin"; font.pixelSize: 16; font.bold: true }
                    Label {
                        text: simulator.currentProcessId > 0
                              ? "Último atendido: P" + simulator.currentProcessId : "Proceso atendido: —"
                        color: "#2869ce"
                        font.pixelSize: 14
                        font.bold: true
                    }
                    Label {
                        text: "Quantum de sistema: " + simulator.currentQuantumUsed + " / " + simulator.systemQuantum
                        color: "#71819a"
                        font.pixelSize: 12
                    }
                    Rectangle { Layout.fillWidth: true; height: 1; color: "#e6ecf3" }
                    Label {
                        text: "Cola RR: " + root.readyQueueSummary()
                        color: "#42546b"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                    Label { text: "Lista de procesos"; color: "#71819a"; font.pixelSize: 12 }

                    ListView {
                        id: processView
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 5
                        model: simulator.processes
                        delegate: Rectangle {
                            required property var modelData
                            width: processView.width
                            height: 48
                            radius: 8
                            color: "#f5f8fd"
                            border.color: "#e4ebf4"
                            Column {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: 11
                                spacing: 2
                                Label {
                                    text: "P" + modelData.id + " · " + modelData.size + " KB · Q " + modelData.initialQuantum + " → " + modelData.remaining
                                    font.pixelSize: 11
                                    font.bold: true
                                }
                                Label {
                                    text: modelData.status
                                    color: modelData.status === "Terminado" ? "#23835e" : "#71819a"
                                    font.pixelSize: 9
                                }
                            }
                        }
                        Label {
                            anchors.centerIn: parent
                            visible: processView.count === 0
                            text: "Aún no se generan procesos"
                            color: "#8795a8"
                            font.pixelSize: 12
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 7
                        Button {
                            Layout.fillWidth: true
                            text: "− Lento"
                            enabled: simulator.running
                            onClicked: simulator.slowDown()
                        }
                        Button {
                            Layout.fillWidth: true
                            text: "+ Rápido"
                            enabled: simulator.running
                            onClicked: simulator.speedUp()
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 7
                        Button {
                            Layout.fillWidth: true
                            text: simulator.paused ? "Reanudar" : "Pausar"
                            enabled: simulator.running
                            onClicked: simulator.togglePause()
                        }
                        Button {
                            Layout.fillWidth: true
                            text: simulator.generating ? "Alto" : "Alto aplicado"
                            enabled: simulator.generating
                            onClicked: {
                                simulator.stopGeneration()
                            }
                        }
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 64
            Layout.minimumHeight: 64
            Layout.maximumHeight: 64
            visible: !simulator.running && simulator.stepCount > 1

            RowLayout {
                anchors.fill: parent
                spacing: 8
                Repeater {
                    model: simulator.statistics
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: 58
                        Layout.minimumHeight: 58
                        Layout.maximumHeight: 58
                        radius: 10
                        color: "#f5f8fd"
                        border.color: "#e3eaf3"
                        Column {
                            anchors.centerIn: parent
                            spacing: 2
                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.title
                                color: "#71819a"
                                font.pixelSize: 10
                            }
                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.value
                                font.pixelSize: 12
                                font.bold: true
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            radius: 8
            color: "#eaf2ff"
            border.color: "#d5e2f5"
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                Label { text: "Historial de ciclos  ▾"; color: "#245da8"; font.pixelSize: 13; font.bold: true }
                Label { text: simulator.stepCount + " pasos guardados"; color: "#71819a"; font.pixelSize: 12 }
                Item { Layout.fillWidth: true }
                Label { text: "Pulsa para consultar"; color: "#71819a"; font.pixelSize: 11 }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.historyExpanded = true }
        }        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 52
            spacing: 10
            Label {
                Layout.fillWidth: true
                text: simulator.paused
                      ? "La simulación está en pausa. Pulsa Reanudar para continuar."
                      : (simulator.running
                         ? "La simulación avanza automáticamente. Pulsa Alto para terminar las llegadas."
                         : "Simulación detenida. Usa las flechas para revisar la memoria y los turnos de CPU.")
                color: "#71819a"
                font.pixelSize: 12
                wrapMode: Text.WordWrap
            }
            Button {
                text: "← Anterior"
                enabled: simulator.canGoPrevious
                onClicked: simulator.previousStep()
            }
            Button {
                text: "Siguiente →"
                enabled: simulator.canGoNext
                onClicked: simulator.nextStep()
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        z: 100
        visible: root.historyExpanded
        color: "#660d1b2a"
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 48, 1050)
            height: Math.min(parent.height - 48, 700)
            radius: 14
            color: "#f8faff"
            border.color: "#cbd8e8"
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    Label { text: "Historial de ciclos"; font.pixelSize: 20; font.bold: true }
                    Label { text: simulator.stepCount + " pasos guardados"; color: "#71819a"; font.pixelSize: 12 }
                    Item { Layout.fillWidth: true }
                    Button { text: "Cerrar"; onClicked: root.historyExpanded = false }
                }
                Label {
                    Layout.fillWidth: true
                    text: "Selecciona un ciclo para cargar su estado en la pantalla principal."
                    color: "#71819a"
                    wrapMode: Text.WordWrap
                }
                ListView {
                    id: historyList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 6
                    model: simulator.history
                    delegate: Rectangle {
                        required property var modelData
                        width: historyList.width
                        height: 92
                        radius: 9
                        color: simulator.stepNumber === modelData.step ? "#eaf2ff" : "white"
                        border.color: simulator.stepNumber === modelData.step ? "#7ea6e5" : "#e1e8f0"
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 12
                            Label { Layout.preferredWidth: 68; text: "Ciclo " + modelData.step; font.pixelSize: 12; font.bold: true }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 3
                                Label { Layout.fillWidth: true; text: modelData.event; font.pixelSize: 11; elide: Text.ElideRight }
                                Label {
                                    Layout.fillWidth: true
                                    text: "Procesos: " + root.historyProcessesSummary(modelData.processes)
                                    color: "#35465f"; font.pixelSize: 10; elide: Text.ElideRight
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: "CPU: " + (modelData.processId > 0 ? "P" + modelData.processId : "—")
                                          + " · Q del sistema usado: " + modelData.quantumUsed + " / " + simulator.systemQuantum
                                          + " · cola RR: " + root.historyQueueSummary(modelData.queue)
                                          + " · libre: " + modelData.free + " KB"
                                    color: "#71819a"; font.pixelSize: 10; elide: Text.ElideRight
                                }
                            }
                            Item {
                                id: historyMemoryBar
                                Layout.preferredWidth: 220
                                Layout.minimumWidth: 120
                                Layout.preferredHeight: 20
                                clip: true
                                Repeater {
                                    model: modelData.blocks
                                    delegate: Rectangle {
                                        required property var modelData
                                        x: historyMemoryBar.width * modelData.address / Math.max(1, simulator.memoryTotalKb)
                                        width: Math.max(1, historyMemoryBar.width * modelData.size / Math.max(1, simulator.memoryTotalKb))
                                        height: historyMemoryBar.height
                                        color: modelData.phase === "selected" || modelData.phase === "splitting" ? "#f2c15e"
                                               : (modelData.phase === "target" ? "#70bd91" : (modelData.occupied ? "#78a2dc" : "#e6ebf2"))
                                        border.color: "white"; border.width: 1
                                    }
                                }
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { simulator.goToStep(modelData.index); root.historyExpanded = false }
                        }
                    }
                }
            }
        }
    }
}

