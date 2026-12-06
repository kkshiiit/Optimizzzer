<p align="center">
  <img src="docs/media/banner.png" alt="Optimizzzer: optimizador para Windows 10 y 11" width="100%">
</p>

<p align="center">
  <a href="https://github.com/kkshiiit/Optimizzzer/releases/latest"><img src="https://img.shields.io/github/v/release/kkshiiit/Optimizzzer?label=versi%C3%B3n&color=4CC2FF" alt="Última versión"></a>
  <a href="https://github.com/kkshiiit/Optimizzzer/actions/workflows/build.yml"><img src="https://img.shields.io/github/actions/workflow/status/kkshiiit/Optimizzzer/build.yml?branch=main&label=pruebas" alt="Estado de las pruebas"></a>
  <a href="https://github.com/kkshiiit/Optimizzzer/releases"><img src="https://img.shields.io/github/downloads/kkshiiit/Optimizzzer/total?label=descargas&color=6CCB7F" alt="Descargas"></a>
  <img src="https://img.shields.io/badge/Windows-10%20%7C%2011-0078D4?logo=windows&logoColor=white" alt="Windows 10 y 11">
  <a href="LICENSE"><img src="https://img.shields.io/github/license/kkshiiit/Optimizzzer?label=licencia&color=A8A8B0" alt="Licencia MIT"></a>
</p>

<p align="center">
  <b>Español</b> · <a href="README.en.md">English</a>
</p>

Optimizzzer ajusta Windows 10 y 11 para que vaya más ligero: menos telemetría y anuncios, menos procesos en segundo plano y mejor respuesta en juegos. Antes de tocar nada te dice qué va a cambiar y qué pierdes, guarda el valor anterior de cada cambio y lo deshace con un clic.

Es un solo `Optimizzzer.exe` de unos 500 KB que no se instala, o un menú en PowerShell que no descarga nada al disco.

<p align="center">
  <img src="docs/media/app.gif" alt="Recorrido por la app: Inicio, Niveles, vista previa de un nivel, resultado e Historial" width="88%">
</p>

## Contenido

