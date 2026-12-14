
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic

Item {
    id: vistaPeorAjuste

    // Información de la memoria
    property int memoriaTotal: 0
    property int memoriaLibre: 0

    // Información de los procesos
    property var procesoIngresado: null
    property var procesoEspera: null
    property var procesoAtendido: null
    property var procesoTerminado: null

    // Estado de la simulación
    property bool simulacionActiva: false
    property bool mostrarEstadisticas: false
    property int cicloActual: 0
    property int intervaloActual: 0
    property var estadisticas: null

    function formatoPromedio(valor) {
        return valor === undefined || valor === null
                ? "Sin datos" : Number(valor).toFixed(1) + " unidades de tiempo"
    }

    // Zoom de la memoria
    property real zoomMemoria: 1.0

    // Registro de colores
    property var coloresProcesos: ({})

    // Modelo de bloques de memoria
    ListModel {
        id: bloquesMemoria
    }

    // Modelo de la cola Round Robin
    ListModel {
        id: colaProcesos
    }

    // Generar colores sin duplicados
    function generarColor(idProceso) {
        if (idProceso === 0)
            return "#b0b0b0"

        if (coloresProcesos[idProceso] !== undefined)
            return coloresProcesos[idProceso]

        var intento = 0
        var nuevoColor
        var repetido

        do {
            nuevoColor = Qt.hsla(
                ((idProceso * 0.618033988749895) +
                 intento * 0.137) % 1,
                0.55 + (Math.floor(intento / 100) % 4) * 0.10,
                0.50 + (intento % 5) * 0.06,
                1.0
            ).toString()

            repetido = false

            for (var id in coloresProcesos) {
                if (coloresProcesos[id] === nuevoColor) {
                    repetido = true
                    break
                }
            }

            intento++

        } while (repetido && intento < 10000)

        // Alternativa si se agotan los intentos HSL
        if (repetido) {
            for (var numero = 0; numero < 16777216; numero++) {
                var candidato = "#" +
                    ("000000" + numero.toString(16)).slice(-6)

                if (candidato === "#b0b0b0")
                    continue

                repetido = false

                for (var clave in coloresProcesos) {
                    if (coloresProcesos[clave] === candidato) {
                        repetido = true
                        break
                    }
                }

                if (!repetido) {
                    nuevoColor = candidato
                    break
                }
            }
        }

        coloresProcesos[idProceso] = nuevoColor

        return nuevoColor
    }

    // Inicializar la memoria vacía
    function inicializarMemoria(total) {
        mostrarEstadisticas = false
        cicloActual = 0
        intervaloActual = 0
        estadisticas = null
        memoriaTotal = total
        memoriaLibre = total

        procesoIngresado = null
        procesoEspera = null
        procesoAtendido = null
        procesoTerminado = null

        coloresProcesos = ({})

        bloquesMemoria.clear()
        colaProcesos.clear()

        zoomMemoria = 1.0

        bloquesMemoria.append({
            idProceso: 0,
            inicio: 0,
            tamano: total,
            cuanto: 0
        })

        simulacionActiva = true
    }

    // Detener la representación
    function finalizarSimulacion() {
        simulacionActiva = false
        mostrarEstadisticas = true
        Qt.callLater(function() {
            var f = contenido.contentItem
            if (f && f.contentY !== undefined)
                f.contentY = Math.max(0, f.contentHeight - f.height)
        })
    }

    // Actualizar los bloques recibidos de C++
    function actualizarBloques(nuevosBloques) {

        // Eliminar los bloques que ya no existen
        for (var i = bloquesMemoria.count - 1; i >= 0; i--) {
            var existente = false

            for (var j = 0; j < nuevosBloques.length; j++) {
                if (bloquesMemoria.get(i).inicio ===
                    nuevosBloques[j].inicio) {

                    existente = true
                    break
                }
            }

            if (!existente)
                bloquesMemoria.remove(i)
        }

        // Actualizar o agregar bloques
        for (var k = 0; k < nuevosBloques.length; k++) {
            var bloque = nuevosBloques[k]
            var posicion = -1

            for (var m = 0; m < bloquesMemoria.count; m++) {
                if (bloquesMemoria.get(m).inicio === bloque.inicio) {
                    posicion = m
                    break
                }
            }

            if (posicion === -1) {
                bloquesMemoria.append(bloque)
            } else {
                bloquesMemoria.set(posicion, bloque)
            }
        }
    }

    // Actualizar la cola Round Robin
    function actualizarCola(nuevaCola) {
        colaProcesos.clear()

        for (var i = 0; i < nuevaCola.length; i++) {
            colaProcesos.append(nuevaCola[i])
        }
    }

    // Recibir el estado completo de C++
    function actualizarEstado(estado) {
        cicloActual = estado.ciclo
        intervaloActual = estado.intervaloMS
        if (estado.estadisticas !== undefined)
            estadisticas = estado.estadisticas

        memoriaTotal = estado.memoriaTotal
        memoriaLibre = estado.memoriaLibre

        procesoIngresado = estado.procesoIngresado || null
        procesoEspera = estado.procesoEspera || null
        procesoAtendido = estado.procesoAtendido || null
        procesoTerminado = estado.procesoTerminado || null

        actualizarBloques(estado.bloques)
        actualizarCola(estado.cola)
    }

    // Componente reutilizable para los cuadros
    component TarjetaProceso: Rectangle {

        property string titulo: ""
        property var proceso: null
        property string mensajeVacio: ""
        property string tipo: ""

        Layout.fillWidth: true
        Layout.preferredHeight: 155
        Layout.preferredWidth: 0

        radius: 12
        color: "#fafafa"
        border.color: "#cccccc"

        Column {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 5

            Text {
                text: titulo
                width: parent.width
                wrapMode: Text.WordWrap
                font.pixelSize: 13
            }

            Text {
                text: proceso !== null
                      ? "Proceso " + proceso.id
                      : "Ninguno"

                font.pixelSize: 18
                font.bold: true

                color: proceso !== null
                       ? generarColor(proceso.id)
                       : "#777777"
            }

            Text {
                font.pixelSize: 12

                text: {
                    if (proceso === null)
                        return mensajeVacio

                    if (tipo === "atendido")
                        return "Tamaño: " + proceso.tamano + " KB" +
                               "\nQuantum anterior: " + proceso.quantumAnterior +
                               "\nQuantum utilizado: " + proceso.quantumUtilizado +
                               "\nQuantum restante: " + proceso.cuanto

                    if (tipo === "terminado")
                        return "Tamaño: " +
                               proceso.tamano + " KB"

                    return proceso.tamano +
                           " KB | Quantum: " +
                           proceso.cuanto
                }
            }
        }
    }

    ScrollView {
        id: contenido

        anchors.fill: parent
        anchors.margins: 20
        anchors.bottomMargin: 40

        contentWidth: availableWidth

        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

        ColumnLayout {
            width: contenido.availableWidth
            spacing: 10

            Label {
                text: "Peor Ajuste - Round Robin"
                font.pixelSize: 22
                Layout.alignment: Qt.AlignHCenter
            }

            Label {
                text: "Administración de memoria y planificación de procesos."
                font.pixelSize: 14
                color: "#777777"
                Layout.alignment: Qt.AlignHCenter
            }

            // Indicadores de memoria
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: [
                        {
                            titulo: "Memoria total",
                            valor: memoriaTotal,
                            borde: "#00bfd5"
                        },
                        {
                            titulo: "Memoria libre",
                            valor: memoriaLibre,
                            borde: "#4bd456"
                        },
                        {
                            titulo: "Memoria ocupada",
                            valor: memoriaTotal - memoriaLibre,
                            borde: "#777777"
                        }
                    ]

                    delegate: Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 0
                        Layout.preferredHeight: 50

                        radius: 12
                        color: "white"
                        border.color: modelData.borde

                        Column {
                            anchors.centerIn: parent
                            spacing: 3

                            Text {
                                anchors.horizontalCenter:
                                    parent.horizontalCenter

                                text: modelData.titulo
                                font.pixelSize: 12
                            }

                            Text {
                                anchors.horizontalCenter:
                                    parent.horizontalCenter

                                text: modelData.valor + " KB"
                                font.pixelSize: 14
                                font.bold: true
                            }
                        }
                    }
                }
            }

            // Título y control de zoom
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 5

                Label {
                    text: "Estado de la memoria"
                    font.pixelSize: 18
                    Layout.fillWidth: true
                }

                Label {
                    text: "Ciclo: " + cicloActual
                    font.pixelSize: 14
                    Layout.rightMargin: 12
                }

                Label {
                    text: "Zoom"
                    font.pixelSize: 12
                }

                Slider {
                    from: 1
                    to: 20
                    value: zoomMemoria

                    Layout.preferredWidth: 90

                    onMoved: zoomMemoria = value
                }

                Label {
                    text: Math.round(zoomMemoria * 100) + "%"
                    font.pixelSize: 12
                }
            }

            // Barra de memoria desplazable
            Flickable {
                id: desplazamientoMemoria

                Layout.fillWidth: true
                Layout.preferredHeight: 120

                contentWidth: barraMemoria.width
                contentHeight: barraMemoria.height

                flickableDirection: Flickable.HorizontalFlick
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                ScrollBar.horizontal: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

                Rectangle {
                    id: barraMemoria

                    width: desplazamientoMemoria.width *
                           zoomMemoria

                    height: 100
                    radius: 5
                    color: "#eeeeee"
                    clip: true

                    Repeater {
                        model: bloquesMemoria

                        delegate: Rectangle {

                            x: memoriaTotal > 0
                               ? inicio / memoriaTotal *
                                 barraMemoria.width
                               : 0

                            width: memoriaTotal > 0
                                   ? tamano / memoriaTotal *
                                     barraMemoria.width
                                   : 0

                            height: barraMemoria.height

                            radius: 3

                            color: generarColor(idProceso)

                            border.color: "white"
                            border.width: width >= 4 ? 1 : 0
                            clip: true

                            Behavior on x {
                                NumberAnimation {
                                    duration: 350
                                    easing.type: Easing.InOutQuad
                                }
                            }

                            Behavior on width {
                                NumberAnimation {
                                    duration: 350
                                    easing.type: Easing.InOutQuad
                                }
                            }

                            Behavior on color {
                                ColorAnimation {
                                    duration: 350
                                }
                            }

                            opacity: 0

                            Component.onCompleted: opacity = 1

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: 300
                                }
                            }

                            Column {
                                anchors.centerIn: parent
                                spacing: 4

                                visible: parent.width >= 45

                                Text {
                                    anchors.horizontalCenter:
                                        parent.horizontalCenter

                                    text: idProceso === 0
                                          ? "Hueco"
                                          : "P" + idProceso

                                    font.pixelSize: 12
                                }

                                Text {
                                    anchors.horizontalCenter:
                                        parent.horizontalCenter

                                    text: tamano + " KB"
                                    font.pixelSize: 11
                                }
                            }

                            MouseArea {
                                id: areaBloque
                                anchors.fill: parent
                                hoverEnabled: true
                            }

                            ToolTip.visible:
                                areaBloque.containsMouse

                            ToolTip.text: idProceso === 0
                                ? "Hueco libre: " + tamano + " KB"
                                : "Proceso " + idProceso +
                                  "\nDirección: " + inicio + " KB" +
                                  "\nTamaño: " + tamano + " KB" +
                                  "\nQuantum: " + cuanto
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true

                Label {
                    text: "0 KB"
                    font.pixelSize: 12
                }

                Item {
                    Layout.fillWidth: true
                }

                Label {
                    text: memoriaTotal + " KB"
                    font.pixelSize: 12
                }
            }

            // Información de procesos
            Label {
                text: "Estado de los procesos"
                font.pixelSize: 18
            }

            GridLayout {
                Layout.fillWidth: true

                columns: 2
                columnSpacing: 10
                rowSpacing: 10

                TarjetaProceso {
                    titulo: "Último proceso ingresado"
                    proceso: procesoIngresado
                    mensajeVacio: "Sin procesos ingresados"
                    tipo: "ingresado"
                }

                TarjetaProceso {
                    titulo: "Proceso en espera"
                    proceso: procesoEspera
                    mensajeVacio: "Sin procesos en espera"
                    tipo: "espera"
                }

                TarjetaProceso {
                    titulo: "Último proceso atendido por Round Robin"
                    proceso: procesoAtendido
                    mensajeVacio: "Sin procesos atendidos"
                    tipo: "atendido"
                }

                TarjetaProceso {
                    titulo: "Último proceso terminado"
                    proceso: procesoTerminado
                    mensajeVacio: "Sin procesos terminados"
                    tipo: "terminado"
                }
            }

            // Información de la cola
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 5

                Label {
                    text: "Cola de listos - Round Robin"
                    font.pixelSize: 18
                    Layout.fillWidth: true
                }

                Label {
                    text: colaProcesos.count + " procesos"
                    font.pixelSize: 12
                }
            }

            // Cola desplazable
            ListView {
                id: vistaCola

                Layout.fillWidth: true
                Layout.preferredHeight: 80

                orientation: ListView.Horizontal
                boundsBehavior: Flickable.StopAtBounds

                model: colaProcesos
                spacing: 8
                clip: true

                ScrollBar.horizontal: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

                delegate: Rectangle {

                    width: 95
                    height: 60

                    radius: 8

                    color: generarColor(idProceso)

                    Column {
                        anchors.centerIn: parent
                        spacing: 3

                        Text {
                            anchors.horizontalCenter:
                                parent.horizontalCenter

                            text: "P" + idProceso
                            font.bold: true
                            font.pixelSize: 14
                        }

                        Text {
                            anchors.horizontalCenter:
                                parent.horizontalCenter

                            text: tamano + " KB"
                            font.pixelSize: 11
                        }

                        Text {
                            anchors.horizontalCenter:
                                parent.horizontalCenter

                            text: "Quantum: " + cuanto
                            font.pixelSize: 11
                        }
                    }
                }

                Label {
                    anchors.centerIn: parent

                    visible: colaProcesos.count === 0

                    text: "Cola vacía"
                    color: "#777777"
                }

                add: Transition {
                    NumberAnimation {
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: 300
                    }
                }
            }

            Label {
                text: "Velocidad de la simulación: " + intervaloActual + " ms"
                font.pixelSize: 14
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 4
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter
                spacing: 10

                Button {
                    text: "− Lento"
                    enabled: simulacionActiva
                    Layout.preferredWidth: 140
                    onClicked: peorAjusteController.slowDown()
                }

                Button {
                    text: peorAjusteController.paused ? "Reanudar" : "Pausar"
                    enabled: simulacionActiva
                    Layout.preferredWidth: 140
                    onClicked: peorAjusteController.togglePause()
                }

                Button {
                    text: "+ Rápido"
                    enabled: simulacionActiva
                    Layout.preferredWidth: 140
                    onClicked: peorAjusteController.speedUp()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: resumenEstadisticas.implicitHeight + 28
                visible: mostrarEstadisticas
                radius: 12
                color: "#fafafa"
                border.color: "#cccccc"

                ColumnLayout {
                    id: resumenEstadisticas
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    Label {
                        text: "Estadísticas finales"
                        font.pixelSize: 20
                        font.bold: true
                        Layout.alignment: Qt.AlignHCenter
                    }

                    Label {
                        text: "Simulación finalizada · Ciclo " + cicloActual
                        color: "#777777"
                        Layout.alignment: Qt.AlignHCenter
                    }

                    GridLayout {
                        columns: 2
                        Layout.fillWidth: true
                        columnSpacing: 10
                        rowSpacing: 10

                        Repeater {
                            model: [
                                { titulo: "Procesos generados", valor: estadisticas && estadisticas.generados !== undefined ? String(estadisticas.generados) : "Sin datos" },
                                { titulo: "Procesos terminados", valor: estadisticas && estadisticas.terminados !== undefined ? String(estadisticas.terminados) : "Sin datos" },
                                { titulo: "Respuesta promedio", valor: estadisticas && estadisticas.terminados > 0 ? formatoPromedio(estadisticas.respuestaPromedio) : "Sin procesos terminados" },
                                { titulo: "Retorno promedio", valor: estadisticas && estadisticas.terminados > 0 ? formatoPromedio(estadisticas.retornoPromedio) : "Sin procesos terminados" },
                                { titulo: "Memoria libre", valor: memoriaLibre + " KB" },
                                { titulo: "Memoria ocupada", valor: (memoriaTotal - memoriaLibre) + " KB" }
                            ]

                            delegate: Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 0
                                Layout.preferredHeight: 65
                                radius: 10
                                color: "white"
                                border.color: "#dddddd"

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 5
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: modelData.titulo
                                        font.pixelSize: 12
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: modelData.valor
                                        font.pixelSize: 17
                                        font.bold: true
                                        color: "#0753b5"
                                    }
                                }
                            }
                        }
                    }

                    Label {
                        text: "Ocupación final: " + (memoriaTotal > 0
                              ? (100 * (memoriaTotal - memoriaLibre) / memoriaTotal).toFixed(1)
                              : "0.0") + "%"
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 12
                        radius: 6
                        color: "#b0b0b0"
                        clip: true
                        Rectangle {
                            width: memoriaTotal > 0 ? parent.width * (memoriaTotal - memoriaLibre) / memoriaTotal : 0
                            height: parent.height
                            radius: 6
                            color: "#0753b5"
                        }
                    }
                }
            }

        }
    }
}
