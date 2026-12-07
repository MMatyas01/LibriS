# Adatbázis és Biztonsági Szabályok

## Firestore Kollekciók

### `users`

A regisztrált felhasználók profiljai. Az adatok inicializálása a regisztrációkor történik.

- `email` (String): A felhasználó e-mail címe.
- `username` (String): Alapértelmezetten az e-mail `@` előtti része.
- `profileImage` (String): Profilkép **base64 kódolású** stringként tárolva.
- `accountVisibility` (String): Alapértelmezetten 'public'. ('private' esetén a user nem tud lájkolni, kommentelni, és a neve "Anonymous"-ként jelenik meg másoknak).
- `createdAt` (Timestamp): A regisztráció időpontja.
- `readingGoal` (Integer | null): Éves olvasási cél.

### `books`

A könyvek központi adatbázisa.

- `title` (String), `author` (String), `coverUrl` (String, **base64 kódolású**), `description` (String), `genre` (String), `isbn` (String), `pageCount` (Integer), `publicationYear` (Timestamp), `publisher` (String).

### `library_entries`

A felhasználók saját polcai.

- `userId` (String), `bookId` (String), `status` (String: 'reading', 'want_to_read', 'finished'), `currentPage` (Integer), `progressVisibility` (String), `addedAt` (Timestamp), `lastReadAt` (Timestamp).

### `reviews`

A könyvekhez írt értékelések.

- `userId` (String): Író UID-ja.
- `bookId` (String): Érintett könyv.
- `rating` (Integer): 1-5 közötti egész szám.
- `text` (String): A vélemény szövege.
- `createdAt` (Timestamp), `updatedAt` (Timestamp).
- `likedBy` (Array<String>): Azon felhasználók UID-jai, akik lájkolták. A lájkok számát a tömb hossza adja.

### `review_comments`

A véleményekhez írt hozzászólások.

- `reviewId` (String): Melyik review-hoz tartozik.
- `userId` (String): Író UID-ja.
- `text` (String): A hozzászólás szövege.
- `createdAt` (Timestamp), `updatedAt` (Timestamp).

### `messages`

A felhasználók közötti üzenetváltás.

- `senderId` (String): Küldő UID-ja.
- `receiverId` (String): Címzett UID-ja.
- `content` (String): Az üzenet szövege (max. 2000 karakter).
- `sentAt` (Timestamp): Küldés időpontja.
- `isRead` (Boolean): Olvasott-e az üzenet.
- `type` (String): Az üzenet típusa: 'text' vagy 'book'.
- `bookId` (String | null): Megosztott könyv ID-ja (csak 'book' típus esetén).
- `bookTitle` (String | null): Megosztott könyv címe (csak 'book' típus esetén).
- `bookAuthor` (String | null): Megosztott könyv szerzője (csak 'book' típus esetén).
- `bookCoverUrl` (String | null): Megosztott könyv borítóképe (csak 'book' típus esetén).

### `book_requests`

Új könyvek kérése a központi katalógusba. A beküldött kérés még nem kerül be a `books` kollekcióba, azt adminisztrátor bírálja el. **Jóváhagyás után a könyv bekerül a közös könyvtárba (Discover), ahonnan minden felhasználó elérheti.**

- `userId` (String): A kérelmező UID-ja.
- `proposedTitle` (String): A javasolt könyv címe (max. 200 karakter).
- `proposedAuthor` (String): A javasolt szerző (max. 200 karakter).
- `isbn` (String | null): Opcionális ISBN szám (max. 20 karakter).
- `publicationYear` (Integer | null): Opcionális kiadási év (1000-2100 között).
- `publisher` (String | null): Opcionális kiadó (max. 200 karakter).
- `imageUrl` (String | null): Opcionális borítókép (**base64 kódolású** string, max. 1 300 000 karakter).
- `status` (String): 'pending', 'approved', 'rejected' vagy 'cancelled'.
- `createdAt` (Timestamp): A kérés beküldésének időpontja.
- `reviewedAt` (Timestamp | null): Az elbírálás időpontja (amíg nincs elbírálva, addig null).
- `adminNote` (String): Az adminisztrátor megjegyzése (alapértelmezetten üres string).
- `seenByUserAt` (Timestamp | null): A felhasználó látta-e már az elbírálást (badge-hez).

---

## Indexek (Composite Indexes)

