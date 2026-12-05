# Guía de defensa de ¿Qué pasaría si…?

## Idea y relación con la propuesta

El sistema ayuda a un grupo a pasar de la compra que quería hacer a una compra posible
con el dinero disponible, respetando gustos y condiciones alimentarias. El resultado
explica qué se compra, cuánto cuesta, qué recibe cada persona y qué cambió.

La preentrega hasta 3.5 se conserva como documento entregado. La defensa debe mostrar
cómo se cumplen sus objetivos y distinguir las ampliaciones posteriores: mayor variedad
de productos, ejemplos precargados y explicación visual de resultados. La cobertura
parcial forma parte del alcance propuesto en la preentrega.
El máximo de asistentes sigue siendo veinte. Ampliar variedad no garantiza resolver
cualquier catálogo en un tiempo fijo.

## Qué se resuelve en Prolog

Prolog decide compras, cantidades, repartos compatibles y orden de las alternativas.
También consulta factibilidad para explicar conflictos, proponer revisiones y calcular
presupuesto adicional. React presenta los datos; Java valida el pedido y conecta con
el proceso lógico mediante JSON.

Los datos describen productos, rendimientos, precios, preferencias y dietas. Las reglas
expresan compatibilidad y las condiciones de una compra válida. CLP(FD) relaciona
cantidades, capacidades, asignaciones, costo, cambios y satisfacción. Las consultas
buscan valores que cumplan esas relaciones y optimizan según una prioridad explícita.

Sin gustos individuales, el motor usa programación dinámica en Prolog. Considera las
cantidades posibles de cada comida y conserva compras según porciones cubiertas, costo
y cambios. Puede reducir una compra sobredimensionada o combinar alimentos hasta cubrir
al grupo. «No se toca» conserva la cantidad exacta de ese producto, aunque otras comidas
puedan completar las porciones faltantes. No inventa preferencias ni repartos por nombre.

## Preparar una demostración reproducible

Antes de la clase, ensayar con el catálogo que se usará y conservar una copia. Los
precios y rendimientos son editables: los importes de capturas o informes históricos
no deben presentarse como resultados inevitables del programa actual.

1. Cargar **Tres amigos, distintos gustos**. Mostrar nombres, preferencias y compra
   original; explicar que el catálogo puede editarse y admite nuevos productos.
2. Consultar con suficiente dinero. Abrir el acuerdo y responder: qué compramos,
   cuánto gastamos, quién come cada cosa y cuántos reciben una primera opción.
3. Bajar el aporte por persona y mostrar la vaquita total calculada. Mostrar qué se
   cambia y cuánto queda disponible. Las condiciones
   obligatorias deben mantenerse incluso cuando eso impida encontrar solución.
4. Cambiar la prioridad entre satisfacción, costo y cambios. Explicar la elección y
   sus desempates: una recomendación depende del criterio, no de una idea ambigua de
   «la mejor compra».
5. Cargar **Una mesa para todos** para mostrar dietas vegetarianas y veganas. Un
   alimento aceptado por gusto puede seguir siendo incompatible con la dieta.
6. Usar **El asado no se toca** con poca plata. Mostrar el diagnóstico, las condiciones
   negociables y, si hay una revisión, autorizarla y ejecutar una nueva consulta.
7. Mostrar una propuesta de más presupuesto o una cobertura parcial en un caso
   ensayado que las produzca. Explicar qué condiciones conserva cada escenario.
8. Recuperar una consulta del historial y comprobar que restaura sus condiciones.
9. Cargar **La juntada de veinte** y mostrar un caso previamente verificado con esos
   datos. No presentar ese ejemplo como prueba de rendimiento para cualquier catálogo.

Los ejemplos usan los precios actuales. Una vaquita baja sugerida no implica por sí
sola inviabilidad; una alta tampoco corrige dietas incompatibles o bloqueos imposibles.

## Mostrar código relacionado con la pantalla

Conviene preparar una explicación corta de estos lugares:

- `prolog/catalogo.pl`: hechos del catálogo de referencia y carga de los datos JSON.
- `prolog/preferencias.pl`: una regla de compatibilidad alimentaria y preferencias.
- `prolog/personal_fd.pl`: una restricción que vincule porciones con asignaciones o
  costo con presupuesto; explicar qué relación expresa y sus variables.
- `prolog/grupal_dp.pl`: cantidades de comida, bebida y postre mediante estados de
  capacidad, costo y cambios cuando no se cargan gustos individuales.
- `prolog/negociacion.pl`: prioridad, diagnóstico y revisión de condiciones.

Relacionar el código con un invitado y un producto del caso mostrado. Por ejemplo:
«Esta persona es vegana. Esta comida no tiene clasificación vegana, así que no puede
asignársela aunque sea barata. La compra también tiene que proporcionar suficientes
porciones y respetar el presupuesto».

