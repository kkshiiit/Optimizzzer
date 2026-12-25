## Qué cambia

<!-- Una o dos frases. Antes / Después si cambia algo que se ve. -->

## Leyes de UX (docs/LEYES-UX.md)

Si cambia algo que se ve (pantallas, textos, README o la web), marcá cada casilla mirando las capturas de **todas** las pantallas, en claro y oscuro. La autoprueba de GitHub Actions deja las capturas y `revision-ux.txt` en el artefacto «Screenshots». En compu, lo que se hace clic mide 32 px o más.

- [ ] **Fitts:** todo lo que se toca mide 48 x 48 dp o más, con 8 dp entre cosas tocables; la acción principal queda abajo, al alcance del pulgar.
- [ ] **Hick:** 3 a 5 destinos en la navegación, menús de 7 opciones como mucho, una sola acción principal por pantalla.
- [ ] **Miller:** formularios en bloques de 3 a 5 campos, números agrupados, listas largas con separadores.
- [ ] **Jakob:** el botón Atrás funciona en todas las pantallas, íconos y lugares de siempre, botones con verbos.
- [ ] **Tesler:** valores por defecto, nada que configurar para empezar, la app calcula lo que puede calcular.
- [ ] **Zeigarnik:** lo escrito se guarda solo, lo pendiente se ve con contador o progreso.
- [ ] **Zajonc:** paleta, sello y nombres de la familia Shitakoi (Ajustes, Borrar, Tema) iguales que en las otras apps.
- [ ] **Uniformidad:** lo que va junto comparte tarjeta o fondo; botones del mismo tipo se ven iguales.
- [ ] **Proximidad:** escala de espacios 4/8/12/16/24/32, etiqueta pegada a su campo, secciones bien separadas.
- [ ] **Prägnanz:** una jerarquía clara por pantalla, 2 letras y 4 tamaños como mucho, nada decorativo de más.
- [ ] **Calidad:** contraste suficiente, nada cortado ni fuera de pantalla, estados vacío/cargando/error, nombres para TalkBack.
- [ ] **Repaso:** después del último cambio hice una vuelta completa por todas las pantallas y no encontré nada.

## Leyes de documentos (docs/LEYES-DOCUMENTOS.md)

Si cambia algo que la app exporta o comparte, mirá las muestras como imagen y marcá:

- [ ] **Jerarquía:** qué es, de quién y de cuándo arriba; el número importante destacado una sola vez.
- [ ] **Grilla:** todo alineado; números a la derecha con los mismos decimales; celdas vacías con «-».
- [ ] **Legible:** PDF de 9 a 11 pt (mínimo 7,5 en el pie); imagen de 28 px o más; contraste 4,5 a 1.
- [ ] **Tablas y gráficos:** encabezado repetido en cada página, total separado, gráficos simples desde cero y con su valor escrito.
- [ ] **Formato:** `$ 70.000,50`, `25/12/2026`, unidades al lado del número, nombre de archivo claro.
- [ ] **PDF:** A4, metadatos (título, idioma), «Página X de N», nada partido entre páginas.
- [ ] **Excel:** hoja Resumen, encabezado congelado, fórmulas en los totales, tipos de verdad, se imprime a lo ancho.
- [ ] **Imagen y texto:** 1080 px de ancho; texto con renglón vacío entre ítems y sin emojis.
- [ ] **Repaso:** después del último cambio miré todas las muestras y no encontré nada.

## Capturas

<!-- Antes y después de lo que cambió. -->
