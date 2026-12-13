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
    configuracion.velocidadMS = velocidadMS;

    memoria = new PeorAjuste(configuracion.memoriaTotal);

    reloj = 0;
    contadorId = 0;
    ciclo = 0;
    m_paused = false;
    pend = false;

    colaListos.clear();

    pendiente = Proceso{};
    ultimoIngresado = Proceso{};
    ultimoAtendido = Proceso{};
    ultimoTerminado = Proceso{};

    enviarEstado();

    timer.start(configuracion.velocidadMS);
}

void PeorAjusteController::finalizarSimulacion()
{
    timer.stop();
    if (m_paused) {
        m_paused = false;
        emit pausaChanged();
    }
}

void PeorAjusteController::togglePause()
{
    if (memoria == nullptr) return;
    m_paused = !m_paused;
    if (m_paused)
        timer.stop();
    else
        timer.start(configuracion.velocidadMS);
    emit pausaChanged();
}

void PeorAjusteController::speedUp()
{
    if (memoria == nullptr) return;
    configuracion.velocidadMS = std::max(100, configuracion.velocidadMS / 2);
    if (!m_paused) timer.start(configuracion.velocidadMS);
}

void PeorAjusteController::slowDown()
{
    if (memoria == nullptr) return;
    configuracion.velocidadMS = std::min(5000, configuracion.velocidadMS * 2);
    if (!m_paused) timer.start(configuracion.velocidadMS);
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
    if (memoria == nullptr) {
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
                                      QString::number(pendiente.tamano) + " KB");
    }

    // Planificación Round Robin
    if (!colaListos.empty()) {

        Proceso p = colaListos.front();
        colaListos.pop_front();

        if (p.primerTurno == -1) {
            p.primerTurno = reloj;
        }

        int usado = min(p.cuanto,
                        configuracion.cuantoSistema);

        p.cuanto -= usado;
        reloj += usado;

        memoria->actualizarCuanto(p.id, p.cuanto);

        ultimoAtendido = p;

        emit historialActualizado(ciclo,
                                  "Proceso atendido: " +
                                      QString::number(p.id) +
                                      " | Cuanto utilizado: " +
                                      QString::number(usado) +
                                      " | Cuanto restante: " +
                                      QString::number(p.cuanto));

        // Comprobar si el proceso terminó
        if (p.cuanto == 0) {

            p.fin = reloj;
            ultimoTerminado = p;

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

    estado["procesoIngresado"] =
        convertirProceso(ultimoIngresado);

    estado["procesoAtendido"] =
        convertirProceso(ultimoAtendido);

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

    emit estadoActualizado(estado);
}
