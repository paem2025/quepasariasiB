# ¿Qué pasaría si…?

Sistema declarativo de negociación de planes grupales.

## Qué permite hacer

Armar una juntada con catálogo y precios editables, cargar gustos y alimentación por
invitado y explorar presupuestos sin perder el acuerdo original. Prolog busca compras
y repartos compatibles, compara opciones y explica qué condiciones impiden un acuerdo.
También analiza cuánto dinero adicional haría falta y, cuando corresponde, qué parte
del grupo puede cubrirse con la vaquita disponible.

## Repositorios e instalación

El repositorio de backend contiene `backend/`, `prolog/`, `datos/` y la documentación.
El de frontend se clona dentro de `frontend/`, carpeta ignorada por el repositorio padre.

```powershell
git clone https://github.com/paem2025/quepasariasiB.git que-pasaria-si
Set-Location que-pasaria-si
git clone https://github.com/paem2025/quepasariasiF.git frontend
```

Requisitos: Java 21, Maven, Node.js con npm y SWI-Prolog. Desde `backend/`:

```powershell
$env:PROLOG_EXECUTABLE = 'C:\Program Files\swipl\bin\swipl.exe'
mvn spring-boot:run
```

En otra terminal, desde `frontend/`:

```powershell
npm ci
npm run dev
```

Abrir http://127.0.0.1:5173. El proxy Vite envía `/api` al puerto 8080. El backend
debe iniciarse desde `backend/` para usar sus rutas predeterminadas. `PROLOG_SCRIPT`
permite indicar otra ruta a `principal.pl`; `CATALOGO_PATH` permite usar otro catálogo,
por ejemplo uno temporal para pruebas.

## Recorrido

1. Cargar nombre, invitados, productos, cantidades, gustos y condiciones, o elegir
   un ejemplo preparado que usa el catálogo actual.
2. Pulsar **Cargar juntada y explorar**.
3. Ingresar cuánto puede aportar cada persona; el total se calcula multiplicando por
   la cantidad de invitados. Elegir prioridad y, opcionalmente, máximo de cambios.
4. Revisar qué productos y cantidades deben mantenerse fijos.
5. Consultar: al terminar el cálculo se abre directamente el resultado en una ventana.
6. Ver si alcanza, elegir una opción y revisar su costo, sobrante, compra y cambios.
   Los escenarios con otro aporte o menos asistentes se abren por separado. El detalle
   empieza por la lista de compras; el reparto y los cambios tienen sus propias vistas.
   Al volver se conserva la opción seleccionada.
7. Si se ofrece una revisión, preparar los controles y volver a consultar.
   No se modifica ninguna condición automáticamente.
8. Comparar hasta seis consultas guardadas en el historial.

El historial distingue presupuesto, criterio, límite de cambios, opcionales y productos
fijos. Recuperar un resultado restaura esas condiciones. Cambiar controles oculta la
respuesta anterior hasta reconsultar. Un nuevo acuerdo reinicia el historial. El borrador
queda en `localStorage`; consultas y acuerdo cargado duran la sesión.

## Las tres prioridades

- `satisfaccion`: más primeras preferencias; después menos productos modificados y menor costo.
- `cambios`: menos productos modificados; después más primeras preferencias y menor costo.
- `costo`: menor costo; después más primeras preferencias y menos modificaciones.

Agregar, quitar o cambiar la cantidad de un producto cuenta una vez. Sustituir uno
por otro cuenta como dos modificaciones. Se comparan los totales finales por producto
con el acuerdo original. `maxCambios` es un entero no negativo; `null` significa sin
límite adicional. Internamente, el número de productos del catálogo acota las modificaciones.

## Conflictos y revisiones

Si no hay acuerdo, se comprueba primero si existe una solución manteniendo solo las
condiciones obligatorias: porciones, dietas, rechazos y sin gluten. Si esa base es
inviable, no se propone negociar dietas ni alimentos rechazados.

Si la base es viable, se busca por eliminación un núcleo incompatible mínimo por inclusión
entre presupuesto, bloqueos, conservación de opcionales y límite de cambios. No equivale
al núcleo de menor cardinalidad. Cada condición incluye un plan testigo que demuestra
que, al retirarla, el resto de ese núcleo deja de ser incompatible. Los testigos no
tienen por qué cumplir las condiciones externas al núcleo.

