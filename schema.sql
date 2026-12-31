-- Book Stock: Supabase schema. Live on project kbpzpwopkfhdbinlyzll (migrations book_stock_schema, book_stock_people_name_plain, book_stock_shelf_sub_pile, book_stock_straight_from_shelf); books loaded from books.js.
-- First launch: the admins (Pannaga, Rajavel, Sneha) sign in. Their people rows are created with their Google emails and is_admin;
-- my_person() links each to its account on first sign-in. Anyone else is a guest (name only) or a shelf.
-- Advisors: "security definer function executable by authenticated" is intended (the four rpc functions are the
-- only write path; each checks private.is_admin()). Unindexed entries/entry_lines foreign keys are fine at this size.
-- Later logins: put the person's Google email on their guest row; their first sign-in links it (entries stay theirs).
-- Balances (piles, loans, sold) are worked out in the browser by replaying all entries in order (at, id).
-- people grants only some columns: the app names them (select('id, kind, name, is_admin')), never select('*').
-- Turn off the Email auth provider: only Google sign-in is used.

alter database postgres set timezone to 'Asia/Kolkata';  -- IST for now(), current_date and every timestamp
set timezone to 'Asia/Kolkata';

create schema private;   -- helpers for the row rules; not exposed by the Data API

-- Tables ---------------------------------------------------------------------

-- Everyone books move between: people (signed in or guests), the Temple (one row), shelves (Chaitanya Center, ...).
create table people (
  id        bigint generated always as identity primary key,
  kind      text not null default 'person' check (kind in ('person', 'temple', 'shelf')),
  name      text not null check (trim(name) <> '' and char_length(name) <= 40 and name !~ '[<>&"]'),  -- shown as HTML
  email     text unique check (email = lower(email)),               -- Google account to link on first sign-in
  user_id   uuid unique references auth.users on delete set null,   -- set by my_person(); null = guest
  is_admin  boolean not null default false,                         -- can record entries (Pannaga, Rajavel)
  check (kind = 'person' or (email is null and user_id is null and not is_admin))
);
create unique index people_name_unique on people (lower(trim(name)));
create unique index one_temple on people (kind) where kind = 'temple';

-- Copied from the Book Distribution app's books table (same ids).
create table books (
  id          bigint primary key,
  name        text not null,
  short_name  text,
  language    text not null check (language ~ '^([A-Z]{3}|KIDS)$'),
  kind        text not null check (kind in ('common', 'rare', 'kids')),
  price       int not null check (price >= 0),                       -- whole rupees
  unique (name, language),
  check ((kind = 'kids') = (language = 'KIDS'))
);

-- One movement of books or money. src is the pile (whose books): the owner's people id.
--   add     to buys own books                               from, src null
--   lend    from gives to, out of from's pile src            (src = from: own; Temple; or another's: a pass)
--   return  from gives owed books back to to                 src null
--   pay     from pays to for owed books; sold = the books    src null
--           were still held, so this also marks them sold (Take back cash / Pay cash)
--   out     books leave from's pile src: sold, gifted, lost  to null
create table entries (
  id           bigint generated always as identity primary key,
  kind         text not null check (kind in ('add', 'lend', 'return', 'pay', 'out')),
  from_id      bigint references people,
  to_id        bigint references people,
  src_id       bigint references people,
  sub_id       bigint references people,                            -- taking from a shelf: the owner's pile there (owner = own, or the Temple)
  sold         boolean not null default false,
  at           timestamptz not null default now(),                  -- entry date is at::date (no date picker)
  recorded_by  bigint not null references people,
  edited_at    timestamptz,                                         -- last edit, null if never
  shelf_id     bigint references people,                            -- the shelf the books came straight from (out, return to the Temple)
                                                                    -- or went straight to (add, lend from the Temple); null: none
  check (from_id is distinct from to_id),
  check (sold = false or kind = 'pay'),
  constraint entries_sub_check   check (sub_id is null or kind in ('lend', 'return') or shelf_id is not null),
  constraint entries_shelf_check check (shelf_id is null or kind in ('add', 'lend', 'return', 'out')),
  check (kind <> 'lend' or src_id <> to_id),                          -- giving someone their own books back is a return
  check (case kind
    when 'add'    then from_id is null and to_id is not null and src_id is null
    when 'lend'   then from_id is not null and to_id is not null and src_id is not null
    when 'return' then from_id is not null and to_id is not null and src_id is null
    when 'pay'    then from_id is not null and to_id is not null and src_id is null
    when 'out'    then from_id is not null and to_id is null and src_id is not null
  end)
);
create index on entries (at, id);   -- replay order

create table entry_lines (
  entry_id  bigint references entries on delete cascade,
  book_id   bigint references books,
  qty       int not null check (qty > 0),
  price     int not null check (price >= 0),                         -- book price when first recorded
                                                                     -- (a pay line's price is information only: debts are valued at the lend lines' prices)
  primary key (entry_id, book_id)
);

create table audit_log (
  id          bigint generated always as identity primary key,
  at          timestamptz not null default now(),
  person_id   bigint,                                                -- null for SQL editor changes
  action      text not null,
  table_name  text not null,
  old_row     jsonb,
  new_row     jsonb,
  tx_id       bigint not null default txid_current()
);

