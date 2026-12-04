:- encoding(utf8).
:- ensure_loaded(escenarios).
:- begin_tests(negociacion).
base(B,P) :- P=_{personas:6,presupuesto:B,sinGluten:false,permitirQuitar:true,items:[_{producto:asado,cantidad:3,fijo:false},_{producto:agua,cantidad:2,fijo:false}]}.
fijos(B,P) :- P=_{personas:6,presupuesto:B,sinGluten:false,permitirQuitar:true,items:[_{producto:asado,cantidad:3,fijo:true},_{producto:gaseosa,cantidad:2,fijo:true}]}.
test(conflicto_presupuesto) :- base(1000,P),once(evaluar(P,R)),D=R.diagnostico,assertion(D.estado==conflicto_minimo),assertion(D.minimoPorInclusion==true),assertion(D.condiciones=[_]),D.condiciones=[C],assertion(C.tipo==presupuesto),assertion(D.testigos\==[]).
test(nucleo_real_y_minimo,[nondet]) :- fijos(19000,P),condiciones(P,Cs),reducir_conflicto(Cs,P,Cs,Core),assertion(\+factible(P,Core)),forall(select(_,Core,Resto),assertion(factible(P,Resto))).
test(reparacion_dos_bloqueos) :- fijos(19000,P),once(evaluar(P,R)),R.reparaciones=[A|_],assertion(A.cantidadCondiciones=:=2),assertion(A.minimoNumeroCondiciones==true),assertion(A.plan.costo=<19000),condiciones(P,Cs),exclude(=(presupuesto),Cs,Neg),forall(member(C,Neg),(select(C,Cs,Restantes),assertion(\+factible(P,Restantes)))).
test(reparacion_no_cambia_entrada) :- fijos(19000,P),copy_term(P,Antes),once(evaluar(P,_)),assertion(P=@=Antes),forall(member(I,P.items),assertion(I.fijo==true)).
test(maximo_un_cambio_impide_reemplazo) :- base(25000,B),P=B.put(maxCambios,1),once(evaluar(P,R)),assertion(R.alternativas==[]),assertion(R.diagnostico.estado==conflicto_minimo),R.reparaciones=[A|_],assertion(A.cantidadCondiciones=:=1),A.condiciones=[Cond],assertion(Cond.tipo==maxCambios).
test(maximo_dos_permite_reemplazo) :- base(25000,B),P=B.put(_{maxCambios:2,criterio:cambios}),once(evaluar(P,R)),R.alternativas=[A|_],assertion(A.cambios=:=2),assertion(R.minimoCambios=:=2),assertion(A.costo=<25000).
test(conteo_quitar_y_agregar) :- base(50000,P),materializar(pollo,3,F,_),materializar(agua,2,W,_),cambios_del_plan(P,[F,W],N,T),assertion(N=:=2),length(T,2).
test(cero_cambios_conserva_original) :- base(50000,B),P=B.put(_{maxCambios:0,criterio:cambios}),once(evaluar(P,R)),R.alternativas=[A|_],assertion(A.cambios=:=0),assertion(A.costo=:=39200),assertion(R.totalPlanes==null),assertion(R.alternativas=[_]).
test(modo_costo) :- base(50000,B),P=B.put(criterio,costo),once(evaluar(P,R)),R.alternativas=[A|_],assertion(A.costo=:=18200),assertion(A.cambios=:=2).
test(modo_cambios) :- base(50000,B),P=B.put(criterio,cambios),once(evaluar(P,R)),R.alternativas=[A|_],assertion(A.cambios=:=0),assertion(A.costo=:=39200).
test(pareto_no_dominados) :- A=_{costo:100,cambios:2,preferenciasCumplidas:2,productos:[]},B=_{costo:120,cambios:1,preferenciasCumplidas:3,productos:[]},C=_{costo:130,cambios:3,preferenciasCumplidas:1,productos:[]},frontera([A,B,C],F),length(F,2),assertion(member(A,F)),assertion(member(B,F)),assertion(\+member(C,F)).
test(pareto_metricas_iguales) :- A=_{costo:100,cambios:2,preferenciasCumplidas:2,productos:[a]},B=_{costo:100,cambios:2,preferenciasCumplidas:2,productos:[b]},frontera([A,B],F),length(F,1).
test(pareto_sobre_todos_los_planes) :- base(50000,P),condiciones(P,Cs),recolectar(P,Cs,Todos),frontera(Todos,F),forall(member(A,F),assertion(\+ (member(B,Todos),domina(B,A)))),assertion(F\==[]).
test(presupuesto_minimo) :- base(1000,P),once(evaluar(P,R)),assertion(R.ampliacion.costo=:=18200),assertion(R.ampliacion.aumento=:=17200),assertion(R.ampliacion.minimoPresupuesto==true),Pmenor=P.put(presupuesto,18199.99),condiciones(P,Cs),assertion(\+factible(Pmenor,Cs)).
test(presupuesto_respeta_limite_cambios) :- base(1000,B),P=B.put(maxCambios,0),once(evaluar(P,R)),assertion(R.ampliacion.costo=:=39200),assertion(R.ampliacion.cambios=:=0).
test(restricciones_obligatorias_no_se_negocian) :- P=_{personas:1,presupuesto:50000,sinGluten:false,permitirQuitar:true,items:[_{producto:asado,cantidad:1,fijo:false},_{producto:agua,cantidad:1,fijo:false}],invitados:[_{nombre:ana,dieta:vegano,gustos:_{asado:prefiere,pollo:acepta,choripan:rechaza,provoleta:acepta,hamburguesa_vegetal:rechaza}}]},once(evaluar(P,R)),assertion(R.diagnostico.estado==restricciones_obligatorias),assertion(R.reparaciones==[]),assertion(R.ampliacion==null),assertion(R.diagnostico.causas\==[]).
test(modo_invalido,[fail]) :- base(50000,B),P=B.put(criterio,inventado),pedido_valido(P).
test(maximo_negativo,[fail]) :- base(50000,B),P=B.put(maxCambios,-1),pedido_valido(P).
test(opciones_null_compatibles) :- base(50000,B),P=B.put(_{criterio:null,maxCambios:null}),assertion(pedido_valido(P)).
test(monotonia_condiciones) :- fijos(45000,P),condiciones(P,Cs),assertion(factible(P,Cs)),forall(select(_,Cs,Menos),assertion(factible(P,Menos))).
test(cantidades_canonicas) :- materializar(asado,1,A,_),materializar(asado,1.0,B,_),assertion(A==B).
test(presupuesto_minimo_centavos,[setup((assertz(user:producto(centavos_test,'Comida test',comida,5001,4,kg,true)),assertz(user:paso_compra(centavos_test,0.25)))),cleanup((retractall(user:producto(centavos_test,_,_,_,_,_,_)),retractall(user:paso_compra(centavos_test,_))))]) :- P=_{personas:1,presupuesto:1000,sinGluten:false,permitirQuitar:true,items:[_{producto:centavos_test,cantidad:1,fijo:false},_{producto:agua,cantidad:1,fijo:true}],invitados:[_{nombre:ana,gustos:_{centavos_test:prefiere}}]},once(evaluar(P,R)),assertion(R.ampliacion.costo=:=2850.25),assertion(R.ampliacion.presupuestoNecesario=:=2851),assertion(R.ampliacion.aumento=:=1851),assertion(R.ampliacion.presupuestoNecesario=:=P.presupuesto+R.ampliacion.aumento).
test(conflicto_opcionales) :- P=_{personas:2,presupuesto:8000,sinGluten:false,permitirQuitar:false,items:[_{producto:pollo,cantidad:1,fijo:true},_{producto:agua,cantidad:1,fijo:true},_{producto:helado,cantidad:1,fijo:false}]},once(evaluar(P,R)),assertion(R.alternativas==[]),member(A,R.reparaciones),member(C,A.condiciones),C.tipo==opcionales,assertion(A.plan.costo=<8000).
test(minimo_cambios_con_gustos) :- P=_{personas:2,presupuesto:30000,sinGluten:false,permitirQuitar:true,criterio:cambios,items:[_{producto:pollo,cantidad:1,fijo:false},_{producto:agua,cantidad:1,fijo:true}],invitados:[_{nombre:ana,asado:prefiere,pollo:acepta,choripan:rechaza},_{nombre:juan,asado:prefiere,pollo:acepta,choripan:rechaza}]},once(evaluar(P,R)),R.alternativas=[A|_],assertion(A.cambios=:=0),assertion(A.preferenciasCumplidas=:=0),P2=P.put(criterio,satisfaccion),once(evaluar(P2,R2)),R2.alternativas=[B|_],assertion(B.preferenciasCumplidas=:=2),assertion(B.cambios=:=1).
test(muestra_incompleta_no_afirma_minimo,[setup(nb_setval(wif_comparacion_tiempo,true)),cleanup(nb_setval(wif_comparacion_tiempo,false))]) :-
 P=_{criterio:satisfaccion},A=_{cambios:2,costo:100,preferenciasCumplidas:1,productos:[]},
 minimo_cambios_comprobado(P,[A],false,Min),assertion(Min==null).