Las reparaciones buscan conjuntos de condiciones negociables a liberar, por cantidad
creciente, manteniendo la vaquita. Se ofrecen hasta tres revisiones del primer tamaño
que permite una solución. Esto prueba el mínimo número de condiciones liberadas, no
el mínimo número de productos modificados. La compra testigo demuestra viabilidad;
al autorizar y consultar se vuelve a optimizar según la prioridad elegida.

## Más presupuesto y cobertura parcial

Cuando no alcanza, se calcula el mínimo de dinero en centavos manteniendo las demás
condiciones. Se usan consultas de factibilidad y optimización del costo; el motor
CLP(FD) fija objetivos mediante búsqueda binaria sobre cotas. La propuesta incluye
una compra testigo y el presupuesto entero necesario para reconsultar. La interfaz
redondea hacia arriba el aporte por persona a pesos enteros y muestra cuánto debe sumar
cada uno, el total reunido y cualquier diferencia de redondeo respecto del costo mínimo.
El costo de la compra conserva sus centavos.
Si el problema persiste sin el límite de dinero, no se ofrece aumentar como solución.

Si ya hay una compra viable, la consulta adicional de mejora busca una opción superior
según los criterios modelados con más dinero. Tiene un límite propio de tres segundos:
si se agota, no se afirma que no existan mejoras.

La cobertura parcial es un escenario separado: informa a cuántos asistentes se puede
cubrir y quiénes quedan fuera. No se presenta como un acuerdo válido para todo el grupo
ni elimina invitados del plan original. Debe leerse junto con el estado de esa búsqueda
y las condiciones que mantiene. Conserva la misma vaquita total: no descuenta los
aportes de quienes quedarían fuera. Las cantidades fijas tampoco se reducen.

## Comparación de acuerdos

Un plan domina a otro si no cuesta más, satisface al menos tantas primeras opciones
y no modifica más productos, mejorando estrictamente alguna de esas métricas.
Se agrupan compras que comparten las tres métricas.

Sin gustos individuales, la programación dinámica conserva la frontera completa de
métricas del espacio modelado. Con perfiles, la comparación es completa en casos pequeños;
se entrega una selección explícita con más de seis comidas, seis o más líneas originales
o siete o más perfiles alimentarios distintos. Se muestran hasta doce perfiles de acuerdo
y se informa el total o que es una selección. Las recomendaciones se obtienen por
optimización exacta según la prioridad; no se enumeran todas las compras en pantalla.

Con perfiles y más de seis comidas, explorar representantes adicionales tiene tres segundos. Si se
agota, se informa `comparacionTiempoAgotado` y se conserva la comparación entre las
recomendaciones calculadas. No se debe interpretar esa selección como la frontera completa
ni como una prueba de dominancia global de cada compra incluida.

## Catálogo, kilos y alimentación

**Productos y precios** permite agregar, quitar y editar. Se guarda en `datos/catalogo.json`
con control de versión para evitar sobrescribir otra edición. Guardar reinicia el acuerdo
y sus consultas. Consultar con una versión anterior devuelve HTTP 409.

Se ampliaron los antiguos topes de 40 productos, seis comidas y doce líneas originales:
actualmente no se impone un máximo fijo de variedad ni de líneas por pedido. Esto amplía
los datos admitidos, pero no garantiza un tiempo de respuesta para cualquier catálogo.
El límite de asistentes sigue siendo veinte.

El precio se carga por unidad de venta, en pesos enteros. Pollo y chorizos se venden
por kg en el catálogo de referencia; los chorizos no incluyen pan. Se admiten pasos de
0,25, 0,5 o 1 según el producto. El rendimiento expresa personas por unidad de venta;
las capacidades se redondean hacia abajo a porciones completas. Los extras rinden cero
porciones. El catálogo debe conservar al menos una comida y una bebida.

