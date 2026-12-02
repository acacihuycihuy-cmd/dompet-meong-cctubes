-- =========================================================
-- Dompet Meong - skema database cloud (Supabase / PostgreSQL)
-- Cara pakai: Supabase -> SQL Editor -> New query -> tempel semua -> Run
-- =========================================================

-- 1. Tabel dompet (sumber dana)
create table if not exists public.wallets (
  user_id      uuid        not null default auth.uid() references auth.users(id) on delete cascade,
  id           text        not null,
  name         text        not null,
  icon         text,
  color        text,
  init_balance bigint      not null default 0,
  raw          jsonb       not null,                 -- salinan lengkap data dari aplikasi
  updated_at   timestamptz not null default now(),
  primary key (user_id, id)
);

-- 2. Tabel transaksi
create table if not exists public.transactions (
  user_id    uuid        not null default auth.uid() references auth.users(id) on delete cascade,
  id         text        not null,
  type       text        not null check (type in ('income','expense')),
  amount     bigint      not null check (amount > 0),
  tx_date    date        not null,
  category   text,
  wallet     text,
  note       text,
  raw        jsonb       not null,
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);
create index if not exists transactions_user_date_idx on public.transactions (user_id, tx_date desc);

-- 3. updated_at otomatis terisi waktu server setiap baris diubah
create or replace function public.touch_updated_at() returns trigger
language plpgsql as $$ begin new.updated_at = now(); return new; end $$;

drop trigger if exists wallets_touch on public.wallets;
create trigger wallets_touch before update on public.wallets
  for each row execute function public.touch_updated_at();
drop trigger if exists transactions_touch on public.transactions;
create trigger transactions_touch before update on public.transactions
  for each row execute function public.touch_updated_at();

-- 4. Keamanan: Row Level Security (setiap akun hanya bisa melihat datanya sendiri)
alter table public.wallets      enable row level security;
alter table public.transactions enable row level security;

drop policy if exists "wallets milik sendiri" on public.wallets;
create policy "wallets milik sendiri" on public.wallets
  for all to authenticated
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "transaksi milik sendiri" on public.transactions;
create policy "transaksi milik sendiri" on public.transactions
  for all to authenticated
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- 5. View ringkasan bulanan (enak untuk ditunjukkan saat demo)
create or replace view public.ringkasan_bulanan with (security_invoker = true) as
select user_id,
       date_trunc('month', tx_date)::date                          as bulan,
       count(*)                                                    as jumlah_transaksi,
       sum(case when type = 'income'  then amount else 0 end)      as pemasukan,
       sum(case when type = 'expense' then amount else 0 end)      as pengeluaran,
       sum(case when type = 'income'  then amount else -amount end) as selisih
from public.transactions
group by user_id, date_trunc('month', tx_date);

-- =========================================================
-- Query untuk demo di SQL Editor (jalankan satu per satu)
-- =========================================================
-- select tx_date, type, category, wallet, note, amount, updated_at
--   from public.transactions order by updated_at desc limit 20;
-- select * from public.ringkasan_bulanan order by bulan desc;
-- select u.email, count(t.*) as jumlah_transaksi
--   from auth.users u left join public.transactions t on t.user_id = u.id group by u.email;