- [Empezar](#empezar)
- [Qué hace](#qué-hace)
- [Versión para PowerShell](#versión-para-powershell)
- [Seguridad y deshacer](#seguridad-y-deshacer)
- [Qué no hace](#qué-no-hace)
- [Línea de comandos](#línea-de-comandos)
- [Cómo se prueba](#cómo-se-prueba)
- [Estructura del repositorio](#estructura-del-repositorio)
- [Compilar](#compilar)
- [Créditos y licencia](#créditos-y-licencia)
- [Autor](#autor)

## Empezar

| Con ventana | Sin descargar nada |
|---|---|
| 1. Descarga [`Optimizzzer.exe`](https://github.com/kkshiiit/Optimizzzer/releases/latest) de la última versión.<br>2. Ábrelo. Windows SmartScreen avisa porque el exe no está firmado: pulsa "Más información" y "Ejecutar de todas formas".<br>3. Elige un nivel en Inicio o ve a Personalizar. | 1. Clic derecho en Inicio y elige **Terminal (administrador)**.<br>2. Pega esta línea y pulsa Enter:<br>`irm https://kkshiiit.github.io/Optimizzzer/run \| iex`<br>3. Elige con números; `0` vuelve atrás. |

Necesita Windows 10 (1903 o posterior) u 11. El exe usa .NET Framework 4.8, que ya viene con Windows. Las notas de cada versión incluyen el SHA-256 de los dos archivos.

## Qué hace

<table>
  <tr>
    <td width="50%"><img src="docs/media/niveles.png" alt="Página Niveles"></td>
    <td width="50%"><img src="docs/media/nivel-maximo.png" alt="Vista previa del nivel Máximo antes de aplicar"></td>
  </tr>
  <tr>
    <td><b>Niveles en un clic.</b> Rápido, Equilibrado, Juegos y Máximo. Cada uno incluye el anterior.</td>
    <td><b>Vista previa.</b> Antes de aplicar ves cada cambio, qué ganas, qué pierdes y si hace falta reiniciar.</td>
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
    <td><b>Programas y apps.</b> Programas, juegos y apps de la Store. Desinstala varios a la vez y luego busca sus restos.</td>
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
- **Red y DNS:** dice qué DNS usas por nombre, mide la velocidad real de cada uno y vuelve al anterior.
- **Programas de inicio, Servicios y Tareas:** con guía de qué tocar y qué dejar, y los cambios de cada nivel marcados.
- **Modo juego temporal:** pausa Windows Update un día, usa Alto rendimiento y cierra las apps que marques. Al apagarlo todo vuelve como estaba.
- **Historial:** deshacer cada cambio o una sesión entera.
- **Cambios revertidos:** detecta los ajustes que deshizo una actualización de Windows y los vuelve a aplicar.
- **Buscador Ctrl+K**, tema oscuro y claro, 5 colores de acento, modo ligero automático en equipos modestos y ventana que entra en cualquier pantalla (F11 para pantalla completa).
- **Selecciones `.optz`:** exporta tu configuración y repítela en otro PC.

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

¿Prefieres leerlo antes? Descarga `optimizzzer.ps1` de la release y ejecútalo con `powershell -ExecutionPolicy Bypass -File optimizzzer.ps1`.

## Seguridad y deshacer

- Antes de cada nivel se crea un punto de restauración de Windows.
- Cada cambio guarda su valor anterior. Si un ajuste falla a medias, se revierte solo.
- Las webs y carpetas se abren sin permisos de administrador, las DLL solo se cargan de System32 y la carpeta de datos es solo para administradores.
- Todo queda en `C:\ProgramData\Optimizzzer`: el diario para deshacer, las mediciones (se borran a los 7 días, salvo las exportadas), la copia del DNS y tus ajustes. La única otra huella es la tarea "Medir después de reiniciar", y solo si la programas. En Ajustes > Datos y rastros ves qué hay y lo borras.
- Es portable: lo puedes llevar en un USB.

Si ejecutas la app con otra cuenta de administrador, los ajustes de usuario (HKCU) se aplican a esa cuenta.

## Qué no hace

No aplica ajustes placebo ni peligrosos, como `Win32PrioritySeparation`, los "liberadores de RAM" o desactivar las mitigaciones de Spectre. La lista y el motivo de cada uno están en [docs/EXCLUDED.md](docs/EXCLUDED.md).

Quitar Copilot, Xbox, Edge o la Store, desactivar Defender y pausar Windows Update durante años no están en los niveles. Viven en una página aparte, **Bajo tu responsabilidad**, que pide aceptar un aviso. Cada acción se puede guardar como script `.ps1` (también en [`scripts/`](scripts)). Lee [docs/RESPONSABILIDAD.md](docs/RESPONSABILIDAD.md) antes de usarla.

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

## Cómo se prueba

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
<summary><b>Si usas Windows 10</b></summary>

GitHub ya no ofrece máquinas con Windows 10, así que no se prueba automáticamente. Haz antes una pasada en una máquina virtual:

1. Abre la app y completa el análisis.
2. Aplica el nivel Rápido desde Inicio.
3. Comprueba en Historial que aparecen los cambios.
4. Pulsa "Deshacer toda la sesión" y analiza de nuevo: el estado debe ser el de antes.
5. Prueba Limpieza y Red y DNS, incluido "Volver a mi DNS anterior".
6. Cambia el tema y el idioma, y navega con el teclado (Tab, Enter, Esc).

</details>

## Estructura del repositorio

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

## Compilar

- Núcleo y tests, en cualquier sistema: `dotnet test tests/Optimizzzer.Tests`
- Ejecutable: `dotnet build src/Optimizzzer.App -c Release`. Funciona en Windows y en Linux, porque la interfaz se construye en C# sin XAML compilado.
- Script de PowerShell: `OPTIMIZZZER_WRITE_SCRIPTS=1 dotnet test tests/Optimizzzer.Tests` lo regenera desde el catálogo.

Las novedades de cada versión están en [docs/RELEASE_NOTES.md](docs/RELEASE_NOTES.md).

## Créditos y licencia

Los ajustes se reimplementaron a partir de la documentación de Microsoft y del trabajo de estos proyectos, sin copiar su código:
[hellzerg/optimizer](https://github.com/hellzerg/optimizer),
[ChrisTitusTech/winutil](https://github.com/ChrisTitusTech/winutil),
[itsfatduck/optimizerDuck](https://github.com/itsfatduck/optimizerDuck),
[churupitaromario-ops/system-tweaks-wintoys](https://github.com/churupitaromario-ops/system-tweaks-wintoys) y
[nokaraempire/nokara-system-manager](https://github.com/nokaraempire/nokara-system-manager).

Las reglas de diseño vienen de [antislop](https://github.com/miqdadbadjuber/anti-slop) (MIT). La dirección visual está en [DESIGN.md](DESIGN.md).

Licencia MIT: ver [LICENSE](LICENSE). Úsalo bajo tu responsabilidad.

## Autor

Hecho por **kkshiiit**.

<p>
  <a href="https://github.com/kkshiiit"><img src="https://img.shields.io/badge/GitHub-kkshiiit-181717?logo=github&logoColor=white" alt="GitHub: kkshiiit"></a>
  <a href="https://www.instagram.com/kkshiii.t"><img src="https://img.shields.io/badge/Instagram-kkshiii.t-E4405F?logo=instagram&logoColor=white" alt="Instagram: kkshiii.t"></a>
  <a href="https://www.tiktok.com/@kkshiiitt"><img src="https://img.shields.io/badge/TikTok-kkshiiitt-000000?logo=tiktok&logoColor=white" alt="TikTok: kkshiiitt"></a>
  <a href="https://youtube.com/@kkshiii.t"><img src="https://img.shields.io/badge/YouTube-kkshiii.t-FF0000?logo=youtube&logoColor=white" alt="YouTube: kkshiii.t"></a>
</p>

¿Encontraste un fallo o tienes una idea? Abre un [issue](https://github.com/kkshiiit/Optimizzzer/issues).
