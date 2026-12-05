:- encoding(utf8).
:- ensure_loaded(escenarios).
:- begin_tests(escala_20).
perfil_base(N,G) :- G=_{nombre:N,dieta:sin_restriccion,gustos:_{asado:prefiere,pollo:acepta,choripan:rechaza,provoleta:rechaza,hamburguesa_vegetal:rechaza}}.
pedido(N,B,P) :- length(Gs,N),maplist(perfil_base(invitado),Gs),P=_{personas:N,presupuesto:B,sinGluten:false,permitirQuitar:true,items:[_{producto:asado,cantidad:10,fijo:false},_{producto:agua,cantidad:5,fijo:false}],invitados:Gs}.
oraculo(P,Cs,A) :- preparar_busqueda(P,Cs,B),limite_dinero(P,Cs,L),
 (usa_gustos(P)->construir_personal_oraculo(B,L,Raw,Costo,Asig,Satis);construir_grupal_oraculo(B,L,Raw,Costo),Asig=[],Satis=0),
 agrupar(Raw,Items),cubre(B,Items),maplist(respeta_fijo(P,Items),Cs),respeta_opcionales(P,Items,Cs),cambios_del_plan(P,Items,C,T),
 (memberchk(max_cambios,Cs)->limite_cambios(P,M),C=<M;true),A=plan{costo:Costo,cambios:C,preferenciasCumplidas:Satis,productos:Items,asignaciones:Asig,explicaciones:T}.
% Enumeracion del mismo dominio sin la poda dinamica, para contrastar top 3 y Pareto.
comidas_grupal_oraculo([],_,[],0).
comidas_grupal_oraculo([Id|Ids],P,Items,Costo) :- cantidad_comida_grupal_dp(P,Id,Q),
 (Q=:=0->Parcial=[],C=0;apto(P.sinGluten,Id),materializar(Id,Q,I,C),Parcial=[I]),
 comidas_grupal_oraculo(Ids,P,Resto,CR),append(Parcial,Resto,Items),Costo is C+CR.
construir_grupal_oraculo(P,L,Items,Costo) :- findall(Id,producto(Id,_,comida,_,_,_,_),Ids),
 comidas_grupal_oraculo(Ids,P,Comidas,CC),CC=<L,Resto is L-CC,otros_oraculo(P,Resto,Otros,CO),append(Comidas,Otros,Items),Costo is CC+CO.
construir_personal_oraculo(P,L,Items,Costo,Asig,Satis) :-
 findall(Id,producto(Id,_,comida,_,_,_,_),Ids),comidas(Ids,P,L,Comidas,CC,_,_),asignar_gustos(P,Comidas,Asig,Satis),
 Resto is L-CC,otros_oraculo(P,Resto,Otros,CO),append(Comidas,Otros,Items),Costo is CC+CO.
otros_oraculo(P,L,Items,Costo) :- findall(Id,(producto(Id,_,Cat,_,_,_,_),categoria_cantidad_flexible(Cat)),Ids),
 comidas_grupal_oraculo(Ids,P,Consumo,CC),CC=<L,Resto is L-CC,include(linea_extra,P.items,Extras),
 construir(Extras,P,Resto,Otros,CO,_,_),append(Consumo,Otros,Items),Costo is CC+CO.
metrica(A,m(A.costo,A.cambios,A.preferenciasCumplidas)).
metricas(As,Ms) :- maplist(metrica,As,Raw),sort(Raw,Ms).
orden_metrica(satisfaccion,A,k(N,A.cambios,A.costo)) :- N is -A.preferenciasCumplidas.
orden_metrica(cambios,A,k(A.cambios,N,A.costo)) :- N is -A.preferenciasCumplidas.
orden_metrica(costo,A,k(A.costo,N,A.cambios)) :- N is -A.preferenciasCumplidas.
orden_tres(M,As,Keys) :- findall(K,(member(A,As),orden_metrica(M,A,K)),Raw),msort(Raw,Sorted),primeros(3,Sorted,Keys).
comprobar_oraculo(P) :- condiciones(P,Cs),findall(A,distinct(Compras,(oraculo(P,Cs,A),Compras=A.productos)),Todos),
 negociar(P,_,D),modo(P,M),orden_tres(M,Todos,Esperado),orden_tres(M,D.alternativas,Real),assertion(Real==Esperado),
 frontera(Todos,F),metricas(F,MF),metricas(D.pareto,MD),(D.comparacionCompleta==true->assertion(MD==MF);forall(member(X,MD),assertion(memberchk(X,MF)))).
