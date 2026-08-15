from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
from app.adapters.outbound.mongodb.user_mongo_repository import UserMongoRepository
from app.adapters.outbound.mongodb.registry_mongo_repository import RegistryMongoRepository
from app.adapters.outbound.mongodb.config_mongo_repository import ConfigMongoRepository
from app.ports.inbound.auth_usecase import AuthUseCase
from app.ports.inbound.registry_usecase import RegistryUseCase
from app.ports.inbound.config_usecase import ConfigUseCase
from app.core.security import decode_access_token
from app.domain.models import Usuario

# El puerto de entrada de autenticación usa OAuth2 con JWT
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/auth/login-swagger", auto_error=False)

# Instanciamos los repositorios (adaptadores de salida) como singletons
user_repository = UserMongoRepository()
registry_repository = RegistryMongoRepository()
config_repository = ConfigMongoRepository()

def get_auth_usecase() -> AuthUseCase:
    return AuthUseCase(user_repository)

def get_registry_usecase() -> RegistryUseCase:
    return RegistryUseCase(registry_repository, user_repository)

def get_config_usecase() -> ConfigUseCase:
    return ConfigUseCase(config_repository)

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
