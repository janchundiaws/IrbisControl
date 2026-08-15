from app.domain.models import Usuario, UserType
from app.ports.outbound.user_repository import UserRepository
from app.domain.exceptions import UserAlreadyExistsError, InvalidCredentialsError, UserNotFoundError
from app.core.security import get_password_hash, verify_password, create_access_token

class AuthUseCase:
    def __init__(self, user_repository: UserRepository):
        self.user_repository = user_repository

    async def register(self, nombre: str, apellido: str, cedula: str, tipo: UserType, password: str) -> Usuario:
        existing_user = await self.user_repository.get_by_cedula(cedula)
        if existing_user:
            raise UserAlreadyExistsError(f"Cédula {cedula} ya registrada.")

        password_hash = get_password_hash(password)
        new_user = Usuario(
            nombre=nombre,
            apellido=apellido,
            cedula=cedula,
            tipo=tipo,
            activo=True,
            password_hash=password_hash
        )
        return await self.user_repository.create(new_user)

    async def login(self, cedula: str, password: str) -> str:
        user = await self.user_repository.get_by_cedula(cedula)
        if not user or not user.activo:
            raise InvalidCredentialsError("Usuario inactivo o credenciales incorrectas.")

        if not verify_password(password, user.password_hash):
            raise InvalidCredentialsError("Usuario inactivo o credenciales incorrectas.")

        token_data = {"sub": user.id, "cedula": user.cedula, "tipo": user.tipo}
        return create_access_token(data=token_data)

    async def get_user_by_id(self, user_id: str) -> Usuario:
        user = await self.user_repository.get_by_id(user_id)
        if not user:
            raise UserNotFoundError("El usuario solicitado no existe.")
        return user
