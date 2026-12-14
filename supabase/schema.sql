-- Ejecuta este script en Supabase: SQL Editor > New query > Run
-- (Se puede volver a ejecutar sin problema.)
--
-- Seguridad: la tabla NO es accesible directamente. Todo pasa por funciones que
-- exigen un CÓDIGO SECRETO (que va en el enlace de acceso familiar). Sin el código
-- correcto no se puede leer ni modificar nada.

-- 1) Tablas -------------------------------------------------------------------
create table if not exists public.kids (
  id           text primary key,                 -- ej: NIN-0001 (es lo que lleva el QR)
  name         text not null,
  zone         text not null,
  gift         text not null default '',
  status       text not null default 'pendiente' check (status in ('pendiente', 'entregado')),
  delivered_at timestamptz,
  created_at   timestamptz not null default now()
);

create table if not exists public.app_config (
  key   text primary key,
  value text not null
);

-- RLS activado y SIN políticas + sin permisos: la API pública no puede tocar las tablas.
alter table public.kids       enable row level security;
alter table public.app_config enable row level security;
revoke all on public.kids       from anon, authenticated;
revoke all on public.app_config from anon, authenticated;

-- 2) Código secreto (64 caracteres aleatorios, se crea una sola vez) -----------------
insert into public.app_config (key, value)
values ('access_code', replace(gen_random_uuid()::text, '-', '') || replace(gen_random_uuid()::text, '-', ''))
on conflict (key) do nothing;

-- 3) Funciones ------------------------------------------------------------------------
create or replace function public._check(code text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if code is null or code <> (select value from public.app_config where key = 'access_code') then
    raise exception 'acceso_denegado' using errcode = '28000';
  end if;
end $$;

create or replace function public.kids_list(code text) returns setof public.kids
language plpgsql security definer set search_path = public as $$
begin
  perform public._check(code);
  return query select * from public.kids order by created_at desc;
end $$;

create or replace function public.kids_get(code text, kid_id text) returns setof public.kids
language plpgsql security definer set search_path = public as $$
begin
  perform public._check(code);
  return query select * from public.kids where id = kid_id;
end $$;

create or replace function public.kids_save(
  code text, old_id text, kid_id text, kid_name text, kid_zone text, kid_gift text
) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform public._check(code);
  if coalesce(trim(kid_id), '') = '' or coalesce(trim(kid_name), '') = '' or coalesce(trim(kid_zone), '') = '' then
    raise exception 'datos_incompletos';
  end if;
  if old_id is not null and exists (select 1 from public.kids where id = old_id) then
    update public.kids set id = trim(kid_id), name = trim(kid_name), zone = trim(kid_zone), gift = coalesce(trim(kid_gift), '')
    where id = old_id;
  else
    insert into public.kids (id, name, zone, gift)
    values (trim(kid_id), trim(kid_name), trim(kid_zone), coalesce(trim(kid_gift), ''));
  end if;
end $$;

create or replace function public.kids_set_status(code text, kid_id text, new_status text) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform public._check(code);
  update public.kids
     set status = new_status,
         delivered_at = case when new_status = 'entregado' then now() else null end
   where id = kid_id;
end $$;

create or replace function public.kids_delete(code text, kid_id text) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform public._check(code);
  delete from public.kids where id = kid_id;
end $$;

-- 4) Permisos: la función de verificación es interna; las demás las puede llamar la web.
revoke all on function public._check(text) from public, anon, authenticated;
revoke all on function public.kids_list(text) from public;
revoke all on function public.kids_get(text, text) from public;
revoke all on function public.kids_save(text, text, text, text, text, text) from public;
revoke all on function public.kids_set_status(text, text, text) from public;
revoke all on function public.kids_delete(text, text) from public;
grant execute on function public.kids_list(text) to anon;
grant execute on function public.kids_get(text, text) to anon;
grant execute on function public.kids_save(text, text, text, text, text, text) to anon;
grant execute on function public.kids_set_status(text, text, text) to anon;
grant execute on function public.kids_delete(text, text) to anon;

-- 5) Ver tu código de acceso (copia el valor del resultado) -------------------------------
select value as codigo_de_acceso from public.app_config where key = 'access_code';
