#include "PeorAjusteController.h"
#include <cstdlib>
#include <ctime>
#include <algorithm>

PeorAjusteController::PeorAjusteController(QObject* parent)
    : QObject(parent)
{
    srand(time(NULL));

    connect(&timer, &QTimer::timeout,
            this, &PeorAjusteController::ejecutarCiclo);
}

PeorAjusteController::~PeorAjusteController()
{
    timer.stop();
    delete memoria;
}

void PeorAjusteController::iniciarSimulacion(
    int memoriaTotal,
    int tamMaxPro,
    int cuantoMaxPro,
    int cuantoSistema,
    int velocidadMS)
{
    if (memoriaTotal <= 0 || tamMaxPro <= 0 ||
        cuantoMaxPro <= 0 || cuantoSistema <= 0 ||
        velocidadMS <= 0 || tamMaxPro > memoriaTotal ||
        cuantoSistema > cuantoMaxPro) {
        return;
    }

    timer.stop();
    delete memoria;
    memoria = nullptr;

    configuracion.memoriaTotal = memoriaTotal;
    configuracion.tamMaxPro = tamMaxPro;
    configuracion.cuantoMaxPro = cuantoMaxPro;
    configuracion.cuantoSistema = cuantoSistema;
    configuracion.velocidadMS = std::clamp(velocidadMS, 100, 5000);

    memoria = new PeorAjuste(configuracion.memoriaTotal);

    reloj = 0;
    contadorId = 0;
    ciclo = 0;

    quantumAnterior = 0;
    quantumUtilizado = 0;

    est = Estadisticas{};

    m_paused = false;
    m_running = true;
    pend = false;

    colaListos.clear();

    pendiente = Proceso{};
    ultimoIngresado = Proceso{};
    ultimoAtendido = Proceso{};
    ultimoTerminado = Proceso{};

    emit pausaChanged();

    enviarEstado();

    timer.start(configuracion.velocidadMS);
}

void PeorAjusteController::finalizarSimulacion()
{
    timer.stop();

    m_running = false;
    m_paused = false;

    emit pausaChanged();

    enviarEstado();
}

void PeorAjusteController::togglePause()
{
    if (!m_running) {
        return;
    }

    m_paused = !m_paused;

    if (m_paused) {
        timer.stop();
    } else {
        timer.start(configuracion.velocidadMS);
    }

    emit pausaChanged();

    enviarEstado();
}

void PeorAjusteController::speedUp()
{
    if (!m_running) {
        return;
    }

    configuracion.velocidadMS =
        std::max(100, configuracion.velocidadMS / 2);

    timer.setInterval(configuracion.velocidadMS);

    enviarEstado();
}

void PeorAjusteController::slowDown()
{
    if (!m_running) {
        return;
    }

    configuracion.velocidadMS =
        std::min(5000, configuracion.velocidadMS * 2);

    timer.setInterval(configuracion.velocidadMS);

    enviarEstado();
}

Proceso PeorAjusteController::generarProceso()
{
    Proceso nuevo;

    nuevo.id = ++contadorId;
    nuevo.tamano = rand() % configuracion.tamMaxPro + 1;
    nuevo.cuanto = rand() % configuracion.cuantoMaxPro + 1;
    nuevo.llegada = reloj;

    return nuevo;
}

void PeorAjusteController::ejecutarCiclo()
{
    if (memoria == nullptr || !m_running || m_paused) {
        return;
    }

    ciclo++;

    // Generar un proceso
    if (!pend) {
        pendiente = generarProceso();
        pend = true;

        emit historialActualizado(ciclo,
                                  "Proceso generado: " +
                                      QString::number(pendiente.id) +
                                      " | Tamaño: " +
                                      QString::number(pendiente.tamano) +
                                      " KB | Cuanto: " +
                                      QString::number(pendiente.cuanto));
    }

    // Asignar memoria mediante Peor Ajuste
    if (memoria->asignar(pendiente)) {

        colaListos.push_back(pendiente);
        ultimoIngresado = pendiente;
        pend = false;

        emit historialActualizado(ciclo,
                                  "Proceso ingresado: " +
                                      QString::number(pendiente.id));

    } else {

        emit historialActualizado(ciclo,
                                  "Proceso en espera: " +
                                      QString::number(pendiente.id) +
                                      " | Tamaño: " +
                                      QString::number(pendiente.tamano) +
                                      " KB");
    }

    // Planificación Round Robin
    if (!colaListos.empty()) {

        Proceso p = colaListos.front();
        colaListos.pop_front();

        if (p.primerTurno == -1) {
            p.primerTurno = reloj;
        }

        quantumAnterior = p.cuanto;

        int usado = min(p.cuanto,
                        configuracion.cuantoSistema);

        quantumUtilizado = usado;

        p.cuanto -= usado;
        reloj += usado;

        memoria->actualizarCuanto(p.id, p.cuanto);

        ultimoAtendido = p;

        emit historialActualizado(ciclo,
                                  "Proceso atendido: " +
                                      QString::number(p.id) +
                                      " | Cuanto anterior: " +
                                      QString::number(quantumAnterior) +
                                      " | Cuanto utilizado: " +
                                      QString::number(quantumUtilizado) +
                                      " | Cuanto restante: " +
                                      QString::number(p.cuanto));

        // Comprobar si el proceso terminó
        if (p.cuanto == 0) {

            p.fin = reloj;
            ultimoTerminado = p;

            est.atendidos++;
            est.sumaRetorno += p.fin - p.llegada;
            est.sumaRespuesta += p.primerTurno - p.llegada;

            memoria->liberar(p.id);

            emit historialActualizado(ciclo,
                                      "Proceso terminado: " +
                                          QString::number(p.id) +
                                          " | Memoria liberada");

        } else {

            colaListos.push_back(p);

            emit historialActualizado(ciclo,
                                      "Proceso " +
                                          QString::number(p.id) +
                                          " regresó a la cola");
        }
    }

    enviarEstado();
}

