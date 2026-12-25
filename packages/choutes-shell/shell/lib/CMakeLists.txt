# org.choutes.shell: what every part of the shell builds on. The options
# (ShellSettings over choutesshellrc), the shell's tokens and easing curves,
# global shortcuts, starting apps and Settings pages, Choutes Update's state,
# "Recently added", the unread counts applications publish about
# themselves (com.canonical.Unity.LauncherEntry, the taskbar badges), and
# the QML pieces drawn the Choutes way (acrylic surfaces, panel buttons,
# menus, tooltips, sliders, toggle tiles).
# Colours and type come from org.choutes.ui (theme/qml, in choutes-style).

find_package(PlasmaActivities ${PLASMA_MIN_VERSION} REQUIRED)
find_package(KF6 ${KF6_MIN_VERSION} REQUIRED COMPONENTS JobWidgets)

# The C++ part. The plugin and the tests each build it: Qt cannot make
# a shared plugin out of a static library, and the tests need the classes
# without loading a plugin.
set(_choutes_shell_lib_sources
    cpp/shellsettings.cpp
    cpp/updatestate.cpp
    cpp/recentlyadded.cpp
    cpp/launcher.cpp
    cpp/globalshortcut.cpp
    cpp/motion.cpp
    cpp/blurbehind.cpp
    cpp/appjumplist.cpp
    cpp/activeoutput.cpp
    cpp/launcherentry.cpp
    cpp/volumechime.cpp)
set(_choutes_shell_lib_libs
    Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick Qt6::DBus
    KF6::ConfigCore KF6::GlobalAccel KF6::KIOGui KF6::JobWidgets KF6::Service KF6::WindowSystem
    Plasma::Activities Plasma::ActivitiesStats)

# Every file sits at the root of the module.
set(_choutes_shell_lib_qml
    ShellTokens.qml
    AcrylicSurface.qml
    PanelButton.qml
    EdgeReach.qml
    ChoutesMenu.qml
    ChoutesMenuItem.qml
    ChoutesMenuSeparator.qml
    ChoutesSlider.qml
    ChoutesToggleTile.qml
    ChoutesTooltip.qml
    TooltipWarmth.qml
    PanelMenu.qml
    BarEdge.js)
set(_choutes_shell_lib_qml_files "")
foreach(_file IN LISTS _choutes_shell_lib_qml)
    set_source_files_properties(qml/${_file} PROPERTIES QT_RESOURCE_ALIAS ${_file})
    list(APPEND _choutes_shell_lib_qml_files qml/${_file})
endforeach()
set_source_files_properties(qml/ShellTokens.qml qml/TooltipWarmth.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_library(choutesshellplugin MODULE)
# QML looks for lib<name>.so; KDE's settings drop the prefix of modules
set_target_properties(choutesshellplugin PROPERTIES PREFIX "lib")
target_include_directories(choutesshellplugin PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/cpp)
target_link_libraries(choutesshellplugin PRIVATE ${_choutes_shell_lib_libs})

qt_add_qml_module(choutesshellplugin
    URI org.choutes.shell
    VERSION 1.0
    PLUGIN_TARGET choutesshellplugin
    CLASS_NAME ChoutesShellPlugin
    DEPENDENCIES QtQuick
    OPTIONAL_IMPORTS org.choutes.ui org.kde.kirigami
    SOURCES ${_choutes_shell_lib_sources}
    QML_FILES ${_choutes_shell_lib_qml_files})

install(TARGETS choutesshellplugin DESTINATION ${KDE_INSTALL_QMLDIR}/org/choutes/shell)
install(FILES
    ${CMAKE_BINARY_DIR}/qml/org/choutes/shell/qmldir
    ${CMAKE_BINARY_DIR}/qml/org/choutes/shell/choutesshellplugin.qmltypes
    DESTINATION ${KDE_INSTALL_QMLDIR}/org/choutes/shell)

install(FILES choutesshellrc DESTINATION ${KDE_INSTALL_CONFDIR})
