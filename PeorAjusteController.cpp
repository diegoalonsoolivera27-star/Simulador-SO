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

void PeorAjusteController::iniciarSimulacion(int memoriaTotal,
    int tamMaxPro, int cuantoMaxPro, int cuantoSistema, int velocidadMS)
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
    if (!m_running) return;
    m_paused = !m_paused;
    if (m_paused)
        timer.stop();
    else
        timer.start(configuracion.velocidadMS);
    emit pausaChanged();
}

void PeorAjusteController::speedUp()
{
    if (!m_running) return;
    configuracion.velocidadMS = std::max(100, configuracion.velocidadMS / 2);
    timer.setInterval(configuracion.velocidadMS);
    enviarEstado();
}

void PeorAjusteController::slowDown()
{
    if (!m_running) return;
    configuracion.velocidadMS = std::min(5000, configuracion.velocidadMS * 2);
    timer.setInterval(configuracion.velocidadMS);
    enviarEstado();
}
