# Las 10 leyes de UX de la familia Shitakoi 下恋

Esta guía es **ley** para todas las apps de Shitakoi, sus repositorios en GitHub y la página web de la marca. Vale para lo nuevo y para lo que ya está hecho. Si algo no la cumple, es un error y se arregla como cualquier otro error.

Versión: 1 (23 de diciembre de 2026). La copia madre vive en la carpeta del proyecto `shitakoi/guia-ux/LEYES-UX.md`. Cada repo tiene una copia igual en `docs/LEYES-UX.md`. Si se cambia una, se cambian todas.

Para todo lo que la app **exporta o comparte** (PDF, Excel, imágenes, texto para WhatsApp) vale además la guía hermana `LEYES-DOCUMENTOS.md`.

---

## Cómo se usa (el repaso)

1. Antes de tocar pantallas, leé esta guía.
2. Después de **cualquier** cambio visible, sacá capturas de **todas** las pantallas, ventanas, menús y diálogos, en **modo claro y oscuro**, en **celular** (360 x 800 dp o 390 x 844 px) y, si la app o la página se usa en compu, también en **compu** (1280 x 800).
3. Recorré la lista de chequeo de abajo pantalla por pantalla. Cada cosa que no cumple es un hallazgo.
4. Arreglá todos los hallazgos y **volvé al paso 2**.
5. Terminás cuando una vuelta completa no encuentra nada. Recién ahí se abre o se actualiza la PR.

Además de las leyes, en cada vuelta se buscan **bugs**: botones que no hacen nada, textos cortados o encimados, cosas que se salen de la pantalla, colores ilegibles en algún modo, el botón Atrás que no vuelve, datos que se pierden al salir, números mal calculados, pantallas vacías sin explicación.

---

## Las 10 leyes en palabras simples

### 1. Ley de Fitts: lo que se toca, grande y cerca
Cuanto más grande y más cerca está algo, más fácil es tocarlo.
- **Dónde:** botones, íconos, filas de listas, casillas, pestañas, links.
- **Lista de chequeo:**
  - [ ] Todo lo que se toca mide **al menos 48 x 48 dp** en Android (44 x 44 px como mínimo absoluto en web; 48 si se puede). En compu, al menos 32 px de alto.
  - [ ] Entre dos cosas tocables hay **al menos 8 dp** de separación.
  - [ ] La **acción principal** de cada pantalla de celular está en el **tercio de abajo**, donde llega el pulgar (botón flotante, barra de abajo o botón ancho al pie).
  - [ ] Las acciones peligrosas (borrar, salir sin guardar) **no** están pegadas a la principal y piden confirmación o se pueden deshacer.
  - [ ] Si el ícono es chico, el área que se toca es grande (relleno invisible).

### 2. Ley de Hick: pocas opciones a la vez
Cuantas más opciones, más tarda la persona en elegir.
- **Dónde:** menús, barras de navegación, pantallas de inicio, formularios, diálogos.
- **Lista de chequeo:**
  - [ ] La barra de navegación tiene **de 3 a 5** destinos. Lo demás va en «Más».
  - [ ] Un menú tiene **7 opciones como máximo**. Si hay más, se agrupan o se esconden las raras.
  - [ ] Cada pantalla tiene **una sola acción principal** destacada (un color fuerte). Las otras son secundarias.
  - [ ] Las opciones avanzadas están escondidas hasta que se piden («Opciones avanzadas», «Más»).
  - [ ] Un diálogo tiene como mucho **2 o 3 botones**.

### 3. Ley de Miller: de a bloques chicos
La memoria de corto plazo maneja pocas cosas a la vez (unas 7, mejor 3 a 5).
- **Dónde:** listas largas, formularios, números, pasos, ajustes.
- **Lista de chequeo:**
  - [ ] Los formularios largos se parten en **secciones de 3 a 5 campos** con título.
  - [ ] Los números se agrupan: `1.234.567`, `$ 70.000`, teléfonos y CBU en bloques.
  - [ ] Las listas largas tienen **separadores o encabezados** (por fecha, por tipo, por letra).
  - [ ] Un asistente tiene **5 pasos como máximo** y muestra en cuál estás.
  - [ ] No hay que recordar algo de una pantalla para usarlo en otra (se muestra donde hace falta).

