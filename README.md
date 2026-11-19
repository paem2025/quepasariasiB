# ¿Qué pasaría si…?
Sistema declarativo de negociación de planes grupales.

## Qué permite hacer
Armar una juntada con catálogo y precios editables, cargar gustos y alimentación
por invitado, y explorar distintos presupuestos sin perder el acuerdo original.
El motor Prolog encuentra compras y repartos, explica conflictos, busca revisiones
mínimas y compara lo que se gana o sacrifica entre acuerdos.

## Iniciar
Requisitos: Java 21, Maven, Node.js con npm y SWI-Prolog.
Desde backend/:
    $env:PROLOG_EXECUTABLE = 'C:\Program Files\swipl\bin\swipl.exe'
    mvn spring-boot:run
Desde frontend/:
    npm install
    npm run dev
Abrir http://127.0.0.1:5173. El proxy Vite envía /api al puerto 8080.
Iniciar backend desde backend/. PROLOG_SCRIPT permite indicar otra ruta a principal.pl.
CATALOGO_PATH permite indicar otra ubicación del catálogo persistente.

## Recorrido
1. Cargar nombre, invitados, productos, cantidades, gustos y condiciones.
2. Pulsar Cargar juntada y explorar.
3. Ingresar la vaquita, elegir prioridad y opcionalmente máximo de cambios.
4. Revisar qué productos y cantidades se mantienen fijos en esa consulta.
5. Consultar, comparar recomendaciones y desplegar diagnósticos o acuerdos.
6. Si se ofrece una revisión, autorizarla y volver a consultar: no se aplica sola.
7. Comparar hasta seis consultas guardadas en el historial.

El historial distingue presupuesto, criterio, límite de cambios, opcionales y
productos fijos. Al recuperar un resultado restaura esas condiciones. Cambiar
controles oculta la respuesta anterior hasta volver a consultar. El acuerdo
original no cambia. Un nuevo acuerdo cargado reinicia el historial.
El borrador queda en localStorage; consultas y acuerdo cargado duran la sesión.

## Las tres prioridades
- satisfaccion: más primeras preferencias; luego menos productos modificados y costo.
- cambios: menos productos modificados; luego más primeras preferencias y costo.
- costo: menos costo; luego más primeras preferencias y menos modificaciones.

Agregar, quitar o cambiar la cantidad de un producto cuenta una vez. Sustituir
un producto por otro cuenta como dos productos modificados. Esto se calcula
sobre los totales finales, después de unificar productos repetidos.
maxCambios limita esa cantidad entre 0 y 40; null significa sin límite.

## Conflictos mínimos comprobados
Si no hay acuerdo, se comprueba primero si existe alguna solución manteniendo
solo las condiciones obligatorias: porciones, dietas, rechazos y sin gluten.
Si ni siquiera esa base tiene solución, se informa su inviabilidad en el espacio
modelado. No se ofrecen revisiones de dietas ni alimentos rechazados.

Si la base es viable, la eliminación de condiciones identifica un núcleo
incompatible mínimo por inclusión entre presupuesto, bloqueos, conservación de
opcionales y límite de cambios. No equivale al núcleo de menor cardinalidad.
Cada condición del núcleo incluye un plan testigo que demuestra que al retirarla
el resto del núcleo deja de ser incompatible. Las condiciones que no están en
el núcleo no intervienen en esos testigos. Puede haber otros conflictos.

## Revisión mínima autorizable
Se buscan conjuntos de condiciones negociables a liberar, por cantidad creciente,
conservando la vaquita. Se muestran hasta tres revisiones del primer tamaño que
permite una solución. Esto prueba cardinalidad mínima del conjunto de condiciones
liberadas, no de los productos modificados. La compra testigo solo demuestra
viabilidad; al autorizar y consultar se vuelven a ordenar todos los acuerdos.
Los botones únicamente preparan los controles; el usuario ejecuta la nueva consulta.

