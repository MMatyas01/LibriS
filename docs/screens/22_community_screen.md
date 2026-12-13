# 22. Community Screen

## Cél

A közösségi funkciók központi képernyője: olvasók keresése, olvasói körök (Reading Circles) felfedezése és a legutóbbi nyilvános értékelések megtekintése. Privát fiókkal rendelkező felhasználók nem érhetik el a közösséget.

## UI Elemek

- **Header:** "Community" cím és egy **üzenetek ikon** (chat buborék), ami a `MessagesScreen`-t nyitja meg.
- **Keresősáv:** `TextField` "Search by username" placeholderrel, nagyító ikonnal. Legalább 2 karakter beírása után 300 ms debounce-szal élő keresés indul. Hibás bevitel esetén `errorText` jelenik meg.
- **Legördülő találati lista:** A keresősáv alatt lebegő `Material` kártya, ami a találatokat listázza (avatar, username, chat ikon). Betöltés közben "Searching...", üres találat esetén "No reader found." szöveg.
- **"Find your people" szekció:** Olvasók kártyái (`_ReaderCard`), max. 3 látható, "See all" / "Show less" gombbal. Minden kártyán avatar, username, olvasási cél és egy **üzenet ikon** (ChatScreen megnyitása).
- **"Reading circles" szekció:** Max. 3 olvasói kör kártya (`_CommunityCircleCard`), "See all" gombbal a `ReadingCirclesScreen`-re. Üres esetén `_ReadingCirclesEmptyCard` "Explore circles" gombbal.
- **"Between the pages" szekció:** A legutóbbi 3 nyilvános review (`_CommunityReviewCard`), "See all" gombbal a `CommunityReviewsScreen`-re. Minden kártyán avatar, szerző, könyvcím, relatív dátum, csillagok, cím, szövegrészlet, lájk- és kommentszám.
- **Privát fiók állapot:** Ha a felhasználó fiókja privát, egy teljes képernyős "Your account is private" nézet jelenik meg egy **"Go to Privacy Settings"** gombbal.

## Működés / Logika

- **Felhasználó láthatóság figyelése:** `_listenToUserVisibility` egy `StreamSubscription`-nel figyeli a `users/{uid}` dokumentum `accountVisibility` mezőjét. Ha a felhasználó privátból publikussá válik, a közösség újratöltődik.
- **Közösség betöltése (`_loadCommunity`):** Párhuzamosan lekéri a `users` (limit 30), `reviews` és `reading_circles` kollekciókat. A publikus olvasókat username szerint rendezi, a review-kat `createdAt` szerint csökkenő sorrendbe, és csak az első 3-at dolgozza fel. A körökből is csak az első 3-at tartja meg.
- **Review feldolgozás:** Minden review-hoz lekéri a `books/{bookId}` címet, és a szerzőt a publikus olvasók közül. Ha a szerző privát, de ő a bejelentkezett felhasználó, a saját adatait használja; egyébként "Anonymous Reader".
- **Keresés (`_searchReaders`):** A `UserSearchService.searchByUsername` metódust hívja. 2 karakternél rövidebb query esetén "Enter at least 2 characters." hibaüzenet.
- **Navigáció:** Olvasó kártyára kattintva `ChatScreen`, körre kattintva `ReadingCircleDetailsScreen`, review-ra kattintva `ReviewDetailsScreen`, "See all" gombokra a megfelelő lista-képernyők nyílnak meg. Visszatéréskor a közösség újratöltődik.
- **Pull-to-refresh:** A teljes képernyő frissíthető.

## Állapotok

- **Loading:** `CircularProgressIndicator`.
- **Privát fiók:** "Your account is private" nézet.
- **Üres listák:** "No readers yet", "Find your reading circle", "No reviews yet" kártyák.
- **Keresés:** "Searching...", "No reader found.", hibaüzenet.
- **Hiba:** `SnackBar` Firebase- vagy egyéb hiba esetén.

## Screenshotok

![Community Screen](../screenshots/22_community1.png)
![Community Screen](../screenshots/22_community2.png)
![Community Screen](../screenshots/22_community3.png)
