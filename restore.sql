-- Book Stock: put every table back as it was in a snapshot schema (run in the Supabase SQL editor).
-- Snapshots: backup_20261207 (taken 2026-12-07, before others started trying the app).
-- Take a new one: create schema backup_YYYYMMDD; create table backup_YYYYMMDD.<t> as select * from public.<t>; for each table
-- below; then revoke all on schema and tables from public, anon, authenticated.
-- Restores the audit log too, so changes made after the snapshot vanish from it. Sign-in links (people.user_id) stay valid.

begin;
alter table people      disable trigger audit;
alter table books       disable trigger audit;
alter table entries     disable trigger audit;
alter table entry_lines disable trigger audit;

truncate entry_lines, entries, audit_log, people, books;
insert into books       select id, name, short_name, case when kind = 'kids' then 'KIDS' else language end, kind, price from backup_20261207.books; -- the snapshot has kids books as ENG
insert into people      overriding system value select * from backup_20261207.people;
insert into entries     overriding system value select * from backup_20261207.entries;
insert into entry_lines select * from backup_20261207.entry_lines;
insert into audit_log   overriding system value select * from backup_20261207.audit_log;

select setval(pg_get_serial_sequence('people', 'id'),    (select max(id) from people));
select setval(pg_get_serial_sequence('entries', 'id'),   coalesce((select max(id) from entries), 1));
select setval(pg_get_serial_sequence('audit_log', 'id'), coalesce((select max(id) from audit_log), 1));

alter table people      enable trigger audit;
alter table books       enable trigger audit;
alter table entries     enable trigger audit;
alter table entry_lines enable trigger audit;
commit;