A Firestore-ban az összetett lekérdezésekhez (pl. szűrés + rendezés) egyedi indexek szükségesek. A következő indexek kerültek beállításra a Firebase Console-ön:

1. **`library_entries`**: `status` (Ascending), `userId` (Ascending), `addedAt` (Descending)
2. **`reviews`**: `bookId` (Ascending), `createdAt` (Descending)
3. **`review_comments`**: `reviewId` (Ascending), `createdAt` (Ascending)
4. **`review_comments`**: `reviewId` (Ascending), `createdAt` (Descending)
*(Megjegyzés: A `book_requests` kollekció a kliensoldali rendezést használja, ezért ahhoz nem szükséges összetett index.)*

---

## Biztonsági Szabályok (Firestore Rules)

```javascript
rules_version = '2';

service cloud.firestore {
  match /databases/{database}/documents {

    function isSignedIn() {
      return request.auth != null;
    }

    function isCurrentUser(userId) {
      return isSignedIn()
          && request.auth.uid == userId;
    }

    function userExists(userId) {
      return exists(
        /databases/$(database)/documents/users/$(userId)
      );
    }

    function isPublicUser(userId) {
      return userExists(userId)
          && get(
            /databases/$(database)/documents/users/$(userId)
          ).data.get(
            'accountVisibility',
            'private'
          ) == 'public';
    }

    function bookExists(bookId) {
      return exists(
        /databases/$(database)/documents/books/$(bookId)
      );
    }

    function reviewExists(reviewId) {
      return exists(
        /databases/$(database)/documents/reviews/$(reviewId)
      );
    }

    // ÚJ: Review tulajdonos ellenőrzése
    function isReviewOwner(reviewId) {
      return reviewExists(reviewId)
          && get(
            /databases/$(database)/documents/reviews/$(reviewId)
          ).data.userId == request.auth.uid;
    }

    /*
     * Reading Circle helper functions
     */

    function circleExists(circleId) {
      return exists(
        /databases/$(database)/documents/reading_circles/$(circleId)
      );
    }

    function circleData(circleId) {
      return get(
        /databases/$(database)/documents/reading_circles/$(circleId)
      ).data;
    }

    function membershipDocumentId(
      circleId,
      userId
    ) {
      return circleId + '_' + userId;
    }

    function membershipExists(
      circleId,
      userId
    ) {
      return exists(
        /databases/$(database)/documents/circle_members/$(membershipDocumentId(circleId, userId))
      );
    }

    function membershipData(
      circleId,
      userId
    ) {
      return get(
        /databases/$(database)/documents/circle_members/$(membershipDocumentId(circleId, userId))
      ).data;
    }

    function isCircleMember(
      circleId,
      userId
    ) {
      return isSignedIn()
          && membershipExists(
            circleId,
            userId
          );
    }

    function isCurrentUserCircleMember(
      circleId
    ) {
      return isSignedIn()
          && isCircleMember(
            circleId,
            request.auth.uid
          );
    }

    function isCircleOwner(circleId) {
      return isSignedIn()
          && circleExists(circleId)
          && circleData(circleId).ownerId
              == request.auth.uid;
    }

    function isCircleModerator(circleId) {
      return isSignedIn()
          && membershipExists(
            circleId,
            request.auth.uid
          )
          && membershipData(
            circleId,
            request.auth.uid
          ).role == 'moderator';
    }

    function isCircleAdmin(circleId) {
      return isCircleOwner(circleId)
          || isCircleModerator(circleId);
    }

    function isValidCircleRole(role) {
      return role == 'owner'
          || role == 'moderator'
          || role == 'member';
    }

    /*
     * Books
     */

    match /books/{bookId} {
      allow read: if true;
    }

    /*
     * Library entries
     */

    match /library_entries/{entryId} {
      allow read: if isSignedIn()
                  && request.auth.uid
                      == resource.data.userId;

      allow create: if isSignedIn()
                    && request.auth.uid
                        == request.resource.data.userId
                    && bookExists(
                      request.resource.data.bookId
                    );

      allow update: if isSignedIn()
                    && request.auth.uid
                        == resource.data.userId
                    && request.resource.data.userId
                        == resource.data.userId
                    && request.resource.data.bookId
                        == resource.data.bookId;

      allow delete: if isSignedIn()
                    && request.auth.uid
                        == resource.data.userId;
    }

    /*
     * Users
     */

    match /users/{userId} {
      allow create: if isCurrentUser(userId);

      allow update, delete:
          if isCurrentUser(userId);

      allow read: if isCurrentUser(userId)
                  || (
                    isSignedIn()
                    && isPublicUser(
                      request.auth.uid
                    )
                    && resource.data.get(
                      'accountVisibility',
                      'private'
                    ) == 'public'
                  );
    }

    /*
     * Reviews
     */

    match /reviews/{reviewId} {
      allow read: if true;

      allow create: if isSignedIn()
              && request.resource.data.keys().hasOnly([
                'reviewId',
                'userId',
                'text',
                'createdAt',
                'updatedAt',
                'seenByReviewOwnerAt'
              ])
              && request.resource.data.userId
                  == request.auth.uid
              && reviewExists(
                request.resource.data.reviewId
              )
              && request.resource.data.text
                  is string
              && request.resource.data.text.size()
                  > 0
              && request.resource.data.text.size()
                  <= 1000
              && request.resource.data.get(
                'seenByReviewOwnerAt',
                null
              ) == null;

      allow update: if isSignedIn()
              && (
                // A review szerzője módosíthatja
                // az értékelést és a szöveget.
                (
                  request.auth.uid
                      == resource.data.userId
                  && request.resource.data.userId
                      == resource.data.userId
                  && request.resource.data.bookId
                      == resource.data.bookId
                  && request.resource.data.createdAt
                      == resource.data.createdAt
                  && request.resource.data.rating
                      is int
                  && request.resource.data.rating >= 1
                  && request.resource.data.rating <= 5
                  && request.resource.data.text
                      is string
                  && request.resource.data.text.size()
                      > 0
                  && request.resource.data.text.size()
                      <= 2000
                )

                ||

                // Egy publikus, bejelentkezett user
                // kizárólag a likedBy listát módosíthatja.
                (
                  isPublicUser(request.auth.uid)
                  && request.resource.data.diff(
                    resource.data
                  ).affectedKeys().hasOnly([
                    'likedBy'
                  ])
                  && request.resource.data.likedBy
                      is list
                  && request.resource.data.likedBy.size()
                      <= 10000
                )
              );

      allow delete: if isSignedIn()
                    && request.auth.uid
                        == resource.data.userId;
    }

    /*
     * Review comments
     */

    match /review_comments/{commentId} {
      allow read: if true;

      allow create: if isSignedIn()
                    && request.resource.data.keys().hasOnly([
                      'reviewId',
                      'userId',
                      'text',
                      'createdAt',
                      'updatedAt',
                      'seenByReviewOwnerAt'
                    ])
                    && request.resource.data.userId
                        == request.auth.uid
                    && reviewExists(
                      request.resource.data.reviewId
                    )
                    && request.resource.data.text
                        is string
                    && request.resource.data.text.size()
                        > 0
                    && request.resource.data.text.size()
                        <= 1000
                    // Alapértelmezetten null-nak kell lennie
                    && request.resource.data.seenByReviewOwnerAt == null;

      // 1. A komment írója szerkesztheti a szöveget
      allow update: if isSignedIn()
                    && request.auth.uid
                        == resource.data.userId
                    && request.resource.data.userId
                        == resource.data.userId
                    && request.resource.data.reviewId
                        == resource.data.reviewId
                    && request.resource.data.createdAt
                        == resource.data.createdAt
                    && request.resource.data.text
                        is string
                    && request.resource.data.text.size()
                        > 0
                    && request.resource.data.text.size()
                        <= 1000;

      // 2. A review tulajdonosa beállíthatja a "seenByReviewOwnerAt" mezőt
      // (Az időbélyeg értékét nem ellenőrizzük, mert a kliens FieldValue.serverTimestamp()-et küld)
      allow update: if isSignedIn()
                    && isReviewOwner(resource.data.reviewId)
                    && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['seenByReviewOwnerAt']);

      allow delete: if isSignedIn()
                    && request.auth.uid
                        == resource.data.userId;
    }

    /*
     * Private messages
     */

    match /messages/{messageId} {
      allow read: if isSignedIn()
                  && (
                    request.auth.uid
                        == resource.data.senderId
                    || request.auth.uid
                        == resource.data.receiverId
                  );

      allow create: if isSignedIn()
                    && request.resource.data.keys().hasOnly([
                      'senderId',
                      'receiverId',
                      'content',
                      'sentAt',
                      'isRead',
                      'type',
                      'bookId',
                      'bookTitle',
                      'bookAuthor',
                      'bookCoverUrl'
                    ])
                    && request.resource.data.keys().hasAll([
                      'senderId',
                      'receiverId',
                      'content',
                      'sentAt',
                      'isRead',
                      'type'
                    ])
                    && request.resource.data.senderId
                        == request.auth.uid
                    && request.resource.data.receiverId
                        != request.auth.uid
                    && request.resource.data.receiverId
                        is string
                    && request.resource.data.receiverId.size()
                        > 0
                    && userExists(
                      request.resource.data.receiverId
                    )
                    && request.resource.data.content
                        is string
                    && request.resource.data.content.size()
                        <= 2000
                    && request.resource.data.isRead
                        == false
                    && (
                      request.resource.data.type
                          == 'text'
                      || request.resource.data.type
                          == 'book'
                    )
                    && (
                      request.resource.data.type
                          != 'text'
                      || (
                        request.resource.data.content.size()
                            > 0
                        && !(
                          'bookId'
                          in request.resource.data
                        )
                        && !(
                          'bookTitle'
                          in request.resource.data
                        )
                        && !(
                          'bookAuthor'
                          in request.resource.data
                        )
                        && !(
                          'bookCoverUrl'
                          in request.resource.data
                        )
                      )
                    )
                    && (
                      request.resource.data.type
                          != 'book'
                      || (
                        request.resource.data.keys().hasAll([
                          'bookId',
                          'bookTitle',
                          'bookAuthor',
                          'bookCoverUrl'
                        ])
                        && request.resource.data.bookId
                            is string
                        && request.resource.data.bookId.size()
                            > 0
                        && bookExists(
                          request.resource.data.bookId
                        )
                        && request.resource.data.bookTitle
                            is string
                        && request.resource.data.bookTitle.size()
                            > 0
                        && request.resource.data.bookTitle.size()
                            <= 300
                        && request.resource.data.bookAuthor
                            is string
                        && request.resource.data.bookAuthor.size()
                            <= 300
                        && (
                          request.resource.data.bookCoverUrl
                              == null
                          || (
                            request.resource.data.bookCoverUrl
                                is string
                            && request.resource.data.bookCoverUrl
                                .size() <= 1300000
                          )
                        )
                      )
                    );

      allow update: if isSignedIn()
                    && request.auth.uid
                        == resource.data.receiverId
                    && request.resource.data.diff(
                      resource.data
                    ).affectedKeys().hasOnly([
                      'isRead'
                    ])
                    && request.resource.data.isRead
                        == true;

      allow delete: if isSignedIn()
                    && request.auth.uid
                        == resource.data.senderId;
    }

    /*
     * Reading Circles
     */

    match /reading_circles/{circleId} {
      allow read: if isSignedIn()
                  && (
                    resource.data.isPublic
                        == true
                    || isCurrentUserCircleMember(
                      circleId
                    )
                  );

      allow create: if isSignedIn()
                    && request.resource.data.keys().hasOnly([
                      'name',
                      'description',
                      'genre',
                      'ownerId',
                      'activeBookId',
                      'isPublic',
                      'createdAt'
                    ])
                    && request.resource.data.keys().hasAll([
                      'name',
                      'description',
                      'genre',
                      'ownerId',
                      'activeBookId',
                      'isPublic',
                      'createdAt'
                    ])
                    && request.resource.data.ownerId
                        == request.auth.uid
                    && request.resource.data.name
                        is string
                    && request.resource.data.name.size()
                        >= 3
                    && request.resource.data.name.size()
                        <= 80
                    && request.resource.data.description
                        is string
                    && request.resource.data.description.size()
                        <= 500
                    && request.resource.data.genre
                        is string
                    && request.resource.data.genre.size()
                        > 0
                    && request.resource.data.genre.size()
                        <= 80
                    && request.resource.data.isPublic
                        is bool
                    && request.resource.data.createdAt
                        == request.time
                    && (
                      request.resource.data.activeBookId
                          == null
                      || (
                        request.resource.data.activeBookId
                            is string
                        && request.resource.data.activeBookId.size()
                            > 0
                        && bookExists(
                          request.resource.data.activeBookId
                        )
                      )
                    );

      allow update: if isCircleOwner(circleId)
                    && request.resource.data.keys().hasOnly([
                      'name',
                      'description',
                      'genre',
                      'ownerId',
                      'activeBookId',
                      'isPublic',
                      'createdAt'
                    ])
                    && request.resource.data.ownerId
                        == resource.data.ownerId
                    && request.resource.data.createdAt
                        == resource.data.createdAt
                    && request.resource.data.name
                        is string
                    && request.resource.data.name.size()
                        >= 3
                    && request.resource.data.name.size()
                        <= 80
                    && request.resource.data.description
                        is string
                    && request.resource.data.description.size()
                        <= 500
                    && request.resource.data.genre
                        is string
                    && request.resource.data.genre.size()
                        > 0
                    && request.resource.data.genre.size()
                        <= 80
                    && request.resource.data.isPublic
                        is bool
                    && (
                      request.resource.data.activeBookId
                          == null
                      || (
                        request.resource.data.activeBookId
                            is string
                        && request.resource.data.activeBookId.size()
                            > 0
                        && bookExists(
                          request.resource.data.activeBookId
                        )
                      )
                    );

      allow delete: if isCircleOwner(circleId);
    }

    /*
     * Reading Circle memberships
     *
     * Document ID:
     * {circleId}_{userId}
     */

    match /circle_members/{membershipId} {
      allow read: if isSignedIn()
                  && (
                    request.auth.uid
                        == resource.data.userId
                    || isCircleAdmin(
                      resource.data.circleId
                    )
                    || (
                      circleExists(
                        resource.data.circleId
                      )
                      && circleData(
                        resource.data.circleId
                      ).isPublic == true
                    )
                    || isCurrentUserCircleMember(
                      resource.data.circleId
                    )
                  );

      allow create: if isSignedIn()
                    && request.resource.data.keys().hasOnly([
                      'circleId',
                      'userId',
                      'role',
                      'joinedAt'
                    ])
                    && request.resource.data.keys().hasAll([
                      'circleId',
                      'userId',
                      'role',
                      'joinedAt'
                    ])
                    && membershipId
                        == membershipDocumentId(
                          request.resource.data.circleId,
                          request.resource.data.userId
                        )
                    && userExists(
                      request.resource.data.userId
                    )
                    && circleExists(
                      request.resource.data.circleId
                    )
                    && request.resource.data.joinedAt
                        == request.time
                    && (
                      (
                        request.resource.data.userId
                            == request.auth.uid
                        && circleData(
                          request.resource.data.circleId
                        ).ownerId == request.auth.uid
                        && request.resource.data.role
                            == 'owner'
                      )
                      ||
                      (
                        request.resource.data.userId
                            == request.auth.uid
                        && circleData(
                          request.resource.data.circleId
                        ).isPublic == true
                        && circleData(
                          request.resource.data.circleId
                        ).ownerId != request.auth.uid
                        && request.resource.data.role
                            == 'member'
                      )
                      ||
                      (
                        request.resource.data.userId
                            != request.auth.uid
                        && isCircleAdmin(
                          request.resource.data.circleId
                        )
                        && request.resource.data.role
                            == 'member'
                      )
                    );

      allow update: if isCircleOwner(
                      resource.data.circleId
                    )
                    && resource.data.role
                        != 'owner'
                    && request.resource.data.circleId
                        == resource.data.circleId
                    && request.resource.data.userId
                        == resource.data.userId
                    && request.resource.data.joinedAt
                        == resource.data.joinedAt
                    && isValidCircleRole(
                      request.resource.data.role
                    )
                    && request.resource.data.role
                        != 'owner';

      allow delete: if isSignedIn()
                    && resource.data.role
                        != 'owner'
                    && (
                      request.auth.uid
                          == resource.data.userId
                      || isCircleAdmin(
                        resource.data.circleId
                      )
                    );
    }

    /*
     * Reading Circle group chat
     */

    match /circle_messages/{messageId} {
      allow read: if isSignedIn()
                  && isCircleMember(
                    resource.data.circleId,
                    request.auth.uid
                  );

      allow create: if isSignedIn()
                    && request.resource.data.keys().hasOnly([
                      'circleId',
                      'senderId',
                      'type',
                      'content',
                      'bookId',
                      'sentAt'
                    ])
                    && request.resource.data.keys().hasAll([
                      'circleId',
                      'senderId',
                      'type',
                      'content',
                      'bookId',
                      'sentAt'
                    ])
                    && request.resource.data.senderId
                        == request.auth.uid
                    && circleExists(
                      request.resource.data.circleId
                    )
                    && isCircleMember(
                      request.resource.data.circleId,
                      request.auth.uid
                    )
                    && request.resource.data.sentAt
                        == request.time
                    && request.resource.data.content
                        is string
                    && request.resource.data.content.size()
                        <= 2000
                    && (
                      request.resource.data.type
                          == 'text'
                      || request.resource.data.type
                          == 'book'
                    )
                    && (
                      request.resource.data.type
                          != 'text'
                      || (
                        request.resource.data.content.size()
                            > 0
                        && request.resource.data.bookId
                            == null
                      )
                    )
                    && (
                      request.resource.data.type
                          != 'book'
                      || (
                        request.resource.data.bookId
                            is string
                        && request.resource.data.bookId.size()
                            > 0
                        && bookExists(
                          request.resource.data.bookId
                        )
                      )
                    );

      allow update: if false;

      allow delete: if isSignedIn()
                    && (
                      request.auth.uid
                          == resource.data.senderId
                      || isCircleAdmin(
                        resource.data.circleId
                      )
                    );
    }

    /*
     * Book requests
     */

    match /book_requests/{requestId} {
      allow read: if isSignedIn()
                  && request.auth.uid
                      == resource.data.userId;

      allow create: if isSignedIn()
                    && request.resource.data.keys().hasOnly([
                      'userId',
                      'proposedTitle',
                      'proposedAuthor',
                      'isbn',
                      'publicationYear',
                      'publisher',
                      'imageUrl',
                      'status',
                      'createdAt',
                      'reviewedAt',
                      'adminNote',
                      'seenByUserAt'
                    ])
                    && request.resource.data.userId
                        == request.auth.uid
                    && request.resource.data.status
                        == 'pending'
                    && request.resource.data.createdAt
                        is timestamp
                    && request.resource.data.reviewedAt
                        == null
                    && request.resource.data.adminNote
                        == ''
                    && request.resource.data.seenByUserAt
                        == null
                    && request.resource.data.proposedTitle
                        is string
                    && request.resource.data.proposedTitle.size()
                        > 0
                    && request.resource.data.proposedTitle.size()
                        <= 200
                    && request.resource.data.proposedAuthor
                        is string
                    && request.resource.data.proposedAuthor.size()
                        > 0
                    && request.resource.data.proposedAuthor.size()
                        <= 200
                    && (
                      request.resource.data.isbn
                          == null
                      || (
                        request.resource.data.isbn
                            is string
                        && request.resource.data.isbn.size()
                            <= 20
                      )
                    )
                    && (
                      request.resource.data.publicationYear
                          == null
                      || (
                        request.resource.data.publicationYear
                            is int
                        && request.resource.data.publicationYear
                            >= 1000
                        && request.resource.data.publicationYear
                            <= 2100
                      )
                    )
                    && (
                      request.resource.data.publisher
                          == null
                      || (
                        request.resource.data.publisher
                            is string
                        && request.resource.data.publisher.size()
                            <= 200
                      )
                    )
                    && (
                      request.resource.data.imageUrl
                          == null
                      || (
                        request.resource.data.imageUrl
                            is string
                        && request.resource.data.imageUrl.size()
                            <= 1300000
                      )
                    );

      allow update: if isSignedIn()
                    && request.auth.uid
                        == resource.data.userId
                    && (
                      (
                        resource.data.status
                            == 'pending'
                        && request.resource.data.diff(
                          resource.data
                        ).affectedKeys().hasOnly([
                          'status'
                        ])
                        && request.resource.data.status
                            == 'cancelled'
                      )
                      ||
                      (
                        resource.data.reviewedAt
                            != null
                        && request.resource.data.diff(
                          resource.data
                        ).affectedKeys().hasOnly([
                          'seenByUserAt'
                        ])
                        && request.resource.data.seenByUserAt
                            == request.time
                      )
                    );

      allow delete: if isSignedIn()
                    && request.auth.uid
                        == resource.data.userId
                    && resource.data.status
                        == 'pending';
    }
  }
}