Cada invitado puede preferir, aceptar o rechazar cada comida y tener alimentación sin
restricción, vegetariana o vegana. Vegetariano admite productos vegetarianos o veganos;
vegano solo veganos. Sin clasificar no se considera apto para esas dietas. Las dietas
individuales cubren la comida principal; bebidas, postres y extras siguen siendo grupales.
Sin gluten es una condición global basada en el atributo del catálogo. Los atributos
no certifican ingredientes ni contaminación cruzada. Los precios se cargan manualmente;
no son cotizaciones automáticas.

## Espacio de búsqueda y límites

Las garantías se refieren al catálogo y cantidades generadas por el modelo. Las comidas
pueden combinarse, agregarse, quitarse o reducirse, con o sin gustos individuales. Para
cada producto se considera cero, su cantidad original y las cantidades mínimas que cubren
entre una y el número de personas, redondeadas al paso de compra. No se obliga a conservar
las porciones de cada comida original si sobran. Un producto fijo mantiene su cantidad
exacta; otras comidas pueden complementar lo que falte.

Sin perfiles, Prolog usa programación dinámica: por cada capacidad cubierta (hasta el
total de asistentes) y cantidad de cambios conserva las tres compras distintas de menor
costo. Esto permite obtener las tres recomendaciones y la frontera de métricas sin
inventar gustos ni asignaciones personales. Con perfiles, CLP(FD) busca un reparto
compatible que optimice primeras preferencias. Una comida original sobrante puede
conservarse aunque nadie la elija, siempre que respete las condiciones globales; no se
asigna a quienes la rechazan ni se agregan cantidades nuevas de una comida que nadie acepta.

Bebidas y postres también se combinan por producto: se puede reducir una cantidad
no fijada o quitar productos redundantes, manteniendo la cobertura exigida. Se usan
los mismos pasos de compra y cantidades mínimas por cobertura que en las comidas.
Los candidatos son los productos originales y los reemplazos admitidos desde una
línea no fijada de esa categoría. Por eso no aparece una categoría que no estaba
seleccionada ni una bebida con alcohol nueva si ninguna línea flexible la permite.
Si no se permite quitar opcionales, se exige postre suficiente cuando se había seleccionado
y se conservan extras. Un bloqueo fija la cantidad original exacta.

Se admiten 1–20 personas, presupuesto entero de $1–$1.000.000 y cantidades positivas por
producto hasta 30, tanto al cargar como en las compras propuestas, ajustadas al paso de compra. Cada producto admite precio entero entre
$1 y $1.000.000 y rendimiento de hasta 30 porciones por unidad. Se modela stock ilimitado.

La consulta lógica completa tiene 45 segundos de límite; la API espera hasta 50 segundos
al proceso. La API admite una consulta del motor a la vez; una segunda recibe HTTP 429 con un mensaje para reintentar, sin quedar en una cola indefinida. Si la búsqueda principal excede su tiempo, devuelve HTTP 504 sin afirmar
inexistencia ni optimalidad de una búsqueda incompleta. Veinte asistentes es un límite
de entrada, no una garantía de resolución para cualquier combinación.

En grupos grandes o con muchas opciones, las tres recomendaciones principales se
optimizan antes de explorar acuerdos adicionales para comparar. Esa exploración
opcional tiene un límite de tres segundos y se informa como parcial; que se corte
no convierte un cálculo principal correcto en un fallo ni afirma que la frontera
comparativa esté completa.

## Qué muestran las dos trazas

- **Cómo llegamos a este resultado** abre una explicación opcional de hasta cinco pasos:
  punto de partida, condiciones, conclusión y otros escenarios comprobados. Se arma
  únicamente con datos guardados por el motor; no representa el orden de ejecución ni
  cada intento interno. Compra, personas y cambios se consultan por separado.
- **Registro técnico de Prolog**, dentro de Más detalles y diagnóstico, muestra eventos
  instrumentados de ejecución: fases,
  consultas de factibilidad, cotas y tiempos. Conserva hasta 600 eventos e informa
  los omitidos. Los contadores corresponden a operaciones registradas, no a todas
  las combinaciones matemáticamente posibles.

La explicación no retrasa la apertura del resultado. Las reglas y restricciones
proceden de Prolog; React organiza la presentación y el recorrido opcional.

