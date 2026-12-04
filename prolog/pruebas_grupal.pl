:- encoding(utf8).
:- ensure_loaded(escenarios).
:- begin_tests(grupal_cantidades).

ajustar_asado(P,Q) :- (P.id==asado->Q=P.put(_{porciones:5,paso:1});Q=P).
catalogo_captura(Anterior) :- catalogo(Anterior),maplist(ajustar_asado,Anterior,Base),
 append(Base,[_{id:fernet_test,nombre:fernet,categoria:bebida,precio:1,porciones:10,unidad:botella,sinGluten:false,alcohol:true,dieta:sin_clasificar,paso:1}],Nuevo),cargar_catalogo(Nuevo).
pedido_captura(N,B,P) :- P=_{personas:N,presupuesto:B,sinGluten:false,permitirQuitar:true,criterio:costo,invitados:[],
 items:[_{producto:asado,cantidad:2,fijo:false},_{producto:choripan,cantidad:1,fijo:false},_{producto:hamburguesa_vegetal,cantidad:3,fijo:false},
 _{producto:cerveza,cantidad:2,fijo:false},_{producto:gaseosa,cantidad:1,fijo:true},_{producto:carbon,cantidad:1,fijo:true},
 _{producto:hielo,cantidad:1,fijo:true},_{producto:pan,cantidad:1,fijo:true},_{producto:fernet_test,cantidad:1,fijo:true}]}.
comprobar_compra(P,A) :- assertion(A.costo=<P.presupuesto),assertion(cubre(P,A.productos)),
 condiciones(P,Cs),assertion(maplist(respeta_fijo(P,A.productos),Cs)),
 forall(member(I,A.productos),(assertion(I.cantidad>0),assertion(I.cantidad=<30))),
 assertion(A.asignaciones==[]),assertion(A.preferenciasCumplidas=:=0).

test(captura_seis_ajusta_comida_y_cubre,[setup(catalogo_captura(C)),cleanup(cargar_catalogo(C))]) :-
 pedido_captura(6,60000,P),evaluar(P,R),R.alternativas=[A|_],comprobar_compra(P,A),
 assertion(R.costo=:=65301),assertion(A.costo=:=27601),assertion(R.diagnostico.estado==viable),
 cantidad_producto(asado,A.productos,QA),cantidad_producto(choripan,A.productos,QC),assertion(QA=:=1),assertion(QC=:=0.25),
 porciones(comida,A.productos,S),assertion(S=:=6),assertion(R.coberturaEstado==no_necesaria),
 assertion(R.comparacionCompleta==true),assertion(R.traza.invitados==[]).
test(captura_uno_ya_no_exige_veinte_porciones,[setup(catalogo_captura(C)),cleanup(cargar_catalogo(C))]) :-
 pedido_captura(1,16000,P),evaluar(P,R),R.alternativas=[A|_],comprobar_compra(P,A),assertion(A.costo=:=15601),
 porciones(comida,A.productos,S),assertion(S=:=1).
test(captura_cobertura_parcial_ajusta_cantidades,[setup(catalogo_captura(C)),cleanup(cargar_catalogo(C))]) :-
 pedido_captura(6,20000,P),evaluar(P,R),assertion(R.alternativas==[]),assertion(R.coberturaEstado==completa),
 A=R.coberturaParcial,assertion(A.personasCubiertas=:=2),assertion(A.personasSinCubrir=:=4),assertion(A.maximoComprobado==true),
 assertion(A.costo=<20000),assertion(A.sinCubrir==[]),assertion(A.asignaciones==[]),
 Q=P.put(personas,3),condiciones(Q,Cs),assertion(\+factible(Q,Cs)).
test(captura_presupuesto_minimo_y_diagnostico_mismo_espacio,[setup(catalogo_captura(C)),cleanup(cargar_catalogo(C))]) :-
 pedido_captura(6,10000,P),evaluar(P,R),assertion(R.ampliacion.costo=:=27601),assertion(R.ampliacion.presupuestoNecesario=:=27601),
 assertion(R.coberturaEstado==sin_cobertura),Q=P.put(presupuesto,27600),condiciones(Q,Cs),assertion(\+factible(Q,Cs)),
 S=P.put(presupuesto,27601),assertion(factible(S,Cs)),assertion(R.diagnostico.minimoPorInclusion==true).
test(captura_max_cambios_cero_conserva_cantidades,[setup(catalogo_captura(C)),cleanup(cargar_catalogo(C))]) :-
 pedido_captura(6,60000,B),P=B.put(maxCambios,0),evaluar(P,R),assertion(R.alternativas==[]),
 assertion(R.ampliacion.costo=:=65301),assertion(R.ampliacion.cambios=:=0).
