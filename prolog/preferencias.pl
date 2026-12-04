:- encoding(utf8).
:- use_module(library(clpfd)).
usa_gustos(P) :- get_dict(invitados,P,G),is_list(G),G\=[].
preferencia_valida(X) :- memberchk(X,[prefiere,acepta,rechaza]).
gusto(G,Id,V) :- (get_dict(gustos,G,Mapa) -> (get_dict(Id,Mapa,V)->true;V=rechaza) ; (get_dict(Id,G,V)->true;V=rechaza)).
dieta_invitado(G,D) :- (get_dict(dieta,G,Valor),Valor\==null -> D=Valor ; D=sin_restriccion).
dieta_compatible(G,Id) :- dieta_invitado(G,D),(D==sin_restriccion -> true ; D==vegetariano -> (tipo_dieta(Id,vegetariano);tipo_dieta(Id,vegano)) ; D==vegano,tipo_dieta(Id,vegano)).
invitado_valido(G) :- is_dict(G),dieta_invitado(G,D),memberchk(D,[sin_restriccion,vegetariano,vegano]),atom(G.nombre),atom_length(G.nombre,L),between(1,60,L),findall(Id,producto(Id,_,comida,_,_,_,_),Ids),maplist(gusto_valido(G),Ids),member(Id,Ids),gusto(G,Id,V),V\==rechaza,!.
gusto_valido(G,Id) :- gusto(G,Id,V),preferencia_valida(V).
gustos_validos(P) :- (get_dict(invitados,P,G),G\==null -> is_list(G),(G=[] -> true ; length(G,P.personas),maplist(invitado_valido,G)) ; true).
comida_id(K,Id) :- findall(C,producto(C,_,comida,_,_,_,_),Ids),nth1(K,Ids,Id).
variable_invitado(G,X,Fallo) :-
 findall(K,(comida_id(K,Id),dieta_compatible(G,Id),gusto(G,Id,V),V\==rechaza),Permitidos),
 list_to_fdset(Permitidos,Set),X in_set Set,
 findall(B,(comida_id(K,Id),dieta_compatible(G,Id),gusto(G,Id,prefiere),B=K),Favoritos),
 preferido_reificado(Favoritos,X,Bien),Fallo #= 1-Bien.
preferido_reificado([],_,0).
preferido_reificado([K|Ks],X,B) :- B in 0..1,preferido_reificado(Ks,X,R),B #<==> ((X #= K) #\/ R).
capacidad(Id,Items,C) :- findall(S,(member(I,Items),I.producto==Id,S=I.porciones),Ss),sum_list(Ss,C).
asignar_gustos(P,Items,Asignaciones,Satisfechos) :- once(asignar_gustos_fd(P,Items,Asignaciones,Satisfechos)).
cupo(Items,K-Id,K-C) :- capacidad(Id,Items,Cap),C in 0..30,C #=< Cap.
asignacion(G,K,_{nombre:G.nombre,producto:Id,comida:Nombre,preferencia:Pref,dieta:D}) :- comida_id(K,Id),producto(Id,Nombre,_,_,_,_,_),gusto(G,Id,Pref),dieta_invitado(G,D).
original_comida(P,Id,Q,F) :- (member(L,P.items),L.producto==Id -> Q=L.cantidad,F=L.fijo ; Q=0,F=false).
cantidad_comida(P,Id,Q) :- original_comida(P,Id,Original,Fijo),
 ((Fijo==true;bloqueada_busqueda(P,Id)) -> Q=Original ; \+ (member(G,P.invitados),dieta_compatible(G,Id),gusto(G,Id,V),V\==rechaza) -> (Q=0;Original>0,Q=Original) ; producto(Id,_,_,_,S,_,_),paso(Id,Paso),findall(Cantidad,(between(0,P.personas,K),Cantidad is ceiling(K/(S*Paso)-0.000001)*Paso),Base),sort([Original|Base],Opciones),member(Q,Opciones)).
comidas([],_,_,[],0,0,[]).
comidas([Id|Ids],P,Limite,Items,Costo,Cambios,Textos) :-
 cantidad_comida(P,Id,Q),original_comida(P,Id,Original,_),
 (Q=:=0 -> Parcial=[],Precio=0 ; apto(P.sinGluten,Id),materializar(Id,Q,I,Precio),Parcial=[I]),
 Precio=<Limite,Resto is Limite-Precio,comidas(Ids,P,Resto,Otros,CR,NR,TR),append(Parcial,Otros,Items),Costo is Precio+CR,
 (Q=:=Original -> Cambios=NR,Textos=TR ; Cambios is NR+1,producto(Id,Nombre,_,_,_,Unidad,_),format(string(T),'~w: de ~g a ~g ~w para repartir según los gustos.',[Nombre,Original,Q,Unidad]),Textos=[T|TR]).
no_comida(L) :- producto(L.producto,_,Cat,_,_,_,_),Cat\==comida.
construir_personal(P,Limite,Items,Costo,Cambios,Textos,Asignaciones,Satisfechos) :-
 findall(Id,producto(Id,_,comida,_,_,_,_),Ids),comidas(Ids,P,Limite,Comidas,PC,NC,TC),
 asignar_gustos(P,Comidas,Asignaciones,Satisfechos),
 include(no_comida,P.items,Resto),Disponible is Limite-PC,
 construir(Resto,P,Disponible,Otros,PO,NO,TO),append(Comidas,Otros,Items),
 Costo is PC+PO,Cambios is NC+NO,append(TC,TO,Textos).