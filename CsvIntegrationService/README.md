# Integración de archivos con IRBIS Control

Servicio para Windows que convierte archivos Excel o CSV en registros JSON y los envía automáticamente a IRBIS Control.

## Instalación

1. Copie `CsvIntegrationService.exe` al equipo de destino y ábralo con doble clic. Windows solicitará permisos de administrador.
2. Seleccione la carpeta contenedora. El instalador creará dentro de ella `Integracion CSV`.
3. Confirme `https://api.irbiscontrol.app/registros` como endpoint.
4. Si el endpoint requiere autenticación, deje marcada **Configurar token ahora** y pegue el token sin escribir `Bearer`. Si no la requiere, desmárquela.
5. Ajuste, si es necesario, el intervalo de revisión, número de reintentos, espera entre reintentos y tiempo máximo de solicitud; después pulse **Instalar**.

Se registra el servicio `CsvIntegrationService` con inicio automático y se crea:

```text
Integracion CSV/
|-- CsvIntegrationService.exe
|-- Configuracion/
|   `-- integracion.json
|-- Entrada/
`-- Salida/
```

Después de instalar, el usuario solo debe copiar archivos en `Entrada`.

## Archivos admitidos

Se admiten `.xlsx`, `.xlsm`, `.csv` y `.tsv`.

- El Excel debe tener una sola hoja útil; se lee la primera hoja.
- Puede contener cualquier cantidad de columnas y filas.
- La fila de encabezados define las propiedades JSON.
- Cada fila se convierte en un objeto y el archivo se envía como un único arreglo JSON.
- Los encabezados se convierten a minúsculas, sin tildes y con guion bajo: `Nombre Embarcación` se convierte en `nombre_embarcacion`.
- `fecha` y `hora` se normalizan como `dd-MM-yyyy` y `HH:mm` cuando es posible.
- Los números se envían como números y las celdas vacías como `null`.

Ejemplo:

```csv
fecha,hora,origen,nombre_embarcacion,babor,estribor,usuario_id
12-12-2022,12:12,Barco,janchundia barco54,12,12,6a9779bdd4a0439d1d3aa5e3
12-12-2022,12:12,Barco,janchundia barco11,12,12,6a9779bdd4a0439d1d3aa5e3
```

Se envía con `POST`, `Content-Type: application/json`, `Accept: application/json` y `Authorization: Bearer <token>`.

## Funcionamiento

Cada minuto el servicio revisa `Entrada`. Por cada resultado crea en `Salida` un JSON con el estado, registros enviados y respuesta del API. Si el envío es exitoso, elimina el archivo de `Entrada` para evitar reenvíos. Si falla, conserva el original en `Entrada` para reintentarlo.

- Un `*.success.json` cuando el API acepta el archivo.
- Un `*.error.json` cuando falla, con categoría, detalle técnico y respuesta del API.

El API puede exigir nombres de columnas específicos. Si falta un campo obligatorio o el formato no es válido, responderá normalmente con HTTP 400 o 422.

## Operación y casos de uso

### Orden y procesamiento de archivos

- El servicio procesa archivos `.csv`, `.tsv`, `.xlsx` y `.xlsm`.
- Cuando `RutaArchivo` está vacía, revisa todos los archivos admitidos de `Entrada` en orden alfabético por nombre, sin distinguir mayúsculas de minúsculas. Por ejemplo, procesa primero `clientes.csv`, después `pedidos.csv` y finalmente `ventas.xlsx`.
- Los archivos se procesan uno a uno. No inicia el envío del siguiente hasta que el anterior termine, falle definitivamente o quede pendiente por estar bloqueado.
- Si se configura `RutaArchivo`, solo se procesa ese archivo. Esta opción sirve para integraciones que siempre trabajan con un único nombre de archivo.
- Un archivo que esté abierto en Excel, Bloc de notas u otro programa no se procesa en ese ciclo. El servicio lo volverá a intentar en la siguiente revisión, sin crear un resultado de error mientras siga bloqueado.

### Envío y reintentos

Para cada archivo, el servicio convierte sus filas en un arreglo JSON y hace una solicitud `POST` al endpoint configurado.

