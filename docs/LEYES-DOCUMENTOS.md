# Las leyes de los documentos de la familia Shitakoi 下恋

Esta guía es **ley** para todo lo que una app de Shitakoi **saca de la app**: PDF, Excel, imágenes, texto para WhatsApp o para copiar, archivos de respaldo y reportes. Es la hermana de `LEYES-UX.md`: las 10 leyes de UX siguen valiendo, y acá se dice cómo se aplican a un documento.

Versión: 1 (25 de diciembre de 2026). Copia madre: carpeta del proyecto `shitakoi/guia-ux/LEYES-DOCUMENTOS.md`. Cada repo que exporta algo tiene una copia igual en `docs/LEYES-DOCUMENTOS.md`.

La idea en una frase: **quien recibe el archivo no tiene la app**. Tiene que entenderlo solo, en el celular, en la compu o impreso, sin preguntar nada.

---

## Cómo se usa (el repaso de documentos)

1. Generá **muestras reales** de cada salida con datos de prueba: pocos datos, muchos datos (más de una página), nombres largos y números grandes.
2. Mirá cada muestra **como imagen**: el PDF pasado a PNG, el Excel abierto o pasado a PDF, la imagen tal cual y el texto pegado en un chat de ancho de celular.
3. Recorré la lista de chequeo de abajo. Cada cosa que no cumple es un hallazgo.
4. Arreglá todo y volvé al paso 1. Terminás cuando una vuelta entera no encuentra nada.
5. Guardá las muestras de antes y después, y sumá a la revisión automática del repo lo que se pueda revisar solo.

---

## Las 12 leyes de los documentos

### 1. Jerarquía: lo importante se ve primero (Prägnanz, Hick)
Quien abre el archivo busca **una** cosa: el total, el saldo, la fecha. Esa cosa tiene que ser lo más grande y lo primero.
- [ ] Arriba de todo: **qué es** (título), **de quién** (nombre) y **de cuándo** (período o fecha).
- [ ] El número más importante va **destacado** una sola vez (más grande o en el color del sello). No hay dos cosas compitiendo.
- [ ] Como mucho **3 niveles** de títulos y **4 tamaños** de letra por documento.
- [ ] Después del resumen, el detalle. Nunca al revés.

### 2. Grilla y alineación: nada «casi alineado» (Prägnanz, Uniformidad)
- [ ] Todo se alinea a **una sola grilla**: el mismo margen izquierdo para títulos, textos y tablas.
- [ ] Los **números se alinean a la derecha** y los textos a la izquierda (GOV.UK, «Table»). Las columnas de plata tienen todas los mismos decimales.
- [ ] Los encabezados de una columna se alinean igual que su contenido.
- [ ] Nada se centra salvo un título corto o un número suelto.

### 3. Proximidad: el espacio dice qué va con qué
- [ ] Escala de espacios: **4, 8, 12, 16, 24, 32** (en PDF, la misma escala en puntos o en mm: 2, 4, 6, 8, 12, 16 mm).
- [ ] La etiqueta está más cerca de su valor que del valor de al lado.
- [ ] Entre secciones hay el doble de espacio que adentro de una sección.

### 4. Legibilidad: se lee sin hacer zoom
Fuente: Butterick, *Practical Typography* («Summary of key rules»): letra de 10 a 12 pt impresa, interlineado del 120 % al 145 %, renglones de 45 a 90 caracteres.
- [ ] **PDF A4:** texto común entre **9 y 11 pt**; nunca menos de **7,5 pt** (solo para el pie de página).
- [ ] **Imagen para el celular (1080 px de ancho):** texto común de **28 px o más**; nunca menos de **24 px**.
- [ ] Renglones de **45 a 90 caracteres** en párrafos. Las tablas pueden ser más anchas.
- [ ] Negrita poca y nunca negrita + cursiva juntas. MAYÚSCULAS solo en etiquetas de una línea corta.
- [ ] **Contraste** de la letra contra su fondo: **4,5 a 1** como mínimo (WCAG 2.2, 1.4.3); texto grande y gráficos **3 a 1** (1.4.11). El rojo del sello en letra chica usa la versión más oscura: **`#B81D33`** sobre claro y **`#FF616D`** sobre oscuro.

### 5. Tablas que se escanean (Miller, Uniformidad)
Fuentes: GOV.UK Design System, «Table»; Stephen Few, *Show Me the Numbers*.
- [ ] Cada tabla tiene un **título** que dice qué muestra.
- [ ] Encabezado **distinto** del contenido (otro fondo o negrita) y **repetido en cada página** si la tabla sigue.
- [ ] Filas separadas con líneas finas o franjas muy suaves, no con rejas gruesas.
- [ ] Una fila de **Total** al final, separada con una línea más marcada.
- [ ] Celdas vacías con **«—»**, no en blanco (en blanco parece un error).
- [ ] Más de **7 filas** sin nada que las agrupe se cortan con subtítulos (por semana, por mes, por tipo).

