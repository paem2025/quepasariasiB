# ¿Qué pasaría si…?

**Preentrega del Trabajo Final Integrador de Programación Declarativa**

Propuesta de un sistema lógico para planificar las compras de una reunión grupal según el presupuesto, los gustos y las restricciones alimentarias.

## 3.1. Introducción

Organizar una reunión entre amigos implica decidir qué comprar, calcular cantidades y reunir un presupuesto común. Aunque se trate de una situación cotidiana, llegar a un acuerdo puede resultar difícil: algunos participantes prefieren asado, otros pollo y otros necesitan alternativas vegetarianas o veganas. Además, el dinero disponible puede ser menor al que requiere la compra acordada.

El proyecto «¿Qué pasaría si…?» propone un sistema que permita registrar esa juntada y explorar distintos escenarios. El grupo podrá cargar los productos, sus precios, las cantidades previstas y las condiciones de sus integrantes. Luego podrá consultar qué opciones existen con una determinada vaquita y qué mejora concreta sería posible si cada participante aportara un poco más.

La motivación es convertir una decisión habitual en un problema que permita aplicar programación declarativa. El interés no estará solamente en sumar precios, sino en relacionar presupuesto, porciones, gustos y condiciones alimentarias para encontrar compras y repartos compatibles. El sistema deberá explicar qué puede hacerse, qué cambia respecto del acuerdo original y por qué determinadas condiciones impiden una solución.

## 3.2. Definición y descripción del problema

### Problema seleccionado

El problema consiste en determinar qué productos y cantidades puede comprar un grupo para realizar una reunión y cómo distribuir la comida principal entre sus integrantes. La compra deberá respetar el dinero disponible, cubrir las porciones necesarias y ofrecer a cada persona una comida que acepte y que sea compatible con su alimentación.

Por ejemplo, una persona puede preferir pollo y rechazar asado, otra puede preferir asado y una tercera ser vegana. Comprar una única comida para todos podría dejar a alguien sin una opción aceptable. Comprar todas las primeras preferencias, en cambio, podría superar el presupuesto. El sistema deberá considerar combinaciones de comidas y evaluar el reparto del grupo completo.

También deberá conservar el acuerdo inicial como referencia. Una alternativa económica puede exigir varios cambios, mientras que otra puede costar más y mantener casi todo lo que el grupo había elegido. Por eso, no existe una única interpretación de «mejor opción»: el criterio de comparación deberá estar explícito.

### Requisitos

La propuesta contempla las siguientes capacidades:

- Registrar la cantidad de invitados y, cuando se utilicen preferencias individuales, el nombre y la alimentación de cada uno.
- Indicar, para cada comida, si una persona la prefiere, la acepta o no la come.
- Administrar un catálogo de comidas, bebidas, postres y extras con precios, unidades de venta, rendimientos e incrementos de compra. El usuario podrá incorporar productos nuevos, como mollejas, sin depender de una lista fija.
- Cargar la compra originalmente acordada, sus cantidades y los productos que el grupo desea conservar en una consulta.
- Evaluar distintos presupuestos y presentar compras viables con su costo total, aporte por persona, dinero sobrante y reparto de la comida principal.
- Explicar los cambios propuestos y, cuando corresponda, calcular el aporte adicional necesario para obtener una mejora concreta o hacer viable una compra.

Los precios se asociarán a unidades de venta claras. Por ejemplo, un producto vendido por peso podrá tener precio por kilogramo y admitir incrementos de 0,25 kg; una botella podrá comprarse únicamente en unidades enteras. El rendimiento indicará para cuántas personas alcanza una unidad de venta según el criterio cargado por el usuario.

### Restricciones y comparación de alternativas

Las restricciones alimentarias y los rechazos individuales serán obligatorios. Una persona vegana no podrá recibir una comida con ingredientes animales, ni se asignará un alimento rechazado para reducir el costo. Si se solicita que toda la compra sea sin gluten, los productos seleccionados deberán cumplir también esa condición según los datos del catálogo.

El dinero y las porciones serán restricciones de cada consulta. El costo no podrá superar el presupuesto informado y el reparto no podrá asignar más porciones que las compradas. Los extras no reemplazarán comida ni bebida.

Los productos y cantidades marcados para conservarse, la posibilidad de quitar opcionales y el límite de modificaciones también deberán respetarse mientras estén activos. Podrán proponerse cambios sobre esas condiciones, pero su flexibilización requerirá una decisión explícita del usuario. Las dietas y los alimentos rechazados no se negociarán de esa manera.

