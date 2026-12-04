:- encoding(utf8).
:- ensure_loaded(escenarios).
:- begin_tests(plan_libre).
base(B,Items,_{personas:6,presupuesto:B,sinGluten:false,permitirQuitar:true,items:Items}).
item(Id,Q,F,_{producto:Id,cantidad:Q,fijo:F}).
completo(B,P) :- item(asado,3,false,A),item(agua,2,false,W),base(B,[A,W],P).
test(original) :- completo(50000,P),once(evaluar(P,R)),assertion(R.posible==true),assertion(R.costo=:=39200),R.alternativas=[A|_],assertion(A.cambios=:=0).
test(presupuesto_y_orden) :- completo(25000,P),once(evaluar(P,R)),assertion(R.posible==false),R.alternativas=[A|_],assertion(A.costo=<25000),assertion(A.cambios=:=2),porciones(comida,A.productos,S),assertion(S>=6).
test(fijo_se_conserva) :- item(asado,3,true,A),item(agua,2,false,W),base(10000,[A,W],P),once(evaluar(P,R)),assertion(R.alternativas==[]),assertion(R.ampliacion.aumento=:=29200),member(M,R.ampliacion.productos),M.producto==asado,assertion(M.cantidad=:=3).
test(completar_porciones) :- item(asado,1,false,A),item(agua,2,false,W),base(50000,[A,W],P),once(evaluar(P,R)),assertion(R.posible==false),R.alternativas=[Plan|_],assertion(Plan.cambios=:=1),porciones(comida,Plan.productos,S),assertion(S>=6).
test(fijo_insuficiente_se_completa_sin_modificarlo) :- item(asado,1,true,A),item(agua,2,true,W),base(50000,[A,W],P),once(evaluar(P,R)),R.alternativas=[Plan|_],assertion(R.posible==false),assertion(R.ampliacion==null),cantidad_producto(asado,Plan.productos,Q),assertion(Q=:=1),porciones(comida,Plan.productos,S),assertion(S>=6),assertion(Plan.cambios=:=1).
test(sin_gluten) :- item(choripan,3,false,A),item(cerveza,3,false,W),base(50000,[A,W],B),P=B.put(sinGluten,true),once(evaluar(P,R)),R.alternativas=[Plan|_],forall(member(I,Plan.productos),assertion(apto(true,I.producto))).
test(sin_gluten_fijo) :- item(choripan,3,true,A),item(agua,2,false,W),base(50000,[A,W],B),P=B.put(sinGluten,true),once(evaluar(P,R)),assertion(R.alternativas==[]),assertion(R.ampliacion==null).
test(sin_alcohol_nuevo) :- completo(50000,P),once(evaluar(P,R)),forall((member(A,R.alternativas),member(I,A.productos)),assertion(I.producto\==cerveza)).
test(categoria_faltante) :- item(asado,3,false,A),base(50000,[A],P),once(evaluar(P,R)),assertion(R.alternativas==[]),assertion(R.ampliacion==null).
test(duplicados_rechazados,[fail]) :- item(asado,1,false,A),base(50000,[A,A],P),pedido_valido(P).
test(limite_cantidad,[fail]) :- item(asado,31,false,A),base(50000,[A],P),pedido_valido(P).
test(catalogo) :- catalogo(C),length(C,14).
test(agrupacion) :- materializar(agua,1,A,_),materializar(agua,2,B,_),agrupar([A,B],[I]),assertion(I.cantidad=:=3),assertion(I.subtotal=:=4800).
test(postre_obligatorio) :- item(asado,3,false,A),item(agua,2,false,W),item(helado,2,false,H),base(50000,[A,W,H],B),P=B.put(permitirQuitar,false),once(evaluar(P,R)),R.alternativas=[Plan|_],porciones(postre,Plan.productos,S),assertion(S>=6).
test(cantidad_fija_no_crece) :- item(asado,2,true,A),item(pollo,1,false,C),item(agua,2,false,W),base(60000,[A,C,W],P),once(evaluar(P,R)),forall((member(Plan,R.alternativas),member(I,Plan.productos),I.producto==asado),assertion(I.cantidad=:=2)).
test(mismo_plan_distintas_vaquitas) :- completo(10000,Base),once(evaluar(Base,Bajo)),assertion(Bajo.alternativas==[]),Medio=Base.put(presupuesto,25000),once(evaluar(Medio,RM)),RM.alternativas=[AM|_],assertion(AM.cambios=:=2),Alto=Base.put(presupuesto,50000),once(evaluar(Alto,RA)),RA.alternativas=[AA|_],assertion(AA.cambios=:=0),assertion(Base.presupuesto=:=10000),assertion(Base.items==Alto.items).
perfil(N,A,P,C,_{nombre:N,asado:A,pollo:P,choripan:C}).
grupo(B,G,P) :- item(asado,1,false,A),item(agua,1,true,W),base(B,[A,W],Base),length(G,N),P=Base.put(_{personas:N,invitados:G}).
test(gustos_opuestos_mezcla,[nondet]) :- perfil(juan,rechaza,prefiere,rechaza,J),perfil(pedro,prefiere,rechaza,rechaza,D),grupo(30000,[J,D],P),once(evaluar(P,R)),assertion(R.posible==false),R.alternativas=[Plan|_],assertion(Plan.preferenciasCumplidas=:=2),member(A,Plan.productos),A.producto==asado,member(C,Plan.productos),C.producto==pollo,Plan.asignaciones=[AJ,AD],assertion(AJ.producto==pollo),assertion(AD.producto==asado).
test(segunda_opcion_por_presupuesto) :- perfil(juan,prefiere,acepta,rechaza,J),perfil(pedro,prefiere,acepta,rechaza,D),grupo(8000,[J,D],P),once(evaluar(P,R)),R.alternativas=[Plan|_],assertion(Plan.preferenciasCumplidas=:=0),assertion(Plan.costo=:=7600),forall(member(A,Plan.asignaciones),assertion(A.producto==pollo)).
test(mas_plata_mas_preferencias) :- perfil(juan,prefiere,acepta,rechaza,J),perfil(pedro,prefiere,acepta,rechaza,D),grupo(14000,[J,D],P),once(evaluar(P,R)),R.alternativas=[Plan|_],assertion(Plan.preferenciasCumplidas=:=2),assertion(Plan.costo=:=13600).
test(nadie_recibe_rechazado) :- perfil(juan,rechaza,prefiere,acepta,J),perfil(pedro,prefiere,rechaza,rechaza,D),grupo(50000,[J,D],P),once(evaluar(P,R)),forall((member(Plan,R.alternativas),nth1(K,Plan.asignaciones,A),nth1(K,P.invitados,G)),(get_dict(A.producto,G,Pref),assertion(Pref\==rechaza))).
test(asignacion_global_no_voraz) :- perfil(ana,prefiere,acepta,rechaza,A),perfil(beto,prefiere,rechaza,rechaza,B),perfil(cami,prefiere,rechaza,rechaza,C),grupo(50000,[A,B,C],P),materializar(asado,1,IA,_),materializar(pollo,1,IP,_),asignar_gustos(P,[IA,IP],Asignaciones,S),assertion(S=:=2),Asignaciones=[Primera|_],assertion(Primera.producto==pollo).
test(gustos_rechaza_todo,[fail]) :- perfil(juan,rechaza,rechaza,rechaza,J),grupo(30000,[J],P),pedido_valido(P).
test(gustos_cantidad_perfiles,[fail]) :- perfil(juan,prefiere,acepta,acepta,J),grupo(30000,[J],B),P=B.put(personas,2),pedido_valido(P).
test(gustos_y_gluten) :- perfil(juan,rechaza,rechaza,prefiere,J),grupo(50000,[J],B),P=B.put(sinGluten,true),once(evaluar(P,R)),assertion(R.alternativas==[]),assertion(R.ampliacion==null).
test(cantidad_porciones_asignadas) :- perfil(ana,prefiere,rechaza,rechaza,A),perfil(beto,prefiere,rechaza,rechaza,B),perfil(cami,prefiere,rechaza,rechaza,C),grupo(50000,[A,B,C],P),once(evaluar(P,R)),R.alternativas=[Plan|_],capacidad(asado,Plan.productos,S),assertion(S>=3),assertion(Plan.preferenciasCumplidas=:=3).
test(gustos_respetan_cantidad_fija) :- perfil(juan,prefiere,acepta,rechaza,J),perfil(pedro,prefiere,acepta,rechaza,D),item(asado,2,true,A),item(agua,1,true,W),base(50000,[A,W],B),P=B.put(_{personas:2,invitados:[J,D]}),once(evaluar(P,R)),forall((member(Plan,R.alternativas),member(I,Plan.productos),I.producto==asado),assertion(I.cantidad=:=2)).
test(gustos_bebida_insuficiente_fija) :- perfil(juan,prefiere,acepta,rechaza,J),length(G,5),maplist(=(J),G),item(asado,3,false,A),item(agua,1,true,W),base(50000,[A,W],B),P=B.put(_{personas:5,invitados:G}),once(evaluar(P,R)),assertion(R.alternativas==[]),assertion(R.ampliacion==null).
test(comida_nueva,[setup(assertz(user:producto(pizza_test,'Pizza',comida,8000,4,pizza,false))),cleanup(retractall(user:producto(pizza_test,_,_,_,_,_,_)))]) :- item(pizza_test,2,false,A),item(agua,2,true,W),length(G,6),maplist(=(_{nombre:invitado,gustos:_{asado:rechaza,pollo:rechaza,choripan:rechaza,pizza_test:prefiere}}),G),base(25000,[A,W],B),P=B.put(_{invitados:G}),once(evaluar(P,R)),assertion(R.costo=:=19200),R.alternativas=[Plan|_],assertion(Plan.preferenciasCumplidas=:=6),forall(member(I,Plan.asignaciones),assertion(I.producto==pizza_test)).
test(alcohol_nuevo_no_se_introduce,[setup((assertz(user:producto(sidra_test,'Sidra',bebida,1000,4,botella,false)),assertz(user:alcoholico(sidra_test)))),cleanup((retractall(user:producto(sidra_test,_,_,_,_,_,_)),retractall(user:alcoholico(sidra_test))))]) :- assertion(\+reemplazo(agua,sidra_test)),assertion(reemplazo(cerveza,sidra_test)).
test(vegetariano_acepta_vegano) :- assertion(dieta_compatible(_{dieta:vegetariano},provoleta)),assertion(dieta_compatible(_{dieta:vegetariano},hamburguesa_vegetal)),assertion(\+dieta_compatible(_{dieta:vegetariano},asado)).
test(vegano_no_lacteos) :- assertion(dieta_compatible(_{dieta:vegano},hamburguesa_vegetal)),assertion(\+dieta_compatible(_{dieta:vegano},provoleta)).
test(grupo_mixto) :- G=[_{nombre:juan,dieta:sin_restriccion,gustos:_{asado:prefiere,pollo:acepta,choripan:acepta,provoleta:rechaza,hamburguesa_vegetal:rechaza}},_{nombre:ana,dieta:vegetariano,gustos:_{asado:prefiere,pollo:prefiere,choripan:prefiere,provoleta:prefiere,hamburguesa_vegetal:acepta}},_{nombre:lucas,dieta:vegano,gustos:_{asado:prefiere,pollo:prefiere,choripan:prefiere,provoleta:prefiere,hamburguesa_vegetal:prefiere}}],grupo(50000,G,P),once(evaluar(P,R)),R.alternativas=[Plan|_],assertion(Plan.preferenciasCumplidas=:=3),Plan.asignaciones=[_,A,L],assertion(A.producto==provoleta),assertion(L.producto==hamburguesa_vegetal).
test(vegetariano_sin_opcion) :- perfil(ana,prefiere,acepta,rechaza,B),G=B.put(dieta,vegetariano),grupo(50000,[G],P),once(evaluar(P,R)),assertion(R.alternativas==[]),assertion(R.ampliacion==null),assertion(R.problemas\==[]).
test(sin_clasificar_no_vegano,[setup(assertz(user:producto(nuevo_test,'Nuevo',comida,1000,2,pack,true))),cleanup(retractall(user:producto(nuevo_test,_,_,_,_,_,_)))]) :- assertion(\+dieta_compatible(_{dieta:vegano},nuevo_test)),assertion(\+dieta_compatible(_{dieta:vegetariano},nuevo_test)).
test(dieta_invalida,[fail]) :- perfil(ana,prefiere,acepta,rechaza,B),G=B.put(dieta,desconocida),grupo(50000,[G],P),pedido_valido(P).
test(precio_pollo_por_kilo) :- materializar(pollo,1.5,I,C),assertion(C=:=9000),assertion(I.porciones=:=3),assertion(I.unidad==kg).
test(precio_chorizos_por_kilo) :- materializar(choripan,0.5,I,C),assertion(C=:=5000),assertion(I.porciones=:=2),assertion(I.unidad==kg).
test(cantidad_fraccionaria_valida) :- assertion(linea_valida(_{producto:pollo,cantidad:1.5,fijo:true})).
test(cantidad_no_respeta_paso,[fail]) :- linea_valida(_{producto:pollo,cantidad:0.3,fijo:false}).
test(bebida_unidad_entera,[fail]) :- linea_valida(_{producto:agua,cantidad:0.5,fijo:false}).
test(peso_fijo_se_respeta) :- item(pollo,1.5,true,A),item(agua,1,true,W),base(12000,[A,W],B),P=B.put(personas,3),once(evaluar(P,R)),R.alternativas=[Plan|_],assertion(Plan.costo=:=10600),member(I,Plan.productos),I.producto==pollo,assertion(I.cantidad=:=1.5).
test(cantidad_casi_cero_rechazada,[fail]) :- linea_valida(_{producto:pollo,cantidad:0.00000001,fijo:false}).
test(cantidad_casi_multiplo_rechazada,[fail]) :- linea_valida(_{producto:pollo,cantidad:0.2500001,fijo:false}).
test(cantidad_cuarto_exacto_aceptada) :- assertion(linea_valida(_{producto:pollo,cantidad:0.25,fijo:false})).
:- end_tests(plan_libre).
:- ensure_loaded(pruebas_negociacion).
