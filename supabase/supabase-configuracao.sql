-- =====================================================================
-- Sistema de Orçamentos – Auto Truck
-- Cole TUDO no Supabase: menu "SQL Editor" -> "New query" -> colar -> "Run".
-- Pode rodar mais de uma vez sem problema.
-- =====================================================================

-- 1) Tabela dos orçamentos ---------------------------------------------
create table if not exists public.orcamentos (
  id             uuid primary key default gen_random_uuid(),
  numero         text not null unique,
  cliente        text,
  placa          text,
  total          numeric(12,2) default 0,
  dados          jsonb not null,
  criado_por     uuid default auth.uid() references auth.users(id) on delete set null,
  criado_em      timestamptz not null default now(),
  atualizado_em  timestamptz not null default now()
);
create index if not exists orcamentos_cliente_idx on public.orcamentos (cliente);
create index if not exists orcamentos_placa_idx   on public.orcamentos (placa);

-- 2) Numeração automática (0001/2027, 0002/2027...) sem repetir --------
create table if not exists public.contador_orcamentos (
  ano    int primary key,
  ultimo int not null default 0
);

create or replace function public.proximo_numero()
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  a int := extract(year from (now() at time zone 'America/Sao_Paulo'))::int;
  n int;
begin
  if auth.uid() is null then
    raise exception 'Acesso negado';
  end if;
  insert into public.contador_orcamentos (ano, ultimo) values (a, 1)
  on conflict (ano) do update set ultimo = public.contador_orcamentos.ultimo + 1
  returning ultimo into n;
  return lpad(n::text, 4, '0') || '/' || a::text;
end;
$$;

revoke all on function public.proximo_numero() from public, anon;
grant execute on function public.proximo_numero() to authenticated;

-- 3) Segurança: só usuários logados enxergam e mexem nos orçamentos ----
alter table public.orcamentos          enable row level security;
alter table public.contador_orcamentos enable row level security;

revoke all on public.orcamentos          from anon;
revoke all on public.contador_orcamentos from anon, authenticated;
grant select, insert, update, delete on public.orcamentos to authenticated;

drop policy if exists "logados leem"     on public.orcamentos;
drop policy if exists "logados criam"    on public.orcamentos;
drop policy if exists "logados alteram"  on public.orcamentos;
drop policy if exists "logados apagam"   on public.orcamentos;
create policy "logados leem"    on public.orcamentos for select to authenticated using (true);
create policy "logados criam"   on public.orcamentos for insert to authenticated with check (true);
create policy "logados alteram" on public.orcamentos for update to authenticated using (true) with check (true);
-- exclusão: só administrador (ver item 5)

-- 4) Pasta privada para as fotos ---------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('fotos', 'fotos', false, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public = false;

drop policy if exists "fotos: logados leem"    on storage.objects;
drop policy if exists "fotos: logados enviam"  on storage.objects;
drop policy if exists "fotos: logados alteram" on storage.objects;
drop policy if exists "fotos: logados apagam"  on storage.objects;
create policy "fotos: logados leem"    on storage.objects for select to authenticated using (bucket_id = 'fotos');
create policy "fotos: logados enviam"  on storage.objects for insert to authenticated with check (bucket_id = 'fotos');
create policy "fotos: logados alteram" on storage.objects for update to authenticated using (bucket_id = 'fotos');
-- exclusão de fotos: só administrador (ver item 5)

-- 5) Só o administrador exclui orçamentos e fotos ------------------------
create table if not exists public.administradores (user_id uuid primary key references auth.users(id) on delete cascade);
alter table public.administradores enable row level security;
revoke all on public.administradores from anon, authenticated;
insert into public.administradores (user_id) select id from auth.users where lower(email) = 'jonathanstrutzz@gmail.com' on conflict do nothing;
create or replace function public.eh_admin() returns boolean language sql stable security definer set search_path = public
as $$ select exists (select 1 from public.administradores where user_id = auth.uid()); $$;
revoke all on function public.eh_admin() from public, anon;
grant execute on function public.eh_admin() to authenticated;
drop policy if exists "admin apaga" on public.orcamentos;
create policy "admin apaga" on public.orcamentos for delete to authenticated using (public.eh_admin());
drop policy if exists "fotos: admin apaga" on storage.objects;
create policy "fotos: admin apaga" on storage.objects for delete to authenticated using (bucket_id = 'fotos' and public.eh_admin());
