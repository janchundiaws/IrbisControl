from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
from app.adapters.outbound.mongodb.user_mongo_repository import UserMongoRepository
from app.adapters.outbound.mongodb.registry_mongo_repository import RegistryMongoRepository
from app.adapters.outbound.mongodb.config_mongo_repository import ConfigMongoRepository
from app.adapters.outbound.mongodb.type_mongo_repository import TypeMongoRepository
from app.adapters.outbound.mongodb.plc_mongo_repository import PLCMongoRepository
from app.adapters.outbound.mongodb.dashboard_mongo_repository import DashboardMongoRepository
from app.ports.inbound.auth_usecase import AuthUseCase
from app.ports.inbound.registry_usecase import RegistryUseCase
from app.ports.inbound.config_usecase import ConfigUseCase
from app.ports.inbound.type_usecase import TypeUseCase
from app.ports.inbound.plc_usecase import PLCUseCase
from app.ports.inbound.dashboard_usecase import DashboardUseCase
from app.core.security import decode_access_token
from app.domain.models import Usuario

# El puerto de entrada de autenticación usa OAuth2 con JWT
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/auth/login-swagger", auto_error=False)

# Instanciamos los repositorios (adaptadores de salida) como singletons
user_repository = UserMongoRepository()
registry_repository = RegistryMongoRepository()
config_repository = ConfigMongoRepository()
type_repository = TypeMongoRepository()
plc_repository = PLCMongoRepository()
dashboard_repository = DashboardMongoRepository()

def get_auth_usecase() -> AuthUseCase:
    return AuthUseCase(user_repository)

def get_registry_usecase() -> RegistryUseCase:
    return RegistryUseCase(
        registry_repository=registry_repository,
        plc_repository=plc_repository,
        user_repository=user_repository,
        type_repository=type_repository
    )

def get_config_usecase() -> ConfigUseCase:
    return ConfigUseCase(config_repository)

def get_type_usecase() -> TypeUseCase:
    return TypeUseCase(type_repository, user_repository)

def get_plc_usecase() -> PLCUseCase:
    return PLCUseCase(plc_repository, type_repository)

def get_dashboard_usecase() -> DashboardUseCase:
    return DashboardUseCase(dashboard_repository)

async def get_current_user(
    token: str = Depends(oauth2_scheme),
    auth_usecase: AuthUseCase = Depends(get_auth_usecase)
) -> Usuario:
    if not token:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token de autenticación faltante",
            headers={"WWW-Authenticate": "Bearer"},
        )
        
    payload = decode_access_token(token)
    if not payload:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token inválido o expirado",
            headers={"WWW-Authenticate": "Bearer"},
        )
        
    user_id = payload.get("sub")
    if not user_id:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token inválido",
            headers={"WWW-Authenticate": "Bearer"},
        )
        
    try:
        user = await auth_usecase.get_user_by_id(user_id)
        return user
    except Exception:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Usuario no encontrado o inactivo",
            headers={"WWW-Authenticate": "Bearer"},
        )
