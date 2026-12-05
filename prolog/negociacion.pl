:- encoding(utf8).
:- use_module(library(pairs)).
:- use_module(library(solution_sequences)).
% Todas las consultas comparten el mismo espacio finito. Las condiciones activas
% solo filtran soluciones; nunca modifican gustos, dietas ni rendimientos.
opcion(P,K,Def,V) :- (get_dict(K,P,X),X\==null->V=X;V=Def).
modo(P,M) :- opcion(P,criterio,satisfaccion,M).
limite_cambios(P,M) :- opcion(P,maxCambios,ninguno,M).
condiciones(P,Cs) :-
 findall(fijo(Id),(member(L,P.items),L.fijo==true,Id=L.producto),Fijos),
 (P.permitirQuitar==false->Opcionales=[conservar_opcionales];Opcionales=[]),
 limite_cambios(P,M),(M==ninguno->Max=[];Max=[max_cambios]),
 append([[presupuesto],Fijos,Opcionales,Max],Cs).
linea_abierta(L,L2) :- L2=L.put(fijo,false).
preparar_busqueda(P,Cs,B) :-
 maplist(linea_abierta,P.items,Items),findall(Id,member(fijo(Id),Cs),Fijos),
 (memberchk(conservar_opcionales,Cs)->Q=false;Q=true),
 B=P.put(_{items:Items,fijosBusqueda:Fijos,permitirQuitar:Q}).
bloqueada_busqueda(P,Id) :- get_dict(fijosBusqueda,P,Fijos),memberchk(Id,Fijos).
% Al liberar el presupuesto, la cota real del catalogo evita rechazar compras
% costosas validas por un tope arbitrario. Cada producto admite hasta 30 unidades.
limite_dinero(P,Cs,L) :- (memberchk(presupuesto,Cs)->L=P.presupuesto
 ;max_cantidad_producto(Max),findall(C,(producto(_,_,_,Precio,_,_,_),C is Max*Precio),Costos),sum_list(Costos,L)).
cantidad_producto(Id,Items,Q) :- (member(I,Items),I.producto==Id->Q=I.cantidad;Q=0).
respeta_fijo(P,Items,fijo(Id)) :- member(L,P.items),L.producto==Id,cantidad_producto(Id,Items,Q),Q=:=L.cantidad.
respeta_fijo(_,_,C) :- C\=fijo(_).
respeta_opcionales(P,Items,Cs) :-
 (memberchk(conservar_opcionales,Cs)->
  forall((member(L,P.items),producto(L.producto,_,extra,_,_,_,_)),(cantidad_producto(L.producto,Items,Q),Q>0));true).
% Cada producto cuyo total cambia cuenta una vez, incluido agregarlo o quitarlo.
cambios_del_plan(P,Items,N,Textos) :-
 findall(Id,(member(L,P.items),Id=L.producto),Antes),findall(Id,(member(I,Items),Id=I.producto),Despues),append(Antes,Despues,Todos),sort(Todos,Ids),
 findall(T,(member(Id,Ids),cantidad_producto(Id,P.items,Q0),cantidad_producto(Id,Items,Q1),Q0=\=Q1,producto(Id,Nombre,_,_,_,U,_),format(string(T),'~w: de ~g a ~g ~w.',[Nombre,Q0,Q1,U])),Textos),length(Textos,N).
:- ensure_loaded(traza).
:- ensure_loaded(personal_fd).
:- ensure_loaded(grupal_dp).
plan_admisible(P,Cs,Plan) :- \+usa_gustos(P),usa_motor_fd(P),!,recolectar_grupal_dp(P,Cs,Planes),member(Plan,Planes).
plan_admisible(P,Cs,Plan) :- usa_motor_fd(P),!,resolver_personal(P,Cs,ninguno,[],sin_limite,0,Plan).
plan_admisible(P,Cs,Plan) :-
 preparar_busqueda(P,Cs,B),limite_dinero(P,Cs,Limite),
 (usa_gustos(P)->construir_personal(B,Limite,Raw,Costo,_,_,Asig,Satis)
 ;construir(B.items,B,Limite,Raw,Costo,_,_),Asig=[],Satis=0),
 agrupar(Raw,Items),traza_contar(candidatos),cubre(B,Items),maplist(respeta_fijo(P,Items),Cs),respeta_opcionales(P,Items,Cs),
 cambios_del_plan(P,Items,Cambios,Textos),
 (memberchk(max_cambios,Cs)->limite_cambios(P,Max),Cambios=<Max;true),traza_contar(validos),
 Plan=plan{costo:Costo,cambios:Cambios,productos:Items,explicaciones:Textos,asignaciones:Asig,preferenciasCumplidas:Satis}.
