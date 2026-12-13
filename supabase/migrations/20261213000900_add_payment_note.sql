-- Add the optional note field used by the payment ledger UI.
alter table public.payments
  add column if not exists note text;

notify pgrst, 'reload schema';
