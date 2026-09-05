from contextlib import asynccontextmanager
from fastapi import FastAPI, Response, status
from fastapi.responses import JSONResponse
from fastapi.exceptions import RequestValidationError
from starlette.exceptions import HTTPException as StarletteHTTPException
from fastapi.middleware.cors import CORSMiddleware

from app.adapters.outbound.mongodb.connection import MongoDBConnection
from app.adapters.inbound.auth_router import router as auth_router
from app.adapters.inbound.registry_router import router as registry_router
from app.adapters.inbound.type_router import router as type_router
from app.adapters.inbound.plc_router import router as plc_router
from app.adapters.inbound.config_router import router as config_router
from app.adapters.inbound.graphql.router import router as graphql_router
from app.adapters.inbound.dtos import ApiResponse
from app.domain.exceptions import DomainException

@asynccontextmanager
async def lifespan(app: FastAPI):
    # Conexión a MongoDB al iniciar
    await MongoDBConnection.connect()
    yield
    # Desconexión al apagar
    await MongoDBConnection.disconnect()

app = FastAPI(
    title="IrbisControl API",
    description="Backend de administración y reportes con soporte para esquemas dinámicos e implementado bajo Arquitectura Hexagonal.",
    version="1.0.0",
    lifespan=lifespan
)

# Configurar middleware CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ==========================================
# GESTIÓN GLOBAL DE EXCEPCIONES (API Response)
# ==========================================

@app.exception_handler(DomainException)
async def domain_exception_handler(request, exc: DomainException):
    from app.domain.exceptions import (
        UserAlreadyExistsError, UserNotFoundError,
        InvalidCredentialsError, RegistryNotFoundError,
        TypeNotFoundError, PLCNotFoundError
    )
    status_code = status.HTTP_400_BAD_REQUEST
    if isinstance(exc, (UserNotFoundError, RegistryNotFoundError, TypeNotFoundError, PLCNotFoundError)):
        status_code = status.HTTP_404_NOT_FOUND
    elif isinstance(exc, InvalidCredentialsError):
        status_code = status.HTTP_401_UNAUTHORIZED

    return JSONResponse(
        status_code=status_code,
        content={
            "success": False,
            "codigo": status_code,
            "mensaje": exc.message,
            "data": None
        }
    )

@app.exception_handler(StarletteHTTPException)
async def http_exception_handler(request, exc: StarletteHTTPException):
    return JSONResponse(
        status_code=exc.status_code,
        content={
            "success": False,
            "codigo": exc.status_code,
            "mensaje": exc.detail,
            "data": None
        }
    )

@app.exception_handler(RequestValidationError)
async def validation_exception_handler(request, exc: RequestValidationError):
    errors = exc.errors()
    error_messages = []
    for err in errors:
        loc = " -> ".join(str(l) for l in err.get("loc", []))
        msg = err.get("msg", "Error de validación")
        error_messages.append(f"[{loc}]: {msg}")
    
    mensaje_completo = "; ".join(error_messages)
    return JSONResponse(
        status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
        content={
            "success": False,
            "codigo": status.HTTP_422_UNPROCESSABLE_ENTITY,
            "mensaje": f"Error de validación de datos: {mensaje_completo}",
            "data": errors
        }
    )

@app.exception_handler(Exception)
async def catch_all_exception_handler(request, exc: Exception):
    print(f"Error interno atrapado globalmente: {str(exc)}")
    return JSONResponse(
        status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
        content={
            "success": False,
            "codigo": status.HTTP_500_INTERNAL_SERVER_ERROR,
            "mensaje": f"Error interno del servidor: {str(exc)}",
            "data": None
        }
    )

# ==========================================
# RUTAS DE LA APLICACIÓN
# ==========================================

app.include_router(auth_router)
app.include_router(registry_router)
app.include_router(type_router)
app.include_router(plc_router)
app.include_router(config_router)
app.include_router(graphql_router, prefix="/api/graphql", tags=["GraphQL"])

@app.get("/", tags=["General"], response_model=ApiResponse)
async def root():
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="Servicio IrbisControl API activo",
        data={
            "app": "IrbisControl API",
            "version": "1.0.0",
            "status": "online",
            "swagger_docs": "/docs",
            "graphql_endpoint": "/api/graphql"
        }
    )

@app.get("/health", tags=["General"], response_model=ApiResponse)
async def health_check(response: Response):
    mongo_status = "healthy"
    try:
        db = MongoDBConnection.get_db()
        await db.command("ping")
    except Exception as e:
        mongo_status = f"unhealthy: {str(e)}"
        response.status_code = status.HTTP_503_SERVICE_UNAVAILABLE

    status_code = response.status_code or status.HTTP_200_OK
    response.status_code = status_code
    success = status_code == status.HTTP_200_OK
    
    return ApiResponse(
        success=success,
        codigo=status_code,
        mensaje="Estado de salud de los servicios" if success else "Problemas en el sistema",
        data={
            "database": mongo_status,
            "services": {
                "api": "healthy"
            }
        }
    )
