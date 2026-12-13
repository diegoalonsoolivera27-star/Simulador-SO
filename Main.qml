import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic

ApplicationWindow {
    id: window
    width: 1500
    height: 850
    minimumWidth: 1250
    minimumHeight: 820
    visible: true
    title: qsTr("Proyecto final sistemas operativos")
    color: "white"

    property bool simulacionIniciada: false
    property int memoriaSeleccionada: 0
    property int velocidadSeleccionada: 0
    property string mensajeError: ""
    property bool simulacionActiva: false
    ListModel {
        id: modeloHistorial
    }
    function agregarHistorial(numeroCiclo, descripcion) {
        modeloHistorial.append({
            ciclo: numeroCiclo,
            mensaje: descripcion
        })
    }
    Drawer {
        id: historial

        edge: Qt.RightEdge
        width: 320
        height: window.height

        modal: false
        interactive: false

        background: Rectangle {
            color: "#faf8f8"
            border.color: "#777777"
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 15
            spacing: 12

            RowLayout {
                Layout.fillWidth: true

                Label {
                    text: "Historial de ciclos"
                    font.pixelSize: 20
                    Layout.fillWidth: true
                }

                Button {
                    text: "✕"
                    onClicked: historial.close()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: "#cccccc"
            }

            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    model: modeloHistorial
                    spacing: 8
                    clip: true

                    delegate: Rectangle {
                        width: ListView.view.width
                        height: mensajeTexto.implicitHeight + 48
                        radius: 8
                        color: "white"
                        border.color: "#dddddd"

                        Column {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 5

                            Text {
                                text: "Ciclo " + ciclo
                                font.bold: true
                                color: "#0753b5"
                            }

                            Text {
                                id: mensajeTexto
                                width: parent.width
                                text: mensaje
                                wrapMode: Text.WordWrap
                                font.pixelSize: 13
                            }
                        }
                    }
                }
            }
        }
    }
    Connections {
        target: peorAjusteController

        function onEstadoActualizado(estado) {
            pantallaPeorAjuste.actualizarEstado(estado)
        }

        function onHistorialActualizado(numeroCiclo, descripcion) {
            window.agregarHistorial(numeroCiclo, descripcion)
        }
    }
    Connections {
        target: simulator

        function onStateChanged() {
            if (pantallaAlgoritmo.currentIndex === 1) {
                window.simulacionActiva = simulator.running
            }
        }
    }
    Rectangle {
        id: marco
        anchors.fill: parent
        anchors.margins: 10
        radius: 10
        border.color: "#555555"
        border.width: 1
        color: "white"
        clip: true

        // Panel de configuración: comienza centrado y después se mueve a la izquierda
        ColumnLayout {
            id: panelConfiguracion
            width: 400
            height: parent.height
            spacing: 8

            x: window.simulacionIniciada ? 0 : (marco.width - width) / 2

            Behavior on x {
                NumberAnimation {
                    duration: 450
                    easing.type: Easing.InOutCubic
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 2
            }

            Label {
                text: "Configuración inicial"
                font.pixelSize: 25
                Layout.alignment: Qt.AlignHCenter
                Layout.bottomMargin: 10
            }

            Label {
                text: "Tipo de memoria"
                font.pixelSize: 14
                Layout.leftMargin: 8
            }

            ComboBox {
                id: tipoMemoria
                enabled: !simulacionActiva
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                model: [
                    "Selecciona una opción",
                    "Peor ajuste",
                    "Buddy System"
                ]
                currentIndex: 0

                background: Rectangle {
                    radius: 14
                    color: "#faf8f8"
                    border.color: "#333333"
                }
            }

            Label {
                text: "Memoria"
                font.pixelSize: 14
                Layout.leftMargin: 8
            }

            ButtonGroup {
                id: memoriaGroup
                exclusive: true
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 5
                Layout.rightMargin: 5
                spacing: 5

                Repeater {
                    model: ["1 MB", "4 MB", "8 MB"]

                    delegate: Button {
                        text: modelData
                        enabled: !simulacionActiva
                        checkable: true
                        ButtonGroup.group: memoriaGroup
                        Layout.fillWidth: true
                        onClicked: {
                            if (modelData === "1 MB") {
                                memoriaSeleccionada = 1024
                            } else if (modelData === "4 MB") {
                                memoriaSeleccionada = 4096
                            } else if (modelData === "8 MB") {
                                memoriaSeleccionada = 8192
                            }
                        }

                        background: Rectangle {
                            radius: 13
                            color: parent.checked ? "#0753b5" : "#faf8f8"
                            border.color: parent.checked ? "#0753b5" : "#333333"
                        }

                        contentItem: Text {
                            text: parent.text
                            color: parent.checked ? "white" : "#222222"
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }
            }

            Label {
                text: "Tamaño máximo de proceso (KB)"
                font.pixelSize: 14
                Layout.leftMargin: 8
            }

            TextField {
                id: tamanoMaximoProceso
                enabled: !simulacionActiva
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                implicitHeight: 29
                inputMethodHints: Qt.ImhDigitsOnly

                background: Rectangle {
                    radius: 14
                    color: "#faf8f8"
                    border.color: "#333333"
                }
            }

            Label {
                text: "Quantum máximo de proceso"
                font.pixelSize: 14
                Layout.leftMargin: 8
                Layout.topMargin: 4
            }

            TextField {
                id: quantumMaximoProceso
                enabled: !simulacionActiva
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                implicitHeight: 29
                inputMethodHints: Qt.ImhDigitsOnly

                background: Rectangle {
                    radius: 14
                    color: "#faf8f8"
                    border.color: "#333333"
                }
            }

            Label {
                text: "Quantum máximo de sistema"
                font.pixelSize: 14
                Layout.leftMargin: 8
                Layout.topMargin: 4
            }

            TextField {
                id: quantumMaximoSistema
                enabled: !simulacionActiva
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                implicitHeight: 29
                inputMethodHints: Qt.ImhDigitsOnly

                background: Rectangle {
                    radius: 14
                    color: "#faf8f8"
                    border.color: "#333333"
                }
            }

            Label {
                text: "Velocidad"
                font.pixelSize: 16
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 5
            }

            ButtonGroup {
                id: velocidadGroup
                exclusive: true
            }

            Column {
                Layout.alignment: Qt.AlignHCenter
                spacing: 0

                RadioButton {
                    text: "Lento"
                    enabled: !simulacionActiva
                    ButtonGroup.group: velocidadGroup
                    onClicked:{
                        velocidadSeleccionada= 3000
                    }
                }

                RadioButton {
                    text: "Regular"
                    enabled: !simulacionActiva
                    ButtonGroup.group: velocidadGroup
                    onClicked:{
                        velocidadSeleccionada= 2000
                    }
                }

                RadioButton {
                    text: "Rápido"
                    enabled: !simulacionActiva
                    ButtonGroup.group: velocidadGroup
                    onClicked:{
                        velocidadSeleccionada=1000
                    }
                }
            }

            Item {
                Layout.fillHeight: true
            }

            Button {
                text: "Iniciar"
                enabled: !simulacionActiva
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 124
                Layout.preferredHeight: 29

                onClicked: {
                    var tamMax= Number(tamanoMaximoProceso.text)
                    var cuantoMax= Number(quantumMaximoProceso.text)
                    var cuantoSistema= Number(quantumMaximoSistema.text)
                    mensajeError= ""
                    if(tipoMemoria.currentIndex===0){
                        mensajeError=" Selecciona un tipo de memoria"
                        return
                    }
                    if(memoriaSeleccionada===0){
                        mensajeError= "Selecciona una cantidad de memoria"
                        return
                    }

                    if(!Number.isInteger(tamMax)|| tamMax<= 0|| tamMax > memoriaSeleccionada){
                        mensajeError="Tamaño maxiomo de proceso invalido"
                        return
                    }
                    if(!Number.isInteger(cuantoMax)|| cuantoMax<= 0){
                        mensajeError="Quantum maximo de proceso invalido"
                        return
                    }
                    if(!Number.isInteger(cuantoSistema)|| cuantoSistema<= 0|| cuantoSistema > cuantoMax){
                        mensajeError="Quantum del sistema invalido"
                        return
                    }
                    if(velocidadSeleccionada===0){
                        mensajeError="Selecciona una velocidad"
                        return
                    }
                    historial.close()
                    modeloHistorial.clear()
                    if (tipoMemoria.currentIndex === 1) {
                        pantallaAlgoritmo.currentIndex = 0
                        pantallaPeorAjuste.inicializarMemoria(memoriaSeleccionada)
                        peorAjusteController.iniciarSimulacion(memoriaSeleccionada,tamMax,cuantoMax,cuantoSistema,velocidadSeleccionada)
                    } else if (tipoMemoria.currentIndex === 2) {
                        pantallaAlgoritmo.currentIndex = 1
                       simulator.start(memoriaSeleccionada,tamMax,cuantoMax,cuantoSistema,velocidadSeleccionada)
                    }
                    window.simulacionIniciada = true
                    simulacionActiva= true
                }

                contentItem: Text {
                    text: parent.text
                    color: "white"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                background: Rectangle {
                    radius: 13
                    color: "#0753b5"
                }
            }
            Label {
                text: mensajeError
                color: "#d32f2f"
                font.pixelSize: 12

                Layout.fillWidth: true
                Layout.leftMargin: 10
                Layout.rightMargin: 10

                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap

                visible: mensajeError !== ""
            }
            Button {
                text: "Finalizar"
                enabled: simulacionActiva
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 124
                Layout.preferredHeight: 29
                Layout.bottomMargin: 12
                onClicked: {
                    if (pantallaAlgoritmo.currentIndex === 0) {
                        peorAjusteController.finalizarSimulacion()
                        pantallaPeorAjuste.finalizarSimulacion()

                    } else if (pantallaAlgoritmo.currentIndex === 1) {
                        simulator.stopGeneration()
                    }

                    simulacionActiva = false
                }

                contentItem: Text {
                    text: parent.text
                    color: "white"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                background: Rectangle {
                    radius: 13
                    color: "#6898df"
                }
            }
        }

        // Separador, visible después de iniciar
        Rectangle {
            x: panelConfiguracion.x + panelConfiguracion.width
            y: 0
            width: 1
            height: parent.height
            color: "#777777"
            visible: window.simulacionIniciada
        }

        // La visualización aparece después de seleccionar el algoritmo e iniciar
        StackLayout {
            id: pantallaAlgoritmo
            x: panelConfiguracion.x + panelConfiguracion.width + 1
            y: 0
            width: Math.max(0, marco.width - x)
            height: marco.height
            visible: window.simulacionIniciada

            PeorAjuste {
                id: pantallaPeorAjuste
            }
            BuddySystem {
                id: pantallaBuddySystem
            }
        }

        Button {
            text: "Historial de ciclos ("+ modeloHistorial.count + ")"
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: 15
            anchors.bottomMargin: 8
            visible: window.simulacionIniciada && pantallaAlgoritmo.currentIndex === 0
            onClicked: historial.open()

            background: Rectangle {
                color: "transparent"
            }

            contentItem: Text {
                text: parent.text
                color: "#333333"
                font.pixelSize: 12
                font.underline: true
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }
    }
}