Como criterio principal se propone satisfacer la mayor cantidad de primeras preferencias; entre empates, modificar menos productos del acuerdo original y después gastar menos. El usuario también podrá priorizar el menor costo o la menor cantidad de cambios. Agregar un producto, quitarlo o modificar su cantidad contará como un cambio; reemplazar uno por otro podrá modificar dos productos.

Una sugerencia de aumentar la vaquita deberá indicar qué mejora permite y cuánto dinero adicional requiere. Tener más presupuesto no resolverá necesariamente todos los problemas: si no existe una comida vegana compatible con una condición global sin gluten, será necesario revisar los productos disponibles y no simplemente pedir un mayor aporte.

### Alcance y límites

El alcance previsto será de reuniones de hasta 20 personas, con un catálogo de hasta 40 productos, un máximo de seis comidas principales disponibles y hasta 12 productos en la compra original. Estos límites permitirán acotar el problema combinatorio. Se trabajará con datos ingresados manualmente y presupuestos expresados en pesos.

La asignación por invitado se aplicará a la comida principal. Las bebidas, los postres y los extras se calcularán para el grupo; no se afirmará que todos esos productos han sido validados individualmente como vegetarianos o veganos. El aporte por persona se mostrará como una división igualitaria del total, sin resolver pagos con contribuciones diferentes.

No se incluirán compras automáticas, conexión con comercios, precios en tiempo real, stock comercial ni asesoramiento nutricional. Los rendimientos y las clasificaciones alimentarias dependerán de los datos cargados. La indicación sin gluten será un atributo del modelo y no una certificación ni una evaluación de contaminación cruzada.

Los resultados estarán limitados al catálogo y a las posibilidades representadas. Una búsqueda que no finalice deberá distinguirse de una consulta para la cual se haya determinado que no hay una solución. Las comparaciones podrán presentar una selección identificada de alternativas, sin afirmar que se enumeran todas las compras posibles.

### Relevancia y aporte propio

La relevancia del problema reside en combinar decisiones grupales con necesidades individuales y recursos limitados. La compra y el reparto no pueden analizarse por separado: una lista puede tener suficientes porciones totales y, aun así, no ofrecer una opción compatible para una persona.

El aporte propio será integrar el acuerdo original, las preferencias individuales, las restricciones alimentarias y las consultas de tipo «qué pasaría si» en un mismo proceso de decisión. El sistema buscará responder de forma comprensible: «con esta vaquita, estas son las opciones» y «con este aporte adicional, se obtiene esta mejora».

La originalidad se fundamentará en esa integración aplicada a reuniones entre amigos y en su resolución mediante programación lógica. No se sostendrá que la planificación alimentaria, las listas de compras o la optimización sean problemas nuevos.

## 3.3. Justificación del paradigma o paradigmas declarativos utilizados

Se utilizará programación lógica mediante Prolog, dentro del paradigma declarativo. El problema se presta a expresar datos del dominio y relaciones que deben cumplirse simultáneamente: qué productos existen, qué acepta cada invitado, qué comidas son compatibles con su alimentación y cuándo las cantidades alcanzan para el grupo.

La característica central será describir las condiciones de una solución válida. Por ejemplo, cada invitado deberá recibir una comida aceptada, el reparto deberá respetar las porciones disponibles y la compra deberá quedar dentro del presupuesto. La búsqueda de valores que satisfagan esas condiciones se apoyará en el motor lógico.

Esta elección resulta adecuada porque las decisiones están relacionadas. Asignar primero la comida preferida a una persona puede consumir las únicas porciones que otra acepta. Por lo tanto, será necesario considerar la compatibilidad del conjunto y no resolver cada caso de forma aislada.

La biblioteca de restricciones sobre dominios finitos de SWI-Prolog, CLP(FD), proporciona recursos para expresar relaciones entre variables enteras y abordar problemas combinatorios de asignación [1]. Se propone utilizar este enfoque para vincular cantidades, capacidades y preferencias. El dinero y las cantidades fraccionadas deberán representarse con una precisión discreta coherente para evitar confusiones entre unidades.

La pertinencia del paradigma no dependerá únicamente de que el programa esté escrito en Prolog. Se justificará por el papel central de las relaciones y restricciones en las decisiones. Los formularios y la presentación de resultados serán medios para ingresar y comunicar información; el razonamiento sobre las alternativas deberá apoyarse en el modelo lógico.

No se plantea un núcleo funcional independiente en esta propuesta. La elección principal será la programación lógica, por su adecuación a la representación de restricciones, la búsqueda de acuerdos compatibles y la explicación de los resultados.