### 6. Gráficos honestos y simples (Tufte)
Fuente: Edward Tufte, *The Visual Display of Quantitative Information* (proporción de tinta-dato, sin «chartjunk»); Nielsen Norman Group, «Clutter in charts».
- [ ] Un gráfico **solo si dice algo** que la tabla no deja ver de un vistazo (una proporción, una tendencia, una meta).
- [ ] El gráfico que corresponde: **barra** para comparar, **línea** para el tiempo, **barra de progreso** para «cuánto falta». Nada de tortas con más de 3 porciones, 3D, sombras ni degradados.
- [ ] **Etiquetas directas** sobre los datos en vez de leyenda aparte. Si hay etiquetas, sin rejilla de fondo.
- [ ] Las barras empiezan en **cero**.
- [ ] El color no es la única pista: también una etiqueta o una forma.

### 7. Marca de la familia (Zajonc)
- [ ] Paleta: papel `#F7F1E5`, tinta `#1B1B1B`, sello `#D7263D` (letra chica `#B81D33`). En documentos para imprimir, **fondo blanco o papel**, nunca un color fuerte de fondo en toda la hoja.
- [ ] El **sello hanko** o el nombre de la app aparece **una vez**, chico, en el encabezado o el pie.
- [ ] Cada documento dice al pie: **«Hecho con <App> · una app de Shitakoi 下恋»** (o sin el carácter japonés si ese formato no lo puede dibujar). En documentos que un negocio le da a sus clientes (presupuesto, recibo) va más chico y después de los datos del negocio: el protagonista es el negocio.
- [ ] Las mismas palabras que en la app (Ajustes, Borrar, Guardar…).

### 8. Formato argentino de números, plata y fechas (Tesler)
- [ ] Plata: **`$ 70.000`** o **`$ 70.000,50`** (punto para miles, coma para decimales, espacio después del signo). Un mismo documento usa siempre la misma cantidad de decimales.
- [ ] Fechas: **`25/12/2026`** en tablas; **«25 de diciembre de 2026»** en títulos y textos. Días de la semana en minúscula salvo al empezar.
- [ ] Horas: **`08:00`** y duraciones **`8 h 30 min`** (o `8:30 h` en tablas).
- [ ] Unidades siempre al lado del número: `12 m²`, `3 bolsas`, `25 kg`.
- [ ] Números negativos con signo menos y, en planillas, en rojo.

### 9. PDF: listo para mandar e imprimir
Fuentes: ISO 216 (A4), W3C «PDF Techniques for WCAG» (PDF18: título del documento), PDF Association «Tagged PDF Best Practice Guide».
- [ ] Hoja **A4 vertical**, márgenes de **15 mm** o más (el pie a 10 mm del borde).
- [ ] **Metadatos:** título (el mismo del encabezado), autor (la persona o la app), asunto, idioma **es-AR**, y la app como creadora.
- [ ] Cada página tiene **encabezado corto** y pie con **«Página X de N»**.
- [ ] Nada se corta entre páginas: una fila de tabla, una tarjeta o la zona de firmas no quedan partidas. Si no entra, pasa entera a la página siguiente.
- [ ] Letra que tiene **todas las letras** que se usan (á, é, ñ, ª, º, $, –). Si la letra del PDF no tiene un carácter, se cambia por uno que sí, nunca sale un cuadradito.
- [ ] Se lee bien **impreso en blanco y negro**: lo destacado no depende solo del color.

### 10. Excel: una planilla que se puede seguir usando
Fuentes: ICAEW, «20 principles for good spreadsheet practice» (2024); Journal of Accountancy, «How to design Excel workbooks».
- [ ] **Encabezados congelados** (la fila de títulos queda fija al bajar).
- [ ] **Anchos de columna** pensados para que nada salga como `####` ni se corte.
- [ ] **Tipos de verdad:** fechas como fecha, plata como número con formato de moneda, horas como hora. Nunca un número guardado como texto.
- [ ] **Fórmulas** para los totales (`=SUMA(...)`), no valores escritos a mano, y que apunten a las celdas de detalle.
- [ ] Una hoja **Resumen** primero (o arriba de todo) y el detalle después. Nombres de hoja cortos y claros.
- [ ] Filtro en el encabezado de la tabla de detalle.
- [ ] Propiedades del archivo: título, autor y la app.
- [ ] Sin celdas combinadas en la tabla de datos (rompen el orden y el filtro). Solo se permiten en el título.