factible(P,Cs) :- (memberchk(presupuesto,Cs)->format(string(T),'¿Existe algún plan con ~w y vaquita de $~2f?',[Cs,P.presupuesto]);format(string(T),'¿Existe algún plan con ~w?',[Cs])),
 traza_prueba('factible/2',T,once(plan_admisible(P,Cs,_))).
motor_nombre(P,'Programación dinámica por categorías (grupal_dp.pl)') :- \+usa_gustos(P),usa_motor_fd(P),!.
motor_nombre(P,'Restricciones CLP(FD) con reparto por persona (personal_fd.pl)') :- usa_motor_fd(P),!.
motor_nombre(_,'Generar y probar con backtracking (reglas.pl)').
recolectar(P,Cs,Planes) :- \+usa_gustos(P),usa_motor_fd(P),!,recolectar_grupal_dp(P,Cs,Planes).
recolectar(P,Cs,Planes) :- usa_motor_fd(P),!,recolectar_personal_fd(P,Cs,Planes).
recolectar(P,Cs,Planes) :- findall(A,distinct(Compras,(plan_admisible(P,Cs,A),Compras=A.productos)),Planes).
clave_plan(cambios,A,key(A.cambios,Neg,A.costo,A.productos)) :- Neg is -A.preferenciasCumplidas.
clave_plan(costo,A,key(A.costo,Neg,A.cambios,A.productos)) :- Neg is -A.preferenciasCumplidas.
clave_plan(satisfaccion,A,key(Neg,A.cambios,A.costo,A.productos)) :- Neg is -A.preferenciasCumplidas.
ordenar_planes(Modo,Planes,Ordenados) :- findall(K-A,(member(A,Planes),clave_plan(Modo,A,K)),Pares),keysort(Pares,Sorted),pairs_values(Sorted,Ordenados).
primeros(N,Lista,Parte) :- length(Parte,N),append(Parte,_,Lista),!.
primeros(_,Lista,Lista).
% Dominancia estricta: no empeora ninguna métrica y mejora al menos una.
domina(A,B) :- A.costo=<B.costo,A.cambios=<B.cambios,A.preferenciasCumplidas>=B.preferenciasCumplidas,
 (A.costo<B.costo;A.cambios<B.cambios;A.preferenciasCumplidas>B.preferenciasCumplidas),!.
mismas_metricas(A,B) :- A.costo=:=B.costo,A.cambios=:=B.cambios,A.preferenciasCumplidas=:=B.preferenciasCumplidas.
dominado_por(A,B) :- domina(A,B).
insertar_frontera(A,F,F) :- member(B,F),(domina(B,A);mismas_metricas(B,A)),!.
insertar_frontera(A,F,[A|R]) :- exclude(dominado_por(A),F,R).
frontera(Planes,Front) :- foldl(insertar_frontera,Planes,[],F),ordenar_planes(costo,F,Front).
muestra_frontera(F,M) :- length(F,N),(N=<12->M=F;primeros(6,F,Inicio),reverse(F,Rev),primeros(6,Rev,FinRev),reverse(FinRev,Fin),append(Inicio,Fin,M)).
condicion_json(P,presupuesto,_{id:presupuesto,tipo:presupuesto,descripcion:T}) :- format(string(T),'Presupuesto máximo de $~2f.',[P.presupuesto]).
condicion_json(_,fijo(Id),_{id:Clave,tipo:fijo,producto:Id,descripcion:T}) :- producto(Id,Nombre,_,_,_,_,_),atom_concat('fijo:',Id,Clave),format(string(T),'Conservar ~w y su cantidad original.',[Nombre]).
condicion_json(_,conservar_opcionales,_{id:conservar_opcionales,tipo:opcionales,descripcion:'Conservar postre suficiente y los extras del acuerdo original.'}).
condicion_json(P,max_cambios,_{id:max_cambios,tipo:maxCambios,descripcion:T}) :- limite_cambios(P,M),format(string(T),'Modificar como máximo ~d productos del acuerdo original.',[M]).
% Eliminación por inclusión: retirar cada condición y comprobar consistencia.
reducir_conflicto([],_,Actual,Actual).
reducir_conflicto([C|Cs],P,Actual,Core) :- select(C,Actual,Resto),
 (factible(P,Resto)->Nuevo=Actual,format(string(T),'Sin ~w aparece un plan: ~w es parte del conflicto y se conserva.',[C,C])
 ;Nuevo=Resto,format(string(T),'Sin ~w sigue sin haber plan: ~w no es necesaria para el conflicto y se descarta.',[C,C])),
 traza_info('reducir_conflicto/4',T),reducir_conflicto(Cs,P,Nuevo,Core).
