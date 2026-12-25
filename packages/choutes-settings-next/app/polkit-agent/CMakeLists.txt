# ChoutesOS password prompt: the polkit authentication agent of the session,
# in place of KDE's (plasma-polkit-agent.service runs it, see the drop-in).
find_package(PolkitQt6-1 REQUIRED)
qt_add_executable(choutes-polkit-agent main.cpp agent.cpp)
qt_add_qml_module(choutes-polkit-agent
    URI org.choutes.polkitagent
    VERSION 1.0
    QML_FILES PasswordPrompt.qml)
target_link_libraries(choutes-polkit-agent PRIVATE
    Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick PolkitQt6-1::Agent PolkitQt6-1::Core)
install(TARGETS choutes-polkit-agent DESTINATION ${CHOUTES_LIBEXECDIR})
install(FILES plasma-polkit-agent-choutes.conf
        DESTINATION ${KDE_INSTALL_SYSTEMDUSERUNITDIR}/plasma-polkit-agent.service.d)
