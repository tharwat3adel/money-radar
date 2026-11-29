-- Money Radar — schema.sql
create extension if not exists "pgcrypto";

do $$ begin
  create type transaction_type as enum ('expense', 'income');
exception when duplicate_object then null; end $$;

do $$ begin
  create type transaction_source as enum ('sms', 'receipt', 'manual', 'chat');
exception when duplicate_object then null; end $$;

create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end; $$;
create table if not exists public.budgets (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users(id) on delete cascade,
  month       date not null,
  total_limit numeric(12,2) not null check (total_limit >= 0),
  currency    text not null default 'EGP',
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  unique (user_id, month)
);

create index if not exists idx_budgets_user_month
  on public.budgets (user_id, month desc);

drop trigger if exists trg_budgets_updated on public.budgets;
create trigger trg_budgets_updated before update on public.budgets
  for each row execute function public.set_updated_at();
create table if not exists public.transactions (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references auth.users(id) on delete cascade,
  type          transaction_type not null,
  amount        numeric(12,2) not null check (amount > 0),
  currency      text not null default 'EGP',
  merchant      text,
  category      text not null default 'other' check (category in (
                  'food','transport','bills','shopping','health',
                  'entertainment','transfer','income','education','other')),
  source        transaction_source not null default 'manual',
  source_ref    text,            -- مثال: اسم البنك / InstaPay / Vodafone Cash
  raw_text      text,            -- نص الرسالة الأصلي للمراجعة والتدقيق
  note          text,
  occurred_at   timestamptz not null default now(),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create index if not exists idx_tx_user_time
  on public.transactions (user_id, occurred_at desc);
create index if not exists idx_tx_user_category
  on public.transactions (user_id, category);
-- منع تكرار نفس رسالة البنك لو الـ Listener بعتها مرتين
create unique index if not exists uq_tx_user_raw
  on public.transactions (user_id, md5(coalesce(raw_text, '')), occurred_at)
  where raw_text is not null;

drop trigger if exists trg_tx_updated on public.transactions;
create trigger trg_tx_updated before update on public.transactions
  for each row execute function public.set_updated_at();
create table if not exists public.receipt_items (
  id             uuid primary key default gen_random_uuid(),
  transaction_id uuid not null references public.transactions(id) on delete cascade,
  user_id        uuid not null references auth.users(id) on delete cascade,
  name           text not null,
  quantity       numeric(10,3) not null default 1 check (quantity > 0),
  unit_price     numeric(12,2) not null check (unit_price >= 0),
  total_price    numeric(12,2) not null check (total_price >= 0),
  category       text not null default 'food',
  created_at     timestamptz not null default now()
);

create index if not exists idx_items_tx
  on public.receipt_items (transaction_id);
create index if not exists idx_items_user
  on public.receipt_items (user_id, created_at desc);
-- بطاقات المستخدم (بنوك + محافظ) — ميزة 2
create table if not exists public.cards (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users(id) on delete cascade,
  bank        text not null,           -- مثال: الأهلي، مصر، CIB، QNB، فودافون كاش
  card_type   text not null default 'debit' check (card_type in (
                'debit','credit','meezah','wallet')),
  last4       text check (last4 is null or char_length(last4) = 4),
  nickname    text,                    -- مثال: "بطاقة المرتب"
  created_at  timestamptz not null default now()
);

create index if not exists idx_cards_user
  on public.cards (user_id, created_at desc);

-- رصيد كل بطاقة (من دمج الباك إند البسيط) — بيتحدّث أوتوماتيك مع كل معاملة
-- مرتبطة بالبطاقة: + للمبالغ الواردة، − للصرف
alter table public.cards
  add column if not exists balance numeric(12,2) not null default 0;

-- ربط المعاملة بالبطاقة اللي اتخصمت منها (اختياري — null لو مفيش مطابقة)
alter table public.transactions
  add column if not exists card_id uuid references public.cards(id) on delete set null;
-- أهداف التحويش — ميزة 4
create table if not exists public.savings_goals (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null references auth.users(id) on delete cascade,
  title          text not null,        -- مثال: تلاجة جديدة
  target_amount  numeric(12,2) not null check (target_amount > 0),
  saved_amount   numeric(12,2) not null default 0 check (saved_amount >= 0),
  deadline       date,                  -- اختياري: التاريخ المستهدف
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

create index if not exists idx_goals_user
  on public.savings_goals (user_id, created_at desc);

drop trigger if exists trg_goals_updated on public.savings_goals;
create trigger trg_goals_updated before update on public.savings_goals
  for each row execute function public.set_updated_at();
alter table public.budgets       enable row level security;
alter table public.transactions  enable row level security;
alter table public.receipt_items enable row level security;
alter table public.cards         enable row level security;
alter table public.savings_goals enable row level security;

drop policy if exists "own budgets" on public.budgets;
create policy "own budgets" on public.budgets
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "own transactions" on public.transactions;
create policy "own transactions" on public.transactions
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "own receipt items" on public.receipt_items;
create policy "own receipt items" on public.receipt_items
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "own cards" on public.cards;
create policy "own cards" on public.cards
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "own goals" on public.savings_goals;
create policy "own goals" on public.savings_goals
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create or replace view public.v_monthly_summary as
select
  t.user_id,
  date_trunc('month', t.occurred_at)::date as month,
  coalesce(sum(t.amount) filter (where t.type = 'expense'), 0) as total_expense,
  coalesce(sum(t.amount) filter (where t.type = 'income'), 0)  as total_income,
  count(*) filter (where t.type = 'expense') as expense_count
from public.transactions t
group by t.user_id, date_trunc('month', t.occurred_at);

-- أكتر فئات الصرف في شهر معيّن (للرسم البياني)
-- الاستخدام من SQL أو PostgREST RPC لاحقًا:
-- select category, sum(amount) from transactions
-- where user_id = $1 and occurred_at >= $2 group by category order by 2 desc;
-- insert into public.budgets (user_id, month, total_limit)
-- values ('<USER_UUID>', date_trunc('month', now())::date, 15000)
-- on conflict (user_id, month) do update set total_limit = excluded.total_limit;
-- Optional: monthly budget (from section 3.11)
insert into public.budgets (user_id, month, total_limit)
values ('<USER_UUID>', date_trunc('month', now())::date, 15000)
on conflict (user_id, month) do update set total_limit = excluded.total_limit;

-- 1.8 صلاحيات service_role (لازم تتنفذ عشان الباك إند يقدر يكتب في الجداول)
GRANT SELECT, INSERT, UPDATE, DELETE ON public.budgets TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.transactions TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.receipt_items TO service_role;
GRANT SELECT ON public.v_monthly_summary TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.cards TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.savings_goals TO service_role;
