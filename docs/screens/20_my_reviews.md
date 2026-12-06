# 20. My Reviews Screen

## Cél

A felhasználó által írt review-k és azoknak a review-knak az összegyűjtött megjelenítése, amelyekhez a felhasználó kommentet írt. A képernyő jelzi, ha valamelyik review-hoz új hozzászólás érkezett (a `seenByReviewOwnerAt` mező alapján).

## UI Elemek

- **AppBar:** "My reviews" cím és vissza gomb.
- **Your reviews szekció:** A felhasználó összes saját értékelése.
- **Reviews you commented on szekció:** Más felhasználók azon értékelései, amelyekhez az aktuális user kommentet írt.
- **Összecsukható szekciók:** Mindkét lista külön nyitható és csukható.
- **Darabszám badge:** A szekció fejlécében megjelenik a review-k száma.
- **ReviewCard:** Könyvcím, értékelés, review-szöveg, és ha van új hozzászólás, a kártya jobb felső sarkában egy **"New comment"** címke.
- **Empty state:** Külön üzenet jelenik meg, ha valamelyik kategória üres.

## Működés / Logika

- **Saját review-k:** A `reviews` kollekcióból a jelenlegi user `userId` értéke alapján töltődnek be.
- **Kommentelt review-k:** A `review_comments` kollekcióból lekéri a saját kommenteket, összegyűjti az egyedi `reviewId` értékeket, majd betölti a kapcsolódó review dokumentumokat.
- **Duplikáció elkerülése:** A saját review nem jelenik meg újra a kommentelt kategóriában.
- **Könyvcím:** A review `bookId` mezője alapján a `books` kollekcióból töltődik be.
- **Rendezés és "New comment" jelzés:** A `_sortReviewsWithNewComments` metódus a `review_comments` kollekcióból egyetlen lekérdezéssel (`whereIn`) betölti az összes kommentet a megjelenített review-khoz. Ezután meghatározza, hogy melyik review-hoz van olyan komment, amit **nem a felhasználó írt**, és a `seenByReviewOwnerAt` mező még `null`. Az ilyen review-k a lista tetejére kerülnek, és a `ReviewCard` megkapja a `hasNewComment: true` flaget, ami megjeleníti a "New comment" címkét.
- **Rendezési logika:** A lista elsődlegesen a `hasNewComment` flag szerint rendeződik (az új hozzászólással rendelkező review-k felülre kerülnek), másodlagosan pedig a `createdAt` szerint, legújabbtól a legrégebbiig.
- **Navigáció:** A review kártyára kattintva megnyílik a `ReviewDetailsScreen`. Ha a felhasználó a review tulajdonosa, a `ReviewDetailsScreen` megnyitásakor a `_markCommentsAsSeen` metódus frissíti a `seenByReviewOwnerAt` mezőt, így a "New comment" címke eltűnik a következő betöltéskor.
- **Frissítés:** Visszatéréskor és pull-to-refresh használatakor a listák újratöltődnek.
- **Összecsukás:** A "Your reviews" alapból nyitott, a "Reviews you commented on" alapból zárt.

## Állapotok

- **Loading:** Adatok betöltése alatt `CircularProgressIndicator`.
- **Empty own reviews:** "No reviews yet".
- **Empty commented reviews:** "No commented reviews yet".
- **Error:** Firebase-hiba esetén `SnackBar`.

## Screenshotok

![My Reviews Screen](../screenshots/20_my_reviews1.png)
![My Reviews Screen](../screenshots/20_my_reviews2.png)
