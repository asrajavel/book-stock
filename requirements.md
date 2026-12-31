# Book Stock requirements

Stage: `index.html` runs on Supabase (`schema.sql`): Google sign-in, data loaded and saved through the database functions.
Live at https://asrajavel.github.io/book-stock/ (GitHub Pages from main).
Separate from the Book Distribution app: own repo, own Supabase project, no shared tables (not merging soon).

## First launch

- The stock is Pannaga's. Every admin who signs in works as Pannaga: same home screen, same entries, no switching of views.
  The other admins are sign-ins only and appear nowhere in the app; the database notes whose account made each change.
  Every entry involves Pannaga (except books given or moved from a shelf, whoever owns them). No approval flow.
- Others are guests: a name only, listed under "Guests" on People. The round + on People adds a Person (guest)
  or a Shelf (works like the Chaitanya Center). Names are unique.
- Sign-in: Google, only the admins' accounts (Pannaga, Rajavel, Sneha) can read or write. People rows have an account
  link and an admin flag, so other logins later need no schema change: put the person's Google email on their guest row
  and their first sign-in links it, keeping all their entries. Sign-up requests, approval and the admin screens come then.
- **Your own books are always on a shelf, never in hand**: Buy and Take from the Temple ask "Keep at", Take back asks "Put at",
  Give, Sell and Return ask "From" (only shelves with books). It starts on the last shelf used. Other people do hold books: that is what
  they owe. Books left in hand by older entries show an In hand tab with "Put on a shelf".
- No push notifications (nobody else to notify).

## Problem

Volunteers hold books. Some own them; some take them from the Temple on credit (pay later)
and pass some to others. Anyone who received books pays back the person they got them from,
either with the same books or their price. Everyone must see what they hold, what they owe and what is owed to them.

## Parties

- People, plus the Temple as one party (shown with the ISKCON lotus; no login; volunteers enter their own Temple pickups, returns and payments).
- **Chaitanya Center**: a shelf, no login. Anyone can put their books there; they stay theirs (by owner, like piles).
  It never owes anything of its own. Any volunteer records what happens there:
  - Books put there are still the owner's (and, for Temple's books, still owed to the Temple by whoever took them).
  - Giving someone else's books from there means the receiver owes that owner; giving the owner their own is a return.
    Selling them means you owe that owner.

## Piles (whose books)

Each person's books in hand are kept in piles by whose they are: **Own**, **Temple's** (only for whoever took
them from the Temple), or the volunteer who owns them ("Pannaga's"). Giving or distributing books always says which pile.

A book's **owner** is the volunteer who brought it in: their own book, or one they took from the Temple.
Only the person who took books from the Temple owes the Temple for them; everyone else owes that person.
Passing on someone else's books moves the debt: the new holder owes the owner directly, the passer is out of it.
Giving the owner their own books back is a return. So debts never go round in a circle.

## Entries

All entries: kind, from, to, date, books (title + language, count); Lend and Out also name the pile.

