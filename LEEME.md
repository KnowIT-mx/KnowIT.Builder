# KnowIT.Builder

KnowIT.Builder crea, construye, prueba y documenta módulos de PowerShell con una estructura común. Escribes una función por archivo. KnowIT.Builder convierte el código fuente en un solo archivo `.psm1`, genera el manifiesto y el archivo de ayuda, y deja el módulo listo para publicar.

Funciona igual si escribes el código tú mismo o con un agente de código (Claude Code, GitHub Copilot, Codex, Cursor...): cada proyecto nuevo incluye lineamientos para agentes que describen sus convenciones.

> 🚧 KnowIT.Builder es una versión preliminar (`0.10.x`). Los comandos y las convenciones todavía pueden cambiar.

## 📦 Requisitos

- PowerShell 7.4 o posterior para desarrollar y construir. Los módulos que construyes pueden estar dirigidos a Windows PowerShell 5.1 (ver [Versiones de PowerShell](#-versiones-de-powershell)).
- [Pester](https://pester.dev) 5 o posterior, para correr pruebas.
- [Microsoft.PowerShell.PlatyPS](https://www.powershellgallery.com/packages/Microsoft.PowerShell.PlatyPS) 1.0.3 o posterior, para los archivos de ayuda.
- Git (opcional): los proyectos nuevos inician como repositorio de Git.

## 🚀 Instalación

```powershell
Install-PSResource KnowIT.Builder -Prerelease
Install-PSResource Pester, Microsoft.PowerShell.PlatyPS
```

Con PowerShellGet 2, usa `Install-Module KnowIT.Builder -AllowPrerelease`.

## ⚡ Inicio rápido

```powershell
New-KnowITModule -Name KnowIT.Inventory -Path C:\repos
cd C:\repos\KnowIT.Inventory

nfunc Get-KnowITServer       # crea src/public/Get-KnowITServer.ps1
# ... escribe la función ...

./run.ps1                    # carga el módulo desde src/ para probarlo
Get-KnowITServer

./dev-build.ps1              # construye out/KnowIT.Inventory
docs                         # crea la ayuda en markdown en docs/KnowIT.Inventory
test                         # corre las pruebas de Pester
```

## 🗂️ El proyecto

`New-KnowITModule` crea esta estructura:

```text
KnowIT.Inventory/
├── module.psd1               # Datos del proyecto: nombre, versión, carpetas fuente, valores del manifiesto
├── run.ps1                   # Importa el módulo desde src/ en la sesión actual
├── dev-build.ps1             # Construcción de desarrollo en out/KnowIT.Inventory
├── AGENTS.md, CLAUDE.md      # Lineamientos para agentes de código
├── .gitignore, .gitattributes
└── src/
    ├── KnowIT.Inventory.psm1 # Raíz del módulo: código de inicialización
    ├── public/               # Funciones exportadas, una por archivo
    │   └── _function.template
    └── private/              # Funciones auxiliares internas
        └── KnowIT.ModuleHelpers.ps1
```

Tú agregas `tests/` para las pruebas de Pester y, después de la primera construcción, `docs/` guarda la ayuda. El resultado de la construcción va a `out/`, que Git ignora.

`module.psd1` no es el manifiesto del módulo: contiene los datos que necesita KnowIT.Builder, y la construcción genera el manifiesto a partir de ellos.

```powershell
@{
    ModuleName    = 'KnowIT.Inventory'
    ModuleId      = '<GUID creado por New-KnowITModule>'
    Description   = 'Comandos de inventario de servidores'
    Author        = 'KnowIT'
    Version       = '1.0.x-beta'

    PSSourceFiles = 'public', 'private'    # la carpeta llamada public se exporta
    ExtraContent  = '*.ps1xml'             # archivos que se copian tal cual al resultado
    ExternalModules = 'Az.Accounts'        # RequiredModules del manifiesto

    Manifest = @{                          # cualquier parámetro de New-ModuleManifest
        PowerShellVersion = 7.4
        Tags              = 'Inventory'
    }
}
```

La `x` de la versión se reemplaza en cada construcción: por el número de build (`build -BuildNumber 42` da `1.0.42-beta`) o, si no hay, por la hora Unix en minutos. La lista completa de claves está en los lineamientos que trae cada proyecto (`AGENTS.md`).

## 🛠️ Comandos

| Comando | Alias | Qué hace |
| --- | --- | --- |
| [New-KnowITModule](docs/KnowIT.Builder/New-KnowITModule.md) | | Crea un proyecto de módulo e inicializa su repositorio de Git |
| [New-KnowITModuleFunction](docs/KnowIT.Builder/New-KnowITModuleFunction.md) | `nfunc` | Crea una función pública a partir de la plantilla del proyecto |
| [Build-KnowITModule](docs/KnowIT.Builder/Build-KnowITModule.md) | `build` | Construye el módulo: `.psm1`, manifiesto y archivo de ayuda |
| [Test-KnowITModule](docs/KnowIT.Builder/Test-KnowITModule.md) | `test` | Corre las pruebas de Pester, en la sesión o en un job (también en Windows PowerShell 5.1) |
| [Update-KnowITModuleDocs](docs/KnowIT.Builder/Update-KnowITModuleDocs.md) | `docs` | Crea o actualiza la ayuda en markdown a partir del módulo construido |
| [Get-KnowITModuleInfo](docs/KnowIT.Builder/Get-KnowITModuleInfo.md) | `moduleinfo` | Devuelve los datos procesados de `module.psd1` |
| [Update-KnowITModuleTemplate](docs/KnowIT.Builder/Update-KnowITModuleTemplate.md) | | Actualiza los archivos del proyecto que vienen de la plantilla de KnowIT.Builder |
| [Write-KnowITBuild](docs/KnowIT.Builder/Write-KnowITBuild.md) | `Out-Build` | Escribe mensajes de avance `[BUILD]`, para scripts de construcción |

`Get-Help <Comando> -Full` muestra la ayuda completa de cada comando (en inglés).

## 🔄 Trabajar en un módulo

### Escribir funciones

Crea cada función pública con `nfunc Verbo-Sustantivo`. El archivo sale de `src/public/_function.template`, que puedes adaptar al proyecto, con el bloque de ayuda, `[CmdletBinding()]` y el patrón de errores listos:

```powershell
function Get-KnowITServer {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$Name
    )

    try {
        Update-CallerPreference $PSCmdlet

        # ...
    }
    catch {
        $PSCmdlet.WriteCallerError($_)
    }
}
```

Con este patrón, la función se comporta como un cmdlet compilado:

- Respeta `$VerbosePreference`, `$WhatIfPreference` y las demás variables de preferencia de quien la llama.
- La primera instrucción que falla termina la función.
- Quien la llama recibe un solo error, de la función: no terminante por omisión, terminante con `-ErrorAction Stop` o `$ErrorActionPreference = 'Stop'`.

Pon las funciones auxiliares internas en `src/private/`. Corre `./run.ps1` después de cada cambio para recargar el módulo desde el código fuente.

### Construir

`build` (o `./dev-build.ps1`) une los archivos fuente en `out/<ModuleName>/<ModuleName>.psm1` y escribe el manifiesto. Las funciones y alias exportados salen del código: en cada archivo de `public/`, la primera función y los alias de su atributo `[Alias()]`. No mantienes listas de exportaciones.

Algunas líneas del código fuente tienen un significado especial para la construcción. El código entre `#region SKIP_BUILD` y `#endregion` se omite. Las líneas que empiezan con `using` se mueven al inicio del archivo construido. Los detalles están en el `AGENTS.md` del proyecto.

### Documentar

1. Escribe ayuda basada en comentarios en la función, con al menos `.SYNOPSIS` y `.DESCRIPTION`.
2. Construye y corre `docs`. Crea `docs/<ModuleName>/<Comando>.md` para cada comando.
3. A partir de ahí, edita el markdown. Después de cambiar parámetros, construye y corre `docs` otra vez: actualiza la sintaxis y conserva tu texto.

La construcción convierte el markdown en `<ModuleName>-Help.xml`, que usa `Get-Help`.

### Probar

Escribe pruebas de Pester en `tests/`, por ejemplo `tests/Public/Get-KnowITServer.Tests.ps1`, y córrelas:

```powershell
test                                                 # en la sesión actual
test -OutputModulePath out/KnowIT.Inventory          # importando antes el módulo construido
test -OutputModulePath out/KnowIT.Inventory -AsJob -JobVersion 5.1   # en Windows PowerShell 5.1
```

Sin `-OutputModulePath`, las pruebas cargan el módulo por su cuenta, por ejemplo importando `src/<ModuleName>.psm1` en `BeforeAll`. Si alguna prueba falla, `test` escribe un error, así que un script de construcción con `$ErrorActionPreference = 'Stop'` se detiene.

### Publicar

Construye con la versión final y publica la carpeta del resultado:

```powershell
build -BuildNumber 42
Publish-PSResource -Path out/KnowIT.Inventory -Repository PSGallery -ApiKey $apiKey
```

## 💻 Versiones de PowerShell

La construcción siempre corre en PowerShell 7.4 o posterior, pero el módulo corre en la versión indicada en `Manifest.PowerShellVersion` (7.4 en los proyectos nuevos). Para que funcione en Windows PowerShell 5.1:

- pon `PowerShellVersion = '5.1'`;
- mantén todo el código compatible con 5.1 (sin `??`, `?:`, `&&`, `ForEach-Object -Parallel`...);
- corre las pruebas en 5.1 con `test -AsJob -JobVersion 5.1`.

Los archivos que vienen de la plantilla ya son compatibles con 5.1.

## 🤖 Trabajar con agentes de código

Cada proyecto incluye lineamientos para agentes, en inglés:

- **`AGENTS.md`** describe las convenciones: estructura, cómo trata la construcción el código fuente, estilo de código, patrón de errores, versiones, documentación y pruebas. Copilot, Codex, Cursor y la mayoría de los agentes lo leen.
- **`CLAUDE.md`** importa `AGENTS.md` y agrega notas para Claude Code: cómo correr comandos de PowerShell, cómo verificar un cambio y la codificación de los archivos.

Para aprovecharlos:

1. Llena la sección **This module** al final de `AGENTS.md`: para qué sirve el módulo, sus dependencias, los servicios que usa y cómo se publica. Ahí van las notas que solo aplican a tu módulo.
2. Pide tareas completas con tus propias palabras. Los lineamientos ya le dicen al agente cómo hacerlas. Por ejemplo:
   - *«Agrega un comando `Get-KnowITServer` que lea los servidores de la API de inventario, con pruebas.»*
   - *«Construye, actualiza la ayuda y corre las pruebas en PowerShell 7 y 5.1.»*
3. Revisa el resultado como revisarías el código de un colega. El agente construye el módulo y corre las pruebas, pero tú decides qué entra al repositorio.

El agente usa los mismos comandos que tú, así que puedes combinar trabajo manual y trabajo con el agente en el mismo proyecto.

## 🔁 Actualizar un proyecto

`New-KnowITModule` copia la plantilla una sola vez, y las versiones posteriores de KnowIT.Builder no modifican por sí solas los proyectos existentes. Después de actualizar KnowIT.Builder, corre esto desde el proyecto, con todos los cambios ya confirmados (el comando exige el árbol de trabajo de Git limpio):

```powershell
Update-KnowITModuleTemplate -WhatIf   # ver qué archivos cambiarían
Update-KnowITModuleTemplate           # actualizarlos, y revisar con git diff
```

Crea los archivos que falten, sobrescribe los que vienen de KnowIT.Builder (`src/private/KnowIT.ModuleHelpers.ps1`, `CLAUDE.md`), actualiza `AGENTS.md` conservando su sección `## This module` y agrega a `.gitignore` las líneas que le falten. Cuando un archivo que pudiste adaptar (`run.ps1`, `dev-build.ps1`, `.gitattributes`, `_function.template`) es distinto, lo conserva y guarda la versión de la plantilla como `<archivo>.updated`, para que la integres a mano; con `-Force` lo sobrescribe. `module.psd1` y el `.psm1` del módulo nunca se modifican. Fuera de un repositorio de Git solo agrega archivos nuevos (los que falten y las versiones `.updated`) e ignora `-Force`.

Algunos cambios también requieren actualizar las funciones existentes. Por ejemplo, el patrón de errores pasó de `$PSCmdlet.WriteError($_)` a `$PSCmdlet.WriteCallerError($_)` en los bloques `catch`, lo que requiere el nuevo `KnowIT.ModuleHelpers.ps1`.

## 🤝 Contribuir

KnowIT.Builder se construye con sus propios comandos. Los lineamientos para trabajar en este repositorio, para personas y agentes, están en [AGENTS.md](AGENTS.md) (en inglés).

## 🙌 Agradecimientos

Este proyecto se inspiró en las ideas y conceptos de [ModuleTools](https://github.com/belibug/ModuleTools). Reconocemos el trabajo original y la base que proporcionó para KnowIT.Builder.

## 📃 Licencia

[MIT](LICENSE) © 2026 KnowIT Soluciones

## 👤 Autor

José Ramón Aguilar

## 🌐 Idiomas

- Español (LEEME.md)
- [English (README.md)](README.md)