## 3.4. Estado del arte

### Planificación de comidas y listas de compras

Mealime es un antecedente de planificación alimentaria personalizada. Su guía oficial describe la selección de comidas según preferencias, la organización de recetas y la generación de listas de compras [2]. Estas funciones muestran que la relación entre alimentación y organización de compras ya se encuentra presente en aplicaciones existentes.

«¿Qué pasaría si…?» se concentrará en una reunión puntual, con personas concretas y un acuerdo inicial que podrá revisarse frente a diferentes presupuestos. Su aporte se orientará a relacionar la compra con un reparto individual y a explicar las modificaciones o el aporte adicional necesario. Esta comparación se limita a las funciones documentadas en la fuente consultada y no implica una evaluación exhaustiva de Mealime.

### Coordinación de decisiones grupales

Doodle permite proponer fechas y horarios, recibir las respuestas de los participantes y elegir una alternativa para un encuentro [3]. Constituye un antecedente de recolección de preferencias individuales para coordinar una decisión compartida.

La propuesta de este trabajo incorporará, además de preferencias, cantidades y recursos limitados. No alcanzará con contar votos: deberá existir una compra y un reparto viables. Por ese motivo, Doodle se considera una referencia de coordinación grupal y no un sistema equivalente de planificación de comidas.

### Restricciones y herramientas de resolución

La documentación de Google OR-Tools presenta la programación con restricciones como un enfoque para encontrar soluciones factibles dentro de un conjunto de posibilidades [4]. Este antecedente permite ubicar el proyecto en un campo consolidado de resolución de problemas combinatorios.

SWI-Prolog ofrece una referencia más próxima al paradigma elegido mediante CLP(FD) [1]. Estas herramientas generales proporcionan recursos de modelado; no constituyen, por sí solas, una aplicación que resuelva la organización de la juntada. El trabajo deberá adaptar esos recursos al dominio y definir las condiciones y prioridades que otorguen significado a los resultados.

### Diferenciación de la propuesta

Los antecedentes aportan funciones relacionadas con la planificación alimentaria, la coordinación grupal y la resolución de restricciones. La contribución propuesta será vincular esos aspectos con un acuerdo original y explorar escenarios presupuestarios explicables.

Esta revisión es preliminar. No permite afirmar que ninguna otra solución combine características similares. La originalidad se defenderá por la formulación concreta del problema, la integración de restricciones y preferencias, y la claridad con la que se comuniquen las alternativas y sus diferencias.

## 3.5. Objetivos del trabajo

### Objetivo general

Desarrollar un sistema basado en programación lógica que permita explorar y comparar compras y repartos de comida para reuniones de hasta 20 personas, considerando presupuesto, preferencias individuales y restricciones alimentarias, y explicando las alternativas y las mejoras posibles mediante aportes adicionales.

### Objetivos específicos

1. Identificar los datos necesarios para representar participantes, productos, precios, unidades de venta, rendimientos y cantidades de una reunión.
2. Diferenciar los gustos individuales, las restricciones alimentarias obligatorias y las condiciones que el grupo puede autorizar a modificar.
3. Formular relaciones y restricciones que permitan verificar la suficiencia de porciones y la compatibilidad del reparto de la comida principal.
4. Establecer criterios explícitos de comparación según costo, primeras preferencias satisfechas y modificaciones del acuerdo original.
5. Representar el acuerdo inicial para contrastarlo con alternativas correspondientes a diferentes presupuestos.
6. Determinar, cuando sea posible, el aporte adicional necesario para lograr una mejora específica, conservando las restricciones vigentes.
7. Comunicar las compras, los repartos y las causas que impidan un acuerdo mediante explicaciones comprensibles para el usuario.
8. Evaluar la coherencia de las respuestas mediante casos con distintos presupuestos, gustos y restricciones, y contrastar el aporte del proyecto con los antecedentes consultados.

## Referencias bibliográficas

[1] SWI-Prolog. (s. f.). *CLP(FD): Constraint Logic Programming over Finite Domains*. https://www.swi-prolog.org/man/clpfd.html

[2] Mealime. (s. f.). *Getting Started Guide*. https://support.mealime.com/article/151-getting-started-guide

[3] Doodle. (2026, 20 de marzo). *Introduction to Group Poll*. https://help.doodle.com/en/articles/9823082-introduction-to-group-poll

[4] Google for Developers. (s. f.). *Constraint Optimization*. https://developers.google.com/optimization/cp

Consulta de fuentes: 15 de noviembre de 2026.