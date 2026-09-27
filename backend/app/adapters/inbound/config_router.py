from fastapi import APIRouter, Depends, status
from app.adapters.inbound.dtos import ConfiguracionResponseDTO, ConfiguracionUpdateDTO, ApiResponse
from app.adapters.inbound.dependencies import get_config_usecase
from app.ports.inbound.config_usecase import ConfigUseCase

router = APIRouter(prefix="/configuracion", tags=["Configuración"])

@router.get("", response_model=ApiResponse)
async def get_config(
    config_usecase: ConfigUseCase = Depends(get_config_usecase)
):
    config = await config_usecase.get_config()
    config_dto = ConfiguracionResponseDTO.model_validate(config)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="Configuración recuperada con éxito",
        data=config_dto
    )

@router.put("", response_model=ApiResponse)
async def update_config(
    config_data: ConfiguracionUpdateDTO,
    config_usecase: ConfigUseCase = Depends(get_config_usecase)
):
    config = await config_usecase.update_config(
        reporte_1=config_data.reporte_1,
        reporte_2=config_data.reporte_2,
        reporte_3=config_data.reporte_3,
        cantidad_horas=config_data.cantidad_horas
    )
    config_dto = ConfiguracionResponseDTO.model_validate(config)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="Configuración actualizada con éxito",
        data=config_dto
    )

