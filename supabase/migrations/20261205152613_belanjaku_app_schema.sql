create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  total_amount bigint not null check (total_amount > 0),
  items jsonb not null check (jsonb_typeof(items) = 'array' and jsonb_array_length(items) > 0),
  order_date date not null default current_date,
  created_at timestamptz not null default now()
);

create table if not exists public.transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  type text not null check (type in ('income', 'expense', 'saving_in', 'saving_out')),
  amount bigint not null check (amount > 0),
  category text not null,
  note text not null default '',
  transaction_date date not null default current_date,
  order_id uuid references public.orders(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.savings_goals (
  user_id uuid primary key references auth.users(id) on delete cascade,
  name text not null default 'Dana Darurat',
  target_amount bigint not null default 2000000 check (target_amount >= 1000),
  updated_at timestamptz not null default now()
);

create index if not exists transactions_user_date_idx
  on public.transactions (user_id, transaction_date desc, created_at desc);
create index if not exists orders_user_date_idx
  on public.orders (user_id, order_date desc, created_at desc);

alter table public.orders enable row level security;
alter table public.transactions enable row level security;
alter table public.savings_goals enable row level security;

drop policy if exists "Users can read their own orders" on public.orders;
create policy "Users can read their own orders"
  on public.orders for select to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists "Users can create their own orders" on public.orders;
create policy "Users can create their own orders"
  on public.orders for insert to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users can read their own transactions" on public.transactions;
create policy "Users can read their own transactions"
  on public.transactions for select to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists "Users can create their own transactions" on public.transactions;
create policy "Users can create their own transactions"
  on public.transactions for insert to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users can read their own savings goal" on public.savings_goals;
create policy "Users can read their own savings goal"
  on public.savings_goals for select to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists "Users can create their own savings goal" on public.savings_goals;
create policy "Users can create their own savings goal"
  on public.savings_goals for insert to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users can update their own savings goal" on public.savings_goals;
create policy "Users can update their own savings goal"
  on public.savings_goals for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

revoke all on table public.orders, public.transactions, public.savings_goals from anon, public;
grant usage on schema public to authenticated;
grant select, insert on table public.orders to authenticated;
grant select, insert on table public.transactions to authenticated;
grant select, insert, update on table public.savings_goals to authenticated;

create or replace function public.checkout_order(
  p_items jsonb,
  p_total_amount bigint,
  p_note text,
  p_order_date date default current_date
)
returns uuid
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_order_id uuid;
  v_items_total bigint;
  v_available_balance bigint;
begin
  if v_user_id is null then
    raise exception 'Silakan masuk terlebih dahulu.';
  end if;

  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'Keranjang belanja kosong.';
  end if;

  select coalesce(sum((item->>'price')::bigint * (item->>'quantity')::integer), 0)
    into v_items_total
  from jsonb_array_elements(p_items) as item;

  if v_items_total <= 0 or v_items_total <> p_total_amount then
    raise exception 'Total belanja tidak sesuai dengan rincian barang.';
  end if;

  select coalesce(sum(
    case
      when type in ('income', 'saving_out') then amount
      else -amount
    end
  ), 0)
    into v_available_balance
  from public.transactions
  where user_id = v_user_id;

  if v_available_balance < p_total_amount then
    raise exception 'Saldo tersedia tidak mencukupi untuk checkout.';
  end if;

  insert into public.orders (user_id, total_amount, items, order_date)
  values (v_user_id, p_total_amount, p_items, coalesce(p_order_date, current_date))
  returning id into v_order_id;

  insert into public.transactions
    (user_id, type, amount, category, note, transaction_date, order_id)
  values
    (v_user_id, 'expense', p_total_amount, 'Belanja sayur', coalesce(p_note, 'Belanja sayur'), coalesce(p_order_date, current_date), v_order_id);

  return v_order_id;
end;
$$;

revoke all on function public.checkout_order(jsonb, bigint, text, date) from public, anon;
grant execute on function public.checkout_order(jsonb, bigint, text, date) to authenticated;