-- Helpers for the row rules ----------------------------------------------------

create function private.me() returns bigint
language sql stable security definer set search_path = '' as $$
  select id from public.people where user_id = auth.uid()
$$;

create function private.is_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce((select is_admin from public.people where user_id = auth.uid()), false)
$$;

-- Row rules: any linked person reads everything (volunteers are trusted); writes only through the functions below.

alter table people      enable row level security;
alter table books       enable row level security;
alter table entries     enable row level security;
alter table entry_lines enable row level security;
alter table audit_log   enable row level security;

create policy read on people      for select to authenticated using ((select private.me()) is not null);
create policy read on books       for select to authenticated using ((select private.me()) is not null);
create policy read on entries     for select to authenticated using ((select private.me()) is not null);
create policy read on entry_lines for select to authenticated using ((select private.me()) is not null);
create policy read on audit_log   for select to authenticated using ((select private.is_admin()));

-- Functions the app calls (supabase.rpc) -------------------------------------------

-- Signed-in person's row, or nothing (then "No access"). Links the row with this Google email on first sign-in.
create function public.my_person() returns setof public.people
language plpgsql security definer set search_path = '' as $$
begin
  update public.people set user_id = auth.uid()
  where user_id is null and email = lower(auth.jwt() ->> 'email')
    and auth.jwt() -> 'app_metadata' ->> 'provider' = 'google'      -- only a Google sign-in proves the email
    and not exists (select 1 from public.people where user_id = auth.uid());
  return query select * from public.people where user_id = auth.uid();
end $$;

-- People screen's round +: a guest (person, name only) or a shelf. Names are unique.
create function public.add_person(p_name text, p_kind text) returns bigint
language plpgsql security definer set search_path = '' as $$
declare v_id bigint;
begin
  if not private.is_admin() then raise exception 'Only the admin can add people'; end if;
  if p_kind not in ('person', 'shelf') then raise exception 'Person or shelf'; end if;
  insert into public.people (name, kind) values (trim(regexp_replace(p_name, '\s+', ' ', 'g')), p_kind)
  returning id into v_id;
  return v_id;
end $$;

-- New entry when p_entry is null, else replaces that entry (edit). p_lines: [{"book_id": 1, "qty": 2}, ...], qty 0 dropped.
-- New books take today's price; books already on the entry keep theirs.
-- p_sub: taking from a shelf, which of the owner's piles there (the owner's own, or the Temple's); null = oldest first.
-- Limits (pile size, books owed) are checked in the app; a pile below zero after an edit shows "Missing an entry".
create function public.save_entry(p_kind text, p_from bigint, p_to bigint, p_src bigint, p_sold boolean,
                                  p_lines jsonb, p_entry bigint default null, p_sub bigint default null) returns bigint
language plpgsql security definer set search_path = '' as $$
declare
  v_entry bigint := p_entry;
  k_from text := (select kind from public.people where id = p_from);
  k_to   text := (select kind from public.people where id = p_to);
  k_src  text := (select kind from public.people where id = p_src);
begin
  if not private.is_admin() then raise exception 'Only the admin can record entries'; end if;
  if p_sold is null then raise exception 'sold must be given'; end if;
  -- Who can be on which side: the Temple only lends its own books to a person and takes returns and payments;
  -- a shelf holds books for their owners, never owns a pile, never owes, sells or pays.
  if not coalesce(case p_kind
    when 'add'    then k_to = 'person'
    when 'lend'   then k_to <> 'temple' and k_src <> 'shelf'
                       and (k_from <> 'temple' or (p_src = p_from and k_to = 'person'))
    when 'return' then k_from <> 'temple' and k_to <> 'shelf'
    when 'pay'    then k_from = 'person' and k_to <> 'shelf'
    when 'out'    then k_from = 'person' and k_src <> 'shelf'
  end, false) then raise exception 'Not a valid entry'; end if;
  if p_sub is not null and not (k_from = 'shelf' and p_kind in ('lend', 'return')
    and (p_sub = coalesce(p_src, p_to) or (select kind from public.people where id = p_sub) = 'temple'))
  then raise exception 'Not a valid pile'; end if;
  select coalesce(jsonb_agg(l), '[]') into p_lines
  from jsonb_array_elements(coalesce(p_lines, '[]')) l where (l ->> 'qty')::int > 0;
  if jsonb_array_length(p_lines) = 0 then raise exception 'No books'; end if;

  if v_entry is null then
    insert into public.entries (kind, from_id, to_id, src_id, sub_id, sold, recorded_by)
    values (p_kind, p_from, p_to, p_src, p_sub, p_sold, private.me()) returning id into v_entry;
  else
    update public.entries set kind = p_kind, from_id = p_from, to_id = p_to, src_id = p_src, sub_id = p_sub,
      sold = p_sold, edited_at = now()
    where id = v_entry;
    if not found then raise exception 'No such entry'; end if;
  end if;

  delete from public.entry_lines
  where entry_id = v_entry
    and book_id not in (select (l ->> 'book_id')::bigint from jsonb_array_elements(p_lines) l);

  insert into public.entry_lines (entry_id, book_id, qty, price)
  select v_entry, b.id, (l ->> 'qty')::int, b.price
  from jsonb_array_elements(p_lines) l
  join public.books b on b.id = (l ->> 'book_id')::bigint
  on conflict (entry_id, book_id) do update set qty = excluded.qty;
  if not exists (select 1 from public.entry_lines where entry_id = v_entry) then raise exception 'No books'; end if;

  return v_entry;
