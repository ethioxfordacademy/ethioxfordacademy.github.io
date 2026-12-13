-- Ensure the Admin payment form can read the complete student directory.
-- This is limited to authenticated administrators; parents/students retain scoped access.
grant select on table public.students to authenticated;

drop policy if exists "admin read all students for payments" on public.students;
create policy "admin read all students for payments"
on public.students
for select
to authenticated
using (public.current_user_role() = 'admin');

notify pgrst, 'reload schema';
