-- Restore the payment date field expected by the admin, student and parent dashboards.
-- Existing payment rows are preserved; historical dates remain NULL when unavailable.
alter table public.payments
  add column if not exists paid_at date;

notify pgrst, 'reload schema';
