cmake_minimum_required(VERSION 3.22)
project(choutes-settings VERSION 1.0 LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(ECM 6.0 REQUIRED NO_MODULE)
list(APPEND CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)
include(FeatureSummary)

find_package(Qt6 6.6 REQUIRED COMPONENTS Core Gui Widgets Qml Quick QuickControls2 DBus Multimedia Network Test)
# put the QML module under qrc:/qt/qml, where the engine looks for it
qt_policy(SET QTP0001 NEW)
find_package(KF6 6.0 REQUIRED COMPONENTS
    CoreAddons I18n KCMUtils Kirigami Config DBusAddons KIO Solid Notifications
    WindowSystem NetworkManagerQt BluezQt)
find_package(KF6Screen REQUIRED)
find_package(KF6PulseAudioQt REQUIRED)
find_package(packagekitqt6 REQUIRED)
find_package(PkgConfig REQUIRED)
find_package(LayerShellQt REQUIRED)
pkg_check_modules(Flatpak REQUIRED IMPORTED_TARGET flatpak)

# The helpers live where the polkit actions and the pages name them,
# /usr/libexec/choutes-settings, whatever the multiarch layout says.
set(CHOUTES_LIBEXECDIR ${CMAKE_INSTALL_PREFIX}/libexec/choutes-settings)

# Every page of Settings is a file dropped in a folder, and the build
# finds it: a page, a backend, a helper, an icon or a test never needs
# a line in this file.
file(GLOB_RECURSE CHOUTES_QML_FILES CONFIGURE_DEPENDS RELATIVE ${CMAKE_CURRENT_SOURCE_DIR} src/qml/*.qml src/qml/*.js)
file(GLOB CHOUTES_SOURCES CONFIGURE_DEPENDS src/*.cpp)
list(REMOVE_ITEM CHOUTES_SOURCES ${CMAKE_CURRENT_SOURCE_DIR}/src/main.cpp)
file(GLOB CHOUTES_UI_SOURCES CONFIGURE_DEPENDS src/ui/*.cpp)
file(GLOB CHOUTES_BACKEND_SOURCES CONFIGURE_DEPENDS src/backends/*.cpp)
file(GLOB CHOUTES_SEARCH_SOURCES CONFIGURE_DEPENDS src/search/*.cpp)
file(GLOB CHOUTES_RUNNER_SOURCES CONFIGURE_DEPENDS src/runner/*.cpp)
file(GLOB CHOUTES_TEST_SOURCES CONFIGURE_DEPENDS tests/test_*.cpp)
file(GLOB CHOUTES_TEST_SCRIPTS CONFIGURE_DEPENDS tests/test_*.sh)
list(SORT CHOUTES_QML_FILES)
list(SORT CHOUTES_TEST_SOURCES)
list(SORT CHOUTES_TEST_SCRIPTS)

# A page is named in data/layout.json the way it sits under src/qml
# ("pages/system/DisplayPage.qml"). Drop the src/qml prefix from the
# resource so the router can look the file up by that same name.
# A QML type is named after its file, wherever the file is: two files
# with the same name in two folders would be the same type, so stop
# here and say which ones.
set(CHOUTES_QML_TYPES)
foreach(file ${CHOUTES_QML_FILES})
    string(REPLACE "src/qml/" "" alias ${file})
    set_source_files_properties(${file} PROPERTIES QT_RESOURCE_ALIAS ${alias})
    get_filename_component(type ${file} NAME_WE)
    get_filename_component(extension ${file} LAST_EXT)
    if(extension STREQUAL ".qml")
        if(type IN_LIST CHOUTES_QML_TYPES)
            message(FATAL_ERROR "Two QML files are named ${type}.qml; one of them needs another name (${file})")
        endif()
        list(APPEND CHOUTES_QML_TYPES ${type})
        # Theme and the like: "pragma Singleton" at the top is enough
        file(STRINGS ${file} singleton REGEX "^pragma[ \t]+Singleton" LIMIT_COUNT 1)
        if(singleton)
            set_source_files_properties(${file} PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
        endif()
    endif()
endforeach()

# Everything Settings is made of, its QML module included. The window,
# the tests and the small programs below all link this one library, so
# a C++ class marked QML_ELEMENT works in pages and in tests alike.
add_library(choutes-settings-core STATIC
    ${CHOUTES_SOURCES} ${CHOUTES_UI_SOURCES} ${CHOUTES_BACKEND_SOURCES} ${CHOUTES_SEARCH_SOURCES})
qt_add_qml_module(choutes-settings-core
    URI org.choutes.settings
    VERSION 1.0
    OUTPUT_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/qml/org/choutes/settings
    PLUGIN_TARGET choutes-settings-qmlplugin
    CLASS_NAME ChoutesSettingsPlugin
    QML_FILES ${CHOUTES_QML_FILES}
)
target_include_directories(choutes-settings-core PUBLIC src)
# a backend starts its helper as CHOUTES_LIBEXECDIR "/storage-clean"
target_compile_definitions(choutes-settings-core PUBLIC CHOUTES_LIBEXECDIR="${CHOUTES_LIBEXECDIR}")
foreach(folder ui backends search)
    if(EXISTS ${CMAKE_CURRENT_SOURCE_DIR}/src/${folder})
        target_include_directories(choutes-settings-core PUBLIC src/${folder})
    endif()
endforeach()
target_link_libraries(choutes-settings-core PUBLIC
    Qt6::Core Qt6::Gui Qt6::Widgets Qt6::DBus Qt6::Qml Qt6::Quick Qt6::QuickControls2 Qt6::Multimedia Qt6::Network
    KF6::ConfigCore KF6::ConfigGui KF6::CoreAddons KF6::I18n KF6::KIOCore KF6::Solid
    KF6::Notifications KF6::WindowSystem KF6::NetworkManagerQt KF6::BluezQt KF6::DBusAddons
    KF6::KCMUtilsQuick KF6::Screen KF6::PulseAudioQt PK::packagekitqt6 PkgConfig::Flatpak crypt)

# One request to choutes-signind, for Settings and for the screens' module below.
add_library(choutes-signin-client STATIC src/signin/signinclient.cpp)
set_target_properties(choutes-signin-client PROPERTIES POSITION_INDEPENDENT_CODE ON)
target_include_directories(choutes-signin-client PUBLIC src/signin)
target_link_libraries(choutes-signin-client PUBLIC Qt6::Core Qt6::Network)
target_link_libraries(choutes-settings-core PUBLIC choutes-signin-client)

# "I forgot my PIN / password" on the sign-in and lock screens: a QML
# module of its own (org.choutes.signin.recovery), so they never load Settings.
# The class alone, for its C++ test (tests/test_signinrecovery.cpp).
add_library(choutes-signin-recovery STATIC src/signin/signinrecovery.cpp)
set_target_properties(choutes-signin-recovery PROPERTIES POSITION_INDEPENDENT_CODE ON)
target_include_directories(choutes-signin-recovery PUBLIC src/signin)
target_link_libraries(choutes-signin-recovery PUBLIC choutes-signin-client Qt6::Qml)
# The module the screens load by import path: one MODULE library that is
# both the types and the plugin, so Qt can open it (a static plugin was
# installed as a .a nothing could load: tests/test_signinrecoverymodule.cpp)
qt_add_library(choutes-signin-recoveryplugin MODULE src/signin/signinrecovery.cpp)
qt_add_qml_module(choutes-signin-recoveryplugin
    URI org.choutes.signin.recovery
    VERSION 1.0
    OUTPUT_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/qml/org/choutes/signin/recovery
    PLUGIN_TARGET choutes-signin-recoveryplugin
    CLASS_NAME ChoutesSignInRecoveryPlugin
)
target_include_directories(choutes-signin-recoveryplugin PRIVATE src/signin)
# Qt looks for lib<plugin>.so next to the qmldir
set_target_properties(choutes-signin-recoveryplugin PROPERTIES PREFIX "lib")
target_link_libraries(choutes-signin-recoveryplugin PRIVATE choutes-signin-client Qt6::Qml)
install(TARGETS choutes-signin-recoveryplugin DESTINATION ${KDE_INSTALL_QMLDIR}/org/choutes/signin/recovery)
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/qml/org/choutes/signin/recovery/qmldir
        DESTINATION ${KDE_INSTALL_QMLDIR}/org/choutes/signin/recovery)

# The module is a static plugin: whoever wants the pages imports it.
set(CHOUTES_QML_IMPORT ${CMAKE_CURRENT_BINARY_DIR}/qmlimport.cpp)
file(WRITE ${CHOUTES_QML_IMPORT}.in
    "// written by CMakeLists.txt\n#include <QtQml/qqmlextensionplugin.h>\nQ_IMPORT_QML_PLUGIN(ChoutesSettingsPlugin)\n")
configure_file(${CHOUTES_QML_IMPORT}.in ${CHOUTES_QML_IMPORT} COPYONLY)

# The version shown in About is the one of the package when there is
# one, the project's otherwise.
# The packaging passes -DCHOUTES_SETTINGS_VERSION=<pkgver>.
if(NOT CHOUTES_SETTINGS_VERSION)
    set(CHOUTES_SETTINGS_VERSION ${PROJECT_VERSION})
endif()
if(EXISTS ${CMAKE_CURRENT_SOURCE_DIR}/debian/changelog)
    set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS debian/changelog)
    file(STRINGS ${CMAKE_CURRENT_SOURCE_DIR}/debian/changelog changelog LIMIT_COUNT 1)
    if(changelog MATCHES "\\(([^)]+)\\)")
        set(CHOUTES_SETTINGS_VERSION ${CMAKE_MATCH_1})
    endif()
endif()

add_executable(choutes-settings src/main.cpp ${CHOUTES_QML_IMPORT})
target_link_libraries(choutes-settings PRIVATE choutes-settings-core choutes-settings-qmlplugin)
target_compile_definitions(choutes-settings PRIVATE
    CHOUTES_SETTINGS_VERSION="${CHOUTES_SETTINGS_VERSION}"
    CHOUTES_SETTINGS_LAYOUT_FILE="${KDE_INSTALL_FULL_DATADIR}/choutes-settings/layout.json")
install(TARGETS choutes-settings ${KDE_INSTALL_TARGETS_DEFAULT_ARGS})

# The Start menu asks Settings for results; the runner answers on D-Bus.
# It stays up while the user types, so it gets the search and what the
# search reads (layout, hardware probes) and nothing of the pages.
if(CHOUTES_RUNNER_SOURCES)
    set(runner_search ${CHOUTES_SEARCH_SOURCES})
    list(REMOVE_ITEM runner_search ${CMAKE_CURRENT_SOURCE_DIR}/src/search/searchmodel.cpp)
    add_executable(choutes-settings-runner ${CHOUTES_RUNNER_SOURCES} ${runner_search} src/layout.cpp src/router.cpp)
    target_include_directories(choutes-settings-runner PRIVATE src src/search)
    target_link_libraries(choutes-settings-runner PRIVATE Qt6::Core Qt6::DBus Qt6::Qml KF6::CoreAddons KF6::I18n)
    install(TARGETS choutes-settings-runner DESTINATION ${CHOUTES_LIBEXECDIR})
endif()

# Small programs of their own, started by Settings or by the system:
# src/<folder>/ makes the program, with a QML module of its own when
# the folder holds QML files.
foreach(extra recovery:choutes-recovery fontpreview:choutes-fontpreview btagent:choutes-bluetooth-agent)
    string(REPLACE ":" ";" parts ${extra})
    list(GET parts 0 folder)
    list(GET parts 1 program)
    file(GLOB sources CONFIGURE_DEPENDS src/${folder}/*.cpp)
    if(NOT sources)
        continue()
    endif()
    add_executable(${program} ${sources})
    file(GLOB_RECURSE qml CONFIGURE_DEPENDS RELATIVE ${CMAKE_CURRENT_SOURCE_DIR} src/${folder}/*.qml)
    if(qml)
        foreach(file ${qml})
            string(REPLACE "src/${folder}/" "" alias ${file})
            set_source_files_properties(${file} PROPERTIES QT_RESOURCE_ALIAS ${alias})
        endforeach()
        qt_add_qml_module(${program}
            URI org.choutes.${folder}
            VERSION 1.0
            QML_FILES ${qml})
    endif()
    target_link_libraries(${program} PRIVATE choutes-settings-core)
    install(TARGETS ${program} ${KDE_INSTALL_TARGETS_DEFAULT_ARGS})
endforeach()

install(FILES data/layout.json DESTINATION ${KDE_INSTALL_DATADIR}/choutes-settings)
# a WireGuard .conf is its own kind of file, and opens the Add VPN dialog
install(FILES data/mime/choutes-wireguard.xml DESTINATION ${KDE_INSTALL_DATADIR}/mime/packages)
file(GLOB CHOUTES_DESKTOP_FILES CONFIGURE_DEPENDS data/*.desktop)
install(FILES ${CHOUTES_DESKTOP_FILES} DESTINATION ${KDE_INSTALL_APPDIR})
# Meta+I: the global shortcuts daemon reads the default keys of an app
# from a link to its entry, as it did for KDE System Settings
install(CODE "
    set(dir \"\$ENV{DESTDIR}${KDE_INSTALL_FULL_DATADIR}/kglobalaccel\")
    file(MAKE_DIRECTORY \"\${dir}\")
    file(CREATE_LINK ../applications/org.choutes.settings.desktop \"\${dir}/org.choutes.settings.desktop\" SYMBOLIC)
    message(STATUS \"Installing: \${dir}/org.choutes.settings.desktop\")
")
# take the place of KDE's commands: systemsettings is this package's own
# (it provides and replaces KDE's), kcmshell6 stays kcmutils' file, so the
# relay goes first on PATH from /usr/local/bin
install(PROGRAMS data/systemsettings DESTINATION ${KDE_INSTALL_BINDIR})
install(PROGRAMS data/kcmshell6 DESTINATION /usr/local/bin)

# What each page tells the search about itself.
file(GLOB CHOUTES_SEARCH_DATA CONFIGURE_DEPENDS data/search/*.json)
if(CHOUTES_SEARCH_DATA)
    install(FILES ${CHOUTES_SEARCH_DATA} DESTINATION ${KDE_INSTALL_DATADIR}/choutes-settings/search)
endif()

# What a page may ask for with the password of an administrator.
file(GLOB CHOUTES_POLKIT_ACTIONS CONFIGURE_DEPENDS data/polkit/*.policy)
if(CHOUTES_POLKIT_ACTIONS)
    install(FILES ${CHOUTES_POLKIT_ACTIONS} DESTINATION ${KDE_INSTALL_DATADIR}/polkit-1/actions)
endif()

# The programs those actions run, and the session of the recovery
# screen.
file(GLOB CHOUTES_HELPERS CONFIGURE_DEPENDS data/libexec/* data/recovery/*)
if(CHOUTES_HELPERS)
    install(PROGRAMS ${CHOUTES_HELPERS} DESTINATION ${CHOUTES_LIBEXECDIR})
endif()

# ChoutesOS's own glyphs, laid out as an icon theme (hicolor/scalable/apps).
if(EXISTS ${CMAKE_CURRENT_SOURCE_DIR}/data/icons)
    install(DIRECTORY data/icons/ DESTINATION ${KDE_INSTALL_ICONDIR})
endif()

# The notification of the background update check.
install(FILES data/choutes-settings.notifyrc DESTINATION ${KDE_INSTALL_KNOTIFYRCDIR})

# Account pictures to choose from.
if(EXISTS ${CMAKE_CURRENT_SOURCE_DIR}/data/icons-avatars)
    install(DIRECTORY data/icons-avatars/ DESTINATION ${KDE_INSTALL_DATADIR}/choutes-settings/avatars)
endif()



# Sign in with a PIN, and a new PIN or password from the security
# questions: choutes-signind (root, one process per request) and the PAM
# profile that asks it first on the sign-in and lock screens only.
set(CHOUTES_SIGNIN_DIR ${CMAKE_INSTALL_PREFIX}/libexec/choutes-signin)
install(FILES data/signin/choutes_signin.py data/signin/choutes_signind.py data/signin/questions.json
        DESTINATION ${CHOUTES_SIGNIN_DIR})
# the PAM module itself (C, no interpreter in the sign-in path)
add_library(pam_choutes_pin MODULE src/pam/pam_choutes_pin.c)
set_target_properties(pam_choutes_pin PROPERTIES PREFIX "" C_STANDARD 11 C_VISIBILITY_PRESET default)
target_link_libraries(pam_choutes_pin PRIVATE pam)
install(TARGETS pam_choutes_pin DESTINATION ${KDE_INSTALL_LIBDIR}/security)
install(FILES data/signin/pam-configs/choutes-pin DESTINATION ${CMAKE_INSTALL_PREFIX}/share/pam-configs)
install(FILES data/signin/units/choutes-signind.socket data/signin/units/choutes-signind@.service
        DESTINATION ${CMAKE_INSTALL_PREFIX}/lib/systemd/system)

# Battery care (System > Power): run every minute by its timer while it is on
install(PROGRAMS data/battery/battery-care DESTINATION ${CMAKE_INSTALL_PREFIX}/lib/choutes)
install(FILES data/battery/choutes-battery.service data/battery/choutes-battery.timer
        DESTINATION ${CMAKE_INSTALL_PREFIX}/lib/systemd/system)

# Removed at boot: a desktop switch's one automatic sign-in (desktop-session).
file(GLOB CHOUTES_TMPFILES CONFIGURE_DEPENDS data/tmpfiles/*.conf)
if(CHOUTES_TMPFILES)
    install(FILES ${CHOUTES_TMPFILES} DESTINATION ${CMAKE_INSTALL_PREFIX}/lib/tmpfiles.d)
endif()

# Started after signing in (the offer of Files from Windows, the apps
# of the other desktop after a switch).
file(GLOB CHOUTES_AUTOSTART CONFIGURE_DEPENDS data/autostart/*.desktop)
if(CHOUTES_AUTOSTART)
    install(FILES ${CHOUTES_AUTOSTART} DESTINATION ${KDE_INSTALL_AUTOSTARTDIR})
endif()

file(GLOB CHOUTES_USER_UNITS CONFIGURE_DEPENDS data/systemd/user/*)
if(CHOUTES_USER_UNITS)
    install(FILES ${CHOUTES_USER_UNITS} DESTINATION ${KDE_INSTALL_SYSTEMDUSERUNITDIR})
endif()

# Device Portal, in System > Advanced
add_subdirectory(portal)

# The password prompt of the session (polkit agent)

file(GLOB CHOUTES_RUNNER_PLUGIN CONFIGURE_DEPENDS data/krunner/*.desktop)
if(CHOUTES_RUNNER_PLUGIN)
    install(FILES ${CHOUTES_RUNNER_PLUGIN} DESTINATION ${KDE_INSTALL_DATADIR}/krunner/dbusplugins)
endif()
file(GLOB CHOUTES_RUNNER_SERVICE CONFIGURE_DEPENDS data/krunner/*.service)
if(CHOUTES_RUNNER_SERVICE)
    install(FILES ${CHOUTES_RUNNER_SERVICE} DESTINATION ${KDE_INSTALL_DBUSSERVICEDIR})
endif()

# po/<language>/choutes-settings.po, one folder per language; until the
# first one lands there is nothing to install (and no empty folder)
file(GLOB CHOUTES_CATALOGUES CONFIGURE_DEPENDS po/*/*.po)
if(CHOUTES_CATALOGUES)
    ki18n_install(po)
endif()

if(BUILD_TESTING)
    enable_testing()
    # The programs below come from a glob, so a renamed or missing
    # tests/ folder does not break the build: it registers the two tests
    # that do not come from the glob (appstreamtest, qml), ctest says
    # "2 tests passed" and the other suites are gone without a word.
    # debian/rules' CTEST_NO_TESTS_ACTION=error cannot see it -- two is
    # not zero. Measured 2026-11-06 in the resolute chroot: tests/ moved
    # aside, 43 registered tests became 2. So say it here, where the
    # build still stops.
    if(NOT CHOUTES_TEST_SOURCES)
        message(FATAL_ERROR "BUILD_TESTING is on and tests/test_*.cpp matched nothing: "
                            "the tests folder is missing or renamed. Build with "
                            "-DBUILD_TESTING=OFF to build without tests.")
    endif()
    # Each test may load pages too: it gets the QML module, and is told
    # where the sources and the layout are.
    foreach(source ${CHOUTES_TEST_SOURCES})
        get_filename_component(name ${source} NAME_WE)
        string(REPLACE "test_" "" name ${name})
        add_executable(test-${name} ${source} ${CHOUTES_QML_IMPORT})
        target_link_libraries(test-${name} PRIVATE choutes-settings-core choutes-settings-qmlplugin Qt6::Test)
        target_compile_definitions(test-${name} PRIVATE
            LAYOUT_FILE="${CMAKE_CURRENT_SOURCE_DIR}/data/layout.json"
            SOURCE_DIR="${CMAKE_CURRENT_SOURCE_DIR}"
            BUILD_DIR="${CMAKE_CURRENT_BINARY_DIR}")
        add_test(NAME ${name} COMMAND test-${name})
        set_tests_properties(${name} PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen;LANGUAGE=en")
    endforeach()
    # the screens' recovery module is its own library
    target_link_libraries(test-signinrecovery PRIVATE choutes-signin-recovery)
    # loads org.choutes.signin.recovery from the build tree, as the screens do
    add_dependencies(test-signinrecoverymodule choutes-signin-recoveryplugin)
    # Identify checks the layer surface of each number window
    target_link_libraries(test-display_identify PRIVATE LayerShellQt::Interface)
    # the switch transition covers each screen with an overlay layer surface
    target_link_libraries(test-desktopenvironment PRIVATE LayerShellQt::Interface)
    # helpers are tried as they ship: sh tests/test_x.sh, with the
    # source and build folders in the environment
    foreach(script ${CHOUTES_TEST_SCRIPTS})
        get_filename_component(name ${script} NAME_WE)
        string(REPLACE "test_" "" name ${name})
        add_test(NAME ${name} COMMAND sh ${script})
        set_tests_properties(${name} PROPERTIES ENVIRONMENT
            "SOURCE_DIR=${CMAKE_CURRENT_SOURCE_DIR};BUILD_DIR=${CMAKE_CURRENT_BINARY_DIR};LANGUAGE=en")
    endforeach()
    # the PIN through a real PAM stack and a fake choutes-signind
    add_executable(test-pam-choutes-pin tests/pam/tst_pam_choutes_pin.c)
    target_link_libraries(test-pam-choutes-pin PRIVATE pam)
    add_library(pam-choutes-pin-probe MODULE tests/pam/probe.c)
    set_target_properties(pam-choutes-pin-probe PROPERTIES PREFIX "" C_VISIBILITY_PRESET default)
    target_link_libraries(pam-choutes-pin-probe PRIVATE pam)
    add_test(NAME pam-choutes-pin COMMAND test-pam-choutes-pin $<TARGET_FILE:pam_choutes_pin> $<TARGET_FILE:pam-choutes-pin-probe>)
    # the sign-in service, its PAM module's profile and the answer rules
    add_test(NAME signin-service COMMAND python3 -B -m pytest -q -p no:cacheprovider ${CMAKE_CURRENT_SOURCE_DIR}/tests/signin)
    # the interface itself: every QML file of the module must load
    add_test(NAME qml COMMAND choutes-settings --check-qml)
    set_tests_properties(qml PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen;LANGUAGE=en")
endif()

feature_summary(WHAT ALL FATAL_ON_MISSING_REQUIRED_PACKAGES)
