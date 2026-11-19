:- encoding(utf8).
:- ensure_loaded(escenarios).
:- begin_tests(mejoras).
base(B,P) :- G=_{nombre:amigo,dieta:sin_restriccion,gustos:_{asado:prefiere,pollo:acepta,choripan:rechaza,provoleta:rechaza,hamburguesa_vegetal:rechaza}},P=_{personas:3,presupuesto:B,sinGluten:false,permitirQuitar:true,criterio:satisfaccion,invitados:[G,G,G],items:[_{producto:asado,cantidad:1.5,fijo:false},_{producto:agua,cantidad:1,fijo:false}]}.
test(mas_plata_mejora_gustos_minimo_exacto) :- base(15000,P),evaluar(P,R),A=R.siguienteOpcion,assertion(A\==null),assertion(A.costo=:=16600),assertion(A.aumento=:=1600),assertion(A.preferenciasCumplidas=:=2),assertion(A.preferenciasAntes=:=1),condiciones(P,Cs),delete(Cs,presupuesto,Sin),Pm=P.put(presupuesto,16599),assertion(\+resolver_personal(Pm,[presupuesto|Sin],costo,[],40,2,_)).
test(sin_mejora_si_original_ya_cumple_todo) :- base(20000,P),evaluar(P,R),assertion(R.siguienteOpcion==null).
test(sin_oferta_de_mejora_si_no_alcanza_ningun_plan) :- base(1000,P),evaluar(P,R),assertion(R.siguienteOpcion==null),assertion(R.ampliacion\==null).
test(no_sugiere_dinero_para_incompatibilidad) :- base(70000,B),G=_{nombre:ana,dieta:vegano,gustos:_{asado:rechaza,pollo:rechaza,choripan:rechaza,provoleta:rechaza,hamburguesa_vegetal:prefiere}},P=B.put(_{invitados:[G,G,G],sinGluten:true}),evaluar(P,R),assertion(R.diagnostico.estado==restricciones_obligatorias),assertion(R.siguienteOpcion==null),assertion(R.ampliacion==null).
test(mas_plata_conserva_original_grupal) :- base(25000,B),P=B.put(_{personas:6,invitados:[],items:[_{producto:asado,cantidad:3,fijo:false},_{producto:agua,cantidad:2,fijo:false}]}),evaluar(P,R),A=R.siguienteOpcion,assertion(A.costo=:=39200),assertion(A.aumento=:=14200),assertion(A.cambios=:=0),assertion(A.tipoMejora==cambios).
:- end_tests(mejoras).