# libdolphinvcs on its own: the version control interface of KDE's Dolphin, which Files and
# the Dolphin plugins (Git, Subversion, ...) link. Built from the KDE Dolphin release named in
# the PKGBUILD, with the same name, version and ABI as Dolphin's own copy, so plugins built
# for Dolphin keep loading. The PKGBUILD copies this file in as CMakeLists.txt of a folder
# holding Dolphin's kversioncontrolplugin.h/.cpp and DolphinVcsConfig.cmake.in, and passes
# DOLPHIN_VERSION.
cmake_minimum_required(VERSION 3.16)
project(DolphinVcs VERSION ${DOLPHIN_VERSION} LANGUAGES CXX)

find_package(ECM 6.0 REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)
include(ECMSetupVersion)
include(ECMGenerateHeaders)
include(GenerateExportHeader)
include(CMakePackageConfigHelpers)

find_package(Qt6 6.4 CONFIG REQUIRED COMPONENTS Widgets)

ecm_setup_version(${DOLPHIN_VERSION} VARIABLE_PREFIX DOLPHINVCS
                  VERSION_HEADER "${CMAKE_CURRENT_BINARY_DIR}/dolphinvcs_version.h"
                  PACKAGE_VERSION_FILE "${CMAKE_CURRENT_BINARY_DIR}/DolphinVcsConfigVersion.cmake"
                  SOVERSION 6)

add_library(dolphinvcs SHARED)
target_sources(dolphinvcs PRIVATE kversioncontrolplugin.cpp)
generate_export_header(dolphinvcs BASE_NAME dolphinvcs)
target_include_directories(dolphinvcs PRIVATE "${CMAKE_CURRENT_BINARY_DIR}")
target_link_libraries(dolphinvcs PUBLIC Qt6::Widgets)
set_target_properties(dolphinvcs PROPERTIES
    VERSION ${DOLPHINVCS_VERSION}
    SOVERSION ${DOLPHINVCS_SOVERSION}
    EXPORT_NAME DolphinVcs
    AUTOMOC ON)
ecm_generate_headers(dolphinvcs_LIB_HEADERS
    HEADER_NAMES KVersionControlPlugin
    REQUIRED_HEADERS dolphinvcs_LIB_HEADERS)
target_include_directories(dolphinvcs INTERFACE "$<INSTALL_INTERFACE:${KDE_INSTALL_INCLUDEDIR}>")

install(TARGETS dolphinvcs EXPORT DolphinVcsTargets ${KDE_INSTALL_TARGETS_DEFAULT_ARGS})
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/dolphinvcs_export.h DESTINATION ${KDE_INSTALL_INCLUDEDIR})
install(FILES ${dolphinvcs_LIB_HEADERS} DESTINATION "${KDE_INSTALL_INCLUDEDIR}/Dolphin")
install(FILES "${CMAKE_CURRENT_BINARY_DIR}/dolphinvcs_version.h" DESTINATION "${KDE_INSTALL_INCLUDEDIR}/Dolphin")

set(CMAKECONFIG_INSTALL_DIR "${KDE_INSTALL_CMAKEPACKAGEDIR}/DolphinVcs")
configure_package_config_file("${CMAKE_CURRENT_SOURCE_DIR}/DolphinVcsConfig.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/DolphinVcsConfig.cmake"
    INSTALL_DESTINATION ${CMAKECONFIG_INSTALL_DIR})
install(FILES "${CMAKE_CURRENT_BINARY_DIR}/DolphinVcsConfig.cmake" "${CMAKE_CURRENT_BINARY_DIR}/DolphinVcsConfigVersion.cmake"
    DESTINATION "${CMAKECONFIG_INSTALL_DIR}")
install(EXPORT DolphinVcsTargets DESTINATION "${CMAKECONFIG_INSTALL_DIR}" FILE DolphinVcsTargets.cmake)
