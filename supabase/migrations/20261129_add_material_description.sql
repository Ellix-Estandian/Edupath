alter table public.learning_materials
  add column if not exists description text not null default '';
