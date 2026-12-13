-- Fix older databases where payments.currency was never created.
-- Keep existing payment records and default them to Ethiopian Birr.
alter table public.payments
  add column if not exists currency text not null default 'ETB';

notify pgrst, 'reload schema';
