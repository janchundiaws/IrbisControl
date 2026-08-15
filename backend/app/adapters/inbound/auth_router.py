from fastapi import APIRouter, Depends, status
from fastapi.security import OAuth2PasswordRequestForm
from app.adapters.inbound.dtos import UserRegisterDTO, UserLoginDTO, TokenDTO, UserResponseDTO, ApiResponse
from app.adapters.inbound.dependencies import get_auth_usecase, get_current_user
from app.ports.inbound.auth_usecase import AuthUseCase
from app.domain.models import Usuario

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
        password=user_data.password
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

