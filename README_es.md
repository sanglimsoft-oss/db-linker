<p align="center">
  <img src="assets/images/app_logo.png" width="120" alt="DB Linker Logo" />
</p>

<h1 align="center">DB Linker</h1>

<p align="center">
  <strong>Conecta tus bases de datos. Consulta desde tu dispositivo. Sin servidor.</strong>
</p>

<p align="center">
  <a href="README.md">🌐 Otros idiomas</a>
</p>

---

## ¿Qué es DB Linker?

DB Linker es una aplicación móvil Flutter que se conecta directamente a bases de datos externas como **Supabase** y **Pinecone** desde tu dispositivo. Sin servidor backend, sin inicio de sesión, sin recopilación de datos — solo tus credenciales de base de datos almacenadas de forma segura en tu teléfono.

Piensa en ello como un **cliente de base de datos portátil** con funciones de IA integradas.

---

## Características principales

### 🗄️ Conexión Supabase
- Conexión mediante **URL del proyecto + Anon Key**
- Descubrimiento automático de todas las tablas, columnas, tipos y claves primarias
- Exploración de datos con paginación, filtrado y ordenamiento
- Ejecución de RPC (funciones Postgres) con formularios autogenerados

### 🌲 Conexión Pinecone
- Conexión mediante **Index Host + API Key**
- Detección automática de dimensiones vectoriales y namespaces
- Búsqueda de similitud vectorial con filtrado de metadatos

### 🤖 Chatbot LLM
- Chatbot con IA que entiende el esquema de tu base de datos
- Soporta **OpenAI, Anthropic, Groq, Ollama** y más
- Haz preguntas en lenguaje natural, obtén respuestas SQL-aware

### 🔤 API de Embedding
- Compatible con endpoints de embedding de OpenAI y HuggingFace
- Convierte texto a vectores para búsqueda en Pinecone directamente en la app

### 🔒 Seguridad primero
- Claves API almacenadas en **almacenamiento cifrado a nivel del SO** (iOS Keychain / Android EncryptedSharedPreferences)
- Los datos no salen de tu dispositivo — todo es local
- Toda la comunicación externa usa HTTPS

---

## Casos de uso

### 1. Gestión de bases de datos para personas y pequeños negocios

Tienes un pequeño negocio con backend en Supabase. En lugar de abrir la laptop y navegar al dashboard de Supabase cada vez, usa DB Linker desde tu teléfono:

- **Revisar pedidos del día** — abre la tabla `orders`, filtra por `created_at > hoy`
- **Buscar un cliente** — filtra la tabla `users` por email o nombre
- **Actualizar inventario** — explora `products`, ordena por `stock` ascendente para ver artículos con bajo stock
- **Ejecutar reportes** — ejecuta una función RPC como `get_monthly_revenue(month := '2026-03')` directamente desde la app

> Perfecto para dueños de restaurantes, freelancers y pequeños comerciantes que gestionan su propio backend Supabase.

### 2. App de chatbot legal personalizado

Estás construyendo un asistente legal personal:

- **Supabase** almacena metadatos de documentos legales (números de caso, fechas, categorías)
- **Pinecone** almacena embeddings vectoriales del contenido real de los documentos
- **LLM** (ej. Claude o GPT) proporciona Q&A en lenguaje natural

Con DB Linker puedes:

- **Buscar precedentes legales** — pega un vector de embedding o escribe una consulta para encontrar casos similares vía Pinecone
- **Explorar metadatos de casos** — filtra tablas de Supabase por categoría, rango de fechas o jurisdicción
- **Preguntar al chatbot IA** — "¿Cuáles son los precedentes relevantes para disputas de desalojo de inquilinos en California?"
- **Verificar datos** — contrasta las respuestas del chatbot explorando las filas reales de la tabla

> Ideal para profesionales del derecho o cualquiera que construya un sistema RAG (Generación Aumentada por Recuperación) especializado.

### 3. Desarrollo y depuración de AI/ML

Eres un desarrollador que trabaja con bases de datos vectoriales y embeddings:

- **Inspeccionar índices de Pinecone** — verificar dimensiones, distribución de namespaces, conteo total de vectores
- **Probar calidad de embeddings** — pegar vectores y ver qué resultados similares se obtienen
- **Depurar pipelines RAG** — verificar que los embeddings devuelvan resultados relevantes antes de integrarlos en tu app
- **Consultas rápidas a Supabase** — verificar si tu pipeline de ingesta está escribiendo filas correctamente

> Genial para ingenieros ML, desarrolladores de IA y cualquiera que construya aplicaciones RAG.

### 4. Herramienta móvil de administración de BD

Para desarrolladores y DBAs que necesitan acceso rápido en movimiento:

- **Monitoreo de producción** — verificar rápidamente conteo de filas y últimas entradas
- **Verificación de datos** — confirmar que un despliegue escribió los datos esperados
- **Prueba de RPC** — probar funciones Postgres sin escribir SQL
- **Gestión multi-BD** — guardar múltiples conexiones Supabase y Pinecone y alternar entre ellas

---

## Stack tecnológico

| Categoría | Tecnología |
|-----------|-----------|
| Framework | Flutter |
| Gestión de estado | Riverpod |
| Enrutamiento | go_router |
| Almacenamiento local | Hive |
| Seguridad de claves API | flutter_secure_storage |
| Cliente Supabase | supabase (dinámico) |
| Cliente HTTP | Dio (Pinecone REST API) |

---

## Primeros pasos

```bash
# Clonar el repositorio
git clone https://github.com/sanglimsoft-oss/db-linker.git
cd db-linker

# Instalar dependencias
flutter pub get

# Ejecutar la app
flutter run
```

### Requisitos previos

- Flutter 3.x+
- Dart 3.x+
- Un proyecto Supabase o índice Pinecone (para uso real)

---

## Seguridad

- Las claves API se almacenan en almacenamiento cifrado a nivel del SO vía **flutter_secure_storage**
  - iOS: Keychain
  - Android: EncryptedSharedPreferences
- Solo información no sensible (URLs de conexión) se almacena en texto plano en Hive
- Toda la comunicación externa usa HTTPS
- Sin analíticas, sin telemetría, sin recopilación de datos

---

## Idiomas soportados

| Idioma | Código |
|--------|--------|
| English | en |
| 한국어 | ko |
| 中文 | zh |
| Русский | ru |
| Español | es |
| 日本語 | ja |
