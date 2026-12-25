// SPDX-License-Identifier: GPL-3.0-or-later
// Who to show at the top of Settings: the ChoutesOS account when this PC is
// signed in to one (its name, email and picture, like a Microsoft account
// on Windows), else the account of this PC. The ChoutesOS account module ships
// on its own, so it is read through a Loader and its absence is fine.
pragma Singleton
import QtQuick
import org.choutes.settings

Item {
    id: identity

    readonly property var choutes: loader.status === Loader.Ready && loader.item ? loader.item.account : null
    readonly property bool signedIn: choutes !== null && choutes.signedIn
    readonly property bool usesAccountPicture: signedIn && choutes.picture.toString() !== ""
        && (choutes.profileMode === "both" || choutes.profileMode === "picture")
    readonly property string name: signedIn && choutes.displayName !== "" ? choutes.displayName : CurrentUser.displayName
    readonly property string email: signedIn ? choutes.email : ""
    readonly property url picture: usesAccountPicture ? choutes.picture : CurrentUser.picture
    readonly property url manageUrl: signedIn ? choutes.manageUrl : ""

    Loader {
        id: loader
        active: Router.isAvailable("accounts/choutes-account")
        source: Qt.resolvedUrl("../pages/accounts/ChoutesAccountHandle.qml")
    }
}
