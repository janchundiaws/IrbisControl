from typing import Optional, List
from fastapi import APIRouter, Depends, HTTPException, status
from app.adapters.inbound.dtos import (
    ApiResponse,
    TipoCreateDTO,
    TipoUpdateDTO,
    TipoResponseDTO
)
from app.adapters.inbound.dependencies import get_type_usecase, get_current_user
from app.ports.inbound.type_usecase import TypeUseCase
from app.domain.models import Usuario, UserRole

router = APIRouter(prefix="/tipos", tags=["Gestión de Tipos"])

@router.post("", response_model=ApiResponse, status_code=status.HTTP_201_CREATED)
async def create_tipo(
    payload: TipoCreateDTO,
    current_user: Usuario = Depends(get_current_user),
    type_usecase: TypeUseCase = Depends(get_type_usecase)
):
    target_user_id = payload.usuario_id or current_user.id
    if current_user.rol != UserRole.ADMINISTRADOR and current_user.id != target_user_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No tienes permiso para crear un tipo para otro usuario."
        )

    tipo_creado = await type_usecase.create_type(
        usuario_id=target_user_id,
        tipo=payload.tipo,
        nombre=payload.nombre,
        observacion=payload.observacion
    )
    dto = TipoResponseDTO.model_validate(tipo_creado)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_201_CREATED,
        mensaje="Tipo creado con éxito",
        data=dto
    )

@router.get("", response_model=ApiResponse)
async def list_tipos(
    usuario_id: Optional[str] = None,
    current_user: Usuario = Depends(get_current_user),
    type_usecase: TypeUseCase = Depends(get_type_usecase)
):
    if usuario_id:
        if current_user.rol != UserRole.ADMINISTRADOR and current_user.id != usuario_id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="No tienes permiso para consultar los tipos de otro usuario."
            )
        tipos = await type_usecase.get_types_by_user_id(usuario_id)
    else:
        if current_user.rol == UserRole.ADMINISTRADOR:
            tipos = await type_usecase.get_all_types()
        else:
            tipos = await type_usecase.get_types_by_user_id(current_user.id)

    dtos = [TipoResponseDTO.model_validate(t) for t in tipos]
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="Tipos recuperados con éxito",
        data=dtos
    )

@router.get("/{tipo_id}", response_model=ApiResponse)
async def get_tipo_by_id(
    tipo_id: str,
    current_user: Usuario = Depends(get_current_user),
    type_usecase: TypeUseCase = Depends(get_type_usecase)
):
    tipo = await type_usecase.get_type_by_id(tipo_id)
    if current_user.rol != UserRole.ADMINISTRADOR and current_user.id != tipo.usuario_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No tienes permiso para consultar este tipo."
        )
    dto = TipoResponseDTO.model_validate(tipo)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="Tipo recuperado con éxito",
        data=dto
    )

@router.get("/usuario/{usuario_id}", response_model=ApiResponse)
async def get_tipos_by_user(
    usuario_id: str,
    current_user: Usuario = Depends(get_current_user),
    type_usecase: TypeUseCase = Depends(get_type_usecase)
):
    if current_user.rol != UserRole.ADMINISTRADOR and current_user.id != usuario_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No tienes permiso para consultar los tipos de este usuario."
        )
    tipos = await type_usecase.get_types_by_user_id(usuario_id)
    dtos = [TipoResponseDTO.model_validate(t) for t in tipos]
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="Tipos de usuario recuperados con éxito",
        data=dtos
    )

@router.put("/{tipo_id}", response_model=ApiResponse)
async def update_tipo(
    tipo_id: str,
    payload: TipoUpdateDTO,
    current_user: Usuario = Depends(get_current_user),
    type_usecase: TypeUseCase = Depends(get_type_usecase)
):
    tipo_existente = await type_usecase.get_type_by_id(tipo_id)
    if current_user.rol != UserRole.ADMINISTRADOR and current_user.id != tipo_existente.usuario_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No tienes permiso para modificar este tipo."
        )

    tipo_actualizado = await type_usecase.update_type(
        id=tipo_id,
        tipo=payload.tipo,
        nombre=payload.nombre,
        observacion=payload.observacion,
        usuario_id=payload.usuario_id
    )
    dto = TipoResponseDTO.model_validate(tipo_actualizado)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="Tipo actualizado con éxito",
        data=dto
    )

@router.delete("/{tipo_id}", response_model=ApiResponse)
async def delete_tipo(
    tipo_id: str,
    current_user: Usuario = Depends(get_current_user),
    type_usecase: TypeUseCase = Depends(get_type_usecase)
):
    tipo_existente = await type_usecase.get_type_by_id(tipo_id)
    if current_user.rol != UserRole.ADMINISTRADOR and current_user.id != tipo_existente.usuario_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No tienes permiso para eliminar este tipo."
        )

    await type_usecase.delete_type(tipo_id)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="Tipo eliminado con éxito",
        data={"id": tipo_id}
    )
