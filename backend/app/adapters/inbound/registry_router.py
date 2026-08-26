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
    current_user: Usuario = Depends(get_current_user),
    registry_usecase: RegistryUseCase = Depends(get_registry_usecase)
):
    if isinstance(data, list):
        created_list = await registry_usecase.create_registries(data, current_user.id)
        response_data = []
        for reg in created_list:
            reg_dict = {
                "id": reg.id,
                "usuario_id": reg.usuario_id,
                "fecha_registro": reg.fecha_registro,
                **reg.model_extra
            }
            response_data.append(reg_dict)
        mensaje = f"{len(created_list)} registros creados con éxito"
    else:
        # Si viene usuario_id en el body se utiliza, si no, se asocia al usuario autenticado.
        target_user_id = data.pop("usuario_id", current_user.id)
        db_registry = await registry_usecase.create_registry(target_user_id, data)
        response_data = {
            "id": db_registry.id,
            "usuario_id": db_registry.usuario_id,
            "fecha_registro": db_registry.fecha_registro,
            **db_registry.model_extra
        }
        mensaje = "Registro creado con éxito"

    return ApiResponse(
        success=True,
        codigo=status.HTTP_201_CREATED,
        mensaje=mensaje,
        data=response_data
    )

@router.get("/{usuario_id}", response_model=ApiResponse)
async def get_registry_by_user(
    usuario_id: str,
    current_user: Usuario = Depends(get_current_user),
    registry_usecase: RegistryUseCase = Depends(get_registry_usecase)
):
    # Validar permisos básicos: un usuario común solo puede consultar su propio registro
    if current_user.id != usuario_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No tienes permiso para consultar el registro de otro usuario"
        )
    db_registries = await registry_usecase.get_registry_by_user_id(usuario_id)
    response_data = []
    for reg in db_registries:
        reg_dict = {
            "id": reg.id,
            "usuario_id": reg.usuario_id,
            "fecha_registro": reg.fecha_registro,
            **reg.model_extra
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
        "usuario_id": db_registry.usuario_id,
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
        reg_dict = {
            "id": reg.id,
            "usuario_id": reg.usuario_id,
            "fecha_registro": reg.fecha_registro,
            **reg.model_extra
        }
        response_data.append(reg_dict)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="Registros recuperados por administrador con éxito",
        data=response_data
    )

