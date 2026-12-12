-- Teacher class/section/subject assignment tables and access policies.
-- Safe to apply repeatedly.
create table if not exists public.subjects (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  created_at timestamptz not null default now()
);

create table if not exists public.teacher_assignments (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references public.teachers(id) on delete cascade,
  class_id uuid not null references public.classes(id) on delete cascade,
  subject_id uuid not null references public.subjects(id) on delete restrict,
  created_at timestamptz not null default now(),
  constraint teacher_assignments_unique unique (teacher_id, class_id, subject_id)
);

alter table public.subjects enable row level security;
alter table public.teacher_assignments enable row level security;

drop policy if exists "signed in read subjects" on public.subjects;
create policy "signed in read subjects" on public.subjects
for select to authenticated using (true);

drop policy if exists "admin manage subjects" on public.subjects;
create policy "admin manage subjects" on public.subjects
for all to authenticated
using (public.current_user_role() = 'admin')
with check (public.current_user_role() = 'admin');

drop policy if exists "signed in read teacher assignments" on public.teacher_assignments;
create policy "signed in read teacher assignments" on public.teacher_assignments
for select to authenticated using (true);

drop policy if exists "admin manage teacher assignments" on public.teacher_assignments;
create policy "admin manage teacher assignments" on public.teacher_assignments
for all to authenticated
using (public.current_user_role() = 'admin')
with check (public.current_user_role() = 'admin');

grant select, insert, update, delete on public.subjects to authenticated;
grant select, insert, update, delete on public.teacher_assignments to authenticated;

insert into public.subjects (name) values
  ('Amharic'), ('English'), ('Mathematics'), ('Environmental Science'),
  ('General Science'), ('Social Studies'), ('Citizenship'),
  ('Information Technology'), ('Health & Physical Education'),
  ('Moral Education'), ('Performing & Visual Arts'), ('Wolaitic'),
  ('Sidama'), ('Spoken English')
on conflict (name) do nothing;