test(criterio_cambios_certifica_minimo_aun_sin_comparacion,[setup(nb_setval(wif_comparacion_tiempo,true)),cleanup(nb_setval(wif_comparacion_tiempo,false))]) :-
 P=_{criterio:cambios},A=_{cambios:2,costo:100,preferenciasCumplidas:1,productos:[]},
 minimo_cambios_comprobado(P,[A],false,Min),assertion(Min=:=2).
test(cero_cambios_certifica_minimo_aun_sin_comparacion,[setup(nb_setval(wif_comparacion_tiempo,true)),cleanup(nb_setval(wif_comparacion_tiempo,false))]) :-
 P=_{criterio:satisfaccion},A=_{cambios:0,costo:100,preferenciasCumplidas:1,productos:[]},
 minimo_cambios_comprobado(P,[A],false,Min),assertion(Min=:=0).
pedido_limite_agregado(P) :- P=_{personas:20,presupuesto:1000000,sinGluten:false,permitirQuitar:true,criterio:costo,
 items:[_{producto:pollo,cantidad:10,fijo:true},_{producto:agua,cantidad:30,fijo:false},_{producto:gaseosa,cantidad:30,fijo:false}]}.
mejor_con_limite(grupal_publico,P,A) :- assertion(usa_motor_fd(P)),condiciones(P,Cs),findall(X,plan_admisible(P,Cs,X),Planes),ordenar_planes(costo,Planes,[A|_]).
mejor_con_limite(dp,P,A) :- condiciones(P,Cs),resolver_grupal_dp(P,Cs,costo,[],20,0,A).
mejor_con_limite(fd,P0,A) :- length(Gs,20),maplist(=(_{nombre:invitado,gustos:_{pollo:prefiere}}),Gs),P=P0.put(invitados,Gs),condiciones(P,Cs),resolver_personal(P,Cs,costo,[],sin_limite,0,A).
test(reemplazo_no_genera_sesenta_unidades) :-
 P=_{personas:20,presupuesto:1000000,sinGluten:false,permitirQuitar:true,items:[_{producto:choripan,cantidad:30,fijo:false},_{producto:agua,cantidad:5,fijo:false}]},
 assertion(pedido_valido(P)),condiciones(P,Cs),preparar_busqueda(P,Cs,B),P.items=[L|_],
 assertion(\+eleccion(B,L,pollo,_,_)).
