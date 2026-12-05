:- encoding(utf8).
:- ensure_loaded(escenarios).
:- begin_tests(cantidades_bebidas_postres).
producto_test(Id,Cat,Precio,Porciones,Alcohol,_{id:Id,nombre:Id,categoria:Cat,precio:Precio,porciones:Porciones,unidad:unidad,paso:1,sinGluten:true,alcohol:Alcohol,dieta:vegano}).
catalogo_test(C) :- producto_test(comida,comida,10,1,false,F),producto_test(agua,bebida,10,1,false,A),producto_test(jugo,bebida,18,2,false,J),producto_test(cerveza,bebida,1,2,true,B),producto_test(fruta,postre,10,1,false,D),producto_test(torta,postre,18,2,false,T),C=[F,A,J,B,D,T].
:- meta_predicate con_catalogo(0).
con_catalogo(Goal) :- catalogo(Antes),catalogo_test(Nuevo),setup_call_cleanup(cargar_catalogo(Nuevo),Goal,cargar_catalogo(Antes)).
pedido(N,B,P) :- P=_{personas:N,presupuesto:B,sinGluten:false,permitirQuitar:true,criterio:costo,items:[_{producto:comida,cantidad:N,fijo:true},_{producto:agua,cantidad:30,fijo:false}]}.
con_perfiles(P,Q) :- length(Gs,P.personas),maplist(=(_{nombre:persona,dieta:vegano,gustos:_{comida:prefiere}}),Gs),Q=P.put(invitados,Gs).
resolver(P,A) :- condiciones(P,Cs),resolver_personal(P,Cs,costo,[],sin_limite,0,A).

test(reducir_bebida_no_exige_mas_dinero) :- con_catalogo((pedido(1,20,P),evaluar(P,R),R.alternativas=[A|_],assertion(A.costo=:=20),cantidad_producto(agua,A.productos,Q),assertion(Q=:=1),assertion(A.cambios=:=1),assertion(R.ampliacion==null))).
test(reducir_bebida_con_perfiles) :- con_catalogo((pedido(1,20,P),con_perfiles(P,Q),resolver(Q,A),assertion(A.costo=:=20),assertion(A.preferenciasCumplidas=:=1))).
test(bebida_se_puede_mezclar) :- con_catalogo((pedido(3,58,P),resolver(P,A),assertion(A.costo=:=58),cantidad_producto(agua,A.productos,W),cantidad_producto(jugo,A.productos,J),assertion(W=:=1),assertion(J=:=1),assertion(A.cambios=:=2))).
test(mezcla_con_perfiles_mismo_minimo) :- con_catalogo((pedido(3,58,P),con_perfiles(P,Q),resolver(Q,A),assertion(A.costo=:=58))).
test(no_introduce_alcohol_barato) :- con_catalogo((pedido(3,58,P),resolver(P,A),assertion(\+ (member(I,A.productos),get_dict(producto,I,cerveza))))).
test(fija_no_se_reduce,[fail]) :- con_catalogo((pedido(1,20,B),P=B.put(items,[_{producto:comida,cantidad:1,fijo:true},_{producto:agua,cantidad:30,fijo:true}]),resolver(P,_))).
test(cero_cambios_no_reduce) :- con_catalogo((pedido(1,310,B),P=B.put(maxCambios,0),resolver(P,A),assertion(A.costo=:=310),assertion(A.cambios=:=0))).
test(veinte_y_cantidad_maxima) :- con_catalogo((pedido(20,380,P),resolver(P,A),assertion(A.costo=:=380),forall(member(I,A.productos),assertion(I.cantidad=<30)))).
test(postre_obligatorio_reduce) :- con_catalogo((pedido(1,30,B),P=B.put(_{permitirQuitar:false,items:[_{producto:comida,cantidad:1,fijo:true},_{producto:agua,cantidad:1,fijo:true},_{producto:fruta,cantidad:4,fijo:false}]}),resolver(P,A),assertion(A.costo=:=30),porciones(postre,A.productos,S),assertion(S>=1))).
test(postre_opcional_puede_quitarse) :- con_catalogo((pedido(1,20,B),P=B.put(items,[_{producto:comida,cantidad:1,fijo:true},_{producto:agua,cantidad:1,fijo:true},_{producto:fruta,cantidad:4,fijo:false}]),resolver(P,A),assertion(A.costo=:=20),porciones(postre,A.productos,S),assertion(S=:=0))).
test(postre_fijo_se_conserva) :- con_catalogo((pedido(1,60,B),P=B.put(items,[_{producto:comida,cantidad:1,fijo:true},_{producto:agua,cantidad:1,fijo:true},_{producto:fruta,cantidad:4,fijo:true}]),resolver(P,A),assertion(A.costo=:=60))).
catalogo_extremo(C) :- producto_test(plato,comida,1,1,false,F),producto_test(bebida,bebida,1,1,false,W),
 findall(X,(between(1,34,K),atom_concat(extra_,K,Id),producto_test(Id,extra,1000000,0,false,X)),Xs),append([F,W],Xs,C).
:- meta_predicate con_catalogo_extremo(0).
con_catalogo_extremo(Goal) :- catalogo(Antes),catalogo_extremo(C),setup_call_cleanup(cargar_catalogo(C),Goal,cargar_catalogo(Antes)).
test(presupuesto_liberado_no_tiene_tope_artificial) :- con_catalogo_extremo((
 findall(_{producto:Id,cantidad:30,fijo:true},(producto(Id,_,extra,_,_,_,_)),Extras),
 append([_{producto:plato,cantidad:1,fijo:true},_{producto:bebida,cantidad:1,fijo:true}],Extras,Items),
 P=_{personas:1,presupuesto:1,sinGluten:false,permitirQuitar:true,items:Items},condiciones(P,Cs),
 ampliacion_minima(P,Cs,A),assertion(A\==null),assertion(A.costo=:=1020000002),assertion(A.presupuestoNecesario=:=1020000002),
 assertion(A.cambios=:=0),limite_dinero(P,Cs,Activo),assertion(Activo=:=1))).
:- end_tests(cantidades_bebidas_postres).
