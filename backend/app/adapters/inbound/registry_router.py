from typing import Dict, Any, List, Union
from fastapi import APIRouter, Depends, HTTPException, status
from app.adapters.inbound.dtos import ApiResponse, DeleteRegistriesDTO
from app.adapters.inbound.dependencies import get_registry_usecase, get_current_user
from app.ports.inbound.registry_usecase import RegistryUseCase
from app.domain.models import Usuario, UserRole

router = APIRouter(prefix="/registros", tags=["Gestión de Registros"])

@router.post("", response_model=ApiResponse, status_code=status.HTTP_201_CREATED)
async def create_registry(
    data: Union[List[Dict[str, Any]], Dict[str, Any]],
    registry_usecase: RegistryUseCase = Depends(get_registry_usecase)
):
    created_list = await registry_usecase.create_registries(data)
    response_data = []
    for reg in created_list:
        reg_dict = {
            "id": reg.id,
            "fecha_registro": reg.fecha_registro,
            **reg.model_extra
        }
        response_data.append(reg_dict)
    mensaje = f"{len(created_list)} registros creados con éxito"

    if created_list:
        raw_fecha_envio = None
        if isinstance(data, dict):
            raw_fecha_envio = data.get("fecha_envio")
        elif isinstance(data, list):
            for item in data:
                if isinstance(item, dict) and item.get("fecha_envio"):
                    raw_fecha_envio = item.get("fecha_envio")
                    break

        plc_counts: Dict[str, int] = {}
        for reg in created_list:
            plc_counts[reg.plc_id] = plc_counts.get(reg.plc_id, 0) + 1

        for p_id, count in plc_counts.items():
            await registry_usecase.record_envio(
                plc_id=p_id,
                cantidad_registros=count,
                fecha_envio=raw_fecha_envio
            )

    return ApiResponse(
        success=True,
        codigo=status.HTTP_201_CREATED,
        mensaje=mensaje,
        data=response_data
    )

@router.get("/plc/{plc_id}", response_model=ApiResponse)
async def get_registries_by_plc(
    plc_id: str,
    registry_usecase: RegistryUseCase = Depends(get_registry_usecase)
):
    db_registries = await registry_usecase.get_registries_by_plc_id(plc_id)
    response_data = []
    for reg in db_registries:
        extra_fields = {k: v for k, v in reg.model_extra.items() if k not in ("tipo", "plc")}
        reg_dict = {
            "id": reg.id,
            "plc_id": reg.plc_id,
            "fecha_registro": reg.fecha_registro,
            "tipo": reg.tipo,
            "plc": reg.plc,
            **extra_fields
        }
        response_data.append(reg_dict)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="Registros del PLC recuperados con éxito",
        data=response_data
    )

@router.get("/{usuario_id}", response_model=ApiResponse)
async def get_registry_by_user(
    usuario_id: str,
    current_user: Usuario = Depends(get_current_user),
    registry_usecase: RegistryUseCase = Depends(get_registry_usecase)
):
    if current_user.rol != UserRole.ADMINISTRADOR and current_user.id != usuario_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No tienes permiso para consultar el registro de otro usuario"
        )
    db_registries = await registry_usecase.get_registry_by_user_id(usuario_id)
    response_data = []
    for reg in db_registries:
        extra_fields = {k: v for k, v in reg.model_extra.items() if k not in ("tipo", "plc")}
        reg_dict = {
            "id": reg.id,
            "plc_id": reg.plc_id,
            "usuario_id": usuario_id,
            "fecha_registro": reg.fecha_registro,
            "tipo": reg.tipo,
            "plc": reg.plc,
            **extra_fields
        }
        response_data.append(reg_dict)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="Registros recuperados con éxito",
        data=response_data
    )

@router.put("/{usuario_id}", response_model=ApiResponse)
async def update_registry(
    usuario_id: str,
    data: Dict[str, Any],
    current_user: Usuario = Depends(get_current_user),
    registry_usecase: RegistryUseCase = Depends(get_registry_usecase)
):
    if current_user.id != usuario_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No tienes permiso para modificar el registro de otro usuario"
        )
    db_registry = await registry_usecase.update_registry(usuario_id, data)
    reg_data = {
        "id": db_registry.id,
        "plc_id": db_registry.plc_id,
        "usuario_id": getattr(db_registry, "usuario_id", None),
        **db_registry.model_extra
    }
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="Registro actualizado con éxito",
        data=reg_data
    )

@router.post("/eliminar", response_model=ApiResponse)
async def delete_registries(
    payload: DeleteRegistriesDTO,
    current_user: Usuario = Depends(get_current_user),
    registry_usecase: RegistryUseCase = Depends(get_registry_usecase)
):
    deleted_count = await registry_usecase.delete_registries_by_ids(payload.ids)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje=f"Se eliminaron {deleted_count} registros correctamente",
        data={"deleted_count": deleted_count}
    )

@router.get("/admin/{usuario_id}", response_model=ApiResponse)
async def get_registry_by_user_as_admin(
    usuario_id: str,
    current_user: Usuario = Depends(get_current_user),
    registry_usecase: RegistryUseCase = Depends(get_registry_usecase)
):
    if current_user.rol != UserRole.ADMINISTRADOR:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No tienes permiso para realizar esta consulta de administrador"
        )
    db_registries = await registry_usecase.get_registry_by_user_id(usuario_id)
    response_data = []
    for reg in db_registries:
        extra_fields = {k: v for k, v in reg.model_extra.items() if k not in ("tipo", "plc")}
        reg_dict = {
            "id": reg.id,
            "plc_id": reg.plc_id,
            "usuario_id": usuario_id,
            "fecha_registro": reg.fecha_registro,
            "tipo": reg.tipo,
            "plc": reg.plc,
            **extra_fields
        }
        response_data.append(reg_dict)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="Registros recuperados por administrador con éxito",
        data=response_data
    )