test(agrupar_respeta_limite_total) :- materializar(agua,20,A,_),materializar(agua,10,B,_),materializar(agua,11,C,_),
 agrupar([A,B],[I]),assertion(I.cantidad=:=30),assertion(\+agrupar([A,C],_)).
test(motores_optimizan_sin_superar_limite,[forall(member(M,[grupal_publico,dp,fd]))]) :-
 pedido_limite_agregado(P),assertion(pedido_valido(P)),once(mejor_con_limite(M,P,A)),
 assertion(A.costo=:=198000),assertion(A.cambios=:=0),forall(member(I,A.productos),assertion(I.cantidad=<30)).
pedido_con_comida_sobrante(P) :- P=_{personas:1,presupuesto:20000,sinGluten:false,permitirQuitar:true,criterio:cambios,
 items:[_{producto:pollo,cantidad:0.5,fijo:false},_{producto:hamburguesa_vegetal,cantidad:1,fijo:false},_{producto:agua,cantidad:1,fijo:false}],
 invitados:[_{nombre:paul,gustos:_{pollo:prefiere}}]}.
test(original_valido_con_sobrante_admite_cero_cambios) :-
 pedido_con_comida_sobrante(B),P=B.put(maxCambios,0),evaluar(P,R),
 assertion(R.posible==true),R.alternativas=[A|_],assertion(A.cambios=:=0),assertion(A.costo=:=R.costo),
 A.asignaciones=[G],assertion(G.producto==pollo).
test(sobrante_sin_aceptacion_se_puede_quitar_por_costo) :-
 pedido_con_comida_sobrante(B),P=B.put(criterio,costo),evaluar(P,R),R.alternativas=[A|_],
 assertion(A.costo=:=4600),assertion(A.cambios=:=1),assertion(\+ (member(I,A.productos),get_dict(producto,I,hamburguesa_vegetal))).
test(sobrante_solo_admite_cantidad_original_o_cero) :-
 pedido_con_comida_sobrante(P),condiciones(P,Cs),preparar_busqueda(P,Cs,B),
 findall(Q,cantidad_comida(B,hamburguesa_vegetal,Q),Qs),sort(Qs,Unicas),assertion(Unicas==[0,1]).
:- end_tests(negociacion).