- `MaxRetries` define el número total de intentos, incluido el primero. Con el valor predeterminado `3`, puede hacer hasta tres envíos del mismo archivo.
- `RetryDelaySeconds` define la espera inicial entre intentos. La espera aumenta de forma progresiva: con `5` segundos, las esperas son 5 segundos antes del segundo intento y 10 segundos antes del tercero.
- `RequestTimeoutSeconds` define cuánto espera cada solicitud antes de considerarla agotada.
- Los errores de conexión, DNS, tiempo agotado y los errores HTTP 5xx se reintentan hasta alcanzar `MaxRetries`.
- Los errores HTTP 4xx no se reintentan dentro del mismo ciclo, porque normalmente requieren corregir el token, endpoint o contenido del archivo.

### Resultado de cada caso

| Situación | Qué hace el servicio | Resultado en `Salida` | Archivo en `Entrada` |
| --- | --- | --- | --- |
| API responde 2xx | Guarda el resultado exitoso. | `*.success.json` con los registros enviados y la respuesta. | Se elimina para evitar duplicados. |
| API rechaza datos (400/422) | Termina el intento; debe corregirse el archivo o sus columnas. | `*.error.json` con `ArchivoRechazado` y la respuesta del API. | Se conserva y se volverá a intentar en la siguiente revisión. |
| Token rechazado (401/403) | Termina el intento; debe actualizarse el token. | `*.error.json` con `TokenInvalido`. | Se conserva. |
| Endpoint inexistente (404/405) | Termina el intento; debe corregirse `ApiUrl`. | `*.error.json` con `EndpointIncorrecto`. | Se conserva. |
| DNS, red o endpoint no disponible | Reintenta según la configuración. | Al terminar los intentos, `*.error.json` con `EndpointNoDisponible`. | Se conserva. |
| Error temporal del API (5xx) | Reintenta según la configuración. | Al terminar los intentos, `*.error.json` con `ErrorServidorApi`. | Se conserva. |

Si un archivo continúa fallando, se crea un nuevo `*.error.json` en cada ciclo de revisión. Esto permite ver el historial de respuestas del API; después de corregir el problema, el siguiente envío exitoso generará un `*.success.json` y eliminará el archivo de `Entrada`.

### Uso sin token

El token es opcional. Durante la instalación, desmarque **Configurar token ahora** si el endpoint no usa autenticación. En ese caso, el servicio no envía el encabezado `Authorization`. Para endpoints protegidos, active la casilla y configure un token válido.

## Configuración

El instalador genera `Configuracion\integracion.json` con las rutas escogidas:

```json
{
  "Integracion": {
    "RutaArchivo": "",
    "RutaEntrada": "C:\\Ruta elegida\\Integracion CSV\\Entrada",
    "RutaSalida": "C:\\Ruta elegida\\Integracion CSV\\Salida",
    "ApiUrl": "https://api.irbiscontrol.app/registros",
    "Token": "TOKEN_ACTUAL",
    "IntervaloMinutos": 1,
    "MaxRetries": 3,
    "RetryDelaySeconds": 5,
    "RequestTimeoutSeconds": 30
  }
}
```

Deje `RutaArchivo` vacía para procesar todos los archivos de `Entrada`. Los cambios guardados con Bloc de notas se recargan automáticamente. Cuando el token venza, reemplace solamente `Token` y guarde el archivo. Si el endpoint no requiere autenticación, deje `Token` vacío. Como el token concede acceso al API, no comparta este archivo.

## Desinstalación

Ejecute nuevamente el EXE como administrador. El programa detectará la instalación y solicitará confirmación. Elimina el servicio, el ejecutable y su configuración, pero conserva `Entrada` y `Salida` para proteger los archivos.

## Diagnóstico

- `TokenInvalido` (HTTP 401/403): token ausente, vencido o inválido.
- `EndpointIncorrecto` (HTTP 404/405) o `EndpointNoDisponible` (DNS/conexión): revise `ApiUrl`.
- `ArchivoRechazado` (HTTP 400/422): faltan campos o existen valores no admitidos; revise `Response` en el JSON de salida.
- Archivo todavía en `Entrada`: revise el último `*.error.json` en `Salida`.
- Archivo grande con tiempo agotado: aumente `RequestTimeoutSeconds`.
- Estado del servicio: abra `services.msc` y busque `CsvIntegrationService`.
