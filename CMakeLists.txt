cmake_minimum_required(VERSION 3.16)

project(SistemasOperativos VERSION 0.1 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 REQUIRED COMPONENTS Quick)
qt_standard_project_setup(REQUIRES 6.10)

qt_add_executable(appSistemasOperativos
    main.cpp
    BuddyController.cpp
    BuddyController.h
    PeorAjusteController.h
    PeorAjusteController.cpp
    PeorAjuste.h
)

qt_add_qml_module(appSistemasOperativos
    URI SistemasOperativos
    QML_FILES
        Main.qml
        PeorAjuste.qml
        BuddySystem.qml
)

target_include_directories(appSistemasOperativos PRIVATE Simulacion)

set_target_properties(appSistemasOperativos PROPERTIES
    MACOSX_BUNDLE TRUE
    WIN32_EXECUTABLE TRUE
)

target_link_libraries(appSistemasOperativos PRIVATE Qt6::Quick)

