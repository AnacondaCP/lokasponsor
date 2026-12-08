alter table public.subscriptions add column if not exists last_payment_id uuid references public.payments(id) on delete set null;
create index if not exists subscriptions_expiry on public.subscriptions(status,current_period_end,grace_until);
