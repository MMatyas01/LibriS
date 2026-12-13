# 26. Circle Chat Screen

## Cél

Egy adott olvasói kör (Reading Circle) csoportos chatjének megjelenítése és új szöveges üzenetek küldése. Csak a kör tagjai érhetik el.

## UI Elemek

- **AppBar:** A kör neve.
- **Üzenetbuborékok (`_TextMessageBubble`):**
  - Saját üzenetek jobb oldalon, sötétzöld háttérrel (`AppColors.forest`).
  - Kapott üzenetek bal oldalon, világos háttérrel, a **küldő nevével** a buborék tetején (zöld, félkövér).
  - Minden buborékon megjelenik az időpont (pl. `14:35`). Ha a `sentAt` még `null`, "Sending..." szöveg.
  - A buborék szélessége a tartalomhoz igazodik (`IntrinsicWidth`), de max. a képernyő 76%-a.
- **Üzenetíró mező:** Többsoros szövegmező (1-5 sor), max. 2000 karakter, "Write to the circle..." placeholderrel.
- **Send gomb:** Elküldi az üzenetet. Küldés közben `CircularProgressIndicator`.

## Működés / Logika

- **Üzenetek figyelése:** `StreamBuilder` a `CircleMessageService.watchMessages(circleId)` streamre, ami valós időben frissíti a listát.
- **Küldő nevének betöltése:** Minden üzenethez a `_loadSender` metódus lekéri a `users/{userId}` dokumentumból a username-t, és cache-eli (`_senders` map). Hiba esetén "Reader".
- **Üzenetküldés:** A `_sendMessage` a `CircleMessageService.sendTextMessage`-t hívja. Siker esetén törli a mezőt és az aljára görget.
- **Automatikus görgetés:** Új üzenet érkezésekor és küldéskor az aljára görget (`_scrollToBottom`).
- **Reszponzivitás:** `LayoutBuilder`-rel a szélesség > magasság esetén nagyobb oldalsó padding.
- **Hibakezelés:** `_readableError` a `permission-denied` hibát "Only circle members can use this group chat." üzenetté alakítja. Hiányzó index esetén a `_ChatError` widget jelzi, hogy indexre van szükség.

## Állapotok

- **Loading:** `CircularProgressIndicator` az első betöltéskor.
- **Empty:** "No messages yet. Start the group discussion." szöveg.
- **Error:** `_ChatError` widget piros szöveggel (pl. hiányzó index vagy jogosultsági hiba).
- **Sending:** A Send gomb folyamatjelzőt mutat, a szövegmező letiltva.

## Screenshotok

![Circle Chat Screen](../screenshots/26_circle_chat.png)
