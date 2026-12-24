# Lista de Claus

Registro de niños y entrega de regalos, con etiquetas QR. Los datos viven en **Supabase**
(no en el celular), así que borrar la caché del navegador no pierde datos.

No hay usuarios ni contraseñas: se entra con un **enlace de acceso familiar** que contiene un código secreto.

```
web/            ← lo que se publica en Netlify (index.html, qrcode.js, config.js)
supabase/       ← schema.sql (tablas, funciones y código de acceso)
local-version/  ← versión anterior con servidor Python en la PC (ya no hace falta)
netlify.toml    ← publica la carpeta web/
```

## 1. Supabase (una sola vez)

1. Crea un proyecto en https://supabase.com.
2. **SQL Editor → New query**: pega todo `supabase/schema.sql` y pulsa **Run**.
   Al final muestra una tabla con `codigo_de_acceso`: **cópialo** (son 64 caracteres).
   Si lo pierdes, vuelve a ejecutar solo la última línea del script:
   `select value from public.app_config where key = 'access_code';`
   Después ejecuta del mismo modo `supabase/migracion_zonas.sql` (zonas, dirección, teléfono).
3. **Project Settings → API**: copia la **Project URL** y la clave **anon public**
   y pégalas en `web/config.js`. (Nunca uses la clave `service_role`.)

## 2. Netlify

- Opción rápida: en https://app.netlify.com/drop arrastra la carpeta **`web`**.
- Cambia el nombre del sitio (Site configuration → Change site name) **antes de imprimir etiquetas**:
  los QR llevan esa dirección.

## 3. El enlace de acceso familiar

```
https://TU-SITIO.netlify.app/#k=EL_CODIGO_DE_ACCESO
```

- Compártelo solo con tu familia (WhatsApp, etc.).
- Cada persona lo abre **una vez en su celular**; el código queda guardado en ese celular y se quita de la barra.
- Si alguien borra los datos del navegador, solo tiene que abrir el enlace otra vez (la lista no se pierde).
- Para quitar el acceso a todos: cambia el código con
  `update public.app_config set value = 'NUEVO-CODIGO-LARGO' where key = 'access_code';`
  y comparte el enlace nuevo.

## 4. Uso

- Crea las zonas y su color en **Zonas y colores**.
- Registra niños solo con el teclado: nombre → zona (número, letras o ↑↓) → edad → tipo (niño o adulto mayor) → dirección → teléfono; **Enter** avanza y guarda. **Esc** limpia.
- **🏷️ Imprimir etiquetas**: imprime la lista que estás viendo. Etiqueta de 92 × 50 mm con QR, nombre, ID, zona y color, dirección y teléfono.
  Las etiquetas **no** llevan el código de acceso, pero sí dirección y teléfono: cuídalas.
- Con la cámara del celular escanea el QR → ficha del niño → **Confirmar entrega** o **Volver a la lista**.
  (Solo funciona en celulares que ya abrieron el enlace familiar.)
- También se confirma a mano con **✔ Entregar** en la lista.

## Importar desde Excel

**📥 Importar Excel** lee la primera hoja de un `.xlsx` con las columnas **Nombre** y **Zona**
(opcionales: Dirección, Teléfono, Edad, Tipo, ID). Las demás columnas se ignoran.

**Antes de importar por primera vez:** ejecuta `supabase/migracion_regalos.sql` en el SQL Editor de Supabase
(después de `migracion_zonas.sql`). Añade edad, tipo y el número de regalo.

**Asignar el número de regalo:** en la lista, columna **Regalo Nº**: escribe el número y pulsa **Enter**; se guarda
y baja a la siguiente fila. El filtro **Sin regalo asignado** muestra los que faltan. No deja repetir un número.
El número sale también en la etiqueta, en la vista del QR y en el CSV.

Antes de guardar muestra cuántos son nuevos y cuántos cambian. Puedes corregir el Excel y volver a importarlo:
se actualiza a quien ya esté y no se borra a nadie. Si vas a cambiar un **nombre** ya importado, hazlo en la app
(o pon su ID en una columna **ID**); si no, entrará como persona nueva.

## Instalar como app

- **Android (Chrome):** botón **📲 Instalar app** (o menú ⋮ → Instalar app / Agregar a la pantalla principal).
- **iPhone (Safari):** Compartir → **Agregar a inicio**.
- Al abrirla por primera vez, si dice "lista privada", pega el enlace de acceso en el campo y pulsa **Entrar**.
- Para escanear etiquetas con la cámara, abre también el enlace de acceso una vez en el navegador del celular.

## Respaldo

**Exportar CSV** descarga la lista completa. Hazlo antes del día de entrega.
