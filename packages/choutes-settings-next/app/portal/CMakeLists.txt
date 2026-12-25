# Device Portal: a small HTTPS service in Python (standard library
# only), off until it is turned on in System > Advanced. Its tests run
# from tests/test_device_portal.sh.
set(portal_dir ${KDE_INSTALL_DATADIR}/choutes-settings/device-portal)
install(DIRECTORY choutesportal static DESTINATION ${portal_dir}
        PATTERN __pycache__ EXCLUDE)
install(PROGRAMS device-portal DESTINATION ${CHOUTES_LIBEXECDIR})
install(FILES units/choutes-device-portal.socket units/choutes-device-portal.service
              units/choutes-device-portal-discovery.service
              units/choutes-device-portal-expire.timer units/choutes-device-portal-expire.service
        DESTINATION ${KDE_INSTALL_SYSTEMDUSERUNITDIR})
install(FILES ufw/choutes-device-portal DESTINATION ${KDE_INSTALL_FULL_SYSCONFDIR}/ufw/applications.d)
