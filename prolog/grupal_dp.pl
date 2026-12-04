:- encoding(utf8).
% Sin gustos individuales, las categorías son independientes salvo por dinero
% y cambios. Se combinan sus estados y conservan tres testigos por dominancia:
% descartar un estado con tres compras mejores no altera las tres recomendaciones.
% Sin preferencias individuales, cualquier comida apta puede cubrir al grupo.
% Cada producto conserva su cantidad original como opcion y puede reducirse,
% quitarse o agregarse en los pasos de venta del catalogo. Los fijos no cambian.
cantidad_comida_grupal_dp(P,Id,Q) :- original_comida(P,Id,Original,_),
 (bloqueada_busqueda(P,Id)->Q=Original
 ;\+apto(P.sinGluten,Id)->Q=0
 ;producto(Id,_,comida,_,S,_,_),paso(Id,Paso),cuartos(Original,OU),max_cantidad_producto(Max),
  findall(U,(between(0,P.personas,K),Cantidad is ceiling(K/(S*Paso)-0.000001)*Paso,Cantidad=<Max,cuartos(Cantidad,U)),Base),
  sort([OU|Base],Opciones),member(U,Opciones),Q is U/4).
opcion_comida_grupal_dp(P,Id,comida(Cap,C,Cambios,Items)) :-
 cantidad_comida_grupal_dp(P,Id,Q),original_comida(P,Id,Original,_),
 (Q=:=0->Cap=0,C=0,Items=[];apto(P.sinGluten,Id),materializar(Id,Q,I,C),Cap is min(P.personas,I.porciones),Items=[I]),
 (Q=:=Original->Cambios=0;Cambios=1).
combinar_comida_grupal_dp(N,L,Max,comida(S1,C1,K1,I1),comida(S2,C2,K2,I2),comida(S,C,K,Items)) :-
 C is C1+C2,C=<L,K is K1+K2,K=<Max,S is min(N,S1+S2),append(I1,I2,Items).
% La capacidad se recorta al numero de asistentes: porciones adicionales no
% cubren otra necesidad. Por cada (capacidad,cambios), conservamos las tres
% compras distintas mas baratas; una cuarta nunca mejora el top 3 ni Pareto.
% El numero de estados queda acotado por 3*(N+1)*(comidas_procesadas+1).
:- use_module(library(assoc)).
insertar_celda_comida_dp(E,A0,A) :- E=comida(S,C,K,Items),Clave=S-K,
 (get_assoc(Clave,A0,Anteriores)->true;Anteriores=[]),
 sort([key(C,Items)-E|Anteriores],Ordenados),primeros(3,Ordenados,Mejores),put_assoc(Clave,A0,Mejores,A).
compactar_comidas_dp(Raw,Estados) :- empty_assoc(A0),foldl(insertar_celda_comida_dp,Raw,A0,A),
 assoc_to_values(A,Celdas),append(Celdas,Pares),pairs_values(Pares,Estados).
compras_comida_grupal_dp([],_,_,_,Estados,Estados).
compras_comida_grupal_dp([Id|Ids],P,L,Max,Prev,Estados) :-
 findall(O,opcion_comida_grupal_dp(P,Id,O),Opciones),
 findall(E,(member(A,Prev),member(B,Opciones),combinar_comida_grupal_dp(P.personas,L,Max,A,B,E)),Raw),
 compactar_comidas_dp(Raw,Next),length(Raw,NR),length(Next,NN),
 forall(between(1,NR,_),traza_contar(estados_dp)),producto(Id,Nombre,_,_,_,_,_),
 format(string(T),'Comida ~w: ~d combinaciones parciales; se conservan ~d estados de porciones, costo y cambios.',[Nombre,NR,NN]),traza_info('compras_comida_grupal_dp/6',T),
 compras_comida_grupal_dp(Ids,P,L,Max,Next,Estados).
estados_comida_grupal_dp(P,B,Cs,L,Estados) :-
 findall(Id,producto(Id,_,comida,_,_,_,_),RawIds),sort(RawIds,Ids),
 (memberchk(max_cambios,Cs)->limite_cambios(P,Max);total_productos(Max)),
 compras_comida_grupal_dp(Ids,B,L,Max,[comida(0,0,0,[])],Raw),
 findall(estado(C,K,Items),(member(comida(S,C,K,Items),Raw),S>=P.personas),Estados).
