# Guía de defensa de la negociación grupal

## Qué se resuelve en Prolog
Compras y cantidades, reparto compatible, condiciones de cada consulta, ranking,
conflictos mínimos por inclusión, revisiones mínimas y comparación no dominada.
React presenta los controles y Java valida y conecta; no deciden las soluciones.

## Cómo demostrar la ampliación
1. Usar el ejemplo de negociación: asado y gaseosas fijos para seis, $19.000.
2. Mostrar el diagnóstico y sus comprobaciones. El núcleo no necesariamente incluye
   todas las condiciones y retirar solo una de sus condiciones puede no resolver
   otra incompatibilidad de la consulta completa.
3. Mostrar que la revisión requiere liberar dos condiciones, no una.
4. Autorizar y volver a consultar. Se recupera una compra de $18.200.
5. Recuperar la consulta anterior en el historial; se restauran sus bloqueos.
6. Mostrar el presupuesto mínimo de $42.000 si no se libera ninguno.
7. Con otra vaquita, comparar prioridad costo, cambios y satisfacción, y desplegar
   acuerdos no dominados para explicar los intercambios.
8. Probar dietas mezcladas. Las condiciones alimentarias nunca se negocian.

## Distinciones que hay que poder explicar
- Conflicto mínimo por inclusión: no sobra ninguna de sus condiciones; puede haber
  otro núcleo diferente o más pequeño.
- Revisión mínima de condiciones: menor número de bloqueos o límites a liberar.
- Mínimo de productos cambiados: menor número de productos con total diferente
  respecto del acuerdo. Sustituir uno por otro implica dos productos.
- Presupuesto mínimo: menos dinero manteniendo las otras condiciones, calculado
  en centavos. No necesariamente satisface tantas preferencias como otro acuerdo.
- Acuerdo no dominado: mejorar una métrica implica empeorar otra frente a los planes
  del espacio modelado. Se agrupan compras con métricas iguales y se muestra una
  selección si hay más de doce perfiles de acuerdo.

## Garantías y límites
Las pruebas verifican el diagnóstico retirando cada condición del núcleo, comprueban
que no existe una revisión con menos condiciones liberadas y comparan la frontera
con todos los planes de los casos de prueba. Hay 65 pruebas de Prolog y una prueba
integrada del flujo React en un DOM simulado contra la API.
No se promete resolver toda compra real: catálogo y espacio de cantidades son finitos.
Una búsqueda que supera 45 segundos termina con error; no se presenta como prueba de
imposibilidad ni como mínimo verificado. Las dietas individuales cubren comida principal.
No se certifica seguridad alimentaria ni se usan precios automáticos de comercios.

## Recursos académicos
Hechos, reglas, listas, unificación, backtracking, restricciones CLP(FD), generación
finita, orden lexicográfico, consultas de factibilidad y dominancia entre métricas.
El núcleo mínimo se calcula por eliminación, no por una implementación de QuickXplain.
Confirmar con la docente los recursos permitidos y entender cada regla antes de entregar.