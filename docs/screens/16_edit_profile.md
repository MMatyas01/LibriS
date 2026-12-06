# 16. Edit Profile Screen

## Cél

A felhasználó szerkeszthető profiladatainak módosítása, valamint profilkép kiválasztása a galériából.

## UI Elemek

- **AppBar:** "Edit profile" cím és vissza gomb.
- **Profilkép:** Kattintható kör alakú avatar, galéria ikon és előnézet. A kép a `UserAvatar` widgeten keresztül jelenik meg, base64 stringből dekódolva.
- **Choose from gallery:** Megnyitja a galériát, ahonnan a felhasználó kiválaszthatja az új profilképet.
- **Remove profile picture:** Törli a kiválasztott vagy korábban mentett profilképet.
- **Email address:** Csak olvasható mező.
- **Username:** Szerkeszthető felhasználónév, legfeljebb 30 karakter.
- **Annual reading goal:** Egész számként megadható éves könyvcél.
- **Save changes:** Elmenti a módosításokat (base64 képkódolással) és visszatér a Profile képernyőre.

## Működés / Logika

- **Adatbetöltés:** A `users/{uid}` dokumentumból tölti be az `email`, `username`, `readingGoal` és `profileImage` mezőket. A `profileImage` mostantól **base64 string** (nem URL).
- **Képkiválasztás:** Az `image_picker` csomag `ImageSource.gallery` forrását használja, `imageQuality: 70` és `maxWidth: 512` beállításokkal (a Firestore 1 MB-os limitje miatt).
- **Előnézet:** A kiválasztott kép `MemoryImage` segítségével azonnal megjelenik mentés előtt.
- **Képfeltöltés (base64):** Mentéskor a `_selectedImageBytes` tartalmát az `ImageUtils.encodeBytes` segítségével base64 stringgé kódolja, majd ellenőrzi, hogy belefér-e a Firestore limitbe (`ImageUtils.fitsInDocument`). A base64 string a `profileImage` mezőbe kerül.
- **Méretkorlát:** Legfeljebb 5 MB-os kép tölthető fel. Ha a kép nagyobb, hibaüzenet jelenik meg.
- **Mentett mezők:** Csak a `username`, `readingGoal` és `profileImage` mezők frissülnek.
- **Adatmodell:** A képernyő nem hoz létre `displayName`, `bio` vagy `updatedAt` mezőt.

## Validáció

- **Username:** Legalább 3 karakter; csak betű, szám, pont, aláhúzás és kötőjel használható.
- **Reading goal:** Egész szám, 0 és 1000 között.
- **Profile image:** A kiválasztott fájl nem lehet üres és legfeljebb 5 MB lehet. A base64 kódolás után a stringnek bele kell férnie a Firestore 1 MB-os limitjébe (a `fitsInDocument` ellenőrzi).

## Állapotok

- **Loading:** Profiladatok betöltése alatt `CircularProgressIndicator`.
- **Selecting image:** A profilképen kis folyamatjelző jelenik meg.
- **Saving:** A Save gomb letiltódik és folyamatjelzőt mutat.
- **Error:** Kiválasztási vagy Firebase-hiba esetén `SnackBar`. Ha a kép túl nagy, a "The image is too large for the database." üzenet jelenik meg.

## Screenshotok

![Edit Profile Screen](../screenshots/16_edit_profile.png)