## Presupuesto mínimo
Cuando no hay compra dentro de la vaquita, se calcula por búsqueda binaria el
mínimo de dinero en centavos, manteniendo las demás condiciones de esa consulta.
El resultado incluye una compra testigo, el aumento y el presupuesto entero a
cargar. No prioriza satisfacción: busca el mínimo de dinero. Si la imposibilidad
persiste sin límite de dinero, no propone aumentar como si eso bastara.

## Comparación de acuerdos
Un plan domina a otro si no cuesta más, satisface al menos tantas primeras opciones
y no cambia más productos, mejorando estrictamente al menos una métrica.
Se calcula la frontera completa de métricas no dominadas sobre las compras válidas
del espacio generado. Se conserva una compra representativa por combinación de
métricas. Se muestran hasta doce combinaciones (extremos de costo incluidos) y se
informa cuántas hay en total. No se presenta esa muestra como la lista completa
cuando hay más de doce. Se pueden desplegar listas y repartos de cada acuerdo.

## Catálogo, kilos y alimentación
Productos y precios permite agregar, quitar y editar. Se guarda en datos/catalogo.json,
con control de versión para evitar sobrescribir otra edición. Guardar reinicia el
acuerdo cargado y sus consultas. Las consultas con una versión vieja devuelven 409.
Hay hasta 40 productos y 6 comidas; un pedido admite 12 productos diferentes.
Precio por unidad de venta: pollo y chorizos se cargan por kg; no se incluye pan en
chorizos. Se admiten pasos de 0,25; 0,5 o 1, según producto. El rendimiento indica
personas por unidad de venta. Las capacidades se redondean a porciones completas.
El catálogo inicial tiene 14 productos y precios ficticios que se editan manualmente.

Cada invitado puede preferir, aceptar o rechazar cada comida y ser sin restricción,
vegetariano o vegano. Vegetariano admite productos vegetarianos o veganos; vegano
solo productos veganos. Lo sin clasificar no se considera apto para esas condiciones.
Las dietas por invitado solo se evalúan en la comida principal. Bebidas, postres y
extras siguen siendo grupales. Los atributos no certifican ingredientes ni
contaminación cruzada, y no constituyen recomendaciones de consumo.

## Espacio de búsqueda y límites de las garantías
Las garantías de mínimo, inviabilidad y dominancia se refieren exclusivamente
al catálogo, rendimientos y cantidades generadas por este modelo, no a todas las
compras posibles en el mundo real. Stock ilimitado; sin cotizaciones automáticas.
Con perfiles, se combinan los tipos de comida del catálogo: cantidades originales
y compras que cubren entre cero y el número de invitados, redondeadas al paso de
compra. Para cada compra se busca un reparto que maximiza primeras preferencias.
Sin perfiles, se sustituyen líneas dentro de su categoría conservando sus porciones
o completando un déficit. Bebidas y postres también siguen este espacio por líneas;
no se exploran todas las reducciones o mezclas arbitrarias de sus cantidades.
Los extras no cubren comida. No se agrega alcohol en una línea sin alcohol.
Si no se permite quitar opcionales se exige postre suficiente cuando se había
seleccionado, y se conservan los extras. Los bloqueos siempre fijan cantidad exacta.
Límites: 1–20 personas, presupuesto $1–$1.000.000 y cantidades por línea hasta 30.
La consulta lógica completa tiene 45 segundos de límite. Si lo supera devuelve
504 sin una conclusión de inexistencia ni garantía de mínimo basada en una búsqueda
incompleta. La API espera hasta 50 segundos al proceso lógico.

