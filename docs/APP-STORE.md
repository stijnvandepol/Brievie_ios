# App Store submission texts

Concept texts for App Store Connect. Nothing here is entered yet. Placeholders in `[square brackets]` are for the
owner. Keep the claims below true: the app has no offline reading (no document cache), and its demo mode runs on made-up letters in memory only (no network, no Keychain entry, nothing stored).

## Listing (Dutch is the primary language, English second)

| Field | NL | EN |
|---|---|---|
| Name (max 30) | Brievie | Brievie |
| Subtitle (max 30) | Jouw post, op je eigen server | Scan mail to your own server |
| Promotional text (max 170) | Scan een brief met je telefoon. Brievie laat zien van wie hij is, wat je moet doen en voor wanneer. Je post blijft op je eigen server. | Scan a letter with your phone. Brievie shows who it is from, what you need to do and by when. Your mail stays on your own server. |
| Keywords (max 100, comma-separated) | post,brieven,scanner,deadline,taken,administratie,belasting,gemeente,zelf hosten,privacy,agenda | mail,letters,scanner,deadline,tasks,paperwork,self-hosted,privacy,calendar,reminder,organizer,taxes |
| Category | Productivity | Productivity |
| Support URL | `[https://brievie.com/nl/support/ or the GitHub issues page]` | same, English page |
| Marketing URL | https://brievie.com/nl/ | https://brievie.com/en/ |
| Privacy policy URL | https://brievie.com/nl/privacy/ | https://brievie.com/en/privacy/ |
| Age rating | 4+ (no objectionable content, no user-generated content, no web access beyond the user's own server) | same |
| Price | Free | Free |

### Description NL

> Brievie is de app bij een Brievie-server die je zelf draait, thuis of op kantoor. Om echte post te scannen heb je die
> server nodig. Heb je die nog niet? Tik op het eerste scherm op "Demo bekijken" en probeer de app met voorbeeldbrieven.
> Er wordt dan niets verstuurd of bewaard. Meer over de server en de installatie: brievie.com.
>
> Vergeet nooit meer een brief.
>
> Maak een foto van een brief. Brievie laat zien van wie hij is, aan wie hij is gericht, wat je moet doen en voor
> wanneer. Bij elke datum zie je waar in de brief die staat.
>
> Zo werkt het
> - Scan elke pagina met de documentscanner, of kies foto's. De tekst wordt op je telefoon herkend.
> - De app stuurt de pagina's en de tekst naar jouw server. Nergens anders heen.
> - Je server stelt voor wie de afzender is, welke labels er horen en welke taken er uit volgen. Standaard bevestig
>   jij: pas daarna wordt het een taak. Een beheerder kan instellen dat een AI-dienst daarbij helpt; dat staat dan
>   bij de brief.
> - Vink taken af. Wil je, dan komen deadlines in een eigen agenda op je telefoon en krijg je een melding vooraf.
>
> Privé en onder jouw controle
> - Je koppelt de app met een QR-code of een link van je eigen server. De verbinding is alleen over https en wordt
>   gecontroleerd tegen het certificaat van jouw server.
> - Geen account bij ons, geen advertenties, geen statistieken en geen trackers.
> - De app vergrendelt met Face ID of je toegangscode en dekt de brief af in de app-switcher.
> - Ontkoppelen kan altijd in de instellingen.
>
> Voor Nederlandse post: brieven van de Belastingdienst, je gemeente, je zorgverzekeraar en andere organisaties.
> De voorbeeldbrieven in de demo zijn verzonnen. Brievie geeft geen juridisch of financieel advies; kijk bij een belangrijke datum altijd zelf in de brief.
>
> Brievie is vrije software (AGPL). De broncode staat op GitHub.

### Description EN

> Brievie is the app for a Brievie server that you run yourself, at home or at the office. To scan real mail you need
> that server. Don't have one yet? Tap "View demo" on the first screen and try the app with sample letters. Nothing is
> sent or saved. More about the server and how to install it: brievie.com.
>
> Never forget a letter again.
>
> Take a photo of a letter. Brievie shows who it is from, who it is addressed to, what you need to do and by when.
> For every date you see where in the letter it says so.
>
> How it works
> - Scan each page with the document scanner, or pick photos. The text is read on your phone.
> - The app sends the pages and the text to your server, and nowhere else.
> - Your server suggests who the sender is, which labels fit and which tasks follow. By default you confirm: only
>   then it becomes a task. An administrator can let an AI service help with that; the letter then says so.
> - Tick tasks off. If you like, deadlines go into a calendar of their own on your phone and you get a reminder
>   beforehand.
>
> Private and under your control
> - You pair the app with a QR code or a link from your own server. The connection is https only and is checked
>   against your server's certificate.
> - No account with us, no ads, no analytics and no trackers.
> - The app locks with Face ID or your passcode and covers the letter in the app switcher.
> - You can unpair at any time in the settings.
>
> Made for Dutch post: letters from the tax office, your municipality, your health insurer and other organisations.
> The sample letters in the demo are made up. Brievie gives no legal or financial advice; for an important date always check the letter itself.
>
> Brievie is free software (AGPL). The source code is on GitHub.

Note: the letters are Dutch ("Built for Dutch post"); say so in the first screenshot caption, so an English-speaking
reviewer is not surprised. Screenshots are needed for iPhone 6.9" and, because the target includes iPad, for iPad 13".

## Review notes (App Store Connect, "Notes")

Screenshots without the demo banner: launch the demo with `-BrievieHideDemoBanner YES` (the way out is then "Ontkoppelen" in Settings); it changes nothing for a paired app or a normal demo.

This repository is public: the pairing link, code and demo address go only into App Store Connect, never into this file.

> Brievie is the companion app of a self-hosted server (open source, https://github.com/stijnvandepol/Brievie_host).
> It has no account system of its own and no in-app purchases. The user pairs the phone with their own server by
> scanning a QR code shown on that server's web page, then scans paper letters, which the server organises.
>
> HOW TO REVIEW
> No account, server or pairing code is needed. On the first screen tap "Demo bekijken" (English: "View demo").
> The app then opens with four made-up letters (tax, doctor, energy, municipality) on an in-memory demo server. A
> yellow "Demo" banner stays on top; its "Stop demo" button returns to the pairing screen. In the demo nothing
> leaves the phone: there is no network call, no Keychain entry and nothing is stored.
> Try: open the tax letter in the Inbox ("Controleer dit goed" marks the payment term the app is unsure about, with
> "Waar staat dit?" showing the words in the letter), tap "Bevestigen"; open the letter from the doctor under "Mijn
> post" and tap "Brief afhandelen"; the "Tasks"/"Taken" tab lists the deadlines; the plus button scans or imports a page, and
> saving it explains that scans are not kept in the demo.
> The letters are Dutch ("Built for Dutch post"); the app itself is Dutch and English.
> Real use needs the owner's own Brievie server: pairing takes a one-time code that the server shows on its web page,
> and the server refuses pairing from the internet (`pair_at_home`), so a review server is not offered.
>
> PERMISSIONS (all asked only when the feature is used)
> - Camera: scanning the pairing QR code and the letters (document scanner).
> - Face ID: unlocking the app. Falls back to the device passcode.
> - Local network: the server is often on the home network.
> - Calendar (full access): optional switch in Settings. The app writes only in calendars it created itself.
> - Notifications: optional deadline reminders in Settings.
>
> PRIVACY
> The app sends data only to the server the user paired with. There is no analytics or advertising SDK. The privacy
> manifest declares no tracking and no collected data. Letters leave the phone only for that server.
>
> ENCRYPTION
> HTTPS (URLSession) and Apple's CryptoKit/CommonCrypto only (pairing proof, certificate pinning, Keychain).
> `ITSAppUsesNonExemptEncryption` is false.
>
> Contact: `[name, phone, email]`

## App Privacy answers ("nutrition label")

Answer: **Data Not Collected.** Reason: everything the app handles (scans, recognised text, names, tasks, device
token) goes only to the user's own server, which the developer neither operates nor can read. Apple counts data as
collected only when the developer or a third-party partner can access it. Revisit this if a hosted Brievie service
ever exists.

| Question | Answer |
|---|---|
| Do you or third-party partners collect data from this app? | No |
| Tracking (ATT)? | No. `NSPrivacyTracking` false, no tracking domains, no ATT prompt |
| Third-party SDKs | None with data collection. Linked packages: Apple's swift-openapi-runtime, -urlsession, swift-http-types, swift-collections |
| Privacy manifest | `App/PrivacyInfo.xcprivacy`: no collected data; required-reason API `UserDefaults` (CA92.1), nothing else |
| Export compliance | Uses HTTPS and OS cryptography only: exempt; `ITSAppUsesNonExemptEncryption` false in `Info.plist` |
| Account deletion (5.1.1(v)) | The app creates no account. "Ontkoppelen" forgets the pairing and the queue on the phone and revokes the device on the server |
| Data on the device | Keychain (token, CA certificate, server addresses, `afterFirstUnlockThisDeviceOnly`); upload queue in the app's own storage, excluded from backup; `UserDefaults` for non-secret switches |

The privacy policy page (https://brievie.com/nl/privacy/) mentions the app in one sentence. Add a short section
"iPhone-app" that says: what the app stores on the phone, that deadline reminders are local notifications, that the
calendar lives in the account the user picks (iCloud or "Op mijn iPhone"; Apple syncs an iCloud calendar), that the
camera images go only to the paired server, and that nothing goes to the developer. Ready-made texts (NL and EN, plus
a support page) are in the owner's `app-store-teksten.md`.

Version note: `MARKETING_VERSION` is `0.1.0`. App Store Connect has no "What's New" field for a first version.