linea_categoria_dp(C,L) :- producto(L.producto,_,C,_,_,_,_).
fijo_categoria_dp(C,fijo(Id)) :- producto(Id,_,C,_,_,_,_).
estado_categoria_dp(P,B,Cs,L,Cat,E) :- include(linea_categoria_dp(Cat),B.items,Lineas),construir(Lineas,B,L,Raw,Costo,_,_),agrupar(Raw,Items),
 (requerida(Cat,B)->porciones(Cat,Items,N),N>=P.personas;true),include(fijo_categoria_dp(Cat),Cs,Fijos),maplist(respeta_fijo(P,Items),Fijos),
 (Cat==extra->respeta_opcionales(P,Items,Cs);true),include(linea_categoria_dp(Cat),P.items,Antes),Pc=P.put(items,Antes),cambios_del_plan(Pc,Items,Cambios,_),E=estado(Costo,Cambios,Items).
% Desempatar compras con iguales metricas evita que se eliminen unas a otras.
% Si tres empatadas reciben una compra mejor, conservamos esta y dos testigos.
mejor_estado_dp(estado(C1,N1,I1),estado(C2,N2,I2)) :- I1\==I2,C1=<C2,N1=<N2,
 (C1<C2;N1<N2;C1=:=C2,N1=:=N2,I1@<I2),!.
tres_mejores_dp(Estados,A) :- findnsols(3,B,(member(B,Estados),mejor_estado_dp(B,A)),Bs),length(Bs,3).
conservar_estado_dp(Estados,A) :- \+ tres_mejores_dp(Estados,A).
insertar_estado_dp(A,Estados,Estados) :- (memberchk(A,Estados);tres_mejores_dp(Estados,A)),!.
insertar_estado_dp(A,Estados,Nuevos) :- Raw=[A|Estados],include(conservar_estado_dp(Raw),Raw,Nuevos).
estados_categoria_dp(P,B,Cs,L,comida,Estados) :- !,estados_comida_grupal_dp(P,B,Cs,L,Estados).
estados_categoria_dp(P,B,Cs,L,Cat,Estados) :- findall(E,distinct(Items,(estado_categoria_dp(P,B,Cs,L,Cat,E),E=estado(_,_,Items))),Raw),foldl(insertar_estado_dp,Raw,[],Estados),
 length(Raw,NR),length(Estados,NE),forall(between(1,NR,_),traza_contar(estados_dp)),format(string(T),'Categoría ~w: ~d compras posibles; quedan ~d tras descartar las dominadas.',[Cat,NR,NE]),traza_info('estados_categoria_dp/6',T).
combinar_estado_dp(L,Max,estado(C1,N1,I1),estado(C2,N2,I2),estado(C,N,Items)) :- C is C1+C2,C=<L,N is N1+N2,N=<Max,append(I1,I2,Items).
combinar_categorias_dp([],_,_,Estados,Estados).
combinar_categorias_dp([Categoria|Categorias],L,Max,Prev,Estados) :- findall(E,(member(A,Prev),member(B,Categoria),combinar_estado_dp(L,Max,A,B,E)),Raw),foldl(insertar_estado_dp,Raw,[],Next),Next\=[],combinar_categorias_dp(Categorias,L,Max,Next,Estados).
plan_estado_dp(P,estado(C,N,Items),Plan) :- agrupar(Items,Productos),cambios_del_plan(P,Productos,N,T),Plan=plan{costo:C,cambios:N,productos:Productos,explicaciones:T,asignaciones:[],preferenciasCumplidas:0}.
recolectar_grupal_dp(P,Cs,Planes) :- preparar_busqueda(P,Cs,B),limite_dinero(P,Cs,L),(memberchk(max_cambios,Cs)->limite_cambios(P,Max);total_productos(Max)),
 maplist(estados_categoria_dp(P,B,Cs,L),[comida,bebida,postre,extra],Categorias),
 (combinar_categorias_dp(Categorias,L,Max,[estado(0,0,[])],Estados)->maplist(plan_estado_dp(P),Estados,Planes);Planes=[]).
resolver_grupal_dp(P,Cs,Modo,Excluidas,MaxCambios,MinSatis,Plan) :- MinSatis=<0,recolectar_grupal_dp(P,Cs,Raw),include(estado_admisible_dp(MaxCambios,Excluidas),Raw,Posibles),
 (Modo==ninguno->Ordenados=Posibles;ordenar_planes(Modo,Posibles,Ordenados)),Ordenados=[Plan|_].
estado_admisible_dp(Max,Excluidas,A) :- A.cambios=<Max,findall(Id,producto(Id,_,_,_,_,_,_),Ids),vector_compra_fd(Ids,A,V),\+memberchk(V,Excluidas).