### 4. Ley de Jakob: que funcione como las otras apps
La gente pasa casi todo su tiempo en otras apps, y espera que la tuya funcione igual.
- **Dónde:** navegación, íconos, gestos, ubicación de cosas, páginas web, README.
- **Lista de chequeo:**
  - [ ] El **botón o gesto Atrás** de Android funciona en **todas** las pantallas: cierra primero el diálogo o menú abierto, después vuelve a la pantalla anterior, y en la pantalla de inicio sale de la app.
  - [ ] Íconos de siempre: lupa = buscar, tacho = borrar, engranaje = ajustes, lápiz = editar, más (+) = agregar, compartir = el ícono de compartir de Android.
  - [ ] La barra de navegación va **abajo** en el celular. El título de la pantalla va **arriba**.
  - [ ] Deslizar, mantener apretado y tirar para actualizar hacen lo que hacen en todas las apps.
  - [ ] En web: el logo arriba a la izquierda lleva al inicio, el menú va arriba, el pie tiene links y contacto.
  - [ ] Los textos de los botones dicen la acción con un verbo («Guardar», «Agregar gasto»), no «OK».

### 5. Ley de Tesler: la app carga con lo difícil
Toda tarea tiene una parte complicada que no se puede borrar. La pregunta es quién la carga: tiene que ser la app, no la persona.
- **Dónde:** formularios, primeros pasos, ajustes, cálculos, errores.
- **Lista de chequeo:**
  - [ ] Hay **valores por defecto** sensatos (fecha de hoy, moneda pesos, última opción usada).
  - [ ] La app se puede usar **sin configurar nada** al abrirla por primera vez.
  - [ ] Nunca se le pide a la persona algo que la app puede calcular o adivinar (totales, unidades, fechas, formatos).
  - [ ] Los campos aceptan lo que la persona escribe como lo escribe (`70000`, `70.000`, `70 mil` donde se pueda) y la app lo ordena.
  - [ ] Los errores dicen **qué pasó y cómo arreglarlo**, en palabras simples, al lado del campo.

### 6. Ley de Zeigarnik: lo que quedó a medias se recuerda
La gente recuerda mejor lo que dejó sin terminar. Usalo para ayudar, no para molestar.
- **Dónde:** tareas, listas, formularios largos, primeros pasos, metas.
- **Lista de chequeo:**
  - [ ] Lo que se está escribiendo **se guarda solo**. Salir de la pantalla o de la app no borra nada.
  - [ ] Lo pendiente se ve: contadores («3 de 5 listas»), barras de progreso, marca de «borrador».
  - [ ] Al volver a la app, se ve primero lo que quedó a medias.
  - [ ] Las metas o listas muestran **cuánto falta**, no solo cuánto hay.
  - [ ] Sin avisos culposos ni rachas que castigan: se recuerda, no se presiona.

### 7. Ley de Zajonc (mera exposición): lo conocido gusta más
Cuanto más ve la gente algo, más le gusta y más confía. Por eso la familia se repite a propósito.
- **Dónde:** íconos, colores, letras, nombres, sello, textos, README, web.
- **Lista de chequeo:**
  - [ ] Todas las apps usan la **paleta de la familia**: papel `#F7F1E5` / `#151312`, tinta `#1B1B1B` / `#F3ECE0`, sello `#D7263D` / `#E63946` (botones llenos, íconos, sello y textos de 24 px o más) y **rojo para texto chico** `#B81D33` / `#FF616D` (el del sello no llega a 4,5 a 1 sobre el papel).
  - [ ] El **sello hanko** rojo aparece igual en el ícono, la bienvenida o el «Acerca de» de cada app.
  - [ ] La misma cosa se llama **igual en todas las apps**. Las palabras de la familia son: **Ajustes** (no «Configuración» ni «Opciones»), **Borrar** (no «Eliminar»), **Tema** con **Auto / Claro / Oscuro**, **Listo** para cerrar una hoja, **Cancelar**, **Deshacer**, **Guardar**, **Acerca de**. En vez de «Aceptar» u «OK», el verbo de lo que pasa.
  - [ ] Los cambios grandes de diseño se hacen **de a poco**: lo que la gente ya conoce no cambia de lugar sin motivo.
  - [ ] Cada app dice que es «una app de Shitakoi 下恋» en un lugar fijo (Acerca de, README, ficha de la tienda), sin tapar nada.