### 11. Imagen para compartir: se entiende en la miniatura
- [ ] Tamaño de redes y chats: **1080 px de ancho**; alto entre **1080 y 1920** (o 1350 para vertical). PNG para texto nítido.
- [ ] Lo importante se lee **en la vista chica del chat** (el número grande ocupa por lo menos un 8 % del alto).
- [ ] Márgenes de **64 px o más** a cada lado (las apps recortan bordes).
- [ ] Fondo **liso** (papel o blanco) y un solo color de acento. Sin degradados.
- [ ] Si la lista no entra, se dice **cuántas faltan** («y 4 jornadas más») y dónde verlas, en vez de cortarlas sin aviso.

### 12. Texto para WhatsApp o para copiar
- [ ] Primera línea: **qué es** en negrita de WhatsApp (`*Título*`).
- [ ] **Un renglón vacío entre cada ítem** de una lista y entre secciones (pedido de kkshi: que no quede amontonado).
- [ ] Si los ítems ya van separados por un renglón vacío, no hace falta viñeta. Si se usa, solo guion `-` o punto `•`. **Sin emojis** ni símbolos que en algunos Android salen como cuadraditos (✓ ➤ ⚠ ☐), y sin rayas largas `—` en medio de los datos: se usa `·` o `:`.
- [ ] Cada dato con su etiqueta y su unidad: `Total: $ 70.000`, no `70000`.
- [ ] Renglones cortos: que entren en una pantalla de celular sin cortarse feo (unos **40 caracteres** antes de la etiqueta y el dato).
- [ ] **Sin firma de la app al final:** el texto sale en nombre de la persona (a la jefa, al empleador, a un cliente, al corralón), así que termina con sus palabras (un saludo, «Gracias.», las redes del negocio). La marca de la app va en el pie de los PDF, Excel e imágenes, no en los mensajes.

---

## Nombres de archivo

- [ ] `App_Que-es_Periodo_Nombre.ext`, sin espacios ni tildes: por ejemplo `Mi-Quincena_2026-12_1a-quincena_juan-perez.pdf`.
- [ ] La fecha en orden **año-mes-día** para que los archivos se ordenen solos.
- [ ] Sin caracteres que Windows no acepta (`\ / : * ? " < > |`).

## Respaldo y archivos técnicos (JSON, CSV)

- [ ] JSON con sangría de 2 espacios, un campo `version` o `formato` y la fecha en formato ISO (`2026-12-25`).
- [ ] CSV con encabezado en la primera fila, separador `;` si se va a abrir en Excel en español, codificación UTF-8 con BOM para que se vean las tildes.

---

## Qué se revisa solo y qué a mano

**Solo (prueba en el repo, en cada cambio):**
- Que cada salida se genere sin errores con datos de prueba chicos y grandes.
- PDF: metadatos (título, idioma), número de páginas, que ningún texto salga de los márgenes.
- Excel: encabezado congelado, formatos de fecha y moneda, totales con fórmula.
- Texto: renglón vacío entre ítems, sin emojis ni símbolos de la lista prohibida.
- Imagen: tamaño (1080 de ancho) y que se genere.

**A mano (mirando las muestras como imagen):** jerarquía, alineación, que no haya cortes feos, que se entienda sin la app.

---

## Para agentes (Claude, Codex y otros)

- Leé esta guía y `LEYES-UX.md` antes de tocar cualquier cosa que la app exporte o comparta.
- No digas que una salida está revisada si no la miraste **como imagen**.
- Dejá muestras de antes y después en la PR.

## Fuentes

- Edward R. Tufte, *The Visual Display of Quantitative Information* (2.ª ed., 2001): proporción de tinta-dato y «chartjunk».
- Nielsen Norman Group, «Clutter in charts»: https://www.nngroup.com/articles/clutter-charts/
- Matthew Butterick, *Practical Typography*, «Summary of key rules»: https://practicaltypography.com/summary-of-key-rules.html
- GOV.UK Design System, «Table»: https://design-system.service.gov.uk/components/table
- Stephen Few, *Show Me the Numbers* (2.ª ed., 2012): diseño de tablas y gráficos.
- W3C, «PDF Techniques for WCAG 2.0»: https://www.w3.org/TR/WCAG20-TECHS/pdf
- PDF Association, «Tagged PDF Best Practice Guide»: https://pdfa.org/wp-content/uploads/2023/07/Tagged-PDF-Best-Practice-Guide.pdf
- W3C, WCAG 2.2, criterios 1.4.3 y 1.4.11 (contraste).
- ICAEW, «20 principles for good spreadsheet practice» (2024): https://www.icaew.com/technical/technology/excel-community/20-principles-for-good-spreadsheet-practice-2024-edition
- ISO 216 (tamaños de papel, A4 = 210 x 297 mm).