La programación declarativa está en expresar esas relaciones y restricciones. La
aplicación completa también incluye validación, interfaz y coordinación imperativa;
no hace falta afirmar que todo el programa está escrito de manera declarativa.

## Qué significa cada garantía

- **Preferencia y restricción:** aceptar una comida permite negociar el gusto;
  rechazarla o tener una dieta incompatible impide asignarla.
- **Conflicto mínimo por inclusión:** no sobra ninguna condición del núcleo encontrado.
  Puede haber otros núcleos, incluso más pequeños. Retirar una condición de ese núcleo
  no garantiza resolver otros conflictos de la consulta completa.
- **Revisión mínima de condiciones:** menor número de condiciones negociables que hay
  que liberar, manteniendo la vaquita. No equivale a menos productos cambiados.
- **Producto modificado:** aparece con una cantidad total diferente del acuerdo original.
  Sustituir un producto por otro implica dos modificaciones.
- **Presupuesto mínimo:** menor costo manteniendo las demás condiciones en el espacio
  modelado. El aporte igual por persona se redondea hacia arriba a pesos enteros;
  se distinguen el costo mínimo y la vaquita efectivamente reunida.
- **Comparación:** sin perfiles se conserva la frontera de métricas del espacio modelado.
  Con perfiles es completa en casos pequeños; en casos grandes se indica que es una
  selección. No se atribuye dominancia global a toda compra de esa selección.
- **Cobertura parcial:** escenario con menos asistentes cubiertos, identificados en el
  resultado. Mantiene la vaquita total y las cantidades fijas, aunque asistan menos
  personas. No es una solución completa para los invitados originales.
- **Tiempo agotado:** significa que la búsqueda no concluyó, no que sea imposible.

## Cómo explicar el cerebro y el registro técnico

El resultado aparece primero: si alcanza, qué compra se recomienda y qué cambia.
Las alternativas con más aporte o menos asistentes tienen vistas separadas para no
mezclar sus presupuestos ni su cobertura con los de la consulta original.

**Cómo llegamos a este resultado** es una explicación opcional de hasta cinco pasos:
acuerdo original, condiciones, conclusión y otros escenarios comprobados. Usa los
datos guardados por Prolog. No es una transmisión del backtracking ni pretende mostrar
el orden real de los intentos internos.

**Registro técnico de Prolog** muestra eventos instrumentados: fases, comprobaciones,
cotas de optimización y tiempos. El registro guarda hasta 600 eventos y comunica los
omitidos. Sus contadores miden las operaciones instrumentadas, no todas las posibles
combinaciones del problema. Ambas vistas ayudan a explicar el motor, pero no reemplazan
las reglas y restricciones que se deben defender.

## Validación y límites que debemos poder sostener

Las suites de Prolog verifican compras, asignaciones, dietas, cambios, bloqueos,
diagnósticos, reparaciones y trazas. Casos pequeños comparan la optimización con una
enumeración exhaustiva independiente, tanto con perfiles como sin gustos cargados.
Se comprueba que reducir las porciones sobrantes permita encontrar compras válidas y
que los bloqueos sigan respetándose. Hay pruebas de veinte invitados, variedad ampliada,
contratos de API e interacción React. Los comandos están en `README.md`.

Presentar el resultado de la ejecución actual, no solo el número de pruebas ni un
informe histórico. Algunas pruebas son parametrizadas. Compilar no demuestra por sí
solo corrección del razonamiento; una prueba de DOM tampoco sustituye revisar la
presentación en navegador.

Las garantías se refieren al espacio de compras modelado: no se exploran todas las
mezclas posibles del mundo real, se supone stock ilimitado y las bebidas, postres y
extras tienen reglas grupales. Las dietas individuales se aplican a la comida principal.
No hay cotizaciones automáticas ni certificación de seguridad alimentaria.

La búsqueda principal tiene 45 segundos; si se exceden se informa un error sin concluir
inexistencia. Las mejoras y algunas comparaciones adicionales tienen límites propios
que se comunican en la respuesta. Veinte personas es un máximo admitido, no una promesa
de resolver cualquier combinación arbitraria de precios, productos y perfiles.

## Antecedentes y aporte propio

Retomar las referencias del estado del arte de la preentrega y explicar qué problema
aborda cada una. El aporte a demostrar es la integración de presupuesto, preferencias,
reparto individual y negociación explicada respecto de un acuerdo original.
No afirmar que se inventaron los algoritmos generales de restricciones u optimización.

Los recursos académicos usados incluyen hechos, reglas, listas, unificación,
backtracking, restricciones CLP(FD), orden lexicográfico y consultas de factibilidad.
El núcleo mínimo se calcula por eliminación; no se presenta como una implementación
de QuickXplain. Cada integrante debe poder explicar las reglas que muestra y los
límites de los resultados.