test(captura_max_un_cambio_permita_reducir,[setup(catalogo_captura(C)),cleanup(cargar_catalogo(C))]) :-
 pedido_captura(6,60000,B),P=B.put(maxCambios,1),evaluar(P,R),R.alternativas=[A|_],comprobar_compra(P,A),assertion(A.cambios=:=1).

catalogo_mixto(Anterior) :- catalogo(Anterior),cargar_catalogo([
 _{id:plato_a,nombre:a,categoria:comida,precio:5,porciones:2,unidad:pack,sinGluten:false,alcohol:false,dieta:vegano,paso:1},
 _{id:plato_b,nombre:b,categoria:comida,precio:3,porciones:1,unidad:pack,sinGluten:true,alcohol:false,dieta:vegano,paso:1},
 _{id:agua_test,nombre:agua,categoria:bebida,precio:1,porciones:20,unidad:botella,sinGluten:true,alcohol:false,dieta:sin_clasificar,paso:1}]).
pedido_mixto(P) :- P=_{personas:3,presupuesto:20,sinGluten:false,permitirQuitar:true,criterio:costo,invitados:[],
 items:[_{producto:plato_a,cantidad:3,fijo:false},_{producto:agua_test,cantidad:1,fijo:true}]}.
test(dos_lineas_mezclan_comidas_para_menor_costo,[setup(catalogo_mixto(C)),cleanup(cargar_catalogo(C))]) :-
 pedido_mixto(P),evaluar(P,R),R.alternativas=[A|_],comprobar_compra(P,A),assertion(A.costo=:=9),
 cantidad_producto(plato_a,A.productos,QA),cantidad_producto(plato_b,A.productos,QB),assertion(QA=:=1),assertion(QB=:=1).
test(gluten_se_aplica_a_comidas_agregadas,[setup(catalogo_mixto(C)),cleanup(cargar_catalogo(C))]) :-
 pedido_mixto(B),P=B.put(sinGluten,true),evaluar(P,R),R.alternativas=[A|_],comprobar_compra(P,A),assertion(A.costo=:=10),
 forall(member(I,A.productos),assertion(apto(true,I.producto))).
test(comida_fija_incompatible_no_se_elimina,[setup(catalogo_mixto(C)),cleanup(cargar_catalogo(C))]) :-
 pedido_mixto(B),B.items=[L,W],F=L.put(fijo,true),P=B.put(_{sinGluten:true,items:[F,W]}),evaluar(P,R),
 assertion(R.alternativas==[]),assertion(R.ampliacion==null).
test(comida_fija_no_crece_y_se_completa,[setup(catalogo_mixto(C)),cleanup(cargar_catalogo(C))]) :-
 pedido_mixto(B),B.items=[L,W],F=L.put(_{fijo:true,cantidad:1}),P=B.put(items,[F,W]),evaluar(P,R),
 R.alternativas=[A|_],comprobar_compra(P,A),cantidad_producto(plato_a,A.productos,Q),assertion(Q=:=1),assertion(A.costo=:=9).
test(agrega_comida_si_original_solo_tenia_bebida,[setup(catalogo_mixto(C)),cleanup(cargar_catalogo(C))]) :-
 pedido_mixto(B),B.items=[_,W],P=B.put(items,[W]),evaluar(P,R),R.alternativas=[A|_],comprobar_compra(P,A),assertion(A.costo=:=9).
test(original_sobrante_se_conserva_al_minimizar_cambios,[setup(catalogo_mixto(C)),cleanup(cargar_catalogo(C))]) :-
 pedido_mixto(B),P=B.put(_{criterio:cambios,maxCambios:0}),evaluar(P,R),R.alternativas=[A|_],assertion(A.cambios=:=0),assertion(A.costo=:=16),
 cantidad_producto(plato_a,A.productos,Q),assertion(Q=:=3).
test(grupo_equivale_a_todos_aceptan_sin_inventar_perfiles,[setup(catalogo_mixto(C)),cleanup(cargar_catalogo(C)),forall(member(M,[costo,cambios,satisfaccion]))]) :-
 pedido_mixto(B),P=B.put(criterio,M),evaluar(P,R),
 Q=P.put(invitados,[_{nombre:uno,gustos:_{plato_a:acepta,plato_b:acepta}},_{nombre:dos,gustos:_{plato_a:acepta,plato_b:acepta}},_{nombre:tres,gustos:_{plato_a:acepta,plato_b:acepta}}]),evaluar(Q,S),
 findall(K,(member(A,R.alternativas),K=A.costo-A.cambios),Ks),findall(K,(member(A,S.alternativas),K=A.costo-A.cambios),Ls),assertion(Ks==Ls),
 forall(member(A,R.alternativas),assertion(A.asignaciones==[])).
:- end_tests(grupal_cantidades).