testigo_sin(P,Core,C,_{sin:Id,plan:Plan}) :- select(C,Core,Resto),once(plan_admisible(P,Resto,Plan)),condicion_json(P,C,J),Id=J.id.
causa_obligatoria(P,T) :- usa_gustos(P),member(G,P.invitados),
 \+ (producto(Id,_,comida,_,_,_,_),apto(P.sinGluten,Id),dieta_compatible(G,Id),gusto(G,Id,V),V\==rechaza),
 format(string(T),'~w no tiene ninguna comida aceptada y compatible en el catálogo. No se flexibilizan su alimentación ni sus rechazos.',[G.nombre]).
diagnosticar(_,_,[_|_],_{estado:viable,minimoPorInclusion:false,condiciones:[],testigos:[],mensaje:'Hay acuerdos viables con las condiciones vigentes.'},true).
diagnosticar(P,Cs,[],D,BasePosible) :-
 (factible(P,[])->BasePosible=true,reducir_conflicto(Cs,P,Cs,Core),maplist(condicion_json(P),Core,Descripciones),maplist(testigo_sin(P,Core),Core,Testigos),
  D=_{estado:conflicto_minimo,minimoPorInclusion:true,condiciones:Descripciones,testigos:Testigos,mensaje:'Estas condiciones juntas impiden un acuerdo. Al retirar cualquiera de ellas, manteniendo solo las demás de este conjunto y las restricciones obligatorias, aparece una solución. Puede haber otros conflictos.'}
 ;BasePosible=false,findall(T,causa_obligatoria(P,T),Causas),
  D=_{estado:restricciones_obligatorias,minimoPorInclusion:false,condiciones:[],testigos:[],causas:Causas,mensaje:'No hay una solución en el espacio de compras modelado, incluso liberando los bloqueos, el presupuesto y el límite de cambios. Revisá el catálogo, las porciones y las comidas aceptadas; no se flexibilizan restricciones alimentarias.'}).
% Revisión mínima de condiciones negociables, sin aumentar la vaquita ni tocar dietas.
combinacion_k(0,_,[]) :- !.
combinacion_k(K,[X|Xs],[X|Ys]) :- K>0,K1 is K-1,combinacion_k(K1,Xs,Ys).
combinacion_k(K,[_|Xs],Ys) :- K>0,combinacion_k(K,Xs,Ys).
reparacion_k(P,Cs,Negociables,K,R) :- combinacion_k(K,Negociables,Retirar),subtract(Cs,Retirar,Activas),format(string(T),'¿Liberando ~w queda algún plan dentro de la vaquita?',[Retirar]),traza_prueba('reparacion_k/5',T,once(plan_admisible(P,Activas,Plan))),maplist(condicion_json(P),Retirar,Condiciones),
 R=_{cantidadCondiciones:K,condiciones:Condiciones,plan:Plan,minimoNumeroCondiciones:true}.
reparaciones(P,_,[]) :- \+ factible(P,[presupuesto]),!.
reparaciones(P,Cs,Rs) :- exclude(=(presupuesto),Cs,Negociables),length(Negociables,N),between(1,N,K),
 format(string(TK),'Probando todas las formas de liberar ~d condición(es) de ~w.',[K,Negociables]),traza_info('reparaciones/3',TK),
 findnsols(3,R,reparacion_k(P,Cs,Negociables,K,R),Encontradas),Encontradas\=[],!,Rs=Encontradas.
reparaciones(_,_,[]).
% Presupuesto mínimo exacto en centavos, conservando todas las demás condiciones.
minimo_centavos(_,_,Lo,Hi,Hi) :- Hi-Lo=<1,!.
minimo_centavos(P,Cs,Lo,Hi,Min) :- Mid is (Lo+Hi)//2,Monto is Mid/100,Pm=P.put(presupuesto,Monto),
 LoP is Lo/100,HiP is Hi/100,format(string(TB),'Búsqueda binaria: el mínimo está entre $~2f y $~2f. Pruebo $~2f.',[LoP,HiP,Monto]),traza_info('minimo_centavos/5',TB),
 (factible(Pm,[presupuesto|Cs])->minimo_centavos(P,Cs,Lo,Mid,Min);minimo_centavos(P,Cs,Mid,Hi,Min)).
ampliacion_minima(P,Cs,Extra) :- usa_motor_fd(P),!,delete(Cs,presupuesto,SinPresupuesto),
 (resolver_personal(P,SinPresupuesto,costo,[],sin_limite,0,Plan)->Monto=Plan.costo,Necesario is ceiling(Monto),Aumento is max(0,Necesario-P.presupuesto),Extra=Plan.put(_{aumento:Aumento,presupuestoNecesario:Necesario,minimoPresupuesto:true});Extra=null).
