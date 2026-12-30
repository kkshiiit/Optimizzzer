<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/media/banner-oscuro.png">
  <img src="docs/media/banner.png" alt="Optimizzzer, una app de Shitakoi 下恋: Windows más liviano y rápido, y cada cambio se deshace con un clic" width="100%">
</picture>

<br>

[![Última versión](https://img.shields.io/github/v/release/kkshiiit/Optimizzzer?label=versi%C3%B3n&style=flat-square&color=d7263d)](https://github.com/kkshiiit/Optimizzzer/releases/latest)
[![Descargas](https://img.shields.io/github/downloads/kkshiiit/Optimizzzer/total?label=descargas&style=flat-square&color=1b1b1b)](https://github.com/kkshiiit/Optimizzzer/releases)
[![Pruebas](https://img.shields.io/github/actions/workflow/status/kkshiiit/Optimizzzer/build.yml?branch=main&label=pruebas&style=flat-square)](https://github.com/kkshiiit/Optimizzzer/actions/workflows/build.yml)
[![Windows 10 y 11](https://img.shields.io/badge/Windows-10%20%7C%2011-0078D4?style=flat-square&logo=windows&logoColor=white)](#instalar)

<b>Español</b> · <a href="README.en.md">English</a>

**Windows 10 y 11 más livianos y rápidos: menos telemetría, menos anuncios y menos procesos de fondo.**<br>
Antes de tocar nada te dice qué cambia y qué perdés, y cada cambio se deshace con un clic. Un solo `.exe` de unos 500 KB que no se instala.

<a href="https://github.com/kkshiiit/Optimizzzer/releases/latest/download/Optimizzzer.exe"><img src="https://img.shields.io/badge/Descargar-Optimizzzer.exe-d7263d?style=for-the-badge&logo=windows&logoColor=white" alt="Descargar Optimizzzer.exe" height="44"></a>

</div>

---

<p align="center">
  <img src="docs/media/app.gif" alt="Recorrido por la app: Inicio, Niveles, vista previa de un nivel, resultado e Historial" width="88%">
</p>

## Contenido

- [Uso](#uso)
- [Qué hace](#qué-hace)
- [Versión para PowerShell](#versión-para-powershell)
- [Instalar](#instalar)
- [Seguridad y deshacer](#seguridad-y-deshacer)
- [Privacidad](#privacidad)
- [Qué no hace](#qué-no-hace)
- [Línea de comandos](#línea-de-comandos)
- [Para desarrollar](#para-desarrollar)
- [Apoyar](#apoyar)
- [Autor](#autor)
- [Créditos y licencia](#créditos-y-licencia)

## Uso

1. Descargá [`Optimizzzer.exe`](https://github.com/kkshiiit/Optimizzzer/releases/latest/download/Optimizzzer.exe) y abrilo. No se instala.
2. Esperá el análisis: te muestra cómo está tu Windows hoy.
3. Elegí un nivel en Inicio (Rápido, Equilibrado, Juegos o Máximo) o andá a **Personalizar** para elegir ajuste por ajuste.
4. Revisá la vista previa y tocá **Aplicar**. Si algo no te gusta, lo deshacés desde **Historial**.

## Qué hace

<table>
  <tr>
    <td width="50%"><img src="docs/media/niveles.png" alt="Página Niveles"></td>
    <td width="50%"><img src="docs/media/nivel-maximo.png" alt="Vista previa del nivel Máximo antes de aplicar"></td>
  </tr>
  <tr>
    <td><b>Niveles en un clic.</b> Rápido, Equilibrado, Juegos y Máximo. Cada uno incluye el anterior.</td>
    <td><b>Vista previa.</b> Antes de aplicar ves cada cambio, qué ganás, qué perdés y si hace falta reiniciar.</td>
  </tr>
  <tr>
    <td><img src="docs/media/personalizar.png" alt="Personalizar, ajuste por ajuste"></td>
    <td><img src="docs/media/resultado.png" alt="Resultado de aplicar un nivel"></td>
  </tr>
  <tr>
    <td><b>Personalizar.</b> 131 ajustes en 12 categorías, con buscador y la clave, servicio o tarea exacta de cada uno.</td>
    <td><b>Resultado.</b> Qué se aplicó, qué falló y por qué, con mediciones de antes y después tomadas en tu equipo.</td>
  </tr>
  <tr>
    <td><img src="docs/media/programas.png" alt="Programas y apps"></td>
    <td><img src="docs/media/mediciones.png" alt="Mediciones"></td>
  </tr>
  <tr>
    <td><b>Programas y apps.</b> Programas, juegos y apps de la Store. Desinstalás varios a la vez y la app busca sus restos.</td>
    <td><b>Mediciones.</b> Arranque, apagado, CPU, memoria, procesos y disco, con gráfico por métrica y CSV.</td>
  </tr>
</table>

Los niveles:

1. **Rápido:** lo básico y seguro, en menos de un minuto: telemetría, anuncios y apps promocionadas.
2. **Equilibrado:** un escritorio más ágil para el día a día, con menos efectos visuales y sin apps preinstaladas inútiles.
3. **Juegos:** Game Mode, sin grabación continua, ratón sin aceleración y menos latencia en juegos en ventana.
4. **Máximo:** todo lo que tiene evidencia, aunque quite funciones como el indexador o la hibernación. Pide doble confirmación.

No se prometen cifras de FPS: la ganancia depende del juego y del equipo, y por eso se mide.

<details>
<summary><b>Todas las herramientas</b></summary>

- **Limpieza:** calcula el espacio antes de borrar, incluida la caché de Edge, Chrome y Firefox. "Qué ocupa más" muestra las 20 carpetas más grandes, solo para mirar.
- **Programas y apps:** Steam, Epic, Riot, EA, Ubisoft, Battle.net, GOG y Xbox. Los restos van a la Papelera y las claves se guardan en un `.reg` antes de borrarlas.
- **Reparación:** 17 herramientas (DISM, SFC, disco, red, Firewall, Windows Update, Store, iconos, audio, hora, cola de impresión, WMI y más). Cada una dice cuándo usarla y qué hace.
- **Red y DNS:** dice qué DNS usás por nombre, mide la velocidad real de cada uno y vuelve al anterior.
- **Programas de inicio, Servicios y Tareas:** con guía de qué tocar y qué dejar, y los cambios de cada nivel marcados.
- **Modo juego temporal:** pausa Windows Update un día, usa Alto rendimiento y cierra las apps que marques. Al apagarlo todo vuelve como estaba.
- **Historial:** deshacer cada cambio o una sesión entera.
- **Cambios revertidos:** detecta los ajustes que deshizo una actualización de Windows y los vuelve a aplicar.
- **Buscador Ctrl+K**, tema oscuro y claro, 5 colores de acento, modo ligero automático en equipos modestos y ventana que entra en cualquier pantalla (F11 para pantalla completa).
- **Selecciones `.optz`:** exportás tu configuración y la repetís en otra PC.

</details>

<p align="center">
  <img src="docs/media/inicio-claro.png" alt="Inicio en tema claro" width="49%">
  <img src="docs/media/buscar.png" alt="Buscador Ctrl+K" width="49%">
</p>

## Versión para PowerShell

Para equipos que van tan lentos que abrir el navegador ya cuesta. Tiene las mismas secciones que el exe: Niveles, Personalizar, Mediciones, Limpieza, Programas y apps, Reparación, Inicio, Servicios, Tareas, Red y DNS, Modo juego, Historial, Bajo tu responsabilidad, Datos y rastros e Idioma.

<p align="center">
  <img src="docs/media/consola.gif" alt="La versión PowerShell: menú principal, Niveles, aplicar el nivel Juegos e Historial" width="88%">
</p>

```powershell
irm https://kkshiiit.github.io/Optimizzzer/run | iex
```

Qué hace esa línea:

- `irm` descarga un script corto de GitHub Pages ([`site/run`](site/run/index.html)) e `iex` lo ejecuta.
- Ese script baja `optimizzzer.ps1` de la última release y comprueba su SHA-256. Si no coincide, no ejecuta nada.
- Si PowerShell no es administrador, abre una ventana nueva que sí lo es.
- Corre en memoria. Solo guarda el historial para deshacer y las mediciones en `C:\ProgramData\Optimizzzer\ps-*.json`.

El script sale del mismo catálogo que el exe: [`tools/Optimizzzer.PsGen`](tools/Optimizzzer.PsGen) lee `Optimizzzer.Core` y une los módulos de [`ps/src`](ps/src). Lo cambiado desde PowerShell se deshace desde PowerShell, y lo del exe, desde el exe.

¿Preferís leerlo antes? Descargá `optimizzzer.ps1` de la release y ejecutalo con `powershell -ExecutionPolicy Bypass -File optimizzzer.ps1`.

## Instalar

Optimizzzer no se instala: es un solo archivo. Necesita Windows 10 (1903 o posterior) u 11 y .NET Framework 4.8, que ya viene con Windows.

| Con ventana | Sin descargar nada |
|---|---|
| 1. Descargá [`Optimizzzer.exe`](https://github.com/kkshiiit/Optimizzzer/releases/latest/download/Optimizzzer.exe).<br>2. Abrilo. **Windows SmartScreen va a avisar** porque el exe no está firmado: tocá "Más información" y "Ejecutar de todas formas".<br>3. Elegí un nivel en Inicio o andá a Personalizar. | 1. Clic derecho en Inicio y elegí **Terminal (administrador)**.<br>2. Pegá esta línea y apretá Enter:<br>`irm https://kkshiiit.github.io/Optimizzzer/run \| iex`<br>3. Elegí con números; `0` vuelve atrás. |

Las notas de cada versión traen el SHA-256 de los dos archivos, para que puedas comprobar que son los originales.

## Seguridad y deshacer

- Antes de cada nivel se crea un punto de restauración de Windows.
- Cada cambio guarda su valor anterior. Si un ajuste falla a medias, se revierte solo.
- Las webs y carpetas se abren sin permisos de administrador, las DLL solo se cargan de System32 y la carpeta de datos es solo para administradores.
- Todo queda en `C:\ProgramData\Optimizzzer`: el diario para deshacer, las mediciones (se borran a los 7 días, salvo las exportadas), la copia del DNS y tus ajustes. La única otra huella es la tarea "Medir después de reiniciar", y solo si la programás. En Ajustes > Datos y rastros ves qué hay y lo borrás.
- Es portable: lo podés llevar en un USB.

Si abrís la app con otra cuenta de administrador, los ajustes de usuario (HKCU) se aplican a esa cuenta.

## Privacidad

- No tiene cuenta, publicidad ni analíticas, y no manda nada a ningún servidor.
- Solo usa internet cuando vos lo pedís, por ejemplo para medir la velocidad de los DNS o, en la versión de PowerShell, para bajar el script de la release.
- Todo lo que guarda queda en tu PC, en `C:\ProgramData\Optimizzzer`, y lo podés borrar desde Ajustes > Datos y rastros.

## Qué no hace

No aplica ajustes placebo ni peligrosos, como `Win32PrioritySeparation`, los "liberadores de RAM" o desactivar las mitigaciones de Spectre. La lista y el motivo de cada uno están en [docs/EXCLUDED.md](docs/EXCLUDED.md).

Quitar Copilot, Xbox, Edge o la Store, desactivar Defender y pausar Windows Update durante años no están en los niveles. Viven en una página aparte, **Bajo tu responsabilidad**, que pide aceptar un aviso. Cada acción se puede guardar como script `.ps1` (también en [`scripts/`](scripts)). Leé [docs/RESPONSABILIDAD.md](docs/RESPONSABILIDAD.md) antes de usarla.

## Línea de comandos

```
Optimizzzer.exe -Scan
Optimizzzer.exe -Level Gaming -DryRun
Optimizzzer.exe -Level Quick -Silent
Optimizzzer.exe -Profile Privacy -Silent -Report informe.html
Optimizzzer.exe -Apply privacy.telemetry,ui.fileExtensions -Silent
Optimizzzer.exe -ApplyFile mi-config.optz -Silent
Optimizzzer.exe -Undo all
Optimizzzer.exe -Measure antes-de-jugar
```

`-Help` muestra todas las opciones. `-DryRun` enseña los cambios sin aplicarlos.

## Para desarrollar

### Estructura

```
src/Optimizzzer.Core      Modelo, motor, diario para deshacer y catálogo de ajustes (sin llamadas a Windows)
src/Optimizzzer.Windows   Registro, servicios, tareas, WMI, punto de restauración, limpieza, DNS
src/Optimizzzer.App       Interfaz WPF y línea de comandos
tests/                    Tests xUnit del núcleo
ps/                       Versión PowerShell (ps/src) y el script generado (optimizzzer.ps1)
tools/                    Generador del script, capturas de la consola, icono e imágenes del README
site/                     Página y arranque de una línea (GitHub Pages)
scripts/                  Scripts de "Bajo tu responsabilidad" en español e inglés
docs/                     Notas de versión, exclusiones, aviso de responsabilidad e imágenes
```

Todo cambio que se ve sigue las [leyes de UX de Shitakoi](docs/LEYES-UX.md). La autoprueba (`Optimizzzer.exe -SelfTest`, también en GitHub Actions) revisa cada pantalla en claro y oscuro: que todo lo que se hace clic mida 32 px o más, que nada se salga de la ventana y que los botones de solo ícono tengan nombre para el Narrador. Deja `revision-ux.txt` junto a las capturas y falla si algo no cumple.

### Compilar

- Núcleo y tests, en cualquier sistema: `dotnet test tests/Optimizzzer.Tests`
- Ejecutable: `dotnet build src/Optimizzzer.App -c Release`. Funciona en Windows y en Linux, porque la interfaz se construye en C# sin XAML compilado.
- Script de PowerShell: `OPTIMIZZZER_WRITE_SCRIPTS=1 dotnet test tests/Optimizzzer.Tests` lo regenera desde el catálogo.

Las novedades de cada versión están en [docs/RELEASE_NOTES.md](docs/RELEASE_NOTES.md).

### Cómo se prueba

Cada cambio de código pasa por dos Windows reales en GitHub Actions: Windows 11 Enterprise (10.0.26200) y Windows Server 2025.

<details>
<summary><b>Qué se comprueba en cada ejecución</b></summary>

- 77 tests del núcleo, entre ellos "aplicar todo y deshacer deja el estado idéntico".
- La interfaz: todas las pantallas en tema claro y oscuro, en español e inglés, a 1280×720, 1024×640 y 800×600, y aplicar y deshacer desde el asistente.
- Las herramientas: punto de restauración, limpieza, DNS ida y vuelta, quitar una app de la Store, reparación, inicio, servicios, tareas, informe y desinstalar un programa de prueba con sus restos.
- La línea de comandos: aplica 18 ajustes de registro, servicios, tareas, DirectX y energía, los deshace y compara el estado final con el inicial.
- La versión PowerShell, en Windows PowerShell 5.1 y en PowerShell 7: aplicar Rápido y deshacer, modo juego, DNS, mediciones y listas. También el arranque de una línea, con el hash correcto y con uno falso.

</details>

<details>
<summary><b>Si usás Windows 10</b></summary>

GitHub ya no ofrece máquinas con Windows 10, así que no se prueba automáticamente. Hacé antes una pasada en una máquina virtual:

1. Abrí la app y completá el análisis.
2. Aplicá el nivel Rápido desde Inicio.
3. Fijate en Historial que aparezcan los cambios.
4. Tocá "Deshacer toda la sesión" y analizá de nuevo: el estado tiene que ser el de antes.
5. Probá Limpieza y Red y DNS, incluido "Volver a mi DNS anterior".
6. Cambiá el tema y el idioma, y navegá con el teclado (Tab, Enter, Esc).

</details>

## Apoyar

Optimizzzer es **gratis, sin publicidad y con todo el código a la vista**. Si te sirve, podés invitar un cafecito:

<a href="https://cafecito.app/kkshiiit"><img src="https://img.shields.io/badge/Invitar_un_cafecito-%E2%98%95-ffc93c?style=for-the-badge" alt="Invitar un cafecito" height="40"></a>

También ayuda dejar una ⭐ en el repo y pasarle la app a alguien con la PC lenta. ¿Encontraste un error o tenés una idea? Abrí un [issue](https://github.com/kkshiiit/Optimizzzer/issues).

## Autor

Hecho por **[kkshiiit](https://github.com/kkshiiit)**.

[![TikTok](https://img.shields.io/badge/TikTok-@kkshiiitt-000000?style=for-the-badge&logo=tiktok&logoColor=white)](https://www.tiktok.com/@kkshiiitt)
[![Instagram](https://img.shields.io/badge/Instagram-@kkshiii.t-E4405F?style=for-the-badge&logo=instagram&logoColor=white)](https://www.instagram.com/kkshiii.t)
[![YouTube](https://img.shields.io/badge/YouTube-@kkshiii.t-FF0000?style=for-the-badge&logo=youtube&logoColor=white)](https://www.youtube.com/@kkshiii.t)

Optimizzzer es una app de **Shitakoi 下恋**, apps chiquitas hechas con cuidado.

[![Shitakoi en TikTok](https://img.shields.io/badge/TikTok-@shitakoiapps-d7263d?style=for-the-badge&logo=tiktok&logoColor=white)](https://www.tiktok.com/@shitakoiapps)
[![Shitakoi en Instagram](https://img.shields.io/badge/Instagram-@shitakoiapps-d7263d?style=for-the-badge&logo=instagram&logoColor=white)](https://www.instagram.com/shitakoiapps)
[![Shitakoi en X](https://img.shields.io/badge/X-@shitakoiapps-d7263d?style=for-the-badge&logo=x&logoColor=white)](https://x.com/shitakoiapps)

## Créditos y licencia

Los ajustes se reimplementaron a partir de la documentación de Microsoft y del trabajo de estos proyectos, sin copiar su código:
[hellzerg/optimizer](https://github.com/hellzerg/optimizer),
[ChrisTitusTech/winutil](https://github.com/ChrisTitusTech/winutil),
[itsfatduck/optimizerDuck](https://github.com/itsfatduck/optimizerDuck),
[churupitaromario-ops/system-tweaks-wintoys](https://github.com/churupitaromario-ops/system-tweaks-wintoys) y
[nokaraempire/nokara-system-manager](https://github.com/nokaraempire/nokara-system-manager).

Las reglas de diseño vienen de [antislop](https://github.com/miqdadbadjuber/anti-slop) (MIT). La dirección visual está en [DESIGN.md](DESIGN.md).

Los títulos usan [Shippori Mincho B1](https://github.com/fontdasu/ShipporiMincho), con licencia [SIL OFL 1.1](src/Optimizzzer.App/Resources/titles-OFL.txt).

Licencia MIT: ver [LICENSE](LICENSE). Usalo bajo tu responsabilidad.

---

<p align="center">
  <b>Por Shitakoi 下恋</b><br>
  <sub>侘び寂び: lo simple e imperfecto también es lindo.</sub>
</p>
