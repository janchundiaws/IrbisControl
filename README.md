# IrbisControl

Este es el repositorio del proyecto **IrbisControl**, un backend desarrollado en Python para la gestión de usuarios, registros dinámicos y configuración de reportes, utilizando MongoDB como base de datos y documentado interactivamente con Swagger (OpenAPI).

## 🚀 Arquitectura y Tecnologías

El backend se construirá bajo la **Arquitectura Hexagonal (Puertos y Adaptadores)** para asegurar que las reglas de negocio (Dominio) estén totalmente desacopladas de las tecnologías externas (FastAPI, MongoDB, etc.). Esto facilita la mantenibilidad, escalabilidad y la capacidad de realizar pruebas unitarias aisladas.

Tecnologías del backend:
- **Python 3.10+** como lenguaje principal.
- **FastAPI** como framework web para exponer la API (puerto de entrada) y generar la documentación **Swagger / OpenAPI** en `/docs`.
- **MongoDB** como base de datos NoSQL para el almacenamiento de registros y configuraciones.
- **Motor / PyMongo** para la integración asíncrona con MongoDB (puerto de salida).
- **Pydantic** para la validación de esquemas y tipado de datos en los adaptadores.

---

## 📊 Modelos de Datos

### 1. Usuario (`Usuario`)
Representa la entidad de usuario en el sistema.

*   `id`: Identificador único (autogenerado por MongoDB o UUID).
*   `nombre`: Nombre del usuario (`string`).
*   `apellido`: Apellido del usuario (`string`).
*   `cedula`: Documento de identidad (`string`, único).
*   `tipo`: Rol/Categoría del usuario (`string` - valores permitidos: `barco`, `auto`, `empresa`).
*   `activo`: Estado de la cuenta (`boolean`, por defecto `true`).

### 2. Registro (`Registro`)
La estructura de este modelo es **altamente dinámica**. Se definen campos base requeridos según el `tipo` de usuario, pero el sistema está diseñado para **permitir campos adicionales arbitrarios** en la petición (payload) y almacenarlos directamente en MongoDB sin romper el esquema.

En la implementación de Python, esto se logrará configurando Pydantic para permitir campos adicionales (`model_config = ConfigDict(extra="allow")`), aprovechando la naturaleza NoSQL de MongoDB.

#### Campos base requeridos por tipo:

*   **Tipo `barco`**:
    *   `usuario_id`: Referencia al usuario (`ObjectId`).
    *   `nombre_embarcacion`: Nombre del barco o embarcación.
    *   `matricula`: Número de matrícula marítima.
    *   `eslora`: Longitud del barco (en metros).
    *   *+ Cualquier campo adicional que se requiera enviar.*
*   **Tipo `auto`**:
    *   `usuario_id`: Referencia al usuario (`ObjectId`).
    *   `placa`: Matrícula del automóvil.
    *   `marca`: Fabricante del vehículo.
    *   `modelo`: Modelo del vehículo.
    *   *+ Cualquier campo adicional que se requiera enviar.*
*   **Tipo `empresa`**:
    *   `usuario_id`: Referencia al usuario (`ObjectId`).
    *   `ruc`: Registro Único de Contribuyentes.
    *   `razon_social`: Nombre o razón social de la empresa.
    *   `direccion`: Dirección física de la oficina principal.
    *   *+ Cualquier campo adicional que se requiera enviar.*

### 3. Configuración (`Configuracion`)
Almacena los parámetros de configuración de reportes para la aplicación.

*   `usuario_id`: Referencia al usuario (`ObjectId`).
*   `reporte_1`: Configuración o parámetros específicos para el Reporte 1 (`object` / `json`).
*   `reporte_2`: Configuración o parámetros específicos para el Reporte 2 (`object` / `json`).
*   `reporte_3`: Configuración o parámetros específicos para el Reporte 3 (`object` / `json`).

---

## 🛣️ Endpoints de la API

