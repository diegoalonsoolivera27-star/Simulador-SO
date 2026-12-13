#include "BuddyController.h"
#include <algorithm>
#include <random>
#include <utility>
#include <QStringList>
#include <QVariantMap>
#include "Buddy.h"

BuddyController::BuddyController(QObject *parent) : QObject(parent) {
    connect(&m_timer, &QTimer::timeout, this, &BuddyController::advanceSimulation);
}
BuddyController::~BuddyController() = default;

QVariantList BuddyController::memoryBlocks() const {
    return m_cursor >= 0 && m_cursor < int(m_history.size()) ? m_history[size_t(m_cursor)].blocks : QVariantList{};
}
QVariantList BuddyController::readyQueue() const {
    return m_cursor >= 0 && m_cursor < int(m_history.size()) ? m_history[size_t(m_cursor)].queue : QVariantList{};
}
QVariantList BuddyController::processes() const {
    return m_cursor >= 0 && m_cursor < int(m_history.size()) ? m_history[size_t(m_cursor)].processes : QVariantList{};
}
QVariantList BuddyController::statistics() const {
    return m_cursor >= 0 && m_cursor < int(m_history.size()) ? m_history[size_t(m_cursor)].statistics : QVariantList{};
}
QVariantList BuddyController::history() const {
    QVariantList result;
    result.reserve(static_cast<qsizetype>(m_history.size()));
    for (size_t i = 0; i < m_history.size(); ++i) {
        const Frame &frame = m_history[i];
        QVariantMap item;
        item.insert(QStringLiteral("index"), static_cast<int>(i));
        item.insert(QStringLiteral("step"), static_cast<int>(i) + 1);
        item.insert(QStringLiteral("event"), frame.event);
        item.insert(QStringLiteral("total"), frame.total);
        item.insert(QStringLiteral("free"), frame.free);
        item.insert(QStringLiteral("processId"), frame.processId);
        item.insert(QStringLiteral("quantumUsed"), frame.quantumUsed);
        item.insert(QStringLiteral("blocks"), frame.blocks);
        item.insert(QStringLiteral("queue"), frame.queue);
        item.insert(QStringLiteral("processes"), frame.processes);
        result.append(item);
    }
    return result;
}
int BuddyController::memoryTotalKb() const { return m_cursor >= 0 && m_cursor < int(m_history.size()) ? m_history[size_t(m_cursor)].total : m_memoryTotal; }
int BuddyController::memoryFreeKb() const { return m_cursor >= 0 && m_cursor < int(m_history.size()) ? m_history[size_t(m_cursor)].free : m_memoryTotal; }
int BuddyController::currentProcessId() const { return m_cursor >= 0 && m_cursor < int(m_history.size()) ? m_history[size_t(m_cursor)].processId : 0; }
int BuddyController::currentQuantumUsed() const { return m_cursor >= 0 && m_cursor < int(m_history.size()) ? m_history[size_t(m_cursor)].quantumUsed : 0; }
int BuddyController::systemQuantum() const { return m_systemQuantum; }
QString BuddyController::currentEvent() const { return m_cursor >= 0 && m_cursor < int(m_history.size()) ? m_history[size_t(m_cursor)].event : QString{}; }
int BuddyController::stepNumber() const { return m_cursor + 1; }
int BuddyController::stepCount() const { return int(m_history.size()); }
bool BuddyController::running() const { return m_running; }
bool BuddyController::generating() const { return m_generating; }
bool BuddyController::paused() const { return m_paused; }
bool BuddyController::canGoPrevious() const { return !m_running && m_cursor > 0; }
bool BuddyController::canGoNext() const { return !m_running && m_cursor >= 0 && m_cursor + 1 < int(m_history.size()); }
int BuddyController::intervalMs() const { return m_intervalMs; }