### 8. Ley de la Uniformidad (conexión uniforme): lo que está unido, va junto
Las cosas que comparten un mismo fondo, borde o línea se ven como un grupo.
- **Dónde:** tarjetas, filas, secciones, pestañas, formularios.
- **Lista de chequeo:**
  - [ ] Los controles que trabajan juntos están **dentro de la misma tarjeta** o el mismo fondo.
  - [ ] Cada fila de una lista es un bloque tocable entero (no solo el texto).
  - [ ] La pestaña elegida está **pegada visualmente** a su contenido.
  - [ ] Todos los botones del mismo tipo se ven iguales (mismo radio, alto, color y letra) en toda la app.
  - [ ] Nada que no tiene relación comparte tarjeta o fondo.

### 9. Ley de Proximidad: cerca es «van juntos»
Lo que está cerca se ve como un grupo. La distancia ya dice qué va con qué.
- **Dónde:** márgenes, etiquetas, botones, listas, formularios.
- **Lista de chequeo:**
  - [ ] Se usa una sola escala de espacios: **4, 8, 12, 16, 24, 32**.
  - [ ] La etiqueta está **más cerca de su campo** (4 a 8) que del campo anterior (16 o más).
  - [ ] El botón está cerca de lo que modifica (el «Borrar» de una fila, en esa fila).
  - [ ] Entre secciones distintas hay más espacio (24 a 32) que adentro de una sección (8 a 12).
  - [ ] Los márgenes de los costados son iguales en todas las pantallas (16 dp en el celular).

### 10. Ley de Prägnanz (simplicidad): lo simple se entiende primero
La gente ve primero la forma más simple posible. Lo recargado cansa y confunde.
- **Dónde:** todo: pantallas, íconos, gráficos, la web, el README.
- **Lista de chequeo:**
  - [ ] Cada pantalla tiene **una jerarquía clara**: un título, una cosa importante, el resto más chico.
  - [ ] Máximo **2 familias de letras** y **4 tamaños** de texto por app.
  - [ ] Íconos de línea simples, todos del mismo grosor y estilo.
  - [ ] Nada decorativo que no ayude (sombras, degradados y bordes de más se sacan).
  - [ ] Las cosas están **alineadas** a una misma grilla; nada «casi alineado».
  - [ ] Los estados vacíos tienen un dibujo simple, una frase y una acción.

---

## Chequeos de calidad que van siempre (además de las leyes)

- [ ] **Contraste:** texto común 4,5 a 1 como mínimo; texto grande e íconos 3 a 1. En claro **y** en oscuro.
- [ ] **Nada cortado ni encimado:** con nombres largos, números grandes y letra del sistema más grande.
- [ ] **Nada se sale** de la pantalla ni obliga a deslizar de costado (salvo carruseles hechos a propósito).
- [ ] **Todos los estados:** vacío, cargando, con error, con pocos datos y con muchos datos.
- [ ] **Pantallas chicas (360 dp) y grandes**, y con la barra de gestos y la del teclado abiertas.
- [ ] **Accesibilidad:** cada botón con ícono tiene un nombre que lee TalkBack o el lector de pantalla.
- [ ] **Todo botón hace algo** y da una señal (cambia, avisa o lleva a otro lado).

---

## Dónde se aplica cada ley