| Kind | Meaning | Limit |
| --- | --- | --- |
| Lend | from gives books from their own or Temple's pile; they go into to's "from's" pile | that pile (Temple: any) |
| Pass | from gives on another volunteer's books; to now owes that owner | that pile |
| Return | to gets the books back into the pile they were lent from | owed books still in from's pile |
| Pay | from pays to for owed books; no books move | owed books sold (lent-on books are paid after that person pays) |
| Add | own books, owed to nobody | any |
| Out | books leave a pile: distributed, gifted, lost (still owed to that pile's person) | that pile |

- No money-only payments: a payment always names the books it pays for, at their price.
- Sold or lent-on books can't be returned, only paid for (or returned by whoever has them now).
- A pile below zero (e.g. after an edit) shows in red as "Missing an entry"; the holder fixes it.
- Everyone can see everyone's stock, loans and history (volunteers are trusted).
- **Either side records**: the giver (Give, Return, Pay) or the receiver (Take, Take back, Collect cash); it counts at once.
- **Notify the other side**: the person who didn't make the entry gets a push notification
  ("Pannaga gave you 5 books", "Ravi took 5 of your books") and fixes it if wrong. Temple and Center: no one to notify.

## Calculations (per title and language)

    owed by B to A = lent A→B − returned B→A − paid B→A
    pile           = books in − books out (lend, return, out), per pile

- Each direction is separate; A owing B and B owing A never cancel.
- Amount owed = value of books still owed.
- The person and Temple pages show owed books as a book screen (below): With you / Yours tabs, then place tabs In hand,
  each person or shelf they went on to (no button), Sold (incl. gifted, lost; with the cash to pay or collect),
  buttons under the list. Still held: holder sees Pay cash; lender has Take cash in the bar
  (cash for books not marked sold saves the sale and the payment together). Sold: holder sees Pay, lender sees Collect cash.
  Books go back with Take back (onto a shelf).

## Screens

- **Stock**: Need to pay ₹, Need to get ₹;
  then my books as on every book screen (below): per pile, at each shelf, and Cash (still owed to that
  pile's person). Money from own books isn't tracked. Cash shows money rows, not books: Sold by me, one row per person who paid me, Paid to <person>;
  they add up to "To pay <person>". Tap a row for its entries. Bar: Sell books, Buy books.
- **People**: a who-owes-whom map on top (money only, no shelves; in rows, whoever is owed above whoever owes them,
  so arrows point up from payer to payee with ₹; only those with an arrow; your arrows in blue; tap a person to open them), then each person with "You need to pay ₹ · N books", "You need to get ₹ · N books", or All clear;
  in three blocks: Sources (Temple and Subsidy), Shelves, Guests.
- **Person** (volunteer): one page. "Need to pay A · ₹" and "Need to get from A · ₹", each only when not empty, then one book screen:
  **With you** (A's books you hold), **Yours** (your books A holds, wherever they went), then A's other piles (Own, Temple's…);
  history (collapsed). Bar: Take back and Take cash (only while A holds your books), Give books.
- **Temple page**: "Need to pay Temple · ₹", then the owed books by place (Pay), history (collapsed). Bar: Return books (while a shelf has some), Take books.
- **Pickers** (Buy, Give, Take, Sell, Return, Pay…) are full screens: back arrow top left (asks "Discard changes?"
  once books are picked; the phone's back too), total and Save in the bottom bar. Give, Sell and Move start with the shelf, then Whose books (each owner, then Own / Temple's); each pile and shelf keeps its own counts,
  and Save records all of them (one entry per pile).
  Books are picked as in Book Distribution: language tags (ENG, KIDS, TAM, HIN, KAN, TEL, then A to Z), search by name or initials,
  common books first; the count is typed or set with − and +, up to what the pile holds; a plain tick box after + picks all copies (untick: none; not shown where there is no limit). The whole catalogue (Buy, Take from Temple) folds rare books under "More books"; a pile lists all its books.
  Every screen shows all language tags: those with books there first, the rest greyed out after them; search only when there are more than 8 books.
- **Book screens** (Stock, a person's stock, a shelf page): Whose books tabs (Own, Temple's, Pannaga's…; on a shelf, one per
  owner by name, mine first, shown even when only one, so a Temple's pile reads as its owner's; elsewhere none when only one), then place tabs (Stock: each shelf, Cash with "To pay <person> · ₹";
  shelf: Own, Temple's), shown even when only one, except when the books are only in hand (or, on a shelf, only Own); then the picker's language
  tags, then that place's books. Each tab and language tag shows its book count in a blue tag (Cash shows ₹, and its sold books don't count in the pile's tab) (a row of tabs that runs out of room scrolls sideways, like the language tags). Pickers too: the Whose books switch and each language tag show what the pile holds; a language tag also shows how many are picked (solid blue). Tab, place and language carry over between screens.
- A shelf keeps each owner's books by pile (own or Temple's); picking from a shelf shows the owner ("Pannaga's", shown even when only one), then a second row Own / Temple's
  (left out when that owner has only Own there). Moving books to another shelf changes no debt (History: "Moved Pannaga's from A to B").
- **Chaitanya Center page**: Books here (by owner's name, mine first), history (collapsed). Bar: Move books. In People it is the last row (square icon); not on the map.
- **Entries look the same everywhere** (History, a person's or shelf's history, a Cash row): short rows under date headings, with
  what happened, the book count, the shelf and ₹, no book names. Tap a row for the entry's own screen: date, count, ₹ and all its books
  (language tags only when more than 8 titles). A Cash row with one payment opens it directly,
  and shows only the books that count in that pile (a payment can cover two piles; History has all of it).
- **History**: my entries (and shelf takes I recorded for others), newest first; a give or distribute from someone else's pile says whose.
  The entry screen's bar has "Delete entry" (bin icon), which asks first (a mistake is fixed by deleting it and entering it again; no edit).
  Not allowed when later entries used its books (a pile would go below zero): "Can't delete", delete those first.

## Books

The Book Distribution catalogue, copied once (`books.js`, `covers/`): name, short name, language (3-letter code, or KIDS for kids books), kind
(common, rare, kids), price. New books and price changes are made in both apps.

## Build

Done:

- Supabase project of its own: Google sign-in (admins only; row rules), Postgres.
- Tables: books; people (guests, plus Temple and Chaitanya Center rows); stock entries (kind, from, to, pile, sold, date, who recorded);
  stock lines (entry, book, count, price on that day). Each save goes through one database function, all or nothing.
- A sale from a shelf, or books bought straight onto one, is one entry that names the shelf; the app replays it as two steps.
- Balances are worked out in the browser from all entries.
- Audit log trigger; "Saving…" and "No internet" messages; manifest, icons and service worker, as in Book Distribution.
  Install hint on the sign-in screen only.

Planned:

- Daily backup and keep-alive job, as in Book Distribution.
- A return or payment settles the oldest loan first.

## Open points

- Link to the Book Distribution app: should its sales count as "Out" automatically?
- Duplicate warning.
