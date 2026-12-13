# 15. Profile Screen

## Cél

A bejelentkezett felhasználó profiladatainak, olvasási statisztikáinak, saját értékeléseinek és profilhoz kapcsolódó funkcióinak központi megjelenítése.

## UI Elemek

- **Header:** "My profile" cím, jobb felső **beállítás ikon** (fogaskerék) és **kijelentkezés ikon** (logout). A beállítás ikon a `PrivacySettingsScreen`-t nyitja meg, a logout ikon pedig megerősítés után kijelentkezteti a felhasználót.
- **Profilazonosító blokk:** Az egész blokk kattintható, és megnyitja az `EditProfileScreen`-t. Tartalmazza:
  - `UserAvatar` (base64 profilkép), a jobb alsó sarkában egy kis **ceruza ikon** jelzi, hogy a blokk szerkeszthető.
  - Felhasználónév.
  - E-mail-cím (ha nem üres).
  - Éves olvasási cél (ha be van állítva; egyébként „No annual reading goal set.” szöveg).
- **My Requests gomb:** Megnyitja a `MyRequestsScreen`-t. Új elbírálás esetén **piros számláló badge** jelenik meg (max. „9+”), a `seenByUserAt` és `reviewedAt` mezők alapján.
- **Messages gomb:** Megnyitja a `MessagesScreen`-t. Olvasatlan üzenet esetén **piros számláló badge** jelenik meg (max. „9+”), az `isRead == false` üzenetek alapján.
- **Statisztikai kártya:**
  - **Books:** a felhasználó összes `library_entries` bejegyzése.
  - **Finished:** a `finished` státuszú bejegyzések száma.
  - **Reviews:** a felhasználó által írt review-k száma.
- **Latest review szekció:** A legutóbbi saját értékelés `ReviewCard` widgettel, a könyv címével együtt. Mellette egy **"My reviews"** gomb (outlined, ikonnal), ami a `MyReviewsScreen`-t nyitja meg. Ha a felhasználó saját review-jához új hozzászólás érkezett (és a `seenByReviewOwnerAt` még `null`), a gombon **piros számláló badge** jelenik meg (max. „9+”).

## Működés / Logika

- **Profiladatok:** A `users/{uid}` dokumentumból tölti be a `username`, `email`, `profileImage` (base64) és `readingGoal` mezőket. Ha a `username` üres, az e-mail első részéből generál nevet.
- **Könyvstatisztika:** A `library_entries` kollekciót a bejelentkezett felhasználó `userId` értéke alapján kérdezi le. A `finished` státuszú bejegyzéseket külön számolja.
- **Review-k:** A `reviews` kollekcióból a saját `userId` alapján lekért dokumentumokat dátum szerint csökkenő sorrendbe rendezi. A legutóbbi review-t `ReviewCard`-ként jeleníti meg.
- **Könyvcímek:** A review `bookId` mezője alapján a `books` kollekcióból tölti be a könyv címét.
- **Profilfrissítés:** Az `EditProfileScreen`-ről visszatérve (ha `true`-val tér vissza) újratölti a profiladatokat, és „Profile updated successfully.” üzenetet mutat.
- **Pull-to-refresh:** A teljes profil kézzel is frissíthető (`RefreshIndicator`).
- **Értesítések (badge-ek):**
  - **My Requests:** A `book_requests` kollekciót figyeli, és azon elbírált kérések számát mutatja, ahol a `seenByUserAt` hiányzik vagy korábbi, mint a `reviewedAt`.
  - **Messages:** Az olvasatlan üzenetek számát mutatja (a `messages` kollekcióban, ahol `receiverId == uid` és `isRead == false`).
  - **My reviews:** A `review_comments` kollekciót figyeli, és azon kommentek számát mutatja, amelyek a felhasználó saját review-jaihoz tartoznak, nem ő írta őket, és a `seenByReviewOwnerAt` még `null`.
- **Kijelentkezés:** Az `AuthService` kijelentkezteti a felhasználót, a `PreferencesService` törli a Remember me értékét, majd a navigációs előzmények törlésével megnyílik a `LoginScreen`.
- **Privacy settings:** A fogaskerék ikon megnyitja a `PrivacySettingsScreen`-t, ahol a felhasználó beállíthatja a fiókja láthatóságát (public/private). A mentés után a képernyő visszalép a ProfileScreen-re.
- **Review megnyitása:** A legutóbbi review kártyára kattintva a `ReviewDetailsScreen` nyílik meg, majd visszatéréskor a profil újratöltődik.

## Állapotok

- **Loading:** Profiladatok betöltése alatt `CircularProgressIndicator`.
- **Empty reviews:** Ha nincs saját értékelés, a „No reviews yet” kártya jelenik meg (ikonnal és magyarázó szöveggel).
- **Error:** Firebase-hiba esetén `SnackBar` jelenik meg a hibaüzenettel (pl. „Unable to load your profile.” vagy „An unexpected error occurred while loading your profile.”).

## Screenshotok

![Profile Screen](../screenshots/15_profile1.png)
![Profile Screen](../screenshots/15_profile2.png)
