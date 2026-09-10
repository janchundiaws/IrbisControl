# IrbisControl - Backend API 🚀

API REST asíncrona de alto rendimiento desarrollada en **Python** con **FastAPI** y **MongoDB**, construida bajo los principios de la **Arquitectura Hexagonal (Puertos y Adaptadores)** y preparada para despliegue en contenedores con **Docker** y **Traefik**.

---

## 🛠️ Tecnologías y Librerías

- **Lenguaje:** Python 3.11+
- **Framework Web:** [FastAPI](https://fastapi.tiangolo.com/) (rápido, tipado estricto y generación automática de OpenAPI/Swagger).
- **Servidor ASGI:** [Uvicorn](https://www.uvicorn.org/) (servidor web asíncrono de producción).
- **Base de Datos:** [MongoDB](https://www.mongodb.com/) (NoSQL para esquemas dinámicos).
- **Driver Asíncrono:** [Motor](https://motor.readthedocs.io/) (integración no bloqueante con MongoDB).
- **Validación y Configuración:** [Pydantic v2](https://docs.pydantic.dev/) y `pydantic-settings`.
- **Seguridad:** [PyJWT](https://pyjwt.readthedocs.io/) (tokens JWT) y [Bcrypt](https://pypi.org/project/bcrypt/) (hashing seguro de contraseñas).
- **Reverse Proxy & SSL:** [Traefik v3](https://traefik.io/) con certificados automáticos de Let's Encrypt.

---

## 🏛️ Arquitectura del Proyecto (Hexagonal)

El código se organiza desacoplando completamente la lógica de negocio (Dominio) de los frameworks y tecnologías externas:

```text
backend/
├── app/
│   ├── domain/               # Entidades y Reglas de Negocio Puras
│   │   ├── models.py         # Modelos (Usuario, Registro, Configuracion)
│   │   └── exceptions.py     # Excepciones del dominio
│   ├── ports/                # Interfaces abstractas
│   │   ├── inbound/          # Casos de uso / Servicios de aplicación
│   │   └── outbound/         # Interfaces de repositorios (persistencia)
│   ├── adapters/             # Implementaciones técnicas concretas
│   │   ├── inbound/          # Routers de FastAPI, DTOs y Dependencias
│   │   └── outbound/         # Repositorios de MongoDB y Conexión Motor
│   ├── core/                 # Configuración general y utilidades de seguridad
│   └── main.py               # Punto de entrada de la aplicación FastAPI
├── .dockerignore             # Archivos ignorados por Docker
├── .env                      # Variables de entorno locales
├── .env.example              # Plantilla de variables de entorno
├── Dockerfile                # Imagen Docker optimizada (python:3.11-slim)
├── docker-compose-bd.yml     # Compose para la base de datos MongoDB
├── docker-compose.yml        # Compose del backend integrado con Traefik
└── requirements.txt          # Dependencias de Python
```

---

## ⚙️ Variables de Entorno

Crea un archivo `.env` en la raíz de `backend/` tomando como base `.env.example`:

```env
# Conexión a MongoDB (Usa 'mi-mongo' dentro de Docker o 'localhost' en local)
MONGODB_URI=mongodb://admin:password123@localhost:27017/irbis_db?authSource=admin

# Seguridad JWT
JWT_SECRET=tu_clave_secreta_super_segura_aqui
JWT_ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=1440

# Configuración del Servidor
HOST=0.0.0.0
PORT=8000
```

---

## 💻 Ejecución en Desarrollo Local

### 1. Requisitos Previos
- Python 3.11 o superior instalado.
- MongoDB corriendo localmente (puerto `27017`).

### 2. Configurar el Entorno Virtual
```bash
cd backend

# Crear entorno virtual
python3 -m venv venv

# Activar entorno virtual
# En macOS / Linux:
source venv/bin/activate
# En Windows:
# venv\Scripts\activate

# Instalar dependencias
pip install --upgrade pip
pip install -r requirements.txt
```

### 3. Iniciar el Servidor
```bash
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

La API estará accesible en `http://localhost:8000`.

---

## 🐳 Despliegue con Docker y Traefik

El proyecto está diseñado para funcionar en contenedores conectados a la red de reverse proxy **`proxy_network`**.

### 1. Levantar la Base de Datos (MongoDB)
```bash
docker compose -f docker-compose-bd.yml up -d
```
> *Nota: Este contenedor expone el puerto `27017` y guarda los datos en un volumen persistente `mongo_data`.*

### 2. Levantar el Backend con Traefik
Asegúrate de que la red `proxy_network` exista en el servidor:
```bash
docker network create proxy_network || true
```

Inicia el servicio del backend:
```bash
docker compose up -d --build
```

El servicio se registrará automáticamente en Traefik bajo el subdominio **`api.irbiscontrol.app`** con terminación TLS/HTTPS y certificado SSL de Let's Encrypt.

---

## 📋 Endpoints de la API

| Método | Endpoint | Descripción | Autenticación |
| :--- | :--- | :--- | :---: |
| `GET` | `/` | Información general de la API | No |
| `GET` | `/health` | Diagnóstico de salud y conexión con MongoDB | No |
| `POST` | `/auth/login` | Inicio de sesión (retorna token JWT) | No |
| `POST` | `/auth/register` | Registro inicial de usuarios | No |
| `POST` | `/registros` | Creación de registro dinámico según tipo | Requiere JWT |
| `GET` | `/registros/{usuario_id}` | Obtener registro por ID de usuario | Requiere JWT |
| `PUT` | `/registros/{usuario_id}` | Actualizar registro de usuario | Requiere JWT |
| `GET` | `/configuracion/{usuario_id}` | Obtener configuración de reportes | Requiere JWT |
| `PUT` | `/configuracion/{usuario_id}` | Actualizar configuración de reportes | Requiere JWT |
| `POST` / `GET` | `/api/graphql` | Consultas de reportes y dashboards (incluye GraphiQL) | Opcional / Token Bearer |

---

## 📖 Documentación Interactiva

FastAPI y Strawberry generan automáticamente interfaces interactivas accesibles desde el navegador:

- **Swagger UI (REST):** `https://api.irbiscontrol.app/docs` (o `http://localhost:8000/docs` en local).
- **ReDoc (REST):** `https://api.irbiscontrol.app/redoc` (o `http://localhost:8000/redoc` en local).
- **GraphiQL IDE (GraphQL):** `https://api.irbiscontrol.app/api/graphql` (o `http://localhost:8000/api/graphql` en local).
- **Esquema OpenAPI JSON:** `https://api.irbiscontrol.app/openapi.json`.
