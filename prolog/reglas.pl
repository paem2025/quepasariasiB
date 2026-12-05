:- encoding(utf8).
:- ensure_loaded(catalogo).
:- ensure_loaded(traza).
:- use_module(library(lists)).
:- ensure_loaded(preferencias).
apto(false, _).
apto(true, Id) :- producto(Id,_,_,_,_,_,true).
max_cantidad_producto(30).
linea_valida(L) :- is_dict(L),get_dict(producto,L,Id),atom(Id),producto(Id,_,_,_,_,_,_),get_dict(cantidad,L,Q),number(Q),Q>0,max_cantidad_producto(Max),Q=<Max,paso(Id,Paso),Multiplo is Q/Paso,Multiplo=:=round(Multiplo),get_dict(fijo,L,F),memberchk(F,[true,false]).
pedido_valido(P) :- is_dict(P),opciones_negociacion_validas(P),gustos_validos(P),get_dict(personas,P,N),integer(N),between(1,20,N),get_dict(presupuesto,P,B),integer(B),between(1,1000000,B),get_dict(sinGluten,P,G),memberchk(G,[true,false]),get_dict(permitirQuitar,P,Q),memberchk(Q,[true,false]),get_dict(items,P,Items),is_list(Items),length(Items,Len),Len>=1,maplist(linea_valida,Items),findall(Id,(member(L,Items),Id=L.producto),Ids),sort(Ids,Unicos),length(Unicos,Len).
materializar(Id,Q,Item,Costo) :- producto(Id,Nombre,Cat,Precio,S,Unidad,_),Costo is round(Q*Precio*100)/100,Porciones is floor(Q*S+0.000001),Cantidad is float(Q),Item=item{producto:Id,nombre:Nombre,categoria:Cat,cantidad:Cantidad,unidad:Unidad,porciones:Porciones,subtotal:Costo}.
original([],[],0).
original([L|Ls],[I|Is],Costo) :- materializar(L.producto,L.cantidad,I,C),original(Ls,Is,R),Costo is C+R.
porciones(Cat,Items,Total) :- findall(S,(member(I,Items),I.categoria==Cat,S=I.porciones),Ss),sum_list(Ss,Total).
requerida(comida,_).
requerida(bebida,_).
requerida(postre,P) :- P.permitirQuitar==false,member(L,P.items),producto(L.producto,_,postre,_,_,_,_),!.
cubre(P,Items) :- forall(requerida(Cat,P),(porciones(Cat,Items,S),S>=P.personas)).
% No se introduce alcohol en una linea que originalmente era sin alcohol.
reemplazo(Id,Id).
reemplazo(Id,Nuevo) :- producto(Id,_,Cat,_,S,_,_),S>0,producto(Nuevo,_,Cat,_,_,_,_),Nuevo\==Id,(\+alcoholico(Nuevo);alcoholico(Id)).
objetivo(P,L,Objetivo) :- producto(L.producto,_,Cat,_,S,_,_),Base is L.cantidad*S,
 (S>0,(requerida(Cat,P);Cat==postre) -> original(P.items,Items,_),porciones(Cat,Items,Total),Deficit is max(0,P.personas-Total) ; Deficit=0),
 (Objetivo=Base ; Deficit>0,Objetivo is Base+Deficit).
eleccion(_,L,Id,Q,0) :- L.fijo==true,Id=L.producto,Q=L.cantidad.
eleccion(P,L,L.producto,L.cantidad,0) :- L.fijo==false,bloqueada_busqueda(P,L.producto).
eleccion(P,L,Id,Q,Cambio) :- L.fijo==false,\+bloqueada_busqueda(P,L.producto),
 reemplazo(L.producto,Id),(Id==L.producto -> true ; \+ (member(Fija,P.items),Fija.fijo==true,Fija.producto==Id)),producto(Id,_,_,_,S,_,_),
 (S=:=0 -> Q=L.cantidad ; objetivo(P,L,Objetivo),paso(Id,Paso),Q is max(Paso,ceiling(Objetivo/(S*Paso)-0.000001)*Paso)),
 max_cantidad_producto(Max),Q=<Max,
 (Id==L.producto,Q=:=L.cantidad -> Cambio=0 ; Cambio=1).
eleccion(P,L,ninguno,0,1) :- L.fijo==false,\+bloqueada_busqueda(P,L.producto),P.permitirQuitar==true,producto(L.producto,_,Cat,_,_,_,_),memberchk(Cat,[postre,extra]).
explicacion(L,ninguno,_,Texto) :- producto(L.producto,Nombre,_,_,_,_,_),format(string(Texto),'Quitar ~w',[Nombre]).
explicacion(L,Id,Q,Texto) :- Id\==ninguno,producto(L.producto,Nombre,_,_,_,_,_),producto(Id,Nuevo,_,_,_,Unidad,_),format(string(Texto),'~w (~g) → ~w: ~g ~w',[Nombre,L.cantidad,Nuevo,Q,Unidad]).
construir([],_,_,[],0,0,[]).
construir([L|Ls],P,Disponible,Items,Costo,Cambios,Textos) :-
 eleccion(P,L,Id,Q,Cambio),
 (Id==ninguno -> Parcial=[],C=0 ; apto(P.sinGluten,Id),materializar(Id,Q,I,C),Parcial=[I]),
 C=<Disponible,Resto is Disponible-C,construir(Ls,P,Resto,Otros,CR,NR,TR),append(Parcial,Otros,Items),
 Costo is C+CR,Cambios is Cambio+NR,
 (Cambio=:=1 -> explicacion(L,Id,Q,T),Textos=[T|TR] ; Textos=TR).
% Reemplazos pueden converger en un mismo producto: unificar la lista de compras.
agrupar(Items,Lista) :- findall(Id,(member(I,Items),Id=I.producto),Ids),sort(Ids,Unicos),findall(Item,(member(Id,Unicos),findall(Q,(member(I,Items),I.producto==Id,Q=I.cantidad),Qs),sum_list(Qs,Total),materializar(Id,Total,Item,_)),Lista),maplist(cantidad_compra_valida,Lista).
cantidad_compra_valida(I) :- max_cantidad_producto(Max),I.cantidad=<Max.
% Bebidas y postres comparten cantidades por producto, no por linea original.
% Una compra flexible puede reducirse o mezclarse mientras cubra la categoria.
% Solo se ofrecen productos alcanzables desde una linea original flexible;
% esto conserva la regla de no introducir alcohol y los productos bloqueados.
categoria_cantidad_flexible(bebida).
categoria_cantidad_flexible(postre).
producto_cantidad_disponible(_,Id) :- producto(Id,_,comida,_,_,_,_),!.
producto_cantidad_disponible(P,Id) :- member(L,P.items),
 (L.producto==Id;\+bloqueada_busqueda(P,L.producto),reemplazo(L.producto,Id)),!.
cantidades_producto(P,Id,Opciones) :- original_comida(P,Id,Original,_),cuartos(Original,OU),
 (bloqueada_busqueda(P,Id)->Opciones=[OU]
 ;\+apto(P.sinGluten,Id)->Opciones=[0]
 ;\+producto_cantidad_disponible(P,Id)->Opciones=[0]
 ;producto(Id,_,_,_,S,_,_),paso(Id,Paso),max_cantidad_producto(Max),
  findall(U,(between(0,P.personas,K),Q is ceiling(K/(S*Paso)-0.000001)*Paso,Q=<Max,cuartos(Q,U)),Base),sort([OU|Base],Opciones)).
linea_extra(L) :- producto(L.producto,_,extra,_,_,_,_).
