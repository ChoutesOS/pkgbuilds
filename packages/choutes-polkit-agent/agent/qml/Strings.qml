// Words of the administrator prompt, in English, Malay, French, Spanish, German, Brazilian
// Portuguese and Italian. The language follows the locale of the user, or `lang` when a test
// sets it.
// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the sign-in words by techoraye.
//
// Use: Strings.tr.password, Strings.tr.verifiedPublisher.arg(name).
pragma Singleton

import QtQuick

QtObject {
    id: strings

    // "en", "ms", "fr", "es", "de", "pt_BR" or "it"; empty follows the locale
    property string lang: ""

    // Any other locale reads English; Portuguese other than Brazil's reads Brazil's.
    readonly property var languages: ["en", "ms", "fr", "es", "de", "pt_BR", "it"]
    function languageOf(name) {
        name = String(name)
        for (var i = 0; i < languages.length; ++i)
            if (name.indexOf(languages[i].split("_")[0]) === 0)
                return languages[i]
        return "en"
    }
    readonly property string language: lang !== "" ? lang : languageOf(Qt.locale().name)

    // a key a language lacks reads English
    readonly property var tr: Object.assign({}, en, strings[language] || {})

    readonly property var en: ({
        allowChanges: "Do you want to allow this app to make changes to your device?",
        enterOwnPassword: "Enter your password to continue as root.",
        enterSudoPassword: "To continue as root, enter the password of a sudo user.",
        fileOrigin: "File origin: This computer",
        hideDetails: "Hide details",
        hidePassword: "Hide password",
        moreChoices: "More choices",
        no: "No",
        password: "Password",
        pleaseWait: "Please wait",
        rootAccess: "Root access needed",
        showDetails: "Show more details",
        showPassword: "Show password",
        signIn: "Sign in",
        unknownPublisher: "Publisher: Unknown",
        verifiedPublisher: "Verified publisher: %1",
        wrongPassword: "The password is incorrect. Try again.",
        yes: "Yes"
    })

    readonly property var ms: ({
        allowChanges: "Benarkan aplikasi ini membuat perubahan pada peranti anda?",
        enterOwnPassword: "Masukkan kata laluan anda untuk teruskan sebagai root.",
        enterSudoPassword: "Untuk teruskan sebagai root, masukkan kata laluan pengguna sudo.",
        fileOrigin: "Asal fail: Komputer ini",
        hideDetails: "Sembunyikan butiran",
        hidePassword: "Sembunyikan kata laluan",
        moreChoices: "Lebih banyak pilihan",
        no: "Tidak",
        password: "Kata laluan",
        pleaseWait: "Sila tunggu",
        rootAccess: "Akses root diperlukan",
        showDetails: "Tunjuk lebih banyak butiran",
        showPassword: "Tunjuk kata laluan",
        signIn: "Log masuk",
        unknownPublisher: "Penerbit: Tidak diketahui",
        verifiedPublisher: "Penerbit disahkan: %1",
        wrongPassword: "Kata laluan salah. Cuba lagi.",
        yes: "Ya"
    })

    readonly property var fr: ({
        allowChanges: "Voulez-vous autoriser cette application à apporter des modifications à votre appareil ?",
        enterOwnPassword: "Entrez votre mot de passe pour continuer en tant que root.",
        enterSudoPassword: "Pour continuer en tant que root, entrez le mot de passe d'un utilisateur sudo.",
        fileOrigin: "Origine du fichier : cet ordinateur",
        hideDetails: "Masquer les détails",
        hidePassword: "Masquer le mot de passe",
        moreChoices: "Plus de choix",
        no: "Non",
        password: "Mot de passe",
        pleaseWait: "Veuillez patienter",
        rootAccess: "Accès root requis",
        showDetails: "Afficher plus de détails",
        showPassword: "Afficher le mot de passe",
        signIn: "Se connecter",
        unknownPublisher: "Éditeur : inconnu",
        verifiedPublisher: "Éditeur vérifié : %1",
        wrongPassword: "Le mot de passe est incorrect. Réessayez.",
        yes: "Oui"
    })

    readonly property var es: ({
        allowChanges: "¿Quieres permitir que esta aplicación haga cambios en el dispositivo?",
        enterOwnPassword: "Escribe tu contraseña para continuar como root.",
        enterSudoPassword: "Para continuar como root, escribe la contraseña de un usuario sudo.",
        fileOrigin: "Origen del archivo: este equipo",
        hideDetails: "Ocultar detalles",
        hidePassword: "Ocultar contraseña",
        moreChoices: "Más opciones",
        no: "No",
        password: "Contraseña",
        pleaseWait: "Espera",
        rootAccess: "Se necesita acceso root",
        showDetails: "Mostrar más detalles",
        showPassword: "Mostrar contraseña",
        signIn: "Iniciar sesión",
        unknownPublisher: "Editor: desconocido",
        verifiedPublisher: "Editor comprobado: %1",
        wrongPassword: "La contraseña no es correcta. Inténtalo de nuevo.",
        yes: "Sí"
    })

    readonly property var de: ({
        allowChanges: "Möchten Sie zulassen, dass durch diese App Änderungen an Ihrem Gerät vorgenommen werden?",
        enterOwnPassword: "Geben Sie Ihr Kennwort ein, um als root fortzufahren.",
        enterSudoPassword: "Geben Sie das Kennwort eines sudo-Benutzers ein, um als root fortzufahren.",
        fileOrigin: "Dateiursprung: Dieser Computer",
        hideDetails: "Details ausblenden",
        hidePassword: "Kennwort ausblenden",
        moreChoices: "Weitere Optionen",
        no: "Nein",
        password: "Kennwort",
        pleaseWait: "Bitte warten",
        rootAccess: "Root-Zugriff erforderlich",
        showDetails: "Weitere Details anzeigen",
        showPassword: "Kennwort anzeigen",
        signIn: "Anmelden",
        unknownPublisher: "Herausgeber: Unbekannt",
        verifiedPublisher: "Verifizierter Herausgeber: %1",
        wrongPassword: "Das Kennwort ist falsch. Versuchen Sie es erneut.",
        yes: "Ja"
    })

    readonly property var pt_BR: ({
        allowChanges: "Deseja permitir que este aplicativo faça alterações no seu dispositivo?",
        enterOwnPassword: "Insira sua senha para continuar como root.",
        enterSudoPassword: "Para continuar como root, insira a senha de um usuário sudo.",
        fileOrigin: "Origem do arquivo: este computador",
        hideDetails: "Ocultar detalhes",
        hidePassword: "Ocultar senha",
        moreChoices: "Mais opções",
        no: "Não",
        password: "Senha",
        pleaseWait: "Aguarde",
        rootAccess: "Acesso root necessário",
        showDetails: "Mostrar mais detalhes",
        showPassword: "Mostrar senha",
        signIn: "Entrar",
        unknownPublisher: "Editor: desconhecido",
        verifiedPublisher: "Editor verificado: %1",
        wrongPassword: "A senha está incorreta. Tente novamente.",
        yes: "Sim"
    })

    readonly property var it: ({
        allowChanges: "Vuoi consentire a questa app di apportare modifiche al dispositivo?",
        enterOwnPassword: "Immetti la tua password per continuare come root.",
        enterSudoPassword: "Per continuare come root, immetti la password di un utente sudo.",
        fileOrigin: "Origine file: questo computer",
        hideDetails: "Nascondi dettagli",
        hidePassword: "Nascondi password",
        moreChoices: "Altre opzioni",
        no: "No",
        password: "Password",
        pleaseWait: "Attendi",
        rootAccess: "Accesso root necessario",
        showDetails: "Mostra altri dettagli",
        showPassword: "Mostra password",
        signIn: "Accedi",
        unknownPublisher: "Autore: sconosciuto",
        verifiedPublisher: "Autore verificato: %1",
        wrongPassword: "La password non è corretta. Riprova.",
        yes: "Sì"
    })
}
