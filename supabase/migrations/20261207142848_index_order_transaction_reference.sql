create index if not exists transactions_order_id_idx
  on public.transactions (order_id)
  where order_id is not null;
