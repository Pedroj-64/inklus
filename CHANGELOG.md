# Changelog

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/); versiones [SemVer](https://semver.org/lang/es/).

Cada versión se escribe en español y en inglés (sección `### English`): el workflow de release copia la sección completa a las notas de GitHub.

## [Sin publicar]

## [3.1.0] — 2026-12-10

Esta versión no añade módulos: afina lo central, que es escribir, el lápiz y los PDF, y le da cara propia a la app.

### Cambiado
- **Diseño nuevo, de libreta**: papel cuadriculado, títulos a mano subrayados con marcatextos, barra lateral de tinta azul con la sección abierta como separador, etiquetas manuscritas en las portadas y modo oscuro en azul tinta.
- **Las plumas se dibujan** en la barra del editor: cada una con su forma, su tinta y su grosor, y la que usas sobresale.
- **Crear un cuaderno**, en una sola pantalla y viéndolo al momento: nombre, carpeta, con qué empiezas (escritura, documento, hoja de cálculo, hoja matemática, PDF o imágenes), papel, portada y sticker. Al crearlo se abre su primera hoja. Con «Nombre y portada» lo cambias después en la misma pantalla.
- **Los papeles se ven como son**: los tres selectores enseñan el papel de verdad, no un icono.
- **Menús más cortos**: en el editor, lo de cada día está a un toque y lo demás agrupado; respaldos y estadísticas quedan solo en Configuración. Las carpetas inteligentes pasan a «Filtrar».
- **La barra de la selección aparece junto a lo seleccionado** y lo sigue: cortar, copiar, duplicar, color y eliminar a la vista, y el resto en ⋮ con su nombre.
- Los ajustes de escritura (dedo, tachar para borrar, vibración…) salen del menú «Ver» y quedan juntos en Lápiz y botones.

### Añadido
- **Carpetas** con color y sticker: carpetas → cuadernos → notas. Mantén pulsado un cuaderno y arrástralo a una, o usa «Mover a una carpeta». Buscar mira en todas. Van en el respaldo completo.
- **40 stickers** para portadas y carpetas, que también animan las pantallas vacías.
- **Lazo**: toca algo para seleccionarlo, arrastra la selección desde dentro, elige forma libre o rectángulo y si coge escritura, imágenes o texto. Ya no arrastra trazos que apenas rozas.
- **Figuras**: además de rectas, círculos y rectángulos, reconoce rectángulos y óvalos inclinados, cuadrados, rombos, polígonos, flechas de un trazo y curvas. Sin levantar el lápiz puedes ajustarla, y deshacer te devuelve tu trazo. Lo ya dibujado se endereza con «Convertir en figura».
- **Lápiz y botones** (⋮ del editor y Configuración): muestra qué lápiz se ha detectado, deja probarlo (presión y botones en vivo) y elegir qué hace cada botón al **mantenerlo y escribir**, **pulsarlo** o **pulsarlo dos veces**: borrador, herramienta anterior, siguiente pluma, resaltador, lazo, deshacer, rehacer o nada.
- **Más lápices reconocidos**: botones laterales de tabletas que los informan de otra forma (antes se perdían), lápices Bluetooth que mandan teclas y doble toque del M-Pencil de Huawei. Si un botón no responde, Inklus lo **aprende** al pulsarlo.
- **PDF como plantilla**: «Imagen o PDF» en el selector. Si tiene varias páginas, usas la primera como papel o las añades todas.
- Importar un PDF muestra el avance por páginas y se puede cancelar.

### Corregido
- **Actualizar sin desinstalar**: la app ofrecía el APK universal, que Android rechazaba como versión anterior si tenías el de tu procesador. Ahora ofrece el que corresponde, y todos llevan el mismo número.
- «Buscar actualizaciones» decía que tenías la última versión aunque no hubiera conexión.
- **Duplicar un cuaderno o una nota perdía datos**: el contenido de documentos, hojas y libros, los audios, las tarjetas y la portada.
- La imagen propia de portada podía desaparecer: se guardaba la del selector, no una copia.
- La miniatura de una nota no se actualizaba al volver de escribir.
- **Los puntos se perdían**: un toque sin mover el lápiz (el punto de la «i», un punto final) no dejaba tinta.
- **La tinta no llegaba a la punta**: los trazos terminaban un poco antes de donde se levantaba el lápiz.
- Manchones al empezar o acabar un trazo con lápices que informan presión 0, y presión ignorada en los que usan otro rango.
- Si el sistema interrumpía el lápiz a mitad de un trazo, el trazo desaparecía.
- Tras detectar un lápiz no había forma de volver a escribir con el dedo: ahora está en Lápiz y botones. La vibración se recuerda.
- PDF grandes podían cerrar la app por falta de memoria: ahora se procesan página a página, con más nitidez.
- Importar un PDF desde una hoja sin anotar de otro PDF **la sustituía**. Añadir una página tras un PDF repetía su hoja.
- La hoja de un PDF o de una plantilla propia podía quedarse en blanco al aplicarla o al desplazarse.
- Android no ofrecía Inklus para abrir PDF, Word, Excel y EPUB, y la nota perdía el nombre del archivo.
- Texto ilegible (oscuro sobre azul) en «Siguiente» y «Crear cuaderno» y en las cabeceras de la hoja de cálculo.
- **En teléfono las plumas no se veían**: la barra del editor se desbordaba. Ahora tiene dos filas, y los controles de página y zoom ya no se pisan.
- La miniatura de una nota enseña el principio de la página, no el centro.
- PDF sin extensión o con bytes antes de la cabecera no se reconocían; los protegidos con contraseña dan un aviso claro.
- Una imagen como hoja fija usaba sus píxeles como tamaño: con una foto grande la letra salía diminuta.

### Créditos
- Stickers basados en [Streamline Freehand](https://www.streamlinehq.com) (CC BY 4.0).
- El código de tecla del M-Pencil viene del fork [PyrhoMits/not3](https://github.com/PyrhoMits/not3) (GPL-3.0). ¡Gracias!

### English

No new modules in this version: it refines the core, which is writing, the pen and PDFs, and gives the app a look of its own.

**Changed**
- **New notebook look**: graph paper, handwritten titles underlined with a highlighter, an ink-blue sidebar with the open section as a divider tab, handwritten labels on covers and an ink-blue dark mode.
- **Pens are drawn** in the editor toolbar: each with its own shape, ink and thickness, and the one in use sticks out.
- **Creating a notebook** takes one screen, and you see it as you go: name, folder, what you start with (handwriting, document, spreadsheet, math sheet, PDF or images), paper, cover and sticker. Its first page opens right away. “Name and cover” changes it later on the same screen.
- **Papers look like what they are**: all three pickers show the real paper instead of an icon.
- **Shorter menus**: in the editor, everyday actions are one tap away and the rest is grouped; backups and statistics live only in Settings. Smart folders are now “Filter”.
- **The selection bar appears next to what you selected** and follows it: cut, copy, duplicate, colour and delete in view, the rest under ⋮ with names.
- Writing settings (finger, scribble to erase, vibration…) move out of the “View” menu and live together in Pen and buttons.

**Added**
- **Folders** with a colour and a sticker: folders → notebooks → notes. Hold a notebook and drag it onto one, or use “Move to folder”. Search looks in all of them. They are part of the full backup.
- **40 stickers** for covers and folders, which also liven up empty screens.
- **Lasso**: tap something to select it, drag the selection from inside, choose freehand or rectangle and whether it picks handwriting, images or text. It no longer grabs strokes you barely touch.
- **Shapes**: besides lines, circles and rectangles, it recognises tilted rectangles and ovals, squares, rhombuses, polygons, one-stroke arrows and curves. Adjust it without lifting the pen, and undo gives your stroke back. “Turn into shape” straightens what you already drew.
- **Pen and buttons** (editor ⋮ and Settings): shows which pen was detected, lets you test it (live pressure and buttons) and choose what each button does when you **hold it and write**, **press it** or **press it twice**: eraser, previous tool, next pen, highlighter, lasso, undo, redo or nothing.
- **More pens recognised**: side buttons on tablets that report them differently (they used to be lost), Bluetooth pens that send keys and the Huawei M-Pencil double tap. If a button doesn't respond, Inklus **learns** it when you press it.
- **PDF as a template**: “Image or PDF” in the picker. With several pages, use the first as paper or add them all.
- Importing a PDF shows page-by-page progress and can be cancelled.

**Fixed**
- **Updating without uninstalling**: the app offered the universal APK, which Android rejected as an older version if you had the one for your processor. It now offers the right one, and they all carry the same number.
- “Check for updates” said you had the latest version even when offline.
- **Duplicating a notebook or note lost data**: the content of documents, sheets and books, recordings, flashcards and the cover.
- A custom cover image could disappear: the picker's file was stored instead of a copy.
- A note's thumbnail didn't refresh after writing.
- **Dots were lost**: a tap without moving the pen (the dot on an “i”, a full stop) left no ink.
- **Ink didn't reach the tip**: strokes ended slightly before the point where the pen was lifted.
- Blobs at the start or end of a stroke with pens that report zero pressure, and pressure ignored on pens with a different range.
- If the system interrupted the pen mid-stroke, the stroke disappeared.
- After a pen was detected there was no way to write with a finger again: it is now in Pen and buttons. Vibration is remembered.
- Large PDFs could crash the app by running out of memory: they are now processed page by page, and look sharper.
- Importing a PDF from an unannotated page of another PDF **replaced it**. Adding a page after a PDF repeated its sheet.
- A PDF or custom template sheet could stay blank when applied or while scrolling.
- Android didn't offer Inklus for opening PDF, Word, Excel and EPUB, and the note lost the file name.
- Unreadable text (dark on blue) on “Next” and “Create notebook” and in spreadsheet headers.
- **Pens weren't visible on phones**: the editor toolbar overflowed. It now has two rows, and the page and zoom controls no longer overlap.
- A note's thumbnail shows the top of the page, not the middle.
- PDFs without an extension or with bytes before the header weren't recognised; password-protected ones show a clear message.
- An image used as a fixed sheet took its pixels as its size: with a large photo, handwriting came out tiny.

**Credits**
- Stickers based on [Streamline Freehand](https://www.streamlinehq.com) (CC BY 4.0).
- The M-Pencil key code comes from the [PyrhoMits/not3](https://github.com/PyrhoMits/not3) fork (GPL-3.0). Thank you!

## [3.0.0] — 2026-12-03

Inklus pasa de app de escritura a **centro de estudio**: además de las páginas para el lápiz, ahora hay documentos, hojas de cálculo, libros EPUB y gráficas de funciones, cada uno con su editor. Todo es opcional: Configuración → **Módulos de estudio** apaga lo que no uses.

### Añadido
- **Nueva nota por tipo**: al crear una nota eliges Escritura a mano, Documento, Hoja de cálculo o Libro (EPUB), o «Importar archivos». Cada nota abre su editor y la cuadrícula muestra su tipo y una vista previa.
- **Documentos** (tipo Word/Google Docs): títulos, listas con viñetas, numeradas y de tareas, citas, código, separadores, tablas, imágenes y gráficas; negrita, cursiva, subrayado, tachado, color, resaltado, fuente y alineación; sangría; atajos Markdown al escribir (`# `, `- `, `1. `, `[] `, `> `…); buscar y reemplazar; mover/duplicar bloques; deshacer. Exporta a **PDF, Word (.docx), Markdown y texto** e importa **.docx, Markdown y texto**.
- **Editor de documentos completo**: **más de 150 fuentes** (10 incluidas + 144 de Google Fonts que se descargan con un toque, con buscador, categorías y vista previa, y funcionan sin conexión), tamaño de letra por selección (8–96 o cualquiera, y botones aumentar/reducir), **colores RGB/HSV/hex** para el texto y el resaltado, superíndice y subíndice, **enlaces** (insertar, editar, abrir, quitar; Ctrl+K), interlineado por párrafo, **copiar formato** (brocha), mayúsculas/minúsculas/tipo oración, **salto de página**, símbolos (matemáticos, griego, flechas…) y fecha. Todo se conserva al exportar a PDF (con las fuentes incrustadas y enlaces clicables) y a Word, y al importar desde Word.
- **Hojas de cálculo**: barra de fórmulas, más de 40 funciones (SUMA/SUM, PROMEDIO, SI, CONTAR.SI, funciones de texto, redondeo, trigonometría…; nombres en español e inglés), referencias absolutas `$A$1`, formato de celda (negrita, cursiva, colores, alineación, número/moneda/%/decimales), autosuma, fijar la primera fila, insertar/eliminar filas y columnas, rellenar, ordenar, copiar y pegar (también desde otras apps), varias pestañas y **gráficos** de barras, líneas y circular. Abre y guarda **Excel (.xlsx)** y **CSV**.
- **Lector EPUB**: índice, búsqueda en todo el libro, **subrayados** en 5 colores con notas, marcadores, tamaño de texto, interlineado, fuente y temas papel/sepia/noche. Recuerda por dónde vas.
- **Gráficas de funciones**: `y = x^2`, `x^2 + y^2 = 25`, desigualdades, parámetros con deslizador, asíntotas, zoom y desplazamiento. Se insertan en documentos y en las páginas de tinta (⋯ Más herramientas → «Gráfica de funciones»), y el lazo tiene **«Graficar escritura»**: reconoce la fórmula escrita a mano y la abre en el editor de gráficas.
- **Migrar desde otra app** (Configuración y menú lateral): guía paso a paso para GoodNotes, Notability, KiloNotes, Samsung Notes, Noteshelf, OneNote, Google Docs/Sheets, Notion/Obsidian y EPUB, y un botón para importar **muchos archivos a la vez**: cada uno se reconoce por su contenido (PDF, Word, Excel, CSV, EPUB, Markdown, imágenes, `.inklus`).
- **Xournal++ (.xopp/.xoj)**: se importan como **tinta editable** (trazos con presión y color, resaltador, textos e imágenes).
- «Abrir con Inklus» acepta también Word, Excel, EPUB, PDF y Xournal++.
- Las notas de tinta se abren en la página donde las dejaste.
- **Hoja matemática** (nuevo tipo de nota): escribe una operación por línea y ve el resultado al momento, **exacto** (fracciones, raíces, π) y aproximado. Va desde `7 × 8` y porcentajes hasta variables, funciones `f(x) = …`, **derivadas**, **integrales** indefinidas (con `+ C`, comprobadas numéricamente) y definidas, límites, sumatorias, **ecuaciones** (también cuadráticas, cúbicas y numéricas), **sistemas**, simplificar, expandir y factorizar. Cada línea se puede graficar; teclado matemático y ejemplos en la ayuda.
- **Calcular escritura** (lazo): reconoce la operación escrita a mano y pone el resultado al lado en la página.
- Documentos: **comentarios**, **notas al pie**, **índice** (con saltos a cada título), estilos de **subrayado** (doble, ondulado, punteado, discontinuo), **encabezado y pie de página** con números de página, tamaño de papel (A4, Carta, Oficio, A5), horizontal, márgenes, columnas (en Word), **imprimir** y corrector ortográfico del sistema (Android). Todo se conserva al exportar e importar Word.
- Lápiz: **tachar para borrar** (un garabato en zigzag sobre la escritura la borra; se deshace y se apaga en Ver) y líneas **discontinuas y punteadas** en el panel de la pluma.
- Documentos, hojas y libros se guardan solos, entran en la búsqueda, el historial de versiones, la copia en Drive, las copias `.inklus` y el respaldo completo (con sus imágenes y el EPUB dentro).

### Créditos
- El analizador de expresiones matemáticas viene del fork [AgentKosticka/inklus](https://github.com/AgentKosticka/inklus) (GPL-3.0). ¡Gracias!

### English

Inklus grows from a writing app into a **study hub**: besides stylus pages there are now documents, spreadsheets, EPUB books and function graphs, each with its own editor. Everything is optional: Settings → **Study modules** turns off what you don't use.

**Added**
- **New note by type**: when creating a note pick Handwriting, Document, Spreadsheet or Book (EPUB), or “Import files”. Each note opens its own editor and the grid shows its type and a preview.
- **Documents** (Word/Google Docs style): headings, bulleted, numbered and checklist lists, quotes, code, dividers, tables, images and graphs; bold, italic, underline, strikethrough, colour, highlight, font and alignment; indentation; Markdown shortcuts while typing (`# `, `- `, `1. `, `[] `, `> `…); find and replace; move/duplicate blocks; undo. Exports to **PDF, Word (.docx), Markdown and text** and imports **.docx, Markdown and text**.
- **Full document editor**: **150+ fonts** (10 bundled + 144 Google Fonts downloaded with one tap, with search, categories and preview, working offline afterwards), font size per selection (8–96 or any value, plus grow/shrink buttons), **RGB/HSV/hex colours** for text and highlight, superscript and subscript, **links** (insert, edit, open, remove; Ctrl+K), per-paragraph line spacing, **format painter**, change case, **page breaks**, symbols (math, Greek, arrows…) and date. All of it survives PDF export (fonts embedded, clickable links), Word export and Word import.
- **Spreadsheets**: formula bar, 40+ functions (SUM, AVERAGE, IF, COUNTIF, text, rounding, trigonometry…; Spanish and English names), absolute references `$A$1`, cell formatting (bold, italic, colours, alignment, number/currency/%/decimals), AutoSum, freeze first row, insert/delete rows and columns, fill, sort, copy and paste (also from other apps), multiple tabs and bar, line and pie **charts**. Opens and saves **Excel (.xlsx)** and **CSV**.
- **EPUB reader**: contents, search across the book, **highlights** in 5 colours with notes, bookmarks, text size, line spacing, font and paper/sepia/night themes. Remembers where you are.
- **Function graphs**: `y = x^2`, `x^2 + y^2 = 25`, inequalities, slider parameters, asymptotes, zoom and pan. Insert them in documents and on ink pages (⋯ More tools → “Function graph”), and the lasso has **“Graph handwriting”**: it recognises the handwritten formula and opens it in the graph editor.
- **Move from another app** (Settings and side menu): step-by-step guides for GoodNotes, Notability, KiloNotes, Samsung Notes, Noteshelf, OneNote, Google Docs/Sheets, Notion/Obsidian and EPUB, and a button to import **many files at once**: each is recognised by its content (PDF, Word, Excel, CSV, EPUB, Markdown, images, `.inklus`).
- **Xournal++ (.xopp/.xoj)** files import as **editable ink** (strokes with pressure and colour, highlighter, text and images).
- “Open with Inklus” also accepts Word, Excel, EPUB, PDF and Xournal++.
- Ink notes reopen on the page where you left them.
- **Math sheet** (new note type): type one calculation per line and see the result instantly, **exact** (fractions, roots, π) and approximate. From `7 × 8` and percentages to variables, functions `f(x) = …`, **derivatives**, indefinite **integrals** (with `+ C`, checked numerically) and definite ones, limits, sums, **equations** (also quadratic, cubic and numeric), **systems**, simplify, expand and factor. Any line can be graphed; math keypad and examples in the help.
- **Calculate handwriting** (lasso): recognises the handwritten calculation and writes the result next to it on the page.
- Documents: **comments**, **footnotes**, **table of contents** (jumps to each heading), **underline** styles (double, wavy, dotted, dashed), **header and footer** with page numbers, paper size (A4, Letter, Legal, A5), landscape, margins, columns (Word), **print** and the system spell checker (Android). All of it survives Word export and import.
- Pen: **scribble to erase** (a zig-zag over writing erases it; undoable, can be turned off in View) and **dashed and dotted** lines in the pen panel.
- Documents, sheets and books save automatically and are included in search, version history, Drive backup, `.inklus` copies and the full backup (with their images and the EPUB inside).

**Credits**
- The math expression parser comes from the [AgentKosticka/inklus](https://github.com/AgentKosticka/inklus) fork (GPL-3.0). Thank you!

## [2.0.0] — 2026-11-26

### Añadido
- **Audio sincronizado con la escritura**: botón de micrófono en la barra del editor. Al reproducir, lo que aún no se había escrito se ve tenue y tocar un trazo con el dedo salta a ese momento. Las grabaciones viajan en las copias `.inklus`, en Drive y en el respaldo completo.
- **Tarjetas de estudio con repetición espaciada**: selecciona la pregunta con el lazo → «Tarjeta de estudio» (y, si quieres, la respuesta); repásalas en ⋮ → Nota → Estudiar con «Otra vez / Bien / Fácil».
- **Aviso de nuevas versiones**: la app consulta GitHub una vez al día y ofrece descargar el instalador de la última release (apagable en Configuración; también «Buscar actualizaciones ahora»).
- **Pestañas**: ⋮ → Nota → «Abrir en pestaña» abre otra nota del cuaderno; cambia entre ellas desde la tira bajo la barra (hasta 8).
- **Cinta para estudiar** (menú de herramientas): tapa una respuesta y tócala con el dedo para destaparla o taparla de nuevo.
- **Enlaces entre páginas**: selecciona con el lazo → «Enlazar a página»; un toque con el dedo salta a esa página (ideal para planners).
- **Índice del cuaderno**: pon título a las páginas y míralas, junto a las marcadas, en la vista «Índice» del panel de páginas.
- **Cursor del lápiz**: al acercar el lápiz se ve un círculo del grosor y color de la pluma (o del borrador).
- **Sensibilidad del lápiz** por herramienta en las opciones de trazo.
- Opción **Ver → Ignorar el dedo con el lápiz cerca** para volver al rechazo de palma estricto (traducida a los 5 idiomas).
- Marketplace: 4 paquetes de stickers, 2 de plantillas (agenda imprimible, papel de ingeniería/isométrico/polar) y paletas nuevas.

### Accesibilidad
- Con el texto del sistema muy grande (200 %) ya no se desbordan la barra del editor, la navegación de la biblioteca ni el selector de tema.
- El botón de zoom «100 %» tiene el tamaño táctil mínimo (48 dp) y el botón de cerrar de «Nuevo cuaderno» se anuncia en TalkBack.
- Pruebas automáticas de accesibilidad (etiquetas y tamaño táctil) en el editor, la biblioteca, Configuración, Marketplace, Estudiar y Nuevo cuaderno, y goldens del pintado del lienzo.

### Corregido
- La copia `.inklus` de un cuaderno perdía los marcadores de las páginas.
- Con un lápiz **flotando** cerca de la pantalla (p. ej. TCL NXTPAPER + T-Pen 2), el dedo ya **desplaza y hace zoom** en modo solo lápiz; antes quedaba bloqueado hasta alejar el lápiz. El lápiz apoyado o recién levantado sigue bloqueando la palma. Gracias a quien lo reportó (#11).

### Cambiado
- Flutter 3.50 (`material_ui`), Android Gradle Plugin 9.1.1, `googleapis` 19, `file_picker` 13, ML Kit 1.0 y `archive` 4.7.

### English

**Added**
- **Audio synced with your writing**: microphone button in the editor toolbar. While playing, writing that hasn't happened yet is faded and tapping a stroke with a finger jumps to that moment. Recordings travel in `.inklus` copies, Drive and the full backup.
- **Study cards with spaced repetition**: lasso-select the question → “Study card” (and the answer, if you want); review them in ⋮ → Note → Study with “Again / Good / Easy”.
- **New version notice**: the app checks GitHub once a day and offers to download the latest release's installer (can be turned off in Settings; also “Check for updates now”).
- **Tabs**: ⋮ → Note → “Open in tab” opens another note from the notebook; switch between them from the strip under the toolbar (up to 8).
- **Study tape** (tools menu): cover an answer and tap it with a finger to reveal or hide it again.
- **Links between pages**: lasso-select → “Link to page”; a finger tap jumps to that page (great for planners).
- **Notebook contents**: give pages a title and see them, along with bookmarked pages, in the “Contents” view of the pages panel.
- **Pen cursor**: when the pen is near, a circle with the pen's (or eraser's) size and colour shows under the tip.
- Per-tool **pen sensitivity** in the stroke options.
- **View → Ignore fingers while the pen is near** option to bring back strict palm rejection (translated into all 5 languages).
- Marketplace: 4 sticker packs, 2 template packs (printable planner, engineering/isometric/polar paper) and new palettes.

**Accessibility**
- With very large system text (200%) the editor toolbar, the library navigation and the theme selector no longer overflow.
- The “100 %” zoom button has the minimum touch size (48 dp) and the close button in “New notebook” is announced by TalkBack.
- Automated accessibility checks (labels and touch size) on the editor, library, Settings, Marketplace, Study and New notebook, plus golden tests for canvas painting.

**Fixed**
- A notebook's `.inklus` copy lost page bookmarks.
- With a pen **hovering** near the screen (e.g. TCL NXTPAPER + T-Pen 2), a finger now **scrolls and zooms** in pen-only mode; it used to be blocked until the pen moved away. A pen that is touching or was just lifted still blocks the palm. Thanks to the reporter (#11).

**Changed**
- Flutter 3.50 (`material_ui`), Android Gradle Plugin 9.1.1, `googleapis` 19, `file_picker` 13, ML Kit 1.0 and `archive` 4.7.

## [1.10.1] — 2026-11-06

### Corregido
- Los ajustes avanzados del trazo (presión, suavizado y estabilización) **se guardan por herramienta** y se conservan al salir de la nota y al reabrir la app (antes volvían a sus valores originales). Gracias a quien lo reportó (#10).
- El **bote de pintura** agrupaba mal los trazos conectados cuando el que los une iba antes en el orden de dibujo.
- Importar un `.inklus` dañado o con datos inesperados muestra el aviso de «archivo no válido» en vez de un error técnico.

### Añadido
- Botón **Restablecer ajustes** en las opciones de trazo (presión, suavizado y estabilizador vuelven a los valores de la herramienta), traducido a los 5 idiomas.

### Cambiado
- `googleapis` actualizado a la versión 17 y dependencias de CI al día.
- Más pruebas: operaciones aleatorias del lienzo, tormenta de punteros, archivos hostiles/corruptos y carga con 5.000 trazos.

### English

**Fixed**
- Advanced stroke settings (pressure, smoothing and stabilization) are now **saved per tool** and kept after leaving the note and reopening the app (they used to reset to their defaults). Thanks to the reporter (#10).
- The **paint bucket** grouped connected strokes incorrectly when the stroke joining them was earlier in drawing order.
- Importing a damaged or unexpected `.inklus` now shows the “invalid file” message instead of a technical error.

**Added**
- **Reset settings** button in stroke options (pressure, smoothing and stabilizer return to the tool's defaults), translated into all 5 languages.

**Changed**
- `googleapis` updated to version 17 and CI dependencies up to date.
- More tests: random canvas operations, pointer storm, hostile/corrupt files and a 5,000-stroke load test.

## [1.10.0] — 2026-11-01

### Añadido
- **Escritorio de verdad**: rueda del ratón para desplazar (Mayús = horizontal) y **Ctrl+rueda para zoom** bajo el cursor, gestos de **trackpad** (desplazar y pellizcar), botón central arrastrado = mover la página y **clic derecho = borrador**.
- **Atajos nuevos**: Ctrl+A seleccionar todo, Ctrl+X cortar, Ctrl+S guardar ahora, Ctrl+F buscar en la nota, F5/F11 modo presentación (Esc sale), `[` y `]` para afinar o engrosar la pluma.
- **AppImage mejor integrado**: icono de ventana, ventana con tamaño mínimo, entrada de menú con tipo MIME `.inklus` y apertura de archivos `.inklus` pasados como argumento (doble clic / «Abrir con»). El empaquetado vive en `linux/packaging/`.
- **Seis hojas nuevas**, dibujadas por código (sin imágenes, idénticas en pantalla y exportación): **Cornell**, **agenda semanal**, **calendario mensual**, **lista de tareas**, **storyboard** y **papel milimetrado** (infinito, 1 mm / 5 mm / 1 cm). Disponibles al crear cuaderno, al crear nota y en el selector de plantillas.
- **Accesibilidad**: el lienzo y las miniaturas de página tienen etiqueta para lectores de pantalla; test de la pantalla de creación con texto del sistema al 200 %.

- **Variante ligera** (`inklus-lite-arm64-v8a.apk`): sin reconocimiento de escritura (ML Kit), ~17 MB menos (45,7 → 28,8 MB). Se compila con `--dart-define=INKLUS_LITE=true`.
- **Modo ahorro** (Configuración): imágenes y caché más pequeñas para tablets y móviles modestos.
- **PDF en escritorio**: importar PDF para anotar ahora funciona también en Linux (PDFium).
- **Paquete `.deb`**, metadatos AppStream y descripciones fastlane (es/en) para tiendas libres.
- **Marketplace**: paquetes «Hojas con estructura», «Paleta accesible (daltonismo, Okabe-Ito)» y «Paleta de alto contraste».

### Cambiado
- Dependencias actualizadas dentro de sus rangos (archive, file_picker, pdf, printing…) y eliminada `cupertino_icons`, que no se usaba.

### English

**Added**
- **A real desktop experience**: mouse wheel scrolls (Shift = horizontal) and **Ctrl+wheel zooms** at the cursor, **trackpad** gestures (pan and pinch), middle-button drag pans the page and **right click erases**.
- **New shortcuts**: Ctrl+A select all, Ctrl+X cut, Ctrl+S save now, Ctrl+F search the note, F5/F11 presentation mode (Esc exits), `[` and `]` for a thinner/thicker pen.
- **Better integrated AppImage**: window icon, minimum window size, a menu entry with the `.inklus` MIME type, and `.inklus` files passed as an argument open on launch (double click / “Open with”). Packaging lives in `linux/packaging/`.
- **Six new sheets**, drawn in code (no images, identical on screen and in exports): **Cornell**, **weekly planner**, **monthly calendar**, **to-do list**, **storyboard** and **graph paper** (infinite, 1 mm / 5 mm / 1 cm). Available when creating a notebook, a note and in the template picker.
- **Accessibility**: the canvas and page thumbnails have screen-reader labels; the create-notebook screen is tested with system text at 200 %.
- **Lite build** (`inklus-lite-arm64-v8a.apk`): no handwriting recognition (ML Kit), ~17 MB smaller (45.7 → 28.8 MB). Built with `--dart-define=INKLUS_LITE=true`.
- **Battery & memory saver** (Settings): smaller images and cache for modest tablets and phones.
- **PDF on desktop**: importing a PDF to annotate now works on Linux too (PDFium).
- **`.deb` package**, AppStream metadata and fastlane descriptions (es/en) for free app stores.
- **Marketplace**: “Structured sheets”, “Accessible palette (colour-blind safe, Okabe-Ito)” and “High-contrast palette” packs.

**Changed**
- Dependencies updated within their ranges (archive, file_picker, pdf, printing…) and the unused `cupertino_icons` removed.

## [1.9.1] — 2026-10-20

### Cambiado
- **Borrador en vivo**: el trazo desaparece mientras pasas el borrador (un solo deshacer al soltar) y se interpola para no dejar huecos si el lápiz va rápido; los límites de la ruta se calculan una vez por movimiento, no por trazo.
- APK universal (32+64 bits) en las releases para móviles con userland de 32 bits sobre CPU arm64.

### Corregido
- Un triángulo rectángulo ya no se endereza como rectángulo (se exigen las 4 esquinas).
- El botón lateral del lápiz funciona como borrador aunque se reporte como primario o secundario.

### English

**Changed**
- **Live eraser**: strokes vanish while you erase (a single undo on release), interpolated so fast pen movement leaves no gaps; the eraser path bounds are computed once per move instead of once per stroke.
- Universal APK (32+64 bit) in releases for phones with a 32-bit userland on arm64 CPUs.

**Fixed**
- A right triangle is no longer straightened into a rectangle (all 4 corners are required).
- The stylus side button works as an eraser whether reported as primary or secondary.

## [1.9.0] — 2026-10-15

### Añadido
- **Portugués (Brasil), francés y alemán**: la app se traduce a cinco idiomas y sigue el del sistema (otro idioma → inglés).
- **Borrador temporal**: tras borrar con la herramienta de la barra se vuelve a la herramienta anterior (ajustable en el popover del borrador).
- Portadas con placa de título legible sobre cualquier color, barra del editor flotante, indicador de grosor en las plumas y respuesta táctil en las tarjetas.
- Archivos de comunidad: guía de contribución, código de conducta, seguridad y plantillas de issues/PR.

### Cambiado
- Enderezar figuras al mantener exige casi un segundo y un trazo largo: una pausa al escribir ya no se convierte en figura.
- Deshacer con toque de dos dedos está apagado por defecto (menú ⋮ → Ver).
- Interfaz sobre tokens de diseño (espaciados, radios, texto, sombras); objetivos táctiles de 48 dp y texto mínimo de 12 pt.

### Corregido
- Los últimos trazos ya no se pierden si la app pasa a segundo plano (se guarda al instante) y se avisa si el guardado falla (p. ej. disco lleno).
- Las notas guardan una versión de esquema (`schemaVersion`) para futuras migraciones.

### English

**Added**
- **Brazilian Portuguese, French and German**: the app is translated into five languages and follows the system language (anything else falls back to English).
- **Temporary eraser**: after erasing with the toolbar tool you go back to the previous tool (configurable in the eraser popover).
- Cover title plates readable on any color, a floating editor toolbar, a thickness indicator on pens and touch feedback on cards.
- Community files: contribution guide, code of conduct, security policy and issue/PR templates.

**Changed**
- Shape straightening on hold needs almost a second and a long stroke: pausing while writing no longer turns it into a shape.
- Two-finger-tap undo is off by default (⋮ menu → View).
- UI built on design tokens (spacing, radii, text, shadows); 48 dp touch targets and a 12 pt minimum text size.

**Fixed**
- The latest strokes are no longer lost if the app goes to the background (saved immediately), and a warning shows when saving fails (e.g. disk full).
- Notes now store a schema version (`schemaVersion`) for future migrations.

## [1.8.0] — 2026-10-01

### Añadido
- **Texto enriquecido en las cajas de texto**: negrita, cursiva, subrayado, alineación y 8 fuentes empaquetadas (Lato, Lora, Caveat, Oswald, Playfair Display, Pacifico, Indie Flower, Source Code Pro; licencias OFL en `third_party_licenses/`). El formato se aplica a la selección o a toda la caja, y se ve igual en el lienzo, en el editor y en las exportaciones.
- **Abrir `.inklus` desde fuera de la app (Android)**: desde Drive, Archivos o "Compartir", Inklus aparece como opción y el cuaderno o la nota se importan a la biblioteca.
- **Toda la app en español e inglés**: todas las pantallas y los mensajes de error están traducidos y siguen el idioma del sistema.
- **Figuras más precisas**: las rectas casi horizontales o verticales se ajustan al eje (±4°, resaltador ±8°) y el resaltador solo endereza rectas.

### Cambiado
- Rediseño de la creación de cuadernos, las portadas, el Marketplace y la hoja de plantillas.
- Errores visibles unificados (`AppError`): los servicios ya no devuelven texto de interfaz.
- Mejoras en la sincronización con Google Drive y en la importación de respaldos.

### Corregido
- Tocar la barra de formato de una caja de texto ya no llega a la página de debajo.
- Deshacer en cajas de texto: se registra una única acción por edición.
- CI: el escaneo de secretos ya no marca los cachés locales de graphify (ahora ignorados en git).

### English

**Added**
- **Rich text in text boxes**: bold, italic, underline, alignment and 8 bundled fonts (Lato, Lora, Caveat, Oswald, Playfair Display, Pacifico, Indie Flower, Source Code Pro; OFL licenses in `third_party_licenses/`). Formatting applies to the selection or the whole box and looks the same on the canvas, in the editor and in exports.
- **Open `.inklus` files from outside the app (Android)**: from Drive, Files or "Share", Inklus shows up as an option and the notebook or note is imported into the library.
- **Whole app in Spanish and English**: every screen and error message is translated and follows the system language.
- **More precise shapes**: nearly horizontal or vertical lines snap to the axis (±4°, highlighter ±8°) and the highlighter only straightens lines.

**Changed**
- Redesigned notebook creation, covers, the Marketplace and the templates sheet.
- Unified user-facing errors (`AppError`): services no longer return UI text.
- Improvements to Google Drive sync and backup import.

**Fixed**
- Tapping a text box's formatting bar no longer reaches the page underneath.
- Undo in text boxes: a single action is recorded per edit.
- CI: the secret scan no longer flags local graphify caches (now git-ignored).

## [1.7.0] — 2026-09-27

### Añadido
- **Desplazamiento continuo entre hojas**: las hojas fijas se apilan en vertical; al desplazarte pasas de una a otra sin saltos, y empezar a escribir en la de abajo la activa. Se puede desactivar en ⋮ → Ver.
- **Deshacer por página**: cambiar de página ya no borra lo que se podía deshacer.
- **Política de privacidad** (`docs/privacy.md`), enlazada desde Configuración junto al código fuente.
- **Registro de errores local**: los fallos se guardan solo en el dispositivo; Configuración → "Registro de errores" permite compartirlos o borrarlos. Sin analítica ni servicios de terceros.
- **Idiomas**: infraestructura de traducción (español/inglés). Los selectores de fecha y hora y los textos del sistema salen en español; Configuración ya está traducida (el resto de pantallas, en curso).
- **Pruebas de integración** (bienvenida → cuaderno → lápiz → guardado), también en la CI; guion de pruebas en dispositivo (`docs/testing.md`).
- **Releases**: las notas de cada release de GitHub salen del CHANGELOG y la CI comprueba que el tag coincide con la versión.

### Cambiado
- `CanvasController` dividido en partes (vista, selección, capas) sin cambiar su API.
- Rutas de datos en un único `AppPaths`; se quita el código de Drive y exportación del formato antiguo que ya no se usaba.
- Los recordatorios creados desde el editor se vinculan al cuaderno, igual que los de la pantalla de recordatorios.

## [1.6.0] — 2026-09-27

### Añadido
- **Lazo completo**: escalar, rotar, copiar, pegar y duplicar también imágenes y cajas de texto (antes solo trazos), con una sola acción de deshacer.
- **Revisiones de Google Drive en el historial de versiones**: la hoja "Historial de versiones" muestra las copias locales y las revisiones que Drive guarda de cada subida; se restauran igual (el estado actual se guarda antes). Las copias cifradas piden la contraseña.
- **Papelera de notas**: una nota borrada vuelve a su cuaderno al restaurarla (o a uno nuevo con el mismo nombre si el cuaderno ya no existe). Cada elemento muestra qué es, de dónde viene y cuántos días le quedan.

### Cambiado
- **Todas las pantallas con el mismo diseño**: papelera, recordatorios, estadísticas, lista de notas, bienvenida, etiquetas, carpetas inteligentes, opciones de trazo, capas y selector de plantillas usan los colores y medidas del tema (bien en claro y oscuro).
- Estadísticas rediseñadas: totales en tarjetas, rachas y un gráfico que se adapta al ancho.
- Bienvenida actualizada (un dedo desplaza en modo solo lápiz, herramientas arriba, notas locales).

### Corregido
- **Papelera**: borrar un cuaderno creaba entradas fantasma "Sin título" (sus notas) con fecha 31/12/1969; borrarlo definitivamente dejaba sus notas en la papelera; la purga automática de 30 días que anunciaba la pantalla no existía.
- **Recordatorios**: deslizar para borrar no borraba (y lanzaba un error de Flutter).
- Las hojas inferiores mostraban dos asas de arrastre.
- La rotación de una selección "derivaba" (el pivote se recalculaba en cada frame); asas de selección dibujadas y detectadas en el mismo sitio.
- Carpetas inteligentes: nombres de color erróneos ("Otro"); la paleta de portadas es única en toda la app.

## [1.5.0] — 2026-09-27

### Rendimiento
- **Desplazar y hacer zoom con páginas llenas**: durante el gesto el lienzo se dibuja desde una instantánea (un solo quad por frame) y solo se pintan en vivo las franjas que el gesto destapa; al soltar se repinta nítido. Antes se volvían a dibujar todos los trazos en cada frame.
- **Fotos en el lienzo a resolución de pantalla** (máx. 2560 px por lado): una foto de 12 MP pasa de ~48 MB a ~20 MB en memoria. Las exportaciones de alta resolución decodifican las imágenes a su resolución, página a página.

### Corregido
- **Pan infinito en hoja fija**: la hoja ya no se puede perder de vista (sus bordes se detienen a 48 px del borde de la pantalla).
- La exportación del cuaderno completo (PDF/PPTX) podía omitir imágenes de páginas no abiertas o desalojadas de la caché.
- Carpetas inteligentes: el efecto de toque de las opciones no se veía (quedaba tapado por el fondo de la hoja).

### Herramientas
- `tool/stress/stress_note_test.dart` genera un cuaderno de estrés (5.100 trazos + 10 fotos de 12 MP) para medir en un dispositivo.

## [1.4.3] — 2026-09-27

### Corregido
- **Fecha de guardado desfasada**: cada nota se escribía en disco con el `updatedAt` del guardado *anterior*, lo que podía hacer ganar a la copia equivocada en la sincronización con Drive. Las copias restauradas de Drive conservan su fecha original.
- **Importar una nota suelta** (copias `.inklus` de Drive o "copia .inklus" del editor) fallaba con "No es un cuaderno .inklus v2 válido": el formato se detecta por su contenido (`notebook.json` / `document.json`).
- **`.inklus` antiguo importado vacío**: la nota se guardaba fuera del cuaderno creado; ahora queda dentro, con un id nuevo.

### Rendimiento
- Crear, renombrar, duplicar o borrar una nota, y cambiar título/color/etiquetas de un cuaderno, ya **no leen ni reescriben todas las notas del cuaderno**.
- Las notas grandes (más de ~20.000 puntos) se codifican y escriben en otro isolate: el autoguardado no bloquea la escritura.

## [1.4.2] — 2026-09-26

### Añadido
- **Restaurar desde Drive** (Configuración): trae la versión más reciente de cada nota (*last-write-wins*) y reúne las que no existen en el dispositivo en el cuaderno "Recuperado de Drive".
- **Importación unificada**: un solo "Importar .inklus o respaldo" detecta el tipo por el contenido (cuaderno `.inklus` v1/v2 o respaldo completo `.zip`), incluidos los `.inklus` que Android renombra a `.zip`.

### Corregido
- **Cierre al abrir la app (release)**: R8 eliminaba `WorkDatabase_Impl` de WorkManager (Room la crea por reflexión); reglas `-keep` en `proguard-rules.pro`.
- **Inicio de sesión con Google** ("serverClientId must be provided"): `google_sign_in` 7 se inicializa una vez con el cliente web antes de cualquier llamada.
- **Sincronización colgada**: las peticiones a Drive expiran a los 60 s en vez de dejar el ☁️ "sincronizando" para siempre.
- **Pérdida de trabajo tras un cierre inesperado**: se elimina el intervalo de autoguardado configurable (hasta 30 min); cada cambio se guarda al instante.

### Cambiado
- **Nuevo icono**: plumilla estilográfica con trazo de tinta dorada sobre degradado azul (fuentes SVG en `assets/icon/`).
- **Configuración rediseñada** con el sistema de diseño (componentes compartidos en `ui/widgets/page_scaffold.dart`) y versión visible de la app.

## [1.4.0] — 2026-09-26

### Añadido
- **Editor rediseñado**: barra superior única, opciones de cada herramienta en popovers, panel lateral de páginas, indicador de página y zoom compactos.
- **Plumas favoritas** (3 + resaltador) con color y grosor propios y colores recientes.
- **Rechazo de palma** completo: lápiz apoyado/cerca (hover), ventana de gracia, tamaño de contacto; modo *solo lápiz* automático y desplazamiento con un dedo; botón lateral del S-Pen = borrador.
- **Regla y transportador** usables: tamaño fijo, cm/mm de la hoja, ángulo en vivo, arrastre y rotación con los dedos, trazo pegado al borde / arco.
- **Lazo** para trazos, imágenes y textos: mover, eliminar, recolorear, cambiar grosor, duplicar y convertir a texto.
- **Borrador** con modos parcial / trazo completo / solo resaltador.
- **Figuras**: mantener para enderezar, triángulo y elipse.
- **Puntero láser**, **lupa** que sigue al lápiz.
- **Texto enriquecido**: negrita, cursiva, subrayado, alineación, familia, tamaño.
- **Búsqueda** en todas las notas (texto y escritura reconocida), sin acentos, desde la biblioteca.
- **Marcadores de página**, ir a página, atajos de teclado.
- **Importar PDF para anotar** (una página de la nota por página del PDF).
- **Historial de versiones local** y **modo nocturno de escritura**.
- **Biblioteca** nueva: navegación lateral, favoritos, recientes, vista cuadrícula/lista.
- **Marketplace** de paquetes gratuitos (plantillas, paletas, stickers) con verificación sha256.
- Licencia **GPL-3.0-or-later**.

### Corregido
- Exportaciones y miniaturas recortadas (solo salía un cuarto de la hoja).
- Hoja fija desplazada al abrir y margen del rayado en el centro.
- Pantalla que dejaba de responder al tacto tras mover una selección con el lápiz.
- Doble toque con la goma del lápiz que borraba la página sin poder deshacer.
- Rectángulos detectados abiertos (sin el cuarto lado) y óvalos forzados a círculo.
- Pérdida de capa/figura/ajustes al pegar, transformar o rellenar; orden de trazos al deshacer.
- Respaldo local que no incluía cuadernos ni notas; escrituras no atómicas; zip-slip.

### Cambiado
- Sistema de diseño central (tema, tokens, colores); tema claro/oscuro recordado.
- Rendimiento del lienzo: culling, cachés por trazo, trazo activo O(1), nivel de detalle en plantillas.