QVariant PeorAjusteController::convertirProceso(
    const Proceso& p)
{
    if (p.id == 0) {
        return QVariant();
    }

    QVariantMap proceso;

    proceso["id"] = p.id;
    proceso["idProceso"] = p.id;
    proceso["tamano"] = p.tamano;
    proceso["cuanto"] = p.cuanto;

    return proceso;
}

void PeorAjusteController::enviarEstado()
{
    if (memoria == nullptr) {
        return;
    }

    QVariantMap estado;
    QVariantList bloques;
    QVariantList cola;

    estado["memoriaTotal"] = configuracion.memoriaTotal;
    estado["memoriaLibre"] = memoria->libreTotal();

    estado["ciclo"] = ciclo;
    estado["intervaloMS"] = configuracion.velocidadMS;
    estado["velocidadMS"] = configuracion.velocidadMS;
    estado["pausado"] = m_paused;
    estado["ejecutando"] = m_running;

    estado["procesoIngresado"] =
        convertirProceso(ultimoIngresado);

    if (ultimoAtendido.id != 0) {

        QVariantMap atendido =
            convertirProceso(ultimoAtendido).toMap();

        atendido["quantumAnterior"] = quantumAnterior;
        atendido["quantumUtilizado"] = quantumUtilizado;

        estado["procesoAtendido"] = atendido;

    } else {

        estado["procesoAtendido"] = QVariant();
    }

    estado["procesoTerminado"] =
        convertirProceso(ultimoTerminado);

    if (pend) {

        estado["procesoEspera"] =
            convertirProceso(pendiente);

    } else {

        estado["procesoEspera"] = QVariant();
    }

    // Obtener los bloques de memoria
    for (const auto& b : memoria->obtenerBloques()) {

        QVariantMap bloque;

        bloque["inicio"] = b.inicio;
        bloque["tamano"] = b.tamano;
        bloque["idProceso"] = b.idProceso;
        bloque["cuanto"] = b.cuanto;

        bloques.append(bloque);
    }

    // Obtener los procesos de la cola
    for (const auto& p : colaListos) {

        QVariantMap proceso;

        proceso["idProceso"] = p.id;
        proceso["tamano"] = p.tamano;
        proceso["cuanto"] = p.cuanto;

        cola.append(proceso);
    }

    estado["bloques"] = bloques;
    estado["cola"] = cola;

    QVariantMap estadisticas;

    int memoriaOcupada =
        configuracion.memoriaTotal - memoria->libreTotal();

    double respuestaPromedio =
        est.atendidos > 0
            ? double(est.sumaRespuesta) / est.atendidos
            : 0.0;

    double retornoPromedio =
        est.atendidos > 0
            ? double(est.sumaRetorno) / est.atendidos
            : 0.0;

    double porcentajeOcupacion =
        configuracion.memoriaTotal > 0
            ? 100.0 * memoriaOcupada / configuracion.memoriaTotal
            : 0.0;

    estadisticas["generados"] = contadorId;
    estadisticas["terminados"] = est.atendidos;
    estadisticas["respuestaPromedio"] = respuestaPromedio;
    estadisticas["retornoPromedio"] = retornoPromedio;

    estadisticas["procesosGenerados"] = contadorId;
    estadisticas["procesosTerminados"] = est.atendidos;
    estadisticas["promedioRespuesta"] = respuestaPromedio;
    estadisticas["promedioRetorno"] = retornoPromedio;

    estadisticas["memoriaLibre"] = memoria->libreTotal();
    estadisticas["memoriaOcupada"] = memoriaOcupada;
    estadisticas["porcentajeOcupacion"] = porcentajeOcupacion;

    estado["estadisticas"] = estadisticas;

    emit estadoActualizado(estado);
}