La API contará con los siguientes endpoints principales agrupados por categorías:

### 🔐 Autenticación y Registro
*   `POST /auth/register`: Registro de nuevos usuarios y creación de su perfil inicial.
*   `POST /auth/login`: Autenticación de usuarios (retorna un token JWT).

### 📝 Gestión de Registros
*   `POST /registros`: Crea un nuevo registro. El esquema de entrada se valida dinámicamente según el `tipo` de usuario.
*   `GET /registros/{usuario_id}`: Obtiene el registro asociado a un usuario específico.
*   `PUT /registros/{usuario_id}`: Actualiza los detalles del registro de manera dinámica.

### ⚙️ Configuración
*   `GET /configuracion/{usuario_id}`: Obtiene los ajustes de reportes (`reporte_1`, `reporte_2`, `reporte_3`) para un usuario.
*   `PUT /configuracion/{usuario_id}`: Actualiza los valores de configuración de reportes.

### 🏥 Diagnóstico (Health Check)
*   `GET /health`: Comprueba el estado del backend y la conectividad activa con la base de datos MongoDB.

---

## 🛠️ Estructura Sugerida del Proyecto (Arquitectura Hexagonal)

```text
irbis-control/
├── app/
│   ├── domain/               # Capa de Dominio (Entidades de negocio y lógica pura)
│   │   ├── models.py         # Clases/Entidades (Usuario, Registro, Configuracion)
│   │   └── exceptions.py     # Excepciones del dominio
│   ├── ports/                # Capa de Puertos (Interfaces de entrada y salida)
│   │   ├── inbound/          # Puertos de entrada (Casos de uso / Servicios de aplicación)
│   │   │   ├── auth_usecase.py
│   │   │   ├── registry_usecase.py
│   │   │   └── config_usecase.py
│   │   └── outbound/         # Puertos de salida (Interfaces de repositorios o servicios externos)
│   │       ├── user_repository.py
│   │       ├── registry_repository.py
│   │       └── config_repository.py
│   ├── adapters/             # Capa de Adaptadores (Implementaciones de los puertos)
│   │   ├── inbound/          # Adaptadores de entrada (FastAPI routers, controladores HTTP)
│   │   │   ├── auth_router.py
│   │   │   ├── registry_router.py
│   │   │   ├── config_router.py
│   │   │   └── dtos/         # Esquemas Pydantic para peticiones y respuestas
│   │   └── outbound/         # Adaptadores de salida (Persistencia en MongoDB, Clientes externos)
│   │       ├── mongodb/
│   │       │   ├── connection.py
│   │       │   ├── user_mongo_repository.py
│   │       │   ├── registry_mongo_repository.py
│   │       │   └── config_mongo_repository.py
│   ├── core/                 # Configuración transversal (seguridad, variables de entorno, etc.)
│   │   ├── config.py
│   │   └── security.py
│   └── main.py               # Punto de entrada y Contenedor de Dependencias (Composición de puertos y adaptadores)
├── .env.example
├── requirements.txt
└── README.md
```

---

## 🚀 Cómo Iniciar (Propuesta)

1.  **Clonar el repositorio**:
    ```bash
    git clone <url-del-repositorio>
    cd IrbisControl
    ```

2.  **Configurar el entorno virtual**:
    ```bash
    python -m venv venv
    source venv/bin/activate  # En Windows: venv\Scripts\activate
    ```

3.  **Instalar dependencias**:
    ```bash
    pip install -r requirements.txt
    ```

4.  **Iniciar el servidor de desarrollo**:
    ```bash
    uvicorn app.main:app --reload
    ```
    ```bash
    python3 -m uvicorn app.main:app --reload
    ```

5.  **Ver documentación interactiva**:
    *   Swagger UI: [http://localhost:8000/docs](http://localhost:8000/docs)
    *   ReDoc: [http://localhost:8000/redoc](http://localhost:8000/redoc)
