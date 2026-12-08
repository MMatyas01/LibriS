# 06. Main Navigation (Bottom Navbar)

## Cél

A bejelentkezés utáni fő váz, ami összefogja az alsó menüsáv képernyőit.

## Működés / Logika

- `IndexedStack`-et használ, ami azt jelenti, hogy a képernyők állapota megmarad (nem töltődik újra az adat, ha átváltunk egy másik képernyőre és vissza).
- **Képernyők:**
  0. `HomeScreen` (Megvalósítva)
  1. `MyLibraryScreen` (Megvalósítva)
  2. `DiscoverScreen` (Megvalósítva)
  3. Community (Placeholder)
  4. `ProfileScreen` (Megvalósítva)
- **Vissza gomb kezelése (PopScope + Tab History):**
  - A navigáció egy belső veremmel (`_tabHistory`) működik, ami a meglátogatott tab-ok sorrendjét tárolja.
  - Amikor a felhasználó egy új tabra vált (pl. Home -> Discover -> My Library), a tab indexe bekerül a verembe.
  - A vissza gomb (`PopScope`) hatására a verem tetejéről eltávolítja az aktuális tabot, és visszalép az előzőre.
  - Ha a verem már csak a Home tabot tartalmazza (azaz nincs több előzmény), akkor a vissza gomb kilép az alkalmazásból.
- **Értesítések:** A `Profile` ikon mellett egy piros pötty jelenik meg, ha van olvasatlan üzenet, új elbírálású könyvkérés vagy új hozzászólás a felhasználó review-jához.
