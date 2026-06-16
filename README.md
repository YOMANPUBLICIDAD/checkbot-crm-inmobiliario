# CheckBot CRM Inmobiliario

CRM inmobiliario desarrollado con React, Vite, TypeScript y Supabase.

## Instalacion

```bash
npm install
```

## Variables de entorno

Crea un archivo `.env.local` en la raiz del proyecto con:

```bash
VITE_SUPABASE_URL=tu_url_de_supabase
VITE_SUPABASE_ANON_KEY=tu_publishable_key_de_supabase
```

Estas variables tambien deben configurarse en Netlify antes del despliegue.

## Comandos

Ejecutar en desarrollo:

```bash
npm run dev
```

Compilar para produccion:

```bash
npm run build
```

## Netlify

Configuracion de despliegue:

- Build command: `npm run build`
- Publish directory: `dist`
- Variables requeridas:
  - `VITE_SUPABASE_URL`
  - `VITE_SUPABASE_ANON_KEY`

El proyecto incluye `netlify.toml` con redireccion SPA hacia `index.html`.
