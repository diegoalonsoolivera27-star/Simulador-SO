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
    property bool simulacionFinalizada: false
    property bool pausado: false
    property int cicloActual: 0
    property int intervaloMS: 0
    property var estadisticas: ({})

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
        memoriaTotal = total
        memoriaLibre = total

        procesoIngresado = null
        procesoEspera = null
        procesoAtendido = null
        procesoTerminado = null

        cicloActual = 0
        intervaloMS = 0
        pausado = false
        simulacionFinalizada = false
        estadisticas = ({})

        ventanaEstadisticas.close()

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

        contenido.contentItem.contentY = 0
    }

    // Detener la representación
    function finalizarSimulacion() {
        simulacionActiva = false
        simulacionFinalizada = true
        pausado = false

        ventanaEstadisticas.open()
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
        memoriaTotal = estado.memoriaTotal
        memoriaLibre = estado.memoriaLibre

        cicloActual = estado.ciclo
        intervaloMS = estado.intervaloMS
        pausado = estado.pausado
        simulacionActiva = estado.ejecutando

        procesoIngresado = estado.procesoIngresado || null
        procesoEspera = estado.procesoEspera || null
        procesoAtendido = estado.procesoAtendido || null
        procesoTerminado = estado.procesoTerminado || null

        estadisticas = estado.estadisticas || ({})

        actualizarBloques(estado.bloques)
        actualizarCola(estado.cola)
    }

    function obtenerEstadistica(clave) {
        if (estadisticas[clave] === undefined ||
            estadisticas[clave] === null)
            return "Sin datos"

        return estadisticas[clave]
    }

    function obtenerPromedio(clave) {
        if (estadisticas.terminados === undefined ||
            estadisticas.terminados === 0 ||
            estadisticas[clave] === undefined)
            return "Sin procesos terminados"

        return Number(estadisticas[clave]).toFixed(2)
    }

    // Componente reutilizable para los cuadros
    component TarjetaProceso: Rectangle {

        property string titulo: ""
        property var proceso: null
        property string mensajeVacio: ""
        property string tipo: ""

        Layout.fillWidth: true
        Layout.preferredHeight: 135
        Layout.preferredWidth: 0

        radius: 12
        color: "#fafafa"
        border.color: "#cccccc"

        Column {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 5

            Text {
                width: parent.width
                text: titulo
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }

            Text {
                text: proceso !== null
                      ? "Proceso " + proceso.id
                      : "Ninguno"

                font.pixelSize: 18
                font.bold: true

                color: proceso !== null
                       ? vistaPeorAjuste.generarColor(proceso.id)
                       : "#777777"
            }

            Text {
                width: parent.width
                font.pixelSize: 12
                wrapMode: Text.WordWrap

                text: {
                    if (proceso === null)
                        return mensajeVacio

                    if (tipo === "atendido")
                        return "Tamaño: " +
                               proceso.tamano + " KB" +
                               "\nQuantum anterior: " +
                               proceso.quantumAnterior +
                               "\nQuantum utilizado: " +
                               proceso.quantumUtilizado +
                               "\nQuantum restante: " +
                               proceso.cuanto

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

    component TarjetaEstadistica: Rectangle {

        property string titulo: ""
        property string valor: ""

        Layout.fillWidth: true
        Layout.preferredWidth: 0
        Layout.preferredHeight: 85

        radius: 10
        color: "#fafafa"
        border.color: "#cccccc"

        Column {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 7

            Text {
                width: parent.width
                text: titulo
                font.pixelSize: 12
                color: "#555555"
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
            }

            Text {
                width: parent.width
                text: valor
                font.pixelSize: 17
                font.bold: true
                color: "#0753b5"
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }

    Popup {
        id: ventanaEstadisticas

        parent: Overlay.overlay
        anchors.centerIn: parent

        width: Math.min(600, parent.width - 40)
        height: Math.min(520, parent.height - 40)

        modal: true
        focus: true
        padding: 20

        closePolicy: Popup.CloseOnEscape |
                     Popup.CloseOnPressOutside

        background: Rectangle {
            color: "white"
            radius: 15
            border.color: "#cccccc"
        }

        contentItem: ColumnLayout {
            spacing: 12

            Label {
                text: "Estadísticas finales"
                font.pixelSize: 24
                font.bold: true
                Layout.alignment: Qt.AlignHCenter
            }

            Label {
                text: "Simulación finalizada | Ciclo: " +
                      cicloActual

                color: "#777777"
                font.pixelSize: 13
                Layout.alignment: Qt.AlignHCenter
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: "#dddddd"
            }

            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: availableWidth

                ScrollBar.horizontal.policy:
                    ScrollBar.AlwaysOff

                ColumnLayout {
                    width: parent.width
                    spacing: 12

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: 10
                        rowSpacing: 10

                        TarjetaEstadistica {
                            titulo: "Procesos generados"
                            valor: String(
                                obtenerEstadistica("generados")
                            )
                        }

                        TarjetaEstadistica {
                            titulo: "Procesos terminados"
                            valor: String(
                                obtenerEstadistica("terminados")
                            )
                        }

                        TarjetaEstadistica {
                            titulo: "Tiempo promedio de respuesta"
                            valor: obtenerPromedio(
                                "respuestaPromedio"
                            )
                        }

                        TarjetaEstadistica {
                            titulo: "Tiempo promedio de retorno"
                            valor: obtenerPromedio(
                                "retornoPromedio"
                            )
                        }

                        TarjetaEstadistica {
                            titulo: "Memoria libre"
                            valor: memoriaLibre + " KB"
                        }

                        TarjetaEstadistica {
                            titulo: "Memoria ocupada"
                            valor: (memoriaTotal -
                                    memoriaLibre) + " KB"
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true

                        Label {
                            text: "Porcentaje de ocupación final"
                            font.pixelSize: 13
                            Layout.fillWidth: true
                        }

                        Label {
                            text: memoriaTotal > 0
                                  ? (100 * (memoriaTotal -
                                     memoriaLibre) /
                                     memoriaTotal).toFixed(1) + "%"
                                  : "0%"

                            font.bold: true
                            color: "#0753b5"
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 15

                        radius: 7
                        color: "#b0b0b0"
                        clip: true

                        Rectangle {
                            width: memoriaTotal > 0
                                   ? parent.width *
                                     (memoriaTotal -
                                      memoriaLibre) /
                                     memoriaTotal
                                   : 0

                            height: parent.height
                            radius: 7
                            color: "#0753b5"
                        }
                    }
                }
            }

            Button {
                text: "Cerrar"
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 140

                onClicked: ventanaEstadisticas.close()

                contentItem: Text {
                    text: parent.text
                    color: "white"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                background: Rectangle {
                    radius: 12
                    color: "#0753b5"
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        anchors.bottomMargin: 40
        spacing: 10

        Label {
            text: "Peor Ajuste - Round Robin"
            font.pixelSize: 25
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }

        Label {
            text: "Administración de memoria y planificación de procesos."
            font.pixelSize: 13
            color: "#777777"
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Label {
                text: "Ciclo: " + cicloActual
                font.pixelSize: 15
                font.bold: true
                color: "#0753b5"
            }

            Item {
                Layout.fillWidth: true
            }

            Button {
                text: "− Lento"
                enabled: simulacionActiva &&
                         intervaloMS < 5000

                Layout.preferredWidth: 100

                onClicked: peorAjusteController.slowDown()
            }

            Button {
                text: peorAjusteController.paused
                      ? "Reanudar"
                      : "Pausar"

                enabled: simulacionActiva
                Layout.preferredWidth: 100

                onClicked: peorAjusteController.togglePause()
            }

            Button {
                text: "+ Rápido"
                enabled: simulacionActiva &&
                         intervaloMS > 100

                Layout.preferredWidth: 100

                onClicked: peorAjusteController.speedUp()
            }

            Label {
                text: intervaloMS + " ms"
                font.pixelSize: 12
                color: "#555555"
            }
        }

        RowLayout {
            Layout.fillWidth: true

            Label {
                text: simulacionFinalizada
                      ? "Simulación finalizada"
                      : pausado
                        ? "Simulación en pausa"
                        : simulacionActiva
                          ? "Simulación en ejecución"
                          : ""

                font.pixelSize: 12

                color: simulacionFinalizada
                       ? "#777777"
                       : pausado
                         ? "#c78b22"
                         : "#37954d"
            }

            Item {
                Layout.fillWidth: true
            }

            Button {
                text: "Ver estadísticas"
                visible: simulacionFinalizada

                onClicked: ventanaEstadisticas.open()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: "#dddddd"
        }

        ScrollView {
            id: contenido

            Layout.fillWidth: true
            Layout.fillHeight: true

            contentWidth: availableWidth

            ScrollBar.horizontal.policy:
                ScrollBar.AlwaysOff

            ScrollBar.vertical.policy:
                ScrollBar.AsNeeded

            ColumnLayout {
                width: contenido.availableWidth
                spacing: 10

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

                    flickableDirection:
                        Flickable.HorizontalFlick

                    boundsBehavior:
                        Flickable.StopAtBounds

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
                                        duration: Math.min(
                                            350,
                                            intervaloMS / 2
                                        )

                                        easing.type:
                                            Easing.InOutQuad
                                    }
                                }

                                Behavior on width {
                                    NumberAnimation {
                                        duration: Math.min(
                                            350,
                                            intervaloMS / 2
                                        )

                                        easing.type:
                                            Easing.InOutQuad
                                    }
                                }

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Math.min(
                                            350,
                                            intervaloMS / 2
                                        )
                                    }
                                }

                                opacity: 0

                                Component.onCompleted:
                                    opacity = 1

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: Math.min(
                                            300,
                                            intervaloMS / 2
                                        )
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
                                    ? "Hueco libre: " +
                                      tamano + " KB"
                                    : "Proceso " + idProceso +
                                      "\nDirección: " +
                                      inicio + " KB" +
                                      "\nTamaño: " +
                                      tamano + " KB" +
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

                    boundsBehavior:
                        Flickable.StopAtBounds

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

                            duration: Math.min(
                                300,
                                intervaloMS / 2
                            )
                        }
                    }
                }
            }
        }
    }
}
