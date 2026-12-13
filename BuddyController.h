#pragma once
#include <QObject>
#include <QVariantList>
#include <QString>
#include <QTimer>
#include <deque>
#include <memory>
#include <vector>

class Buddy;

class BuddyController : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList memoryBlocks READ memoryBlocks NOTIFY stateChanged)
    Q_PROPERTY(QVariantList readyQueue READ readyQueue NOTIFY stateChanged)
    Q_PROPERTY(QVariantList processes READ processes NOTIFY stateChanged)
    Q_PROPERTY(QVariantList statistics READ statistics NOTIFY stateChanged)
    Q_PROPERTY(QVariantList history READ history NOTIFY stateChanged)
    Q_PROPERTY(int memoryTotalKb READ memoryTotalKb NOTIFY stateChanged)
    Q_PROPERTY(int memoryFreeKb READ memoryFreeKb NOTIFY stateChanged)
    Q_PROPERTY(int currentProcessId READ currentProcessId NOTIFY stateChanged)
    Q_PROPERTY(int currentQuantumUsed READ currentQuantumUsed NOTIFY stateChanged)
    Q_PROPERTY(int systemQuantum READ systemQuantum NOTIFY stateChanged)
    Q_PROPERTY(QString currentEvent READ currentEvent NOTIFY stateChanged)
    Q_PROPERTY(int stepNumber READ stepNumber NOTIFY stateChanged)
    Q_PROPERTY(int stepCount READ stepCount NOTIFY stateChanged)
    Q_PROPERTY(bool running READ running NOTIFY stateChanged)
    Q_PROPERTY(bool generating READ generating NOTIFY stateChanged)
    Q_PROPERTY(bool paused READ paused NOTIFY stateChanged)
    Q_PROPERTY(bool canGoPrevious READ canGoPrevious NOTIFY stateChanged)
    Q_PROPERTY(bool canGoNext READ canGoNext NOTIFY stateChanged)
    Q_PROPERTY(int intervalMs READ intervalMs NOTIFY stateChanged)
public:
    explicit BuddyController(QObject *parent = nullptr);
    ~BuddyController() override;
    QVariantList memoryBlocks() const;
    QVariantList readyQueue() const;
    QVariantList processes() const;
    QVariantList statistics() const;
    QVariantList history() const;
    int memoryTotalKb() const;
    int memoryFreeKb() const;
    int currentProcessId() const;
    int currentQuantumUsed() const;
    int systemQuantum() const;
    QString currentEvent() const;
    int stepNumber() const;
    int stepCount() const;
    bool running() const;
    bool generating() const;
    bool paused() const;
    bool canGoPrevious() const;
    bool canGoNext() const;
    int intervalMs() const;
    Q_INVOKABLE void start(int memoryKb, int maxProcessKb, int maxProcessQuantum, int systemQuantum, int intervalMs);
    Q_INVOKABLE void stopGeneration();
    Q_INVOKABLE void togglePause();
    Q_INVOKABLE void previousStep();
    Q_INVOKABLE void nextStep();
    Q_INVOKABLE void goToStep(int index);
    Q_INVOKABLE void speedUp();
    Q_INVOKABLE void slowDown();
signals:
    void stateChanged();
private slots:
    void advanceSimulation();
private:
    struct ProcessState {
        int id = 0;
        int size = 0;
        int quantum = 0;
        int initialQuantum = 0;
        int arrival = 0;
        int firstTurn = -1;
        int finish = -1;
        QString status = QStringLiteral("Pendiente");
    };
    struct Frame {
        QVariantList blocks;
        QVariantList queue;
        QVariantList processes;
        QVariantList statistics;
        int total = 0;
        int free = 0;
        int processId = 0;
        int quantumUsed = 0;
        QString event;
    };
    void recordFrame(const QString &event, int processId = 0, int quantumUsed = 0);
    void finishIfDrained();
    QTimer m_timer;
    std::unique_ptr<Buddy> m_memory;
    std::deque<ProcessState> m_ready;
    std::vector<ProcessState> m_processes;
    std::vector<Frame> m_history;
    ProcessState m_pending;
    bool m_hasPending = false;
    int m_cursor = -1;
    int m_memoryTotal = 0;
    int m_maxProcessKb = 1;
    int m_maxProcessQuantum = 1;
    int m_systemQuantum = 1;
    int m_intervalMs = 1200;
    int m_clock = 0;
    int m_nextId = 0;
    bool m_running = false;
    bool m_generating = false;
    bool m_paused = false;
    bool m_splitActive = false;
    int m_splitAddress = 0;
    int m_splitSourceSize = 0;
    int m_splitTargetSize = 0;
    int m_splitStage = 0;
    int m_splitCount = 0;
};

