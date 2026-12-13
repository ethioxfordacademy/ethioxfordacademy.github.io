-- Reliable, narrowly scoped student-directory access for the Admin payment form.
-- Resolve the role directly from the signed-in user's own profile row.
grant select on table public.students to authenticated;

drop policy if exists "admin read all students for payments" on public.students;
drop policy if exists "students scoped read" on public.students;

create policy "students scoped read"
on public.students
for select
to authenticated
using (
  exists (
    select 1
    from public.profiles p
    where p.id = auth.uid()
      and lower(trim(p.role)) in ('admin','teacher')
  )
  or exists (
    select 1
    from public.parent_students ps
    where ps.student_id = students.id
      and ps.parent_id = auth.uid()
  )
);

notify pgrst, 'reload schema';
