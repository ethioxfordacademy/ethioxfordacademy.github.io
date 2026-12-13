-- Complete the academy payment ledger while preserving existing payment rows.
alter table public.payments
  add column if not exists status text not null default 'pending',
  add column if not exists total_fee numeric(12,2),
  add column if not exists paid_amount numeric(12,2) not null default 0,
  add column if not exists receipt_number text;

-- Legacy amount represented the fee amount. Preserve it as total fee.
update public.payments
set total_fee = coalesce(total_fee, amount),
    paid_amount = case
      when status = 'paid' then greatest(coalesce(paid_amount, 0), coalesce(amount, 0))
      else coalesce(paid_amount, 0)
    end
where total_fee is null or paid_amount is null;

update public.payments
set status = case
  when coalesce(paid_amount,0) >= coalesce(total_fee,amount,0) and coalesce(total_fee,amount,0) > 0 then 'paid'
  when coalesce(paid_amount,0) > 0 then 'partial'
  else 'pending'
end
where status in ('paid','pending','partial');

alter table public.payments alter column total_fee set default 0;
update public.payments set total_fee=coalesce(total_fee,amount,0) where total_fee is null;
alter table public.payments alter column total_fee set not null;

grant select, insert, update, delete on public.payments to authenticated;
alter table public.payments enable row level security;

drop policy if exists "admin manage all payments" on public.payments;
create policy "admin manage all payments"
on public.payments for all to authenticated
using (exists (select 1 from public.profiles p where p.id=auth.uid() and lower(trim(p.role))='admin'))
with check (exists (select 1 from public.profiles p where p.id=auth.uid() and lower(trim(p.role))='admin'));

drop policy if exists "parent read linked child payments" on public.payments;
create policy "parent read linked child payments"
on public.payments for select to authenticated
using (exists (select 1 from public.parent_students ps where ps.student_id=payments.student_id and ps.parent_id=auth.uid()));

drop policy if exists "student read own payments" on public.payments;
create policy "student read own payments"
on public.payments for select to authenticated
using (exists (select 1 from public.students s where s.id=payments.student_id and s.profile_id=auth.uid()));

notify pgrst, 'reload schema';
