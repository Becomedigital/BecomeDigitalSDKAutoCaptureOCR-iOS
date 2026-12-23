# BecomeDigital AutoCapture OCR para iOS

Integra la verificación de identidad en tu aplicación: onboarding, autenticación, captura automática de documentos con reconocimiento OCR y alternativa manual, y validación facial.

## Antes de comenzar

- Usa iOS 16.0 o posterior y Xcode compatible con Swift 6.4.
- Obtén un JWT vigente desde el backend de tu integración y solicita el identificador del contrato y la licencia para tu app.
- Sigue la [guía de instalación](INSTALACION.md) para agregar BecomeDigital mediante Swift Package Manager, con una versión exacta, y configurar los permisos de tu app.
- Revisa el [demo de integración para iOS](Demo/iOSBlinkIDIntegration/README.md) para ver un ejemplo completo con SwiftUI y UIKit.
- Realiza las pruebas de cámara, documento y validación facial en un dispositivo físico.

Esta entrega corresponde a producción. La configuración de compilación de tu app no cambia ese ambiente. Si necesitas otra entrega, solicítala a BecomeDigital con una licencia válida para el identificador de esa aplicación.

## Instalación con versión exacta

En Xcode, selecciona **File > Add Package Dependencies**, agrega `https://github.com/Becomedigital/BecomeDigitalSDKAutoCaptureOCR-iOS.git`, elige **Exact Version** e ingresa el número exacto de la [última versión estable](https://github.com/Becomedigital/BecomeDigitalSDKAutoCaptureOCR-iOS/releases/latest) y asocia el producto `BDIdentityVerification` al target de tu app.

SPM descarga BecomeDigital y resuelve automáticamente las dependencias del paquete. Completa la [licencia de la app, los permisos y la primera verificación](INSTALACION.md). Si vienes de la entrega por archivo, sigue la [guía de migración](MIGRACION.md).

## Iniciar una verificación

El delegado debe ser un `UIViewController` que implemente `BDIVDelegate`. Conserva la instancia de la SDK mientras la verificación esté activa.

```swift
import UIKit
import BDIdentityVerification

final class VerificationViewController: UIViewController, BDIVDelegate {
    private var verification: BecomeDigitalSDK?

    func startOnboarding() {
        var config = BDIVConfig(
            jwt: "TU_JWT_DE_CREACION",
            contractId: "TU_CONTRACT_ID",
            documenTypes: [.DNI, .PASSPORT],
            userId: "TU_USER_ID",
            flow: .Onboarding,
            themeMode: .system
        )
        config.verificationResultsJwt = "TU_JWT_DE_CONSULTA"
        verification = BecomeDigitalSDK(bdivConfig: config, delegate: self)
        verification?.startVerification()
    }

    func BDIVResponseSuccess(bdivResult: BDIdentityVerificationResponse) {
        guard bdivResult.responseStatus == .SUCCES else { return }
        if let started = bdivResult.onboarding {
            // El proceso fue creado; esto no confirma su aprobación final.
            _ = started.userId
        }
        if let completed = bdivResult.verification {
            // Consulta el resultado de onboarding.
            _ = completed.urlGetData
        }
        if let authentication = bdivResult.authentication {
            // Evalúa la decisión de autenticación por separado.
            _ = authentication.result
        }
    }

    func BDIVResponseError(error: String) {
        // Regresa a la app y permite un nuevo intento iniciado por el usuario.
    }
}
```

Para onboarding con consulta final, recibe desde tu backend el JWT de creación (`verification:create`) y el de consulta (`verification:get`). Asígnalos a `jwt` y `verificationResultsJwt`, respectivamente. Consulta el [diagnóstico de HTTP 403 y la migración](AUTENTICACION.md).

Los nombres `documenTypes` y `SUCCES` corresponden a la API pública y deben escribirse así.

### Autenticación de un usuario existente

Usa `flow: .Authentication` con un `userId` existente. Cuando no se soliciten documentos, puedes pasar `documenTypes: []`.

Esta entrega recomienda la firma con JWT. La firma con credenciales permanece disponible y deprecada; consulta los [ejemplos y pasos de migración](AUTENTICACION.md).

## Configurar la integración

| Parámetro | Valor predeterminado | Uso |
| --- | --- | --- |
| `jwt` | Requerido en la firma recomendada | Token vigente obtenido por tu integración, sin el prefijo `Bearer `. |
| `verificationResultsJwt` | `nil` | JWT para consultar el resultado de onboarding. Asígnalo antes de iniciar; si se omite, se conserva el uso del token principal. No cambia la firma deprecada. |
| `contractId` | Argumento requerido | Identificador del contrato asignado a tu integración. |
| `clienId`, `clientSecret` | Solo firma deprecada | Se conservan para integraciones existentes. Para nuevas integraciones, utiliza `jwt`. |
| `userId` | Argumento requerido | Identificador del usuario. Debe estar informado en autenticación; onboarding también admite una cadena vacía. |
| `docType` | Argumento de la firma con texto | Acepta `national-id`, `passport` y `driving-license`, separados por comas. Usa `nil` para dejar la elección al contrato. |
| `documenTypes` | Argumento de la firma con lista | Tipos de documento: `.DNI`, `.PASSPORT`, `.DRIVERLICENSE`. Una lista vacía utiliza los tipos disponibles para el contrato. |
| `flow` | `.Onboarding` | Selecciona onboarding o autenticación. |
| `performVerificationCheck` | `true` | Espera el resultado final de onboarding. Con `false`, entrega la confirmación de creación del proceso. |
| `pollingMaxAttempts` | `0` | Máximo de consultas del resultado. Con `0`, la espera no tiene límite de intentos. |
| `pollingTimeout` | 2 segundos | Tiempo máximo de cada consulta del resultado; no es la duración máxima de toda la verificación. |
| `debugLogsEnabled` | `false` | Activa registros de diagnóstico para revisar un problema con soporte. |
| `preventScreenCapture` | `false` | Activa la protección de las pantallas de la SDK contra capturas y grabaciones. |
| `country`, `state` | `nil` | País de dos letras o lista de países separados por comas; estado de EE. UU., cuando corresponda. |
| `nationalIdType`, `documentNumber` | `nil` | Datos opcionales del documento precargados. |
| `nationalIdTypeChoices` | Lista vacía | Opciones de subtipo documental, cuando correspondan al contrato. |
| `themeMode` | `.system` | Modo claro (`light`), oscuro (`dark`) o preferencia del dispositivo (`system`). |

Crea otra instancia de `BDIVConfig` para cambiar sus valores en una verificación posterior.

Si necesitas limitar la espera del resultado final, asigna un `pollingMaxAttempts` mayor que cero y maneja el callback de error. Un valor mayor en `pollingTimeout`, por ejemplo `30`, concede más tiempo a cada consulta individual.

## Apariencia, documentos e idioma

El contrato define los pasos disponibles, la apariencia, el logo y los textos del recorrido. La app elige el modo claro, oscuro o del sistema mediante `themeMode`. `BDIVConfig` no modifica los colores, el logo ni los textos del recorrido.

### Selección de país y documento

Elige una de las dos firmas de `BDIVConfig`. Usa `documenTypes` para una lista de valores de Swift o `docType` para una cadena de texto. Este ejemplo inicia el registro con Colombia y documento nacional de identidad.

```swift
let config = BDIVConfig(
    jwt: "TU_JWT_DE_CREACION",
    contractId: "TU_CONTRACT_ID",
    country: "CO",
    docType: "national-id",
    userId: "TU_USER_ID"
)
```

Cada selector se resuelve por separado. Si el contrato admite todas las opciones del ejemplo y no exige datos adicionales, el recorrido cambia así.

| `country` | `docType` | Selección que verá la persona |
| --- | --- | --- |
| `"CO"` | `"national-id"` | Ninguna de las dos |
| `"CO,US"` | `"national-id"` | País |
| `"CO"` | `"national-id,passport"` | Tipo de documento |
| `"CO,US"` | `"national-id,passport"` | País y tipo de documento |

La SDK descarta duplicados y contrasta las opciones con el contrato. Si ningún documento coincide, ofrece los tipos permitidos por el contrato. Para Estados Unidos, indica también el estado en `state` (por ejemplo, `"CA"`). Si falta el estado o el contrato exige un número de documento o subtipo que no enviaste en `documentNumber` o `nationalIdType`, la pantalla correspondiente permanece visible.

Omitir los selectores conserva los demás pasos exigidos por el contrato, incluida la aceptación de la política cuando corresponda. La SDK solicita las caras requeridas del documento. Un flujo exclusivamente documental termina sin captura facial.

### Personalización desde el Dashboard

| Sección | Qué puedes configurar |
| --- | --- |
| Textos | Títulos, instrucciones y etiquetas de botones por pantalla e idioma. La política de tratamiento de datos admite [formato Markdown](LOCALIZACION.md). |
| Marca (Branding) | Logo e ilustraciones de las guías y de la confirmación de salida. Los logos horizontales conservan sus proporciones. |
| Tema | Colores para modo claro y oscuro, rellenos sólidos o degradados y sombras. Si el relleno es inválido, se usa el color del tema. |
| Componentes | Indicador de pasos y disposición adaptable, horizontal o vertical de los botones. |
| Interfaz (UI) | Escala de textos e imágenes y presentación de las listas y las guías de captura. |

El indicador predeterminado usa segmentos. También puedes elegir números, puntos o una barra de progreso, ubicarlo en el pie o encima o debajo del encabezado, cambiar su alineación y elegir ancho compacto o completo. El total se ajusta a las etapas visibles. Los puntos y la barra excluyen la bienvenida y el resultado.

Las guías de documento y selfie permiten silenciar las instrucciones de voz. Si el contrato habilita la validación de holograma y solicita repetirla, toma una foto nueva. Al alcanzar el límite de intentos, la revisión puede continuar sin otra validación de holograma. La app no necesita enviar un contador de reintentos.

### Carga y localización

La pantalla de carga permanece visible hasta que el primer paso está listo. Su color inicial toma el color de énfasis de la app (`AccentColor` o el tinte heredado).

La alternativa de captura manual se habilita, de forma predeterminada, después de 30 segundos sin completar la autocaptura. Este tiempo es independiente de la consulta del resultado final.

Los textos asignados al contrato se aplican sin agregar archivos de traducción a la app. Para personalizar instrucciones de captura, prueba de vida o mensajes locales de carga y conexión, consulta la [guía de localización](LOCALIZACION.md). Solo necesitas agregar las claves que quieras modificar.

## Recibir resultados y manejar la cancelación

Desde `5.3.5`, la bienvenida adapta el logo, los textos y las etapas al contrato. El aviso de privacidad se puede consultar sin abandonar el paso actual. Su lectura es independiente de la aceptación de la política de tratamiento de datos. Consulta las [opciones de localización](LOCALIZACION.md#bienvenida-y-revisión).

El orden de las acciones en las pantallas sigue la configuración de la aplicación. Los diálogos de confirmación conservan su propio orden.

Desde `5.3.5`, al completar el último paso requerido del registro, la SDK envía la información automáticamente. Ya no solicita pulsar «Enviar información» ni «Siguiente». Cuando recibas la respuesta, muestra en tu aplicación el estado correspondiente.

Si activaste `performVerificationCheck`, la SDK espera el resultado según los límites configurados. Si lo desactivaste, la respuesta de creación indica que se recibió la solicitud. El registro aún puede estar en proceso. Ante una falla recuperable, la persona conserva la opción de reintentar.

`BDIVResponseSuccess(bdivResult:)` entrega `BDIdentityVerificationResponse`, con `responseStatus`, `message` y los resultados opcionales del flujo:

| Resultado | Campos públicos | Cómo utilizarlo |
| --- | --- | --- |
| `onboarding` | `code`, `message`, `urlResource`, `userId` | Confirma la creación cuando `performVerificationCheck=false`. No equivale a una aprobación final. |
| `verification` | `urlGetData` | Resultado final de onboarding cuando se espera su finalización. |
| `authentication` | `company`, `confidence`, `executionId`, `liveness`, `result`, `userId` | Resultado de autenticación. Evalúa también `result` antes de continuar en la app. |

Consulta únicamente el resultado que corresponda al flujo; los demás objetos pueden ser `nil`. El estado `SUCCES` indica que la operación de la SDK terminó correctamente; no sustituye la evaluación del resultado de autenticación. No consideres aprobados los estados `PENDING` o `NOFOUND`.

La respuesta dispone de `toJson()` si necesitas representarla como texto. Los errores y la cancelación se entregan mediante `BDIVResponseError(error:)`. Los mensajes son descriptivos: no los uses como códigos fijos para aprobar verificaciones ni para decidir reintentos automáticos. Consulta el [manejo de errores](ERRORES.md).

## Guías de integración

- [Demo de integración para iOS](Demo/iOSBlinkIDIntegration/README.md)
- [Instalación con Swift Package Manager, licencia y permisos](INSTALACION.md)
- [Migración desde la integración por archivo](MIGRACION.md)
- [Dependencias compartidas y compatibilidad de versiones](DEPENDENCIAS.md)
- [Inicialización con JWT y firma deprecada](AUTENTICACION.md)
- [Localización y claves admitidas](LOCALIZACION.md)
- [Resultados y errores](ERRORES.md)
- [Diagnóstico y soporte](LOGGING.md)
- [Protección contra capturas de pantalla](SCREEN_CAPTURE_CONFIGURATION.md)
- [Eventos en segundo plano](CARGAS_SEGUNDO_PLANO.md)
- [Cambios de BecomeDigital](CHANGELOG.md)

Antes de publicar tu app, comprueba los permisos, la captura de los lados solicitados, los reintentos, la validación facial, los idiomas personalizados, la cancelación y el manejo de resultados.

## Condiciones de uso

Para la versión oficial `5.3.2`, consulta el [acuerdo de licencia propietaria oficial](legal/LICENSE-5.3.2.txt). La integración no tiene un cargo separado por licencia; el acceso y consumo de los servicios se rigen por el contrato correspondiente.
