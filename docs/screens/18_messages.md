# 18. Messages Screen

## Cél

A felhasználó privát beszélgetéseinek megjelenítése, új beszélgetés indítása és az olvasatlan üzenetek követése.

## UI Elemek

- **AppBar:** "Messages" cím és frissítés ikon.
- **Beszélgetéslista:** A beszélgetőpartner avatarja (base64), felhasználóneve, utolsó üzenete és ideje.
- **Olvasatlan badge:** Piros számláló mutatja az adott beszélgetés olvasatlan üzeneteit.
- **Könyv üzenet előnézet:** Ha a legutolsó üzenet egy megosztott könyv, akkor a "Shared a book: [cím]" szöveg jelenik meg, ahol a címet a `bookId` alapján kérdezi le a `books` kollekcióból.
- **Empty state:** Tájékoztató nézet, ha még nincs beszélgetés.

## Működés / Logika

- **Üzenetek lekérése:** A `messages` kollekcióból külön lekéri a küldött és fogadott üzeneteket.
- **Beszélgetések csoportosítása:** A dokumentumokat a másik felhasználó UID-je alapján csoportosítja.
- **Utolsó üzenet:** Minden beszélgetésnél a legfrissebb üzenet jelenik meg. Ha ez egy könyv, akkor a `bookId` alapján lekérdezi a könyv címét.
- **Olvasatlan szám:** Azok az üzenetek számítanak olvasatlannak, ahol a jelenlegi user a címzett és `isRead == false`.
- **Profiladatok:** A beszélgetőpartner username-je és `profileImage` (base64) a `users/{uid}` dokumentumból érkezik.
- **Navigáció:** Beszélgetés kiválasztásakor megnyílik a `ChatScreen`.
- **Frissítés:** Pull-to-refresh és AppBar frissítés ikon is elérhető.

## Állapotok

- **Loading:** Beszélgetések betöltése alatt `CircularProgressIndicator`.
- **Empty:** "No conversations yet" állapot.
- **Error:** Jogosultsági vagy Firebase-hiba esetén `SnackBar`.

## Screenshotok

![Messages Screen](../screenshots/18_messages.jpg)