end $$;

-- Saves everything picked on one screen, all or nothing. p_list: [{kind, from, to, src, sub, shelf, sold, lines}, ...].
-- shelf: books sold or returned to the Temple straight from a shelf, or bought or taken from the Temple straight onto one. The app
-- replays such an entry as two steps (off or onto the shelf, then the entry itself). sub: selling another owner's books, their pile there.
create function public.save_entries(p_list jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare
  e jsonb;
  v_id bigint;
  v_shelf bigint;
  v_sub bigint;
  k_from text;
  k_to text;
  k_src text;
begin
  if not private.is_admin() then raise exception 'Only the admin can record entries'; end if;
  if jsonb_typeof(p_list) is distinct from 'array' or jsonb_array_length(p_list) = 0 then raise exception 'No books'; end if;
  for e in select l.value from jsonb_array_elements(p_list) with ordinality l order by l.ordinality loop
    v_shelf := (e ->> 'shelf')::bigint;
    v_sub := (e ->> 'sub')::bigint;
    if v_shelf is not null then
      k_from := (select kind from public.people where id = (e ->> 'from')::bigint);
      k_to   := (select kind from public.people where id = (e ->> 'to')::bigint);
      k_src  := (select kind from public.people where id = (e ->> 'src')::bigint);
      if (select kind from public.people where id = v_shelf) is distinct from 'shelf' or not coalesce(case e ->> 'kind'
        when 'add'    then true
        when 'lend'   then k_from = 'temple'
        when 'return' then k_from = 'person' and k_to = 'temple'
        when 'out'    then true
      end, false) then raise exception 'Not a valid entry'; end if;
      if v_sub is not null and not coalesce(e ->> 'kind' = 'out' and k_src = 'person' and e ->> 'src' <> e ->> 'from'
        and (v_sub = (e ->> 'src')::bigint or (select kind from public.people where id = v_sub) = 'temple'), false)
      then raise exception 'Not a valid pile'; end if;
    end if;
    v_id := public.save_entry(p_kind => e ->> 'kind', p_from => (e ->> 'from')::bigint, p_to => (e ->> 'to')::bigint,
      p_src => (e ->> 'src')::bigint, p_sold => coalesce((e ->> 'sold')::boolean, false), p_lines => e -> 'lines',
      p_sub => case when v_shelf is null then v_sub end);
    if v_shelf is not null then update public.entries set shelf_id = v_shelf, sub_id = v_sub where id = v_id; end if;
  end loop;
end $$;

create function public.delete_entry(p_entry bigint) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not private.is_admin() then raise exception 'Only the admin can delete entries'; end if;
  delete from public.entries where id = p_entry;   -- lines go with it; the audit log keeps both
  if not found then raise exception 'No such entry'; end if;
end $$;

-- Audit: every insert, update and delete, cascades included ---------------------

create function private.audit() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.audit_log (person_id, action, table_name, old_row, new_row)
  values (private.me(), tg_op, tg_table_name,
          case when tg_op <> 'INSERT' then to_jsonb(old) end,
          case when tg_op <> 'DELETE' then to_jsonb(new) end);
  return null;
end $$;

create trigger audit after insert or update or delete on people      for each row execute function private.audit();
create trigger audit after insert or update or delete on books       for each row execute function private.audit();
create trigger audit after insert or update or delete on entries     for each row execute function private.audit();
create trigger audit after insert or update or delete on entry_lines for each row execute function private.audit();

-- Grants: signed-in users only, nothing for anon ------------------------------------

revoke all on all tables in schema public from anon, authenticated;
revoke all on all functions in schema public, private from public, anon, authenticated;

grant select (id, kind, name, is_admin) on people to authenticated;   -- email and account link stay private
grant select on books, entries, entry_lines, audit_log to authenticated;

grant usage on schema private to authenticated;
grant execute on function private.me(), private.is_admin() to authenticated;
grant execute on function public.my_person(), public.add_person(text, text),
                          public.save_entry(text, bigint, bigint, bigint, boolean, jsonb, bigint, bigint),
                          public.save_entries(jsonb), public.delete_entry(bigint) to authenticated;

-- Starting rows (books are loaded separately from books.js / the Book Distribution backup) ---------

insert into people (kind, name) values ('temple', 'Temple'), ('shelf', 'Chaitanya Center');
-- The two people who can sign in. Real emails go in only in the SQL editor, never in this public repo.
insert into people (name, email, is_admin) values ('Pannaga', '<pannaga google email>', true), ('Rajavel', '<rajavel google email>', true);
