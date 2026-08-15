from fastapi import APIRouter, Depends, HTTPException, status
from app.adapters.inbound.dtos import ConfiguracionResponseDTO, ConfiguracionUpdateDTO, ApiResponse
from app.adapters.inbound.dependencies import get_config_usecase, get_current_user
from app.ports.inbound.config_usecase import ConfigUseCase
from app.domain.models import Usuario

router = APIRouter(prefix="/configuracion", tags=["Configuración"])

@router.get("/{usuario_id}", response_model=ApiResponse)
async def get_config(
    usuario_id: str,
    current_user: Usuario = Depends(get_current_user),
    config_usecase: ConfigUseCase = Depends(get_config_usecase)
):
    if current_user.id != usuario_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No tienes permiso para ver la configuración de otro usuario"
        )
    config = await config_usecase.get_config_by_user_id(usuario_id)
    config_dto = ConfiguracionResponseDTO.model_validate(config)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="Configuración recuperada con éxito",
        data=config_dto
    )

@router.put("/{usuario_id}", response_model=ApiResponse)
async def update_config(
    usuario_id: str,
    config_data: ConfiguracionUpdateDTO,
    current_user: Usuario = Depends(get_current_user),
    config_usecase: ConfigUseCase = Depends(get_config_usecase)
):
    if current_user.id != usuario_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No tienes permiso para modificar la configuración de otro usuario"
        )
    config = await config_usecase.update_config(
        user_id=usuario_id,
        reporte_1=config_data.reporte_1,
        reporte_2=config_data.reporte_2,
        reporte_3=config_data.reporte_3
    )
    config_dto = ConfiguracionResponseDTO.model_validate(config)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="Configuración actualizada con éxito",
        data=config_dto
    )

