# Resultados y errores en iOS

## Manejar los callbacks

| Callback | Acción de la app |
| --- | --- |
| `BDIVResponseSuccess(bdivResult:)` con `.SUCCES` | Consulta el resultado opcional correspondiente al flujo. En autenticación, evalúa también `authentication.result`. |
| `BDIVResponseError(error:)` | Si `error.code` es `BDIV_CANCELLED`, vuelve a la app. Para los demás códigos, decide la acción según la causa. |
| Estado `PENDING` o `NOFOUND` | No consideres aprobada la verificación. |

La API usa la grafía `SUCCES`. Los resultados `onboarding`, `verification` y `authentication` son opcionales. Con `performVerificationCheck = false`, el resultado de `onboarding` confirma la creación de la solicitud. La decisión final puede seguir pendiente. En un flujo de solo documentos, el resultado facial puede estar ausente.

## Manejar un error

Implementa `BDIVResponseError(error: BDIdentityVerificationResponse)` para recibir el mensaje y los códigos. Si tu delegado solo implementa `BDIVResponseError(error: String)`, seguirá recibiendo el mensaje. La SDK permite repetir capturas recuperables dentro del flujo y llama al delegado al finalizar.

| Campo de la respuesta | Uso |
| --- | --- |
| `error.code` | Código estable de la SDK para decidir cómo actuar. |
| `error.supportCode` | Referencia que puedes mostrar al usuario para solicitar soporte cuando falla el envío o la consulta. Puede coincidir con `error.code`. |
| `error.serviceCode` | Código del servicio en formato de texto, si está disponible. Resérvalo para diagnóstico. |
| `error.httpStatus` | Estado HTTP cuando se recibió una respuesta. |
| `errorCode` | Devuelve `error.serviceCode` si existe y, en su ausencia, `error.code`. |
| `message` | Mensaje que puede variar según el idioma. Decide cómo actuar según los códigos y el estado de la verificación. |

El objeto `error` es opcional. Si falta, presenta un mensaje general. Para mostrar una referencia, usa `error.supportCode` o, si falta, `error.code`. Evita mostrar `errorCode`, `error.serviceCode` y el contenido de la respuesta del servicio.

Por ejemplo, un HTTP `401` con código de servicio `401` puede producir `error.code = "BDIV_SESSION"`, `error.serviceCode = "401"` y `error.httpStatus = 401`. Un HTTP `403` puede llegar sin `serviceCode`. Revisa el permiso de la operación y la vigencia del token según la categoría recibida. Consulta los [estados y errores de la API](https://becomedigital.gitbook.io/kyc_api_es/endpoints).

### Ejemplo en Swift

En este ejemplo, `cerrarFlujo()` y `mostrarError(_:)` son funciones de tu app. El mensaje se construye una sola vez para evitar duplicar la referencia.

```swift
func BDIVResponseError(error response: BDIdentityVerificationResponse) {
    guard let error = response.error else {
        mostrarError("No pudimos completar la verificación.")
        return
    }

    let mensaje: String
    switch error.code {
    case "BDIV_CANCELLED":
        cerrarFlujo()
        return
    case "BDIV_CAMERA_PERMISSION":
        mensaje = "Permite el acceso a la cámara en Ajustes."
    case "BDIV_SESSION", "BDIV_PERMISSION":
        mensaje = "No pudimos validar el acceso. Comunícate con soporte."
    case "BDIV_LICENSE_MISSING", "BDIV_LICENSE_INVALID":
        mensaje = "La captura no está disponible. Comunícate con soporte."
    case "BDIV_OFFLINE", "BDIV_CONNECTION", "BDIV_TIMEOUT":
        mensaje = "Revisa tu conexión. Si ya enviaste la solicitud, consulta su estado."
    default:
        mensaje = "No pudimos completar la verificación."
    }

    let referencia = error.supportCode ?? error.code
    mostrarError("\(mensaje) Referencia de soporte: \(referencia)")
}
```

## Reintentar con el mismo identificador

Si la persona cancela antes de crear la verificación, puedes ofrecerle iniciar de nuevo con el mismo `userId` y un JWT vigente.

Si la conexión se interrumpe o se agota el tiempo de espera después del envío, consulta primero el estado del mismo `userId` con un JWT autorizado para `verification:get`. Si la solicitud ya existe, repetir la creación con el mismo identificador puede devolver la verificación anterior. Si sigue pendiente, vuelve a consultar su estado. Consulta la [guía de creación de verificaciones](https://becomedigital.gitbook.io/kyc_api_es/endpoints/verification-add).

## Resolver problemas de integración

| Situación | Qué revisar |
| --- | --- |
| No inicia la verificación | Revisa el JWT, el contrato y los parámetros requeridos. Si usas la firma anterior, revisa sus credenciales. Para autenticación se requiere un usuario existente. |
| Creación correcta y HTTP 403 al consultar | Usa `jwt` con `verification:create` para crear y `verificationResultsJwt` con `verification:get` para consultar. Comprueba la vigencia, el ambiente y el contrato. Consulta la [guía de autenticación](AUTENTICACION.md#si-se-crea-la-verificación-pero-la-consulta-devuelve-http-403). |
| Cámara no disponible | Dispositivo físico, permiso de cámara y `NSCameraUsageDescription`. |
| Licencia no válida | Archivo `com.become.blinkid.key.txt` y coincidencia con el identificador exacto de la app. |
| Falta un módulo, clase o recurso | Archivos y dependencias de la [guía de instalación](INSTALACION.md). Evita mezclar versiones de distribuciones. |
| Conexión interrumpida | Restablece la conexión. Si el envío pudo completarse, consulta el estado antes de ofrecer otro intento. |
| Espera del resultado final | Revisa `pollingTimeout` y `pollingMaxAttempts` según los tiempos que necesita tu integración. |
| Captura incompleta | Permite que el usuario repita la captura y complete los lados solicitados. |
| JWT rechazado o vencido | Solicita un token vigente desde tu integración y permite iniciar un nuevo intento. Consulta la [guía de autenticación](AUTENTICACION.md). |
| Sesión vencida o no válida | Finaliza el intento actual y permite iniciar una nueva verificación. |

## Solicitar soporte

Comparte la referencia de soporte, el código de la SDK y, si están disponibles, el código del servicio y el estado HTTP. Incluye la versión de la SDK, el modelo del dispositivo, la versión de iOS, el paso visible y cómo reproducir el problema. Si necesitas más información, activa temporalmente el [diagnóstico](LOGGING.md). Excluye credenciales, licencias, imágenes de documentos, fotos del rostro y datos personales.
