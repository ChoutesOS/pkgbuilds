# ChoutesOS shell: the org.choutes.shell QML module and the taskbar's quick settings
# (network, volume, battery; Wi-Fi, Bluetooth and the other tiles a click away),
# the ChoutesOS start menu, and the clock with the notifications (its own pop-ups and list).
# Adapted from open-source work by techoraye (GPL-3.0-or-later); see CREDITS.md.
cmake_minimum_required(VERSION 3.22)
project(choutes-shell LANGUAGES CXX)

set(QT_MIN_VERSION "6.8.0")
set(KF6_MIN_VERSION "6.18.0")
set(PLASMA_MIN_VERSION "6.6.0")

find_package(ECM ${KF6_MIN_VERSION} REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
include(KDEInstallDirs6)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)
include(ECMQmlModule)
include(FeatureSummary)

find_package(Qt6 ${QT_MIN_VERSION} REQUIRED COMPONENTS Core Gui Qml Quick DBus)
find_package(KF6 ${KF6_MIN_VERSION} REQUIRED COMPONENTS Config CoreAddons GlobalAccel KIO Service WindowSystem Package)
find_package(Plasma ${PLASMA_MIN_VERSION} REQUIRED)
find_package(PlasmaActivitiesStats ${PLASMA_MIN_VERSION} REQUIRED)

set(QT_QML_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/qml")
add_subdirectory(lib)

add_subdirectory(plasmoids/org.choutes.clock)
foreach(_id org.choutes.quicksettings org.choutes.start)
    install(DIRECTORY plasmoids/${_id}/ DESTINATION ${KDE_INSTALL_DATADIR}/plasma/plasmoids/${_id})
endforeach()

# ChoutesOS's own small icons shared by the applets (the cross of the close buttons)
install(FILES icons/close.svg DESTINATION ${KDE_INSTALL_DATADIR}/choutes/shell)

feature_summary(WHAT ALL FATAL_ON_MISSING_REQUIRED_PACKAGES)
