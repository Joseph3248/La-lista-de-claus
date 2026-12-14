-- Ejecuta este script DESPUÉS de schema.sql: SQL Editor > New query > Run
-- Añade: banco de zonas con color, dirección, teléfono e ID automático.
-- No borra datos. Se puede volver a ejecutar.

-- 1) Columnas nuevas
alter table public.kids add column if not exists address text not null default '';
alter table public.kids add column if not exists phone   text not null default '';

-- 2) Banco de zonas
create table if not exists public.zones (
  name       text primary key,
  color      text not null check (color ~ '^#[0-9a-fA-F]{6}$'),
  created_at timestamptz not null default now()
);
alter table public.zones enable row level security;
revoke all on public.zones from anon, authenticated;

-- Las zonas que ya usaban niños registrados pasan al banco (color gris, cámbialo en la app)
insert into public.zones (name, color)
select distinct zone, '#7f8c8d' from public.kids
on conflict (name) do nothing;

-- 3) Contador de IDs: un ID borrado nunca se reutiliza (así una etiqueta vieja no apunta a otro niño)
create sequence if not exists public.kids_seq;
revoke all on sequence public.kids_seq from anon, authenticated;
do $$
begin
  if not (select is_called from public.kids_seq)
     and exists (select 1 from public.kids where id ~ '[0-9]+$') then
    perform setval('public.kids_seq', (select max(substring(id from '[0-9]+$')::bigint) from public.kids));
  end if;
end $$;

-- 4) Funciones
create or replace function public.zones_list(code text) returns setof public.zones
language plpgsql security definer set search_path = public as $$
begin
  perform public._check(code);
  return query select * from public.zones order by created_at, name;
end $$;

create or replace function public.zones_save(code text, old_name text, zone_name text, zone_color text) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform public._check(code);
  if coalesce(trim(zone_name), '') = '' then
    raise exception 'datos_incompletos';
  end if;
  if old_name is not null and exists (select 1 from public.zones where name = old_name) then
    update public.zones set name = trim(zone_name), color = zone_color where name = old_name;
    update public.kids set zone = trim(zone_name) where zone = old_name;
  else
    insert into public.zones (name, color) values (trim(zone_name), zone_color);
  end if;
end $$;

create or replace function public.zones_delete(code text, zone_name text) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform public._check(code);
  if exists (select 1 from public.kids where zone = zone_name) then
    raise exception 'zona_en_uso';
  end if;
  delete from public.zones where name = zone_name;
end $$;

-- Crear (old_id = null, el ID se genera solo) o editar un niño. Devuelve el ID.
create or replace function public.kids_upsert(
  code text, old_id text, kid_name text, kid_zone text, kid_address text, kid_phone text
) returns text
language plpgsql security definer set search_path = public as $$
declare
  new_id text;
  n bigint;
begin
  perform public._check(code);
  if coalesce(trim(kid_name), '') = '' or coalesce(trim(kid_zone), '') = '' then
    raise exception 'datos_incompletos';
  end if;
  if not exists (select 1 from public.zones where name = kid_zone) then
    raise exception 'zona_no_existe';
  end if;

  if old_id is not null then
    update public.kids
       set name = trim(kid_name), zone = kid_zone,
           address = coalesce(trim(kid_address), ''), phone = coalesce(trim(kid_phone), '')
     where id = old_id;
    if not found then
      raise exception 'no_existe';
    end if;
    return old_id;
  end if;

  loop
    n := nextval('public.kids_seq');
    new_id := 'NIN-' || case when n < 10000 then lpad(n::text, 4, '0') else n::text end;
    exit when not exists (select 1 from public.kids where id = new_id);
  end loop;
  insert into public.kids (id, name, zone, address, phone)
  values (new_id, trim(kid_name), kid_zone, coalesce(trim(kid_address), ''), coalesce(trim(kid_phone), ''));
  return new_id;
end $$;

-- La función anterior de guardado ya no se usa
drop function if exists public.kids_save(text, text, text, text, text, text);

-- 5) Permisos
revoke all on function public.zones_list(text) from public;
revoke all on function public.zones_save(text, text, text, text) from public;
revoke all on function public.zones_delete(text, text) from public;
revoke all on function public.kids_upsert(text, text, text, text, text, text) from public;
grant execute on function public.zones_list(text) to anon;
grant execute on function public.zones_save(text, text, text, text) to anon;
grant execute on function public.zones_delete(text, text) to anon;
grant execute on function public.kids_upsert(text, text, text, text, text, text) to anon;