test(limite_20_valido) :- pedido(20,200000,P),assertion(pedido_valido(P)).
test(limite_21_rechazado,[fail]) :- pedido(21,200000,P),pedido_valido(P).
test(veinte_conservan_original) :- pedido(20,200000,P),call_with_time_limit(10,evaluar(P,D)),D.alternativas=[A|_],assertion(A.cambios=:=0),assertion(A.preferenciasCumplidas=:=20),assertion(A.costo=:=128000).
test(veinte_presupuesto_imposible) :- pedido(20,1,P),call_with_time_limit(10,evaluar(P,D)),assertion(D.alternativas==[]),assertion(D.ampliacion.costo=:=68000).
test(optimizador_equivale_enumeracion,[forall((member(B,[10000,20000,50000]),member(M,[satisfaccion,cambios,costo])))]) :- pedido(3,B,P0),P=P0.put(_{criterio:M,items:[_{producto:asado,cantidad:1.5,fijo:false},_{producto:agua,cantidad:1,fijo:false}]}),comprobar_oraculo(P).
test(lista_grande_equivale_enumeracion,[forall(member(M,[satisfaccion,cambios,costo]))]) :- P=_{personas:3,presupuesto:25000,sinGluten:false,permitirQuitar:true,criterio:M,invitados:[],items:[_{producto:asado,cantidad:1.5,fijo:false},_{producto:agua,cantidad:1,fijo:false},_{producto:helado,cantidad:1,fijo:false},_{producto:carbon,cantidad:1,fijo:false},_{producto:hielo,cantidad:1,fijo:false},_{producto:pan,cantidad:1,fijo:false}]},comprobar_oraculo(P).
test(sexta_comida_dinamica,[setup((assertz(user:producto(pizza_test,'Pizza',comida,8000,4,unidad,true)),assertz(user:tipo_dieta(pizza_test,vegano)))),cleanup((retractall(user:producto(pizza_test,_,_,_,_,_,_)),retractall(user:tipo_dieta(pizza_test,_))))]) :- G=_{nombre:vegan,dieta:vegano,gustos:_{asado:rechaza,pollo:rechaza,choripan:rechaza,provoleta:rechaza,hamburguesa_vegetal:rechaza,pizza_test:prefiere}},length(Gs,20),maplist(=(G),Gs),pedido(20,200000,B),P=B.put(invitados,Gs),call_with_time_limit(10,evaluar(P,D)),D.alternativas=[A|_],assertion(A.preferenciasCumplidas=:=20),member(I,A.productos),I.producto==pizza_test,assertion(I.cantidad=:=5).
% La poda debe conservar tres compras distintas incluso cuando sus metricas empatan.
test(dp_empates_preserva_tres_con_mejor_nuevo,[forall(permutation([estado(100,1,[a]),estado(100,1,[b]),estado(100,1,[c]),estado(90,1,[d])],Entrada))]) :-
 foldl(insertar_estado_dp,Entrada,[],Estados),length(Estados,3),
 assertion(memberchk(estado(90,1,[d]),Estados)).

crear_comidas_empate_dp :- forall(member(Id-Precio,[empate_a-100,empate_b-100,empate_c-100,empate_d-90]),assertz(user:producto(Id,Id,comida,Precio,2,unidad,true))).
limpiar_comidas_empate_dp :- forall(member(Id,[empate_a,empate_b,empate_c,empate_d]),retractall(user:producto(Id,_,_,_,_,_,_))).
test(dp_recomendaciones_empatadas_equivalen_enumeracion,[setup(crear_comidas_empate_dp),cleanup(limpiar_comidas_empate_dp)]) :-
 P=_{personas:1,presupuesto:100000,sinGluten:false,permitirQuitar:true,criterio:costo,invitados:[],
 items:[_{producto:asado,cantidad:0.5,fijo:false},_{producto:agua,cantidad:1,fijo:true},
 _{producto:carbon,cantidad:1,fijo:true},_{producto:hielo,cantidad:1,fijo:true},
 _{producto:pan,cantidad:1,fijo:true},_{producto:ensalada,cantidad:1,fijo:true}]},
 comprobar_oraculo(P).
perfil_postre(asado,_{nombre:invitado,dieta:sin_restriccion,gustos:_{asado:prefiere,pollo:acepta,choripan:acepta,provoleta:acepta,hamburguesa_vegetal:acepta}}).
perfil_postre(pollo,_{nombre:invitado,dieta:sin_restriccion,gustos:_{asado:acepta,pollo:prefiere,choripan:acepta,provoleta:acepta,hamburguesa_vegetal:acepta}}).
perfil_postre(provoleta,_{nombre:invitado,dieta:vegetariano,gustos:_{asado:rechaza,pollo:rechaza,choripan:rechaza,provoleta:prefiere,hamburguesa_vegetal:acepta}}).
perfil_postre(hamburguesa_vegetal,_{nombre:invitado,dieta:vegano,gustos:_{asado:rechaza,pollo:rechaza,choripan:rechaza,provoleta:rechaza,hamburguesa_vegetal:prefiere}}).
test(veinte_postre_comparacion_acotada_sin_perder_top_tres) :-
 findall(G,(member(F,[asado,pollo,provoleta,hamburguesa_vegetal]),between(1,5,_),perfil_postre(F,G)),Gs),
 P=_{personas:20,presupuesto:200000,sinGluten:false,permitirQuitar:false,criterio:satisfaccion,invitados:Gs,
 items:[_{producto:asado,cantidad:10,fijo:false},_{producto:agua,cantidad:5,fijo:false},_{producto:helado,cantidad:5,fijo:false}]},
 call_with_time_limit(15,evaluar(P,R)),
 assertion(R.busquedaCompleta==true),assertion(R.comparacionCompleta==false),assertion(R.totalPareto==null),
 findall(C,(member(A,R.alternativas),C=A.costo),Costos),assertion(Costos==[129000,132000,134000]),
 forall(member(A,R.alternativas),(assertion(A.preferenciasCumplidas=:=20),assertion(A.cambios=:=4),assertion(cubre(P,A.productos)),assertion(A.costo=<200000),length(A.asignaciones,20))).
:- end_tests(escala_20).