void BuddyController::start(int memoryKb, int maxProcessKb, int maxProcessQuantum, int systemQuantum, int intervalMs) {
    m_timer.stop();
    if (memoryKb <= 0 || maxProcessKb <= 0 || maxProcessKb > memoryKb ||
        maxProcessQuantum <= 0 || systemQuantum <= 0 || systemQuantum > maxProcessQuantum)
        return;
    m_memory = std::make_unique<Buddy>(memoryKb);
    m_ready.clear();
    m_processes.clear();
    m_history.clear();
    m_cursor = -1;
    m_hasPending = false;
    m_splitActive = false;
    m_splitAddress = 0;
    m_splitSourceSize = 0;
    m_splitTargetSize = 0;
    m_splitStage = 0;
    m_splitCount = 0;
    m_memoryTotal = memoryKb;
    m_maxProcessKb = maxProcessKb;
    m_maxProcessQuantum = maxProcessQuantum;
    m_systemQuantum = systemQuantum;
    m_intervalMs = std::max(100, intervalMs);
    m_clock = 0;
    m_nextId = 0;
    m_generating = true;
    m_paused = false;
    m_running = true;
    recordFrame(QStringLiteral("Simulación iniciada."));
    m_timer.start(m_intervalMs);
}
void BuddyController::stopGeneration() {
    if (!m_running || !m_generating) return;
    m_generating = false;
    m_timer.stop();
    m_running = false;
    m_paused = false;
    recordFrame(QStringLiteral("Simulación detenida. Usa las flechas para revisar los pasos guardados."));
}
void BuddyController::togglePause() {
    if (!m_running) return;
    m_paused = !m_paused;
    if (m_paused) m_timer.stop();
    else m_timer.start(m_intervalMs);
    emit stateChanged();
}
void BuddyController::previousStep() {
    if (canGoPrevious()) { --m_cursor; emit stateChanged(); }
}
void BuddyController::nextStep() {
    if (canGoNext()) { ++m_cursor; emit stateChanged(); }
}
void BuddyController::goToStep(int index) {
    if (!m_running && index >= 0 && index < int(m_history.size())) {
        m_cursor = index;
        emit stateChanged();
    }
}
void BuddyController::speedUp() {
    if (!m_running) return;
    m_intervalMs = std::max(100, m_intervalMs / 2);
    m_timer.setInterval(m_intervalMs);
    if (!m_paused) m_timer.start();
    emit stateChanged();
}
void BuddyController::slowDown() {
    if (!m_running) return;
    m_intervalMs = std::min(5000, m_intervalMs * 2);
    m_timer.setInterval(m_intervalMs);
    if (!m_paused) m_timer.start();
    emit stateChanged();
}

void BuddyController::recordFrame(const QString &event, int processId, int quantumUsed) {
    Frame f;
    f.total = m_memoryTotal;
    f.free = m_memory ? m_memory->libreTotal() : m_memoryTotal;
    f.processId = processId;
    f.quantumUsed = quantumUsed;
    f.event = event;

    if (m_memory) {
        const auto blocks = m_memory->bloquesVisuales();
        auto appendBlock = [&f](int address, int size, bool occupied, int id,
                                int requested, int remaining, const QString &phase,
                                const QString &label) {
            QVariantMap item;
            item.insert(QStringLiteral("address"), address);
            item.insert(QStringLiteral("size"), size);
            item.insert(QStringLiteral("occupied"), occupied);
            item.insert(QStringLiteral("processId"), id);
            item.insert(QStringLiteral("requested"), requested);
            item.insert(QStringLiteral("remaining"), remaining);
            item.insert(QStringLiteral("phase"), phase);
            item.insert(QStringLiteral("label"), label);
            f.blocks.append(item);
        };

        for (const BloqueVisual &b : blocks) {
            if (m_splitActive && !b.ocupado && b.direccion == m_splitAddress
                && b.tamano == m_splitSourceSize) {
                if (m_splitStage == 0) {
                    appendBlock(b.direccion, b.tamano, false, m_pending.id,
                                m_pending.size, m_pending.quantum, QStringLiteral("selected"),
                                QStringLiteral("P%1 necesita %2 KB").arg(m_pending.id).arg(m_pending.size));
                    continue;
                }

                int activeAddress = m_splitAddress;
                int activeSize = m_splitSourceSize;
                std::vector<std::pair<int, int>> buddies;
                for (int i = 0; i < m_splitStage; ++i) {
                    const int half = activeSize / 2;
                    buddies.emplace_back(activeAddress + half, half);
                    activeSize = half;
                }

                const bool targetReached = m_splitStage >= m_splitCount;
                appendBlock(activeAddress, activeSize, false, m_pending.id,
                            m_pending.size, m_pending.quantum,
                            targetReached ? QStringLiteral("target") : QStringLiteral("splitting"),
                            targetReached
                                ? QStringLiteral("Bloque para P%1 · %2 KB").arg(m_pending.id).arg(activeSize)
                                : QStringLiteral("Dividir · %1 KB").arg(activeSize));
                for (auto it = buddies.rbegin(); it != buddies.rend(); ++it) {
                    appendBlock(it->first, it->second, false, 0, 0, 0,
                                QStringLiteral("buddy"),
                                QStringLiteral("Buddy libre · %1 KB").arg(it->second));
                }
            } else {
                appendBlock(b.direccion, b.tamano, b.ocupado, b.idProceso,
                            b.tamanoSolicitado, b.cuantoRestante,
                            b.ocupado ? QStringLiteral("occupied") : QStringLiteral("free"),
                            b.ocupado
                                ? QStringLiteral("P%1 · bloque %2 KB").arg(b.idProceso).arg(b.tamano)
                                : QStringLiteral("Libre · %1 KB").arg(b.tamano));
            }
        }
    }

    for (const ProcessState &p : m_ready) {
        QVariantMap item;
        item.insert(QStringLiteral("id"), p.id);
        item.insert(QStringLiteral("size"), p.size);
        item.insert(QStringLiteral("quantum"), p.quantum);
        f.queue.append(item);
    }
    int completed = 0;
    long responseTotal = 0;
    long turnaroundTotal = 0;
    for (const ProcessState &p : m_processes) {
        QVariantMap item;
        item.insert(QStringLiteral("id"), p.id);
        item.insert(QStringLiteral("size"), p.size);
        item.insert(QStringLiteral("initialQuantum"), p.initialQuantum);
        item.insert(QStringLiteral("remaining"), p.quantum);
        item.insert(QStringLiteral("status"), p.status);
        item.insert(QStringLiteral("arrival"), p.arrival);
        item.insert(QStringLiteral("firstTurn"), p.firstTurn);
        item.insert(QStringLiteral("finish"), p.finish);
        f.processes.append(item);
        if (p.finish >= 0 && p.firstTurn >= 0) {
            ++completed;
            responseTotal += p.firstTurn - p.arrival;
            turnaroundTotal += p.finish - p.arrival;
        }
    }
    auto addStatistic = [&f](const QString &title, const QString &value) {
        f.statistics.append(QVariantMap{{QStringLiteral("title"), title},
                                        {QStringLiteral("value"), value}});
    };
    addStatistic(QStringLiteral("Procesos creados"), QString::number(m_processes.size()));
    addStatistic(QStringLiteral("Procesos terminados"), QString::number(completed));
    addStatistic(QStringLiteral("Respuesta promedio"),
                 completed ? QStringLiteral("%1 ciclos").arg(double(responseTotal) / completed, 0, 'f', 1)
                           : QStringLiteral("Sin procesos terminados"));
    addStatistic(QStringLiteral("Retorno promedio"),
                 completed ? QStringLiteral("%1 ciclos").arg(double(turnaroundTotal) / completed, 0, 'f', 1)
                           : QStringLiteral("Sin procesos terminados"));
    const int usedMemory = m_memoryTotal - f.free;
    const double utilization = m_memoryTotal > 0 ? 100.0 * usedMemory / m_memoryTotal : 0.0;
    addStatistic(QStringLiteral("Memoria ocupada"),
                 QStringLiteral("%1 KB · %2%").arg(usedMemory).arg(utilization, 0, 'f', 1));
    m_history.push_back(f);
    m_cursor = int(m_history.size()) - 1;
    emit stateChanged();
}