## Arquitectura
- frontend/src/main.jsx: carga, escenarios, historial y conexión con API.
- frontend/src/Negociacion.jsx: controles, diagnóstico, autorizaciones y comparación.
- frontend/src/CatalogoEditor.jsx: productos y precios.
- backend/: Spring Boot valida y pasa un catálogo actual a Prolog por JSON, sin shell.
- prolog/catalogo.pl: datos iniciales para pruebas; se reemplazan con catálogo JSON en la API.
- prolog/reglas.pl: cantidades, cobertura y generación por líneas.
- prolog/preferencias.pl: generación de mezclas y reparto por persona con CLP(FD).
- prolog/negociacion.pl: condiciones, ranking, diagnósticos, revisiones y Pareto.
- prolog/escenarios.pl: coordinación del análisis y respuesta.
- prolog/principal.pl: entrada y salida JSON UTF-8.

## Pruebas y compilación
Desde la raíz:
    & 'C:\Program Files\swipl\bin\swipl.exe' -q -s prolog/pruebas.pl -g run_tests -t halt
Incluye pruebas_negociacion.pl: 65 pruebas aprobadas.
Desde backend/: mvn package
Desde frontend/: npm run build
Con ambos servidores encendidos y catálogo inicial, desde frontend/: npm run test:flow

La prueba de flujo usa un DOM simulado con React contra la API real. Comprueba
carga, conflicto, autorización, nueva consulta, comparación, historial con igual
presupuesto y distintas condiciones, y cambios de prioridad. No modifica el catálogo.
No sustituye una inspección visual del navegador; esa revisión sigue pendiente.
Backend y frontend compilan. Auditoría npm: cero vulnerabilidades detectadas al
instalar la dependencia de pruebas. Se verificó la API con revisiones autorizadas,
criterios inválidos y un ejemplo de seis participantes con dietas mezcladas.

## Demo para la clase
Usar Ejemplo de negociación: seis personas, 3 kg de asado fijos y 2 gaseosas fijas.
Cargar la juntada y consultar con $19.000. Con el catálogo inicial:
- El acuerdo cuesta $42.000.
- Liberar un solo bloqueo no alcanza.
- Se deben autorizar dos condiciones para recuperar una compra de $18.200.
- Mantener ambos bloqueos requiere $42.000.
Después autorizar la propuesta y volver a consultar. Mostrar que dietas y rechazos
no aparecen como condiciones negociables. Otro ejemplo compara prioridad costo
frente a cambios, con $50.000, asado y agua negociables.

## API
GET /api/catalogo: lista y encabezado X-Catalogo-Version.
PUT /api/catalogo: {"productos":[...],"version":"valor del encabezado"}.
GET /api/salud: disponibilidad HTTP.
POST /api/pedidos/evaluar: ejemplo
{"personas":6,"presupuesto":19000,"sinGluten":false,"permitirQuitar":true,"criterio":"cambios","maxCambios":null,"items":[{"producto":"asado","cantidad":3,"fijo":true},{"producto":"gaseosa","cantidad":2,"fijo":true}],"invitados":[]}
versionCatalogo opcional detecta consultas con precios viejos. Cada invitado tiene
nombre, dieta y gustos, un mapa con una entrada por comida. Al omitir criterio se
usa satisfaccion; al omitir maxCambios no se limita la cantidad de modificaciones.

## Preparación académica
La propuesta hasta 3.5 sigue siendo un documento separado, sin resultados de desarrollo.
Revisar con la cátedra el uso de CLP(FD). La explicación de conflictos usa eliminación
por inclusión y consultas de factibilidad; no se afirma implementar QuickXplain.

Validación de escala: el máximo admitido es 20 personas. `npm run test:20` (en frontend, con ambos servidores activos) comprueba presupuestos, dietas, bloqueos, 12 productos y datos inválidos. `prolog/pruebas_20.pl` compara el optimizador con enumeración exhaustiva en casos pequeños. Las listas grandes sin gustos se resuelven por categorías con descarte por dominancia. En consultas con gustos y seis o más productos o siete perfiles distintos se presentan recomendaciones exactas y una muestra explícita de acuerdos no dominados; no se cuenta el total de compras ni de puntos Pareto.
