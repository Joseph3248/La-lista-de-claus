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

- Registra niños (nombre, ID automático, zona).
- **🏷️ Imprimir etiquetas**: imprime la lista que estás viendo (filtra por zona o pendientes). Etiqueta de 70 × 38 mm.
  Las etiquetas llevan solo el ID del niño, **no** el código: quien encuentre una etiqueta no puede ver la lista.
- Con la cámara del celular escanea el QR → ficha del niño → **Confirmar entrega** o **Volver a la lista**.
  (Solo funciona en celulares que ya abrieron el enlace familiar.)
- También se confirma a mano con **✔ Entregar** en la lista.

## Respaldo

**Exportar CSV** descarga la lista completa. Hazlo antes del día de entrega.
