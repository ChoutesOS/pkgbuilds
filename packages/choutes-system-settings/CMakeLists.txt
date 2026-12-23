# The QML module org.choutes.settings: KcmView, for KDE settings modules inside Settings.
# SPDX-License-Identifier: GPL-3.0-or-later
cmake_minimum_required(VERSION 3.22)
project(choutes-system-settings LANGUAGES CXX)

find_package(Qt6 6.6 REQUIRED COMPONENTS Qml Quick Widgets)
find_package(KF6KCMUtils 6.0 REQUIRED)
find_package(KF6CoreAddons 6.0 REQUIRED)
qt_standard_project_setup(REQUIRES 6.6)

set(QML_DIR "${CMAKE_CURRENT_BINARY_DIR}/org/choutes/settings")
qt_add_qml_module(choutessettings
    URI org.choutes.settings
    VERSION 1.0
    PLUGIN_TARGET choutessettings
    OUTPUT_DIRECTORY "${QML_DIR}"
    SOURCES kcmview.cpp kcmview.h)
target_link_libraries(choutessettings PRIVATE
    Qt6::Quick Qt6::Widgets KF6::KCMUtils KF6::KCMUtilsQuick KF6::KCMUtilsCore KF6::CoreAddons)

set(INSTALL_DIR "lib/qt6/qml/org/choutes/settings")
install(TARGETS choutessettings LIBRARY DESTINATION "${INSTALL_DIR}")
install(FILES "${QML_DIR}/qmldir" "${QML_DIR}/choutessettings.qmltypes" DESTINATION "${INSTALL_DIR}")
