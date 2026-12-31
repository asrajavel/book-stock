# Temple request lists

Book requests copied from the temple's app (Brihat Mridanga, "Request Books" screen), to compare with Book Stock.
Reference only: the app doesn't read these files.

| File | Copied from | Requests | Total |
| --- | --- | --- | --- |
| `brihat-mridanga-requests-2026-12-04.csv` | Screenshots, 4 Dec 2026 | 5 Open, 1 Cancelled (₹70) | ₹6,39,656 |
| `brihat-mridanga-requests-2026-12-31.csv` | Screen recording, 31 Dec 2026 | 7 Received | ₹6,98,711 |

- The 4 Dec file was used for the first stock import. Its 5 Open requests were edited in the temple's app afterwards,
  so the 31 Dec file has their final books and counts, plus 2 newer requests.
- Each request's total matches the one shown on the temple's screen.
- One row per book in a request. `date` is the request date, `amount` = `qty` × `price` in rupees, and `book_id` is the
  book's id in Book Stock (blank for the free calendars, which Book Stock doesn't have).
- `lang` `Cb` is the temple's prefix for children's books.
- Next time: add a new file with that day's date; don't change the old ones.
