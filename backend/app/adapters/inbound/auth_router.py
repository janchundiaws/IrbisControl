from fastapi import APIRouter, Depends, status
from fastapi.security import OAuth2PasswordRequestForm
from app.adapters.inbound.dtos import UserRegisterDTO, UserLoginDTO, TokenDTO, UserResponseDTO, ApiResponse, UserUpdateDTO
from app.adapters.inbound.dependencies import get_auth_usecase, get_current_user
from app.ports.inbound.auth_usecase import AuthUseCase
from app.domain.models import Usuario, UserRole

router = APIRouter(prefix="/auth", tags=["Autenticación"])

@router.post("/register", response_model=ApiResponse, status_code=status.HTTP_201_CREATED)
async def register(
    user_data: UserRegisterDTO,
    auth_usecase: AuthUseCase = Depends(get_auth_usecase)
):
    user = await auth_usecase.register(
        nombre=user_data.nombre,
        apellido=user_data.apellido,
        cedula=user_data.cedula,
        tipo=user_data.tipo,
        password=user_data.password,
        correo=user_data.correo,
        direccion=user_data.direccion,
        rol=user_data.rol
    )
    user_dto = UserResponseDTO.model_validate(user)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_201_CREATED,
        mensaje="Usuario registrado con éxito",
        data=user_dto
    )

@router.post("/login", response_model=ApiResponse)
async def login(
    credentials: UserLoginDTO,
    auth_usecase: AuthUseCase = Depends(get_auth_usecase)
):
    token = await auth_usecase.login(cedula=credentials.cedula, password=credentials.password)
    token_dto = TokenDTO(access_token=token)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="Inicio de sesión exitoso",
        data=token_dto
    )

@router.post("/login-swagger", response_model=TokenDTO, include_in_schema=False)
async def login_swagger(
    form_data: OAuth2PasswordRequestForm = Depends(),
    auth_usecase: AuthUseCase = Depends(get_auth_usecase)
):
    # Este endpoint interno queda con formato directo OAuth2 para compatibilidad con Swagger Authorize
    token = await auth_usecase.login(cedula=form_data.username, password=form_data.password)
    return TokenDTO(access_token=token)

@router.get("/me", response_model=ApiResponse)
async def get_me(current_user: Usuario = Depends(get_current_user)):
    user_dto = UserResponseDTO.model_validate(current_user)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="Usuario recuperado con éxito",
        data=user_dto
    )

@router.get("/usuarios", response_model=ApiResponse)
async def get_all_users(
    current_user: Usuario = Depends(get_current_user),
    auth_usecase: AuthUseCase = Depends(get_auth_usecase)
):
    users = await auth_usecase.get_all_users()
    user_dtos = [UserResponseDTO.model_validate(u) for u in users]
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="Usuarios recuperados con éxito",
        data=user_dtos
    )

@router.put("/usuarios/{user_id}", response_model=ApiResponse)
async def update_user(
    user_id: str,
    user_data: UserUpdateDTO,
    current_user: Usuario = Depends(get_current_user),
    auth_usecase: AuthUseCase = Depends(get_auth_usecase)
):
    # Seguridad: solo el propio usuario o un administrador puede realizar modificaciones
    if current_user.rol != UserRole.ADMINISTRADOR and current_user.id != user_id:
        return ApiResponse(
            success=False,
            codigo=status.HTTP_403_FORBIDDEN,
            mensaje="No tiene permisos para modificar este usuario.",
            data=None
        )

    updated_user = await auth_usecase.update_user(
        user_id=user_id,
        nombre=user_data.nombre,
        apellido=user_data.apellido,
        cedula=user_data.cedula,
        tipo=user_data.tipo,
        activo=user_data.activo,
        correo=user_data.correo,
        direccion=user_data.direccion,
        rol=user_data.rol,
        password=user_data.password
    )
    user_dto = UserResponseDTO.model_validate(updated_user)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="Usuario actualizado con éxito",
        data=user_dto
    )

