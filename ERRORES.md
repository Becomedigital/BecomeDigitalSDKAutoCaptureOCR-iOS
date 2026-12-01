# Resultados y errores en iOS

## Manejar los callbacks

| Callback | Acción de la app |
| --- | --- |
| `BDIVResponseSuccess(bdivResult:)` con `.SUCCES` | Consulta el resultado opcional correspondiente al flujo. En autenticación, evalúa también `authentication.result`. |
| `BDIVResponseError(error:)` | Si `error.code` es `BDIV_CANCELLED`, vuelve a la app. Para los demás códigos, decide la acción según la causa. |
| Estado `PENDING` o `NOFOUND` | No consideres aprobada la verificación. |

`SUCCES` es el nombre del estado en la API pública. Los resultados `onboarding`, `verification` y `authentication` son opcionales. Con `performVerificationCheck=false`, `onboarding` confirma la creación del proceso, no su aprobación final. Los flujos de solo documentos no requieren un resultado facial.

La firma `BDIVResponseError(error: BDIdentityVerificationResponse)` entrega el mensaje y los códigos. La firma existente `BDIVResponseError(error: String)` sigue recibiendo el mensaje.

### Datos de error

| Campo | Cómo usarlo |
| --- | --- |
| `error.code` | Código estable de la SDK para decidir la acción en la app. |
| `error.serviceCode` | Código enviado por el servicio, si viene en la respuesta. Se entrega como texto. |
| `error.httpStatus` | Estado HTTP de la respuesta, cuando se recibió uno. |
| `errorCode` | Código del servicio si está disponible. En su ausencia, código de la SDK. |
| `message` | Descripción para mostrar o revisar con soporte. Puede variar según el idioma. |

Por ejemplo, `BDIV_CAMERA_PERMISSION` permite pedir acceso a la cámara, `BDIV_LICENSE_INVALID` indica que debes revisar la licencia de la app y `BDIV_OFFLINE`, `BDIV_CONNECTION` y `BDIV_TIMEOUT` permiten ofrecer un reintento según el estado de la conexión.

Un servicio puede responder HTTP `401` con `code: 401`. La SDK entrega `error.code = BDIV_SESSION`, `error.serviceCode = "401"` y `error.httpStatus = 401`. En un HTTP `403` sin código en el cuerpo, `serviceCode` queda ausente y puedes usar la categoría `BDIV_PERMISSION` o `BDIV_SESSION` y la descripción para revisar el token. Maneja cualquier código adicional de servicio según el contexto de la operación y el mensaje. Consulta los [estados y errores de la API](https://becomedigital.gitbook.io/kyc_api_es/endpoints).

Dentro de la SDK, la persona puede repetir una captura recuperable. El callback informa el resultado cuando el flujo finaliza.

### Ejemplo en Swift

```swift
func BDIVResponseError(error response: BDIdentityVerificationResponse) {
    switch response.error?.code {
    case "BDIV_CANCELLED":
        cerrarFlujo()
    case "BDIV_SESSION", "BDIV_PERMISSION":
        revisarTokens(estadoHTTP: response.error?.httpStatus)
    case "BDIV_LICENSE_MISSING", "BDIV_LICENSE_INVALID":
        informarProblemaDeIntegracion(response.message)
    default:
        mostrarError(response.message)
    }
}
```

## Reintentar con el mismo identificador

Si la persona cancela antes de que se cree la verificación, puedes iniciar de nuevo con el mismo `userId` y JWT vigentes. Si el envío pudo haberse completado, consulta primero el estado del mismo `userId` con un JWT autorizado para `verification:get`. Crear otra vez con el mismo identificador puede devolver la verificación existente. Consulta la [creación de verificaciones](https://becomedigital.gitbook.io/kyc_api_es/endpoints/verification-add).

## Resolver problemas de integración

| Situación | Qué revisar |
| --- | --- |
| No inicia la verificación | JWT vigente, identificador del contrato y parámetros requeridos; si usas la firma deprecada, revisa sus credenciales. Autenticación necesita un usuario existente. |
| Creación correcta y HTTP 403 al consultar | Comprueba los permisos por operación: `jwt` para creación y `verificationResultsJwt` para consulta. No basta con cambiar el token principal a `verification:get`. Revisa también vigencia, ambiente y contrato; consulta la [guía de autenticación](AUTENTICACION.md#si-se-crea-la-verificación-pero-la-consulta-devuelve-http-403). |
| Cámara no disponible | Dispositivo físico, permiso de cámara y `NSCameraUsageDescription`. |
| Licencia no válida | Archivo `com.become.blinkid.key.txt` y coincidencia con el identificador exacto de la app. |
| Falta un módulo, clase o recurso | Archivos y dependencias de la [guía de instalación](INSTALACION.md). Evita mezclar versiones de distribuciones. |
| Conexión interrumpida | Restablece la conexión y permite un nuevo intento iniciado por el usuario. |
| Espera del resultado final | Revisa `pollingTimeout` y `pollingMaxAttempts` según los tiempos que necesita tu integración. |
| Captura incompleta | Permite que el usuario repita la captura y complete los lados solicitados. |
| JWT rechazado o vencido | Solicita un token vigente desde tu integración y permite iniciar un nuevo intento; consulta la [guía de autenticación](AUTENTICACION.md). |
| Sesión vencida o no válida | Finaliza el intento actual y permite iniciar una nueva verificación. |

## Solicitar soporte

Incluye el código de error, el código de servicio y el estado HTTP cuando estén disponibles, la versión de la SDK, modelo del dispositivo, versión del sistema, paso visible y descripción de cómo reproducir el problema. Si soporte necesita más información, activa temporalmente el [diagnóstico](LOGGING.md). Excluye credenciales, contenido de licencias, imágenes de documentos y datos personales.