## Arquitectura

- `frontend/src/main.jsx`: carga, escenarios, historial y API.
- `frontend/src/Negociacion.jsx`: condiciones, diagnóstico y comparación.
- `frontend/src/CatalogoEditor.jsx`: catálogo editable.
- `frontend/src/ResultadoSimple.jsx`: resultado, opción elegida y escenarios separados.
- `frontend/src/DetalleAcuerdo.jsx`: compra, reparto y cambios con paginación.
- `frontend/src/CerebroProlog.jsx` y `frontend/src/Traza.jsx`: explicación breve y registro técnico.
- `backend/`: Spring Boot valida y envía JSON a un proceso SWI-Prolog, sin shell.
- `prolog/catalogo.pl`: referencia para pruebas; la API suministra el catálogo JSON.
- `prolog/reglas.pl`: cantidades por producto, cobertura y opciones de extras.
- `prolog/preferencias.pl` y `prolog/personal_fd.pl`: compatibilidad, reparto y CLP(FD).
- `prolog/grupal_dp.pl`: compras sin perfiles mediante estados de capacidad, costo
  y cambios para comida, bebida y postre, combinados con los extras.
- `prolog/negociacion.pl`: ranking, conflictos, reparaciones y comparación.
- `prolog/mejoras.pl` y `prolog/cobertura.pl`: más presupuesto y cobertura parcial.
- `prolog/traza.pl`: eventos observados y selección explicativa de compras.
- `prolog/escenarios.pl` y `prolog/principal.pl`: coordinación y entrada/salida JSON UTF-8.

## Pruebas y compilación

Desde la raíz, cargar explícitamente las suites de Prolog:

```powershell
& 'C:\Program Files\swipl\bin\swipl.exe' -q -g "load_files(['prolog/pruebas.pl','prolog/pruebas_20.pl','prolog/pruebas_negociacion.pl','prolog/pruebas_cobertura.pl','prolog/pruebas_traza.pl','prolog/pruebas_grupal.pl','prolog/pruebas_mejoras.pl','prolog/pruebas_cantidades.pl']),run_tests,halt"
```

Incluyen comparaciones con enumeración exhaustiva en casos pequeños, conflictos,
reparaciones, preferencias, cobertura y trazas. Algunas pruebas son parametrizadas:
el total de declaraciones no equivale al total de casos ejecutados. Los informes
históricos de `documentacion/` no sustituyen una prueba de la versión actual.

Desde `backend/`, ejecutar `mvn package`, `node tests/api.test.cjs` y `node tests/proceso.test.cjs`. Esta última comprueba concurrencia, respuestas inválidas, limpieza y recuperación después de un timeout real de 50 segundos, incluso cuando el motor no lee una entrada grande. La prueba de API
usa un servidor y un catálogo temporales; permite indicar `JAVA_HOME` y
`PROLOG_EXECUTABLE`. Desde `frontend/`:

```powershell
npm run build
node tests/ui-regresiones.test.cjs
node tests/catalogo-cantidad.test.cjs
node tests/fronteras-ui.test.cjs
node tests/detalle-acuerdo.test.cjs
node tests/variedad.test.cjs
node tests/variedad-api.test.cjs
npm run test:optimizer
npm run test:group
npm run test:results
npm run test:integration
```

La variedad se comprueba con catálogos sintéticos: veinte invitados, veinte comidas,
más de cuarenta productos y más de doce líneas. La prueba de variedad por API levanta
su propio backend y catálogo temporal. Requiere el JAR compilado y las rutas de Java
y SWI-Prolog indicadas en ese script. No reemplaza los productos del usuario.

`test:optimizer` compara las tres prioridades y el presupuesto mínimo con una enumeración independiente de compras y repartos en casos pequeños. `test:group` contrasta las compras sin perfiles con una enumeración independiente: tres recomendaciones, presupuesto mínimo, cobertura parcial, equivalencia con perfiles que aceptan todo y un catálogo amplio para veinte personas. Incluye regresiones de compras sobredimensionadas y reducción o mezcla de bebidas y postres. `test:integration` crea su propio servidor con una copia del JAR y un catálogo de referencia temporal; ejecuta las suites de interfaz, claridad de resultados, negociación y veinte invitados, además del oráculo grupal, sin cambiar los productos del usuario. También comprueba identificadores de productos que coinciden con campos del perfil, conservación de invitados y recuperación ante respuestas inválidas. Requiere el JAR compilado y admite `JAVA_EXECUTABLE`, `JAVA_HOME` y `PROLOG_EXECUTABLE`. El informe de veinte personas se guarda en la carpeta temporal del sistema o en `WHATIF_REPORT`.

