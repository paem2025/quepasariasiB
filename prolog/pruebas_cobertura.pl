:- encoding(utf8).
:- ensure_loaded(pruebas_mejoras).
:- begin_tests(cobertura).
test(maximo_y_reparto) :-
 plunit_mejoras:base(10000,P),evaluar(P,R),A=R.coberturaParcial,
 assertion(R.coberturaEstado==completa),assertion(A.personasCubiertas=:=2),
 assertion(A.personasSinCubrir=:=1),assertion(A.costo=<10000),
 length(A.asignaciones,2),length(A.sinCubrir,1),
 condiciones(P,Cs),assertion(\+resolver_personal(P,Cs,ninguno,[],40,0,_)).
test(ninguno_con_dinero_insuficiente) :-
 plunit_mejoras:base(1,P),evaluar(P,R),assertion(R.coberturaParcial==null),assertion(R.coberturaEstado==sin_cobertura).
test(no_reducir_si_alcanza) :-
 plunit_mejoras:base(20000,P),evaluar(P,R),assertion(R.coberturaParcial==null),assertion(R.coberturaEstado==no_necesaria).
test(explora_subgrupos_no_solo_primeros) :-
 plunit_mejoras:base(10000,B),B.invitados=[G|_],
 V=G.put(_{nombre:vegano,dieta:vegano,gustos:_{asado:rechaza,pollo:rechaza,choripan:rechaza,provoleta:rechaza,hamburguesa_vegetal:acepta}}),
 P=B.put(_{sinGluten:true,invitados:[V,G,G]}),evaluar(P,R),A=R.coberturaParcial,
 assertion(A.personasCubiertas=:=2),assertion(A.sinCubrir==[vegano]),
 forall(member(X,A.asignaciones),assertion(X.nombre==amigo)).
test(fijos_no_se_relajan, [nondet]) :-
 plunit_mejoras:base(10000,B),B.items=[L,W],F=L.put(fijo,true),P=B.put(items,[F,W]),
 evaluar(P,R),assertion(R.coberturaEstado==sin_cobertura).
test(sin_perfiles) :-
 plunit_mejoras:base(15000,B),P=B.put(_{invitados:[],items:[_{producto:asado,cantidad:1,fijo:true},_{producto:agua,cantidad:1,fijo:false}]}),evaluar(P,R),A=R.coberturaParcial,
 assertion(A.personasCubiertas>0),assertion(A.personasCubiertas<3),assertion(A.costo=<15000).
:- end_tests(cobertura).
