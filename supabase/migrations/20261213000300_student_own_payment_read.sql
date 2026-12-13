-- Allow a signed-in student to read only their own school payment records.
-- Admin and linked-parent read access remain governed by the existing policies.
drop policy if exists "student read own payments" on public.payments;
create policy "student read own payments"
on public.payments
for select
to authenticated
using (
  exists (
    select 1
    from public.students s
    where s.id = payments.student_id
      and s.profile_id = auth.uid()
  )
);

grant select on public.payments to authenticated;
notify pgrst, 'reload schema';
