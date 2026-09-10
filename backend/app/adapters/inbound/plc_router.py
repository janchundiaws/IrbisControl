from typing import Optional, List
from fastapi import APIRouter, Depends, HTTPException, status
from app.adapters.inbound.dtos import (
    ApiResponse,
    PLCCreateDTO,
    PLCUpdateDTO,
    PLCResponseDTO
)
from app.adapters.inbound.dependencies import get_plc_usecase, get_type_usecase, get_current_user
from app.ports.inbound.plc_usecase import PLCUseCase
from app.ports.inbound.type_usecase import TypeUseCase
from app.domain.models import Usuario, UserRole

router = APIRouter(prefix="/plcs", tags=["Gestión de PLCs"])

@router.post("", response_model=ApiResponse, status_code=status.HTTP_201_CREATED)
async def create_plc(
    payload: PLCCreateDTO,
    current_user: Usuario = Depends(get_current_user),
    plc_usecase: PLCUseCase = Depends(get_plc_usecase),
    type_usecase: TypeUseCase = Depends(get_type_usecase)
):
    if not payload.tipo_id:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Debe proporcionar el id del tipo ('tipo_id' o 'id_tipo')."
        )

    tipo = await type_usecase.get_type_by_id(payload.tipo_id)
    if current_user.rol != UserRole.ADMINISTRADOR and tipo.usuario_id != current_user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No tienes permiso para registrar un PLC en un tipo ajeno."
        )

    plc_creado = await plc_usecase.create_plc(
        tipo_id=payload.tipo_id,
        nombre=payload.nombre,
        ubicacion=payload.ubicacion,
        observacion=payload.observacion
    )
    dto = PLCResponseDTO.model_validate(plc_creado)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_201_CREATED,
        mensaje="PLC creado con éxito",
        data=dto
    )

@router.get("", response_model=ApiResponse)
async def list_plcs(
    tipo_id: Optional[str] = None,
    current_user: Usuario = Depends(get_current_user),
    plc_usecase: PLCUseCase = Depends(get_plc_usecase),
    type_usecase: TypeUseCase = Depends(get_type_usecase)
):
    if tipo_id:
        tipo = await type_usecase.get_type_by_id(tipo_id)
        if current_user.rol != UserRole.ADMINISTRADOR and tipo.usuario_id != current_user.id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="No tienes permiso para consultar los PLCs de este tipo."
            )
        plcs = await plc_usecase.get_plcs_by_tipo_id(tipo_id)
    else:
        if current_user.rol == UserRole.ADMINISTRADOR:
            plcs = await plc_usecase.get_all_plcs()
        else:
            user_tipos = await type_usecase.get_types_by_user_id(current_user.id)
            user_tipo_ids = {t.id for t in user_tipos if t.id}
            all_plcs = await plc_usecase.get_all_plcs()
            plcs = [p for p in all_plcs if p.tipo_id in user_tipo_ids]

    dtos = [PLCResponseDTO.model_validate(p) for p in plcs]
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="PLCs recuperados con éxito",
        data=dtos
    )

@router.get("/{plc_id}", response_model=ApiResponse)
async def get_plc_by_id(
    plc_id: str,
    current_user: Usuario = Depends(get_current_user),
    plc_usecase: PLCUseCase = Depends(get_plc_usecase),
    type_usecase: TypeUseCase = Depends(get_type_usecase)
):
    plc = await plc_usecase.get_plc_by_id(plc_id)
    tipo = await type_usecase.get_type_by_id(plc.tipo_id)
    if current_user.rol != UserRole.ADMINISTRADOR and tipo.usuario_id != current_user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No tienes permiso para consultar este PLC."
        )
    dto = PLCResponseDTO.model_validate(plc)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="PLC recuperado con éxito",
        data=dto
    )

@router.get("/tipo/{tipo_id}", response_model=ApiResponse)
async def get_plcs_by_tipo(
    tipo_id: str,
    current_user: Usuario = Depends(get_current_user),
    plc_usecase: PLCUseCase = Depends(get_plc_usecase),
    type_usecase: TypeUseCase = Depends(get_type_usecase)
):
    tipo = await type_usecase.get_type_by_id(tipo_id)
    if current_user.rol != UserRole.ADMINISTRADOR and tipo.usuario_id != current_user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No tienes permiso para consultar los PLCs de este tipo."
        )
    plcs = await plc_usecase.get_plcs_by_tipo_id(tipo_id)
    dtos = [PLCResponseDTO.model_validate(p) for p in plcs]
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="PLCs del tipo recuperados con éxito",
        data=dtos
    )

@router.put("/{plc_id}", response_model=ApiResponse)
async def update_plc(
    plc_id: str,
    payload: PLCUpdateDTO,
    current_user: Usuario = Depends(get_current_user),
    plc_usecase: PLCUseCase = Depends(get_plc_usecase),
    type_usecase: TypeUseCase = Depends(get_type_usecase)
):
    plc_existente = await plc_usecase.get_plc_by_id(plc_id)
    tipo_existente = await type_usecase.get_type_by_id(plc_existente.tipo_id)
    if current_user.rol != UserRole.ADMINISTRADOR and tipo_existente.usuario_id != current_user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No tienes permiso para modificar este PLC."
        )

    if payload.tipo_id and payload.tipo_id != plc_existente.tipo_id:
        nuevo_tipo = await type_usecase.get_type_by_id(payload.tipo_id)
        if current_user.rol != UserRole.ADMINISTRADOR and nuevo_tipo.usuario_id != current_user.id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="No tienes permiso para transferir este PLC a un tipo ajeno."
            )

    plc_actualizado = await plc_usecase.update_plc(
        id=plc_id,
        tipo_id=payload.tipo_id,
        nombre=payload.nombre,
        ubicacion=payload.ubicacion,
        observacion=payload.observacion
    )
    dto = PLCResponseDTO.model_validate(plc_actualizado)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="PLC actualizado con éxito",
        data=dto
    )

@router.delete("/{plc_id}", response_model=ApiResponse)
async def delete_plc(
    plc_id: str,
    current_user: Usuario = Depends(get_current_user),
    plc_usecase: PLCUseCase = Depends(get_plc_usecase),
    type_usecase: TypeUseCase = Depends(get_type_usecase)
):
    plc_existente = await plc_usecase.get_plc_by_id(plc_id)
    tipo_existente = await type_usecase.get_type_by_id(plc_existente.tipo_id)
    if current_user.rol != UserRole.ADMINISTRADOR and tipo_existente.usuario_id != current_user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No tienes permiso para eliminar este PLC."
        )

    await plc_usecase.delete_plc(plc_id)
    return ApiResponse(
        success=True,
        codigo=status.HTTP_200_OK,
        mensaje="PLC eliminado con éxito",
        data={"id": plc_id}
    )