ampliacion_minima(P,Cs,Extra) :- delete(Cs,presupuesto,SinPresupuesto),
 (once(plan_admisible(P,SinPresupuesto,Testigo))->Hi is ceiling(Testigo.costo*100),minimo_centavos(P,SinPresupuesto,0,Hi,Centavos),Monto is Centavos/100,Pm=P.put(presupuesto,Monto),
  once(plan_admisible(Pm,[presupuesto|SinPresupuesto],Plan)),Necesario is ceiling(Monto),Aumento is max(0,Necesario-P.presupuesto),
  Extra=Plan.put(_{aumento:Aumento,presupuestoNecesario:Necesario,minimoPresupuesto:true})
 ;Extra=null).
recolectar_informe_fd(P,Cs,Todos,F,TotalF,true) :- \+usa_gustos(P),usa_motor_fd(P),!,recolectar_grupal_dp(P,Cs,Todos),frontera(Todos,F),length(F,TotalF).
recolectar_informe_fd(P,Cs,Todos,F,TotalF,Completa) :-
 (usa_motor_fd(P),comparacion_muestral_fd(P)->modo(P,Modo),tres_personales_fd(3,P,Cs,Modo,[],Top),
  (Top=[]->Todos=[],F=[],TotalF=0,Completa=true;representantes_fd(P,Cs,Puntos),append(Top,Puntos,Raw),unir_compras_fd(Raw,Todos),frontera(Raw,F),TotalF=null,Completa=false)
 ;recolectar(P,Cs,Todos),frontera(Todos,F),length(F,TotalF),Completa=true).
% Una muestra no demuestra el minimo global. Solo lo informamos si la
% comparacion termino, el criterio ya lo optimizo, o encontramos cero cambios.
minimo_cambios_comprobado(P,Todos,Completa,Min) :-
 ordenar_planes(cambios,Todos,Ordenados),
 (Ordenados=[A|_],(A.cambios=:=0;Completa==true;modo(P,cambios);nb_current(wif_comparacion_tiempo,false))
 ->Min=A.cambios;Min=null).
negociar(P,Todos,Datos) :- nb_setval(wif_comparacion_tiempo,false),condiciones(P,Cs),motor_nombre(P,Motor),format(string(TC),'Condiciones negociables de esta consulta: ~w.',[Cs]),traza_info('condiciones/2',TC),
 traza_evento(info,'usa_motor_fd/1',Motor,info,_{motor:Motor}),
 traza_fase('recolectar/3','Buscar planes admisibles y comparar los encontrados',(traza_recolectar(P,Cs,Todos,F,TotalF,ComparacionCompleta),length(Todos,NT),length(F,NF),
  (ComparacionCompleta==true->Alcance='Comparación completa';Alcance='Selección parcial de planes'),format(string(TR),'~w: se compararon ~d planes válidos; ~d no están dominados por otro de los planes comparados.',[Alcance,NT,NF]),traza_info('frontera/2',TR))),
 modo(P,Modo),format(string(TO),'Ordenar los planes por criterio ~w (orden lexicográfico con keysort/2).',[Modo]),
 traza_fase('ordenar_planes/3',TO,(ordenar_planes(Modo,Todos,Ordenados),primeros(3,Ordenados,Mejores))),
 minimo_cambios_comprobado(P,Todos,ComparacionCompleta,MinCambios),
 muestra_frontera(F,Muestra),(usa_motor_fd(P)->Total=null;length(Todos,Total)),
 traza_fase('diagnosticar/5','Diagnosticar: si no hay plan, buscar el núcleo mínimo del conflicto',diagnosticar(P,Cs,Todos,Diagnostico,BasePosible)),
 (Todos=[],BasePosible==true->traza_fase('reparaciones/3','Buscar la menor cantidad de condiciones a liberar',reparaciones(P,Cs,Reparaciones)),
  traza_fase('ampliacion_minima/3','Calcular la vaquita mínima manteniendo las demás condiciones',ampliacion_minima(P,Cs,Ampliacion))
 ;Reparaciones=[],Ampliacion=null),
 maplist(condicion_json(P),Cs,Condiciones),
 nb_getval(wif_comparacion_tiempo,ComparacionLimitada),Datos=_{comparacionTiempoAgotado:ComparacionLimitada,alternativas:Mejores,pareto:Muestra,totalPareto:TotalF,totalPlanes:Total,minimoCambios:MinCambios,diagnostico:Diagnostico,reparaciones:Reparaciones,ampliacion:Ampliacion,condiciones:Condiciones,criterioSeleccion:Modo,busquedaCompleta:true,comparacionCompleta:ComparacionCompleta}.
opciones_negociacion_validas(P) :- modo(P,M),memberchk(M,[satisfaccion,cambios,costo]),limite_cambios(P,C),(C==ninguno->true;integer(C),C>=0).