| Lugar | Leyes que más pesan |
|---|---|
| Barra de navegación y menús | Hick, Jakob, Fitts |
| Botones y acciones | Fitts, Hick, Uniformidad |
| Formularios | Tesler, Miller, Proximidad, Zeigarnik |
| Listas | Miller, Uniformidad, Proximidad |
| Primeros pasos y estados vacíos | Tesler, Zeigarnik, Prägnanz |
| Colores, íconos, nombres | Zajonc, Uniformidad, Prägnanz |
| Diálogos | Hick, Fitts, Jakob |

---

## Para los repositorios de GitHub

Todo lo que se ve del repo (README, capturas, ficha, releases) sigue las mismas leyes.

- **Jakob:** el README tiene el orden de siempre: banner, una frase de qué hace, insignias, capturas, qué hace, cómo instalar, cómo usar, cómo se arma, licencia. El cambio de idioma (Español / English) va arriba.
- **Hick:** **4 insignias como máximo** y una sola acción principal arriba (por ejemplo «Descargar»).
- **Miller:** las funciones van en una lista de **3 a 7** puntos. Instalar tiene **5 pasos como máximo**.
- **Prägnanz:** frases cortas, sin emojis en los títulos, sin muros de texto. Lo técnico va al final o en `docs/`.
- **Zajonc y Uniformidad:** el mismo banner de la familia (sello, paleta), la misma estructura y los mismos nombres de secciones en todos los repos.
- **Proximidad:** cada captura va con su texto debajo. El GIF va arriba de la lista de uso, no al costado.
- **Fitts:** los links importantes (Descargar, English) son grandes y están arriba, no escondidos en un párrafo.
- **Tesler:** instalar no pide pasos que el README pueda evitar (link directo al APK o a la tienda).
- **Zeigarnik:** si algo falta o está en camino, hay una sección «Lo que viene» con casillas.
- Las capturas del README se renuevan cuando cambia la pantalla que muestran.

## Para la página web de Shitakoi (el portafolio)

- **Jakob:** logo arriba a la izquierda que vuelve al inicio, menú arriba (en el celular, menú de hamburguesa a la derecha), pie con redes y correo.
- **Hick:** menú de **5 links como máximo** y **una** acción principal por sección.
- **Miller:** las apps se muestran de a grupos (por ejemplo «Para la obra», «Para la plata», «Para todos los días»).
- **Fitts:** botones de al menos 48 px de alto, las tarjetas de app son tocables enteras.
- **Proximidad y Uniformidad:** cada app en su tarjeta, con ícono, nombre, frase y link juntos.
- **Zajonc:** el mismo sello, paleta y letras que las apps y las redes.
- **Prägnanz:** los efectos no tapan el contenido y respetan «reducir movimiento».
- **Tesler:** sin registro ni ventanas emergentes para ver las apps.
- **Zeigarnik:** las apps en camino se muestran como «Próximamente».
- La página se revisa en celular y compu, claro y oscuro, igual que las apps.

---

## Qué se revisa solo y qué a mano

**Solo (en GitHub Actions, en cada PR):**
- Capturas de todas las pantallas en celular (y compu donde aplica), claro y oscuro, guardadas como artefacto de la PR.
- Tamaño mínimo de lo que se toca (Fitts).
- Cosas que se salen de la pantalla y textos cortados.
- Contraste (axe en las apps web).
- Botón Atrás en todas las pantallas (donde la app ya lo prueba).

**A mano (casillas en la plantilla de la PR):** el resto de la lista de chequeo, mirando las capturas que dejó la revisión automática.

---

## Para agentes (Claude, Codex y otros)

- Leé esta guía antes de tocar cualquier pantalla, texto visible, README o la web.
- Todo cambio visible termina con el **repaso** de arriba, hasta que una vuelta entera no encuentre nada.
- En la PR, marcá las casillas de la plantilla y adjuntá capturas de antes y después.
- No digas que algo está revisado si no miraste las capturas.
