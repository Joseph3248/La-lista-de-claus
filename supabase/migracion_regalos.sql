-- Ejecuta este script DESPUÉS de migracion_zonas.sql: SQL Editor > New query > Run
-- Añade: edad y tipo (vienen del Excel) y el número de regalo de cada persona.
-- No borra datos. Se puede volver a ejecutar.

-- 1) Columnas nuevas (la columna "gift" ya existe: ahí va el número de regalo)
alter table public.kids add column if not exists age  text not null default '';
alter table public.kids add column if not exists kind text not null default '';

-- Un número de regalo no se puede repetir (los vacíos sí)
create unique index if not exists kids_gift_unico on public.kids (lower(gift)) where gift <> '';

-- 2) Guardar el número de regalo ('' lo quita)
create or replace function public.kids_set_gift(code text, kid_id text, new_gift text) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform public._check(code);
  update public.kids set gift = coalesce(trim(new_gift), '') where id = kid_id;
  if not found then
    raise exception 'no_existe';
  end if;
end $$;

-- 3) Crear/editar con edad y tipo. Si no se envían (formulario manual), se conservan los que ya tenía.
drop function if exists public.kids_upsert(text, text, text, text, text, text);

create or replace function public.kids_upsert(
  code text, old_id text, kid_name text, kid_zone text, kid_address text, kid_phone text,
  kid_age text default null, kid_kind text default null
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
           address = coalesce(trim(kid_address), ''), phone = coalesce(trim(kid_phone), ''),
           age = coalesce(trim(kid_age), age), kind = coalesce(trim(kid_kind), kind)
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
  insert into public.kids (id, name, zone, address, phone, age, kind)
  values (new_id, trim(kid_name), kid_zone, coalesce(trim(kid_address), ''), coalesce(trim(kid_phone), ''),
          coalesce(trim(kid_age), ''), coalesce(trim(kid_kind), ''));
  return new_id;
end $$;

-- 4) Permisos
revoke all on function public.kids_set_gift(text, text, text) from public;
revoke all on function public.kids_upsert(text, text, text, text, text, text, text, text) from public;
grant execute on function public.kids_set_gift(text, text, text) to anon;
grant execute on function public.kids_upsert(text, text, text, text, text, text, text, text) to anon;
