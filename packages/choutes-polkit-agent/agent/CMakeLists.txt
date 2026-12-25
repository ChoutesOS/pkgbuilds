# SPDX-License-Identifier: GPL-3.0-or-later
# choutes-polkit-agent: the ChoutesOS administrator prompt (adapted from the administrator
# prompt by techoraye).
#
#   source/       the agent (polkit listener on libpolkit-agent-1, PAM conversation, app lookup)
#   qml/       the prompt and the pieces it draws with, built into the binary
#   tests/     app lookup and request logic (QtTest)

cmake_minimum_required(VERSION 3.22)
project(choutes-polkit-agent LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 6.8 REQUIRED COMPONENTS Core DBus Gui Qml Quick)
find_package(PkgConfig REQUIRED)
pkg_check_modules(POLKIT_AGENT REQUIRED IMPORTED_TARGET polkit-agent-1)
find_package(LayerShellQt REQUIRED)

qt_standard_project_setup(REQUIRES 6.8)

include(CTest)

add_library(choutes-polkit-core STATIC source/appinfo.cpp source/request.cpp)
target_include_directories(choutes-polkit-core PUBLIC source)
target_link_libraries(choutes-polkit-core PUBLIC Qt6::Core)

# The QML module org.choutes.polkitagent sits in qrc:/qt/qml, which is on the QML import path.
qt_add_library(choutes-polkit-ui STATIC source/prompt.cpp source/iconprovider.h)
qt_add_resources(choutes-polkit-ui prompt
    PREFIX /qt/qml/org/choutes/polkitagent
    BASE qml
    FILES qml/qmldir qml/Prompt.qml qml/PromptButton.qml qml/Palette.qml qml/Strings.qml
          qml/Motion.qml qml/PasswordField.qml qml/UserPicture.qml qml/TextLink.qml
          qml/Spinner.qml qml/ShadowText.qml qml/CornerButton.qml
          qml/icons/eye-reveal.svg qml/icons/eye-hide.svg qml/icons/arrow-right.svg
)
target_link_libraries(choutes-polkit-ui PUBLIC
    choutes-polkit-core
    Qt6::DBus Qt6::Gui Qt6::Qml Qt6::Quick
    LayerShellQt::Interface
)

add_executable(choutes-polkit-agent source/main.cpp source/listener.cpp)
target_link_libraries(choutes-polkit-agent PRIVATE choutes-polkit-ui PkgConfig::POLKIT_AGENT)
# glib's headers use "signals" as a name
target_compile_definitions(choutes-polkit-agent PRIVATE QT_NO_KEYWORDS QT_NO_CAST_FROM_ASCII)

install(TARGETS choutes-polkit-agent DESTINATION lib/choutes)
install(FILES choutes-polkit-agent.service DESTINATION lib/systemd/user)
install(FILES plasma-polkit-agent.conf DESTINATION lib/systemd/user/plasma-polkit-agent.service.d
        RENAME choutes-polkit-agent.conf)
install(FILES plasma-workspace.conf DESTINATION lib/systemd/user/plasma-workspace.target.d
        RENAME choutes-polkit-agent.conf)

if(BUILD_TESTING)
    find_package(Qt6 REQUIRED COMPONENTS Test)
    foreach(t appinfo request)
        add_executable(tst_${t} tests/tst_${t}.cpp)
        target_link_libraries(tst_${t} PRIVATE choutes-polkit-core Qt6::Test)
        add_test(NAME ${t} COMMAND tst_${t})
    endforeach()
    add_executable(tst_load tests/tst_load.cpp)
    target_link_libraries(tst_load PRIVATE choutes-polkit-ui Qt6::Qml Qt6::Test)
    add_test(NAME load COMMAND tst_load)
    set_tests_properties(load PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)
endif()
