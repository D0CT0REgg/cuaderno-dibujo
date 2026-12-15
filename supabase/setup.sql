-- Ejecuta este archivo una vez en Supabase > SQL Editor.

-- 1. Tabla de datos: un documento JSON por elemento (sesiones, apuntes, recursos, ajustes...)
create table if not exists public.docs (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  id text not null,
  data jsonb not null,
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

alter table public.docs enable row level security;
grant select, insert, update, delete on public.docs to authenticated;

create policy "docs: leer los propios" on public.docs
  for select using (auth.uid() = user_id);
create policy "docs: crear los propios" on public.docs
  for insert with check (auth.uid() = user_id);
create policy "docs: editar los propios" on public.docs
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "docs: borrar los propios" on public.docs
  for delete using (auth.uid() = user_id);

-- 2. Imágenes (galería, Pinterest, apuntes). Lectura por URL con nombre aleatorio; solo tú puedes subir o borrar.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('images', 'images', true, 20971520, array['image/png','image/jpeg','image/gif','image/webp'])
on conflict (id) do nothing;

create policy "images: subir en tu carpeta" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'images' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "images: borrar de tu carpeta" on storage.objects
  for delete to authenticated
  using (bucket_id = 'images' and (storage.foldername(name))[1] = auth.uid()::text);
