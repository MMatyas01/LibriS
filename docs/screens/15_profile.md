# 15. Profile Screen

## Cél

A bejelentkezett felhasználó profiladatainak, olvasási statisztikáinak, saját értékeléseinek és profilhoz kapcsolódó funkcióinak központi megjelenítése.

## UI Elemek

- **Header:** "My profile" cím, jobb felső **beállítás ikon** (fogaskerék) és **kijelentkezés ikon** (logout). A beállítás ikon a `PrivacySettingsScreen`-t nyitja meg, a logout ikon pedig megerősítés után kijelentkezteti a felhasználót.
- **Profilazonosító:** `UserAvatar` (base64 profilkép), felhasználónév, e-mail-cím és éves olvasási cél. A profilkép jobb alsó sarkában egy kis **ceruza ikon** jelzi, hogy a kép kattintható, és megnyitja az `EditProfileScreen`-t.
- **My Requests gomb:** Megnyitja a `MyRequestsScreen`-t. Új elbírálás esetén piros számláló badge jelenik meg (a `seenByUserAt` mező alapján).
- **Messages gomb:** Megnyitja a `MessagesScreen`-t. Olvasatlan üzenet esetén piros számláló badge jelenik meg.
- **Statisztikai kártya:**
  - Books: a felhasználó összes `library_entries` bejegyzése.
  - Finished: a `finished` státuszú bejegyzések száma.
  - Reviews: a felhasználó által írt review-k száma.
- **Latest review szekció:** A legutóbbi saját értékelés `ReviewCard` widgettel. Mellette egy **"My reviews"** gomb, ami ugyanolyan stílusú, mint a "My Requests" és "Messages" gombok (outlined, ikonnal). Ha a review-hoz új hozzászólás érkezett (és a `seenByReviewOwnerAt` még `null`), a gombon piros pötty jelenik meg.
- **My reviews gomb:** Megnyitja a `MyReviewsScreen`-t.

## Működés / Logika

- **Profiladatok:** A `users/{uid}` dokumentumból tölti be a `username`, `email`, `profileImage` (base64) és `readingGoal` mezőket.
- **Könyvstatisztika:** A `library_entries` kollekciót a bejelentkezett felhasználó `userId` értéke alapján kérdezi le.
- **Review-k:** A `reviews` kollekcióból a saját `userId` alapján lekért dokumentumokat dátum szerint csökkenő sorrendbe rendezi.
- **Könyvcímek:** A review `bookId` mezője alapján a `books` kollekcióból tölti be a könyv címét.
- **Profilfrissítés:** Az Edit Profile képernyőről visszatérve újratölti a profiladatokat.
- **Pull-to-refresh:** A teljes profil kézzel is frissíthető.
- **Értesítések (badge-ek):**
  - **My Requests:** A `book_requests` kollekciót figyeli, és azon elbírált kérések számát mutatja, ahol a `seenByUserAt` hiányzik vagy korábbi, mint a `reviewedAt`.
  - **Messages:** Az olvasatlan üzenetek számát mutatja (a `messages` kollekcióban, ahol `receiverId == uid` és `isRead == false`).
  - **My reviews:** A `review_comments` kollekciót figyeli, és azon kommentek számát mutatja, amelyek a felhasználó saját review-jaihoz tartoznak, nem ő írta őket, és a `seenByReviewOwnerAt` még `null`.
- **Kijelentkezés:** Az `AuthService` kijelentkezteti a felhasználót, a `PreferencesService` törli a Remember me értékét, majd a navigációs előzmények törlésével megnyílik a `LoginScreen`.
- **Privacy settings:** A fogaskerék ikon megnyitja a `PrivacySettingsScreen`-t, ahol a felhasználó beállíthatja a fiókja láthatóságát (public/private). A mentés után a képernyő visszalép a ProfileScreen-re.

## Állapotok

- **Loading:** Profiladatok betöltése alatt `CircularProgressIndicator`.
- **Empty reviews:** Ha nincs saját értékelés, a "No reviews yet" kártya jelenik meg.
- **Error:** Firebase-hiba esetén `SnackBar` jelenik meg.

## Screenshotok

![Profile Screen](../screenshots/15_profile1.png)
![Profile Screen](../screenshots/15_profile2.png)