Para repetir solo una suite con el mismo aislamiento: `npm run test:integration -- negociacion.test.cjs`.

Con backend y frontend activos, las pruebas de flujo usan un DOM simulado contra la API
real; requieren los productos de referencia que usan sus casos:

```powershell
npm run test:flow
node tests/cerebro.test.cjs
node tests/ejemplos.test.cjs
node tests/diagnostico.test.cjs
npm run test:20
```

`test:20` recorre presupuestos, dietas, bloqueos, prioridades y entradas inválidas y
escribe su informe en `documentacion/Pruebas 20 personas.json`. `WHATIF_REPORT` permite
elegir otro destino sin sobrescribir informes históricos. `WHATIF_URL` permite indicar
la API directamente (por ejemplo, http://127.0.0.1:8080) en las pruebas de integración. Los tiempos dependen
del catálogo y del equipo. Estas comprobaciones no sustituyen una inspección visual.

## Demo para la clase

Ensayar con el mismo catálogo que se presentará y conservar una copia. No memorizar
importes: se calculan con los precios y rendimientos actuales.

1. **Tres amigos, distintos gustos**: acuerdo original, perfiles y compra.
2. Vaquita suficiente: qué recibe cada persona y cuánto se gasta.
3. Menos dinero: qué cambia y qué alternativas quedan.
4. Otra prioridad: explicar satisfacción, costo, cambios y desempates.
5. **Una mesa para todos**: dietas y preferencias individuales.
6. **El asado no se toca**: conflicto, reparación disponible y reconsulta autorizada.
7. Más presupuesto o cobertura parcial en un caso que los ofrezca.
8. **La juntada de veinte**: un caso del alcance previamente verificado.
9. Relacionar la pantalla con una regla y una restricción CLP(FD).

Si se editó o eliminó un producto requerido por un ejemplo, la interfaz lo explica.
Un presupuesto sugerido es una proporción del acuerdo, no una garantía de viabilidad.

## API

- `GET /api/catalogo`: lista y encabezado `X-Catalogo-Version`.
- `PUT /api/catalogo`: `{ "productos": [...], "version": "valor del encabezado" }`.
- `GET /api/salud`: disponibilidad HTTP; no ejecuta una consulta de Prolog.
- `POST /api/pedidos/evaluar`: pedido, perfiles, condiciones y versión del catálogo.

Ejemplo con productos del catálogo de referencia:

```json
{"personas":6,"presupuesto":19000,"sinGluten":false,"permitirQuitar":true,"criterio":"cambios","maxCambios":null,"items":[{"producto":"asado","cantidad":3,"fijo":true},{"producto":"gaseosa","cantidad":2,"fijo":true}],"invitados":[]}
```

`versionCatalogo` es opcional para clientes directos; el frontend lo envía para detectar
precios anteriores. Si se usan perfiles, debe haber uno por persona con nombre, dieta
y gustos para todas las comidas. Omitir `criterio` usa satisfacción; omitir `maxCambios`
no limita adicionalmente las modificaciones. `minimoCambios` solo contiene un valor
cuando el mínimo global fue comprobado; `null` indica que no se informa ese mínimo.

## Preparación académica

La propuesta hasta 3.5 es el documento ya entregado y se conserva como tal. La ampliación
de variedad y las funciones posteriores se presentan como evolución de esa propuesta.
`DEFENSA.md` describe el recorrido y las distinciones que hay que explicar. El núcleo
mínimo se obtiene por eliminación y consultas de factibilidad; no se afirma implementar
QuickXplain. Acordar con la cátedra el uso de CLP(FD) y poder explicar las reglas utilizadas.
