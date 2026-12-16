#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>

#include "BuddyController.h"
#include "PeorAjusteController.h"

int main(int argc, char *argv[]) {
    QGuiApplication app(argc, argv);
    QQmlApplicationEngine engine;

    BuddyController simulator;
    PeorAjusteController peorAjusteController;

    engine.rootContext()->setContextProperty("simulator", &simulator);
    engine.rootContext()->setContextProperty(
        "peorAjusteController",
        &peorAjusteController
    );

    engine.loadFromModule("SistemasOperativos", "Main");

    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}