void BuddyController::advanceSimulation() {
    if (!m_running || !m_memory) return;
    static std::mt19937 rng(std::random_device{}());
    QStringList events;

    if (m_splitActive) {
        if (m_splitStage < m_splitCount) {
            const int currentSize = m_splitSourceSize >> m_splitStage;
            const int halfSize = currentSize / 2;
            ++m_splitStage;
            recordFrame(QStringLiteral("Buddy divide un bloque de %1 KB en dos buddies de %2 KB.")
                        .arg(currentSize).arg(halfSize));
            return;
        }

        Proceso p{};
        p.id = m_pending.id;
        p.tamano = m_pending.size;
        p.cuanto = m_pending.quantum;
        p.llegada = m_pending.arrival;
        p.primerTurno = m_pending.firstTurn;
        p.fin = m_pending.finish;
        if (m_memory->asignar(p)) {
            m_ready.push_back(m_pending);
            for (ProcessState &known : m_processes) {
                if (known.id == p.id) {
                    known.status = QStringLiteral("Listo");
                    break;
                }
            }
            m_hasPending = false;
            m_splitActive = false;
            recordFrame(QStringLiteral("P%1 recibió su bloque de %2 KB.")
                        .arg(p.id).arg(m_splitTargetSize));
            finishIfDrained();
        } else {
            m_splitActive = false;
            for (ProcessState &known : m_processes) {
                if (known.id == p.id) {
                    known.status = QStringLiteral("Error de asignación");
                    break;
                }
            }
            recordFrame(QStringLiteral("No se pudo asignar el bloque a P%1.").arg(p.id));
        }
        return;
    }

    if (m_generating && !m_hasPending) {
        m_pending.id = ++m_nextId;
        m_pending.size = std::uniform_int_distribution<int>(1, m_maxProcessKb)(rng);
        m_pending.quantum = std::uniform_int_distribution<int>(1, m_maxProcessQuantum)(rng);
        m_pending.initialQuantum = m_pending.quantum;
        m_pending.arrival = m_clock;
        m_pending.firstTurn = -1;
        m_pending.finish = -1;
        m_pending.status = QStringLiteral("Esperando asignación");
        m_hasPending = true;
        m_processes.push_back(m_pending);
        events.append(QStringLiteral("Llegó P%1: pidió %2 KB y requiere %3 ciclos.")
                      .arg(m_pending.id).arg(m_pending.size).arg(m_pending.quantum));
    }

    if (m_hasPending) {
        int address = 0;
        int sourceSize = 0;
        int targetSize = 0;
        if (!m_memory->planificar(m_pending.size, address, sourceSize, targetSize)) {
            m_processes.back().status = QStringLiteral("Esperando memoria");
            events.append(QStringLiteral("P%1 espera a que se libere memoria.").arg(m_pending.id));
        } else if (sourceSize > targetSize) {
            m_processes.back().status = QStringLiteral("Dividiendo bloque Buddy");
            m_splitActive = true;
            m_splitAddress = address;
            m_splitSourceSize = sourceSize;
            m_splitTargetSize = targetSize;
            m_splitStage = 0;
            m_splitCount = 0;
            for (int size = sourceSize; size > targetSize; size /= 2)
                ++m_splitCount;
            recordFrame(events.join(QStringLiteral(" "))
                        + QStringLiteral(" Buddy seleccionó un bloque de %1 KB para dividirlo hasta %2 KB.")
                          .arg(sourceSize).arg(targetSize));
            return;
        } else {
            Proceso p{};
            p.id = m_pending.id;
            p.tamano = m_pending.size;
            p.cuanto = m_pending.quantum;
            p.llegada = m_pending.arrival;
            p.primerTurno = m_pending.firstTurn;
            p.fin = m_pending.finish;
            if (m_memory->asignar(p)) {
                m_ready.push_back(m_pending);
                m_processes.back().status = QStringLiteral("Listo");
                events.append(QStringLiteral("P%1 recibió un bloque Buddy de %2 KB.")
                              .arg(p.id).arg(targetSize));
                m_hasPending = false;
            } else {
                events.append(QStringLiteral("P%1 espera a que se libere memoria.").arg(p.id));
            }
        }
    }

    int activeId = 0;
    int used = 0;
    if (!m_ready.empty()) {
        ProcessState p = m_ready.front();
        m_ready.pop_front();
        activeId = p.id;
        if (p.firstTurn < 0) p.firstTurn = m_clock;
        for (ProcessState &known : m_processes) {
            if (known.id == p.id) {
                if (known.firstTurn < 0) known.firstTurn = p.firstTurn;
                known.status = QStringLiteral("En ejecución");
                break;
            }
        }
        used = std::min(m_systemQuantum, p.quantum);
        const int quantumBefore = p.quantum;
        p.quantum -= used;
        m_clock += used;
        m_memory->actualizarCuanto(p.id, p.quantum);
        if (p.quantum == 0) {
            p.finish = m_clock;
            m_memory->liberar(p.id);
            for (ProcessState &known : m_processes) {
                if (known.id == p.id) {
                    known.quantum = 0;
                    known.finish = p.finish;
                    known.status = QStringLiteral("Terminado");
                    break;
                }
            }
            events.append(QStringLiteral("Round Robin: P%1 tenía %2 ciclos; usó %3 de quantum (límite del sistema: %4) y terminó. Liberó su bloque.")
                          .arg(p.id).arg(quantumBefore).arg(used).arg(m_systemQuantum));
        } else {
            m_ready.push_back(p);
            for (ProcessState &known : m_processes) {
                if (known.id == p.id) {
                    known.quantum = p.quantum;
                    known.firstTurn = p.firstTurn;
                    known.status = QStringLiteral("Listo · regresa a la cola");
                    break;
                }
            }
            events.append(QStringLiteral("Round Robin: P%1 tenía %2 ciclos; usó %3 de quantum (límite del sistema: %4), le quedan %5 y vuelve al final de la cola.")
                          .arg(p.id).arg(quantumBefore).arg(used).arg(m_systemQuantum).arg(p.quantum));
        }
    }
    if (events.isEmpty()) events.append(QStringLiteral("Esperando procesos."));
    recordFrame(events.join(QStringLiteral(" ")), activeId, used);
    finishIfDrained();
}

void BuddyController::finishIfDrained() {
    if (!m_generating && m_ready.empty() && !m_hasPending && !m_splitActive && m_running) {
        m_timer.stop();
        m_running = false;
        m_paused = false;
        recordFrame(QStringLiteral("Simulación terminada. Usa las flechas para revisar los pasos."));
    }
}

