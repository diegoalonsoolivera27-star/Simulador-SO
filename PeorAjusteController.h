#pragma once

#include <QObject>
#include <QTimer>
#include <QVariant>
#include <QVariantList>
#include <QVariantMap>
#include <QString>
#include <deque>
#include "Config.h"
#include "PeorAjuste.h"

using namespace std;

class PeorAjusteController : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool paused READ paused NOTIFY pausaChanged)

private:
    PeorAjuste* memoria = nullptr;
    QTimer timer;
    config configuracion{};
    Estadisticas est{};
    deque<Proceso> colaListos;

    Proceso pendiente{};
    Proceso ultimoIngresado{};
    Proceso ultimoAtendido{};
    Proceso ultimoTerminado{};

    bool pend = false;
    int reloj = 0;
    int contadorId = 0;
    int ciclo = 0;
    int quantumAnterior = 0;
    int quantumUtilizado = 0;
    bool m_paused = false;
    bool m_running = false;

    Proceso generarProceso();
    void ejecutarCiclo();
    void enviarEstado();
    QVariant convertirProceso(const Proceso& p);

public:
    PeorAjusteController(QObject* parent = nullptr);
    ~PeorAjusteController();

    Q_INVOKABLE void iniciarSimulacion(int memoriaTotal, int tamMaxPro,
                                       int cuantoMaxPro, int cuantoSistema, int velocidadMS);
    Q_INVOKABLE void finalizarSimulacion();
    Q_INVOKABLE void togglePause();
    Q_INVOKABLE void speedUp();
    Q_INVOKABLE void slowDown();

    bool paused() const { return m_paused; }

signals:
    void pausaChanged();
    void estadoActualizado(QVariantMap estado);
    void historialActualizado(int numeroCiclo, QString descripcion);
};

