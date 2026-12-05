:- discontiguous recolectar_personal_fd/3, hall_reparto_fd/4.
:- multifile usa_motor_fd/1.
% Selector historico: CLP(FD) con gustos y programacion dinamica sin perfiles.
usa_motor_fd(_).
:- encoding(utf8).
:- use_module(library(clpfd)).
% Compras y reparto comparten un modelo CLP(FD). El precio se expresa en centavos
% y la cantidad en cuartos de unidad, sin redondeos durante la búsqueda.
cuartos(Q,U) :- U is round(Q*4).
original_cuartos(P,Id,U) :- (member(L,P.items),L.producto==Id->cuartos(L.cantidad,U);U=0).
% Una comida sobrante puede conservarse sin asignarse a nadie. Su cantidad
% original sigue siendo una opcion; no se compran mas porciones no aceptadas.
variable_comida_fd(P,Id,U) :- original_comida(P,Id,Original,_),cuartos(Original,OU),
 (bloqueada_busqueda(P,Id)->U#=OU
 ;\+ apto(P.sinGluten,Id)->U#=0
 ;\+ (member(G,P.invitados),dieta_compatible(G,Id),gusto(G,Id,V),V\==rechaza)->list_to_fdset([0,OU],Set),U in_set Set
 ;producto(Id,_,_,_,S,_,_),paso(Id,Paso),findall(X,(between(0,P.personas,K),Q is ceiling(K/(S*Paso)-0.000001)*Paso,cuartos(Q,X)),Xs),sort([OU|Xs],Opciones),list_to_fdset(Opciones,Set),U in_set Set).
linea_fd(P,L,linea(Var,Opciones)) :- findall(Id-U,(eleccion(P,L,Id,Q,_),cuartos(Q,U),(Id==ninguno;apto(P.sinGluten,Id))),Raw),sort(Raw,Opciones),length(Opciones,N),N>0,Var in 1..N.
aporte_fd(Id,linea(V,Opciones),A) :- findall(Q,(member(K-U,Opciones),(K==Id->Q=U;Q=0)),Valores),element(V,Valores,A).
variable_producto_fd(P,Lineas,Id,U) :- producto(Id,_,Cat,_,_,_,_),max_cantidad_producto(Max),cuartos(Max,MaxU),U in 0..MaxU,
 (Cat==comida,usa_gustos(P)->variable_comida_fd(P,Id,U)
 ;(Cat==comida;categoria_cantidad_flexible(Cat))->cantidades_producto(P,Id,Opciones),list_to_fdset(Opciones,Set),U in_set Set
 ;maplist(aporte_fd(Id),Lineas,Partes),sum(Partes,#=,U)),
 (apto(P.sinGluten,Id)->true;U#=0),
 (bloqueada_busqueda(P,Id)->original_cuartos(P,Id,OU),U#=OU;true).
capacidad_fd(Id,U,C) :- producto(Id,_,_,_,S,_,_),C #= (U*S)//4.
coste_fd(Id,U,C) :- producto(Id,_,_,Precio,_,_,_),Factor is Precio*25,C #= U*Factor.
cambio_fd(P,Id,U,C) :- original_cuartos(P,Id,OU),C in 0..1,C #<==> (U #\= OU).
cap_categoria_fd(Cat,Ids,Capacidades,C) :- findall(Index,(nth1(Index,Ids,Id),producto(Id,_,Cat,_,_,_,_)),Indices),maplist(cap_indice(Capacidades),Indices,Partes),sum(Partes,#=,C).
cap_indice(Cs,I,C) :- nth1(I,Cs,C).
% Intercambiar personas con los mismos gustos y dieta no crea otra compra.
firma_invitado(G,Firma) :- findall(Id-V,(producto(Id,_,comida,_,_,_,_),dieta_compatible(G,Id),gusto(G,Id,V),V\==rechaza),Firma).
excluir_compra_fd(Us,Anterior) :- maplist(distinto_fd,Us,Anterior,Bs),sum(Bs,#>=,1).
distinto_fd(A,B,D) :- D in 0..1,D #<==> (A #\= B).
modelo_personal_fd(P,Cs,Excluidas,MaxCambios,MinSatis,modelo(Ids,Us,Vars,Satis,Cambios,Costo,Decision)) :-
 preparar_busqueda(P,Cs,B),findall(Id,producto(Id,_,_,_,_,_,_),Ids),include(linea_extra,B.items,Extras),maplist(linea_fd(B),Extras,Lineas),
 maplist(variable_producto_fd(B,Lineas),Ids,Us),maplist(capacidad_fd,Ids,Us,Caps),maplist(coste_fd,Ids,Us,Precios),sum(Precios,#=,Costo),
 limite_dinero(P,Cs,Limite),Centavos is floor(Limite*100+0.0001),Costo #=< Centavos,
 forall_categoria_fd([comida,bebida],P,Ids,Caps),cotas_categorias_fd(B,Ids,Precios),
 (requerida(postre,B)->cap_categoria_fd(postre,Ids,Caps,CP),CP #>= P.personas;true),
 conservar_extras_fd(P,Cs,Ids,Us),maplist(cambio_fd(P),Ids,Us,Deltas),sum(Deltas,#=,Cambios),Cambios #=< MaxCambios,
 (memberchk(max_cambios,Cs)->limite_cambios(P,Max),Cambios #=< Max;true),
 (usa_gustos(P)->grupos_personales_fd(P.invitados,Grupos,Filas,Preferidos),transpose(Filas,Columnas),maplist(suma_columna_fd,Columnas,Asignados),
 findall(K-Id,comida_id(K,Id),Comidas),maplist(cap_grupo_fd(Ids,Caps),Comidas,Asignados),
 append(Preferidos,PS),sum(PS,#=,Satis),Satis #>= MinSatis,cota_grupos_fd(Ids,Precios,Asignados,Costo),cota_compra_redondeada_fd(Ids,Precios,Asignados,Costo),cota_componentes_fd(P,Ids,Precios,Asignados,Costo),cota_minima_grupos_fd(P.invitados,Grupos,Ids,Precios,Costo),presencias_fd(P,Ids,Us,Precios,Satis,Costo),hall_reparto_fd(P,Ids,Caps,Satis),append(Filas,Reparto);Grupos=[],Reparto=[],Satis=0),Satis #>= MinSatis,
 maplist(excluir_compra_fd(Us),Excluidas),lineas_vars(Lineas,LV),append(Us,LV,Compras),Decision=decision(Compras,Reparto),Vars=Grupos.
lineas_vars([],[]).
lineas_vars([linea(V,_)|Ls],[V|Vs]) :- lineas_vars(Ls,Vs).
forall_categoria_fd([],_,_,_).
forall_categoria_fd([C|Cs],P,Ids,Caps) :- cap_categoria_fd(C,Ids,Caps,N),N #>= P.personas,forall_categoria_fd(Cs,P,Ids,Caps).
conservar_extras_fd(P,Cs,Ids,Us) :- (memberchk(conservar_opcionales,Cs)->findall(Id,(member(L,P.items),producto(L.producto,_,extra,_,_,_,_),Id=L.producto),Extras),maplist(extra_positivo_fd(Ids,Us),Extras);true).
extra_positivo_fd(Ids,Us,Id) :- nth1(I,Ids,Id),nth1(I,Us,U),U #> 0.
% Optimización propia con pruebas de factibilidad. No usa min/max de labeling:
% algunas versiones de SWI capturan el timeout y devuelven un incumbente.
objetivos_fd(ninguno,_,_,_,[]).
objetivos_fd(satisfaccion,S,C,P,[max(S)-'primeras preferencias',min(C)-'productos cambiados',min(P)-'costo en centavos']).
objetivos_fd(cambios,S,C,P,[min(C)-'productos cambiados',max(S)-'primeras preferencias',min(P)-'costo en centavos']).
objetivos_fd(costo,S,C,P,[min(P)-'costo en centavos',max(S)-'primeras preferencias',min(C)-'productos cambiados']).
probar_cota_fd(Expr,Decision,Modo,Cota,Valor) :- traza_contar(cotas_fd),nb_getval(traza_objetivo,Nombre),(Modo==min->Op='≤';Op='≥'),
 format(string(T),'labeling: ¿hay solución con ~w ~w ~w?',[Nombre,Op,Cota]),traza_prueba('probar_cota_fd/5',T,probar_cota_fd_(Expr,Decision,Modo,Cota,Valor)).
probar_cota_fd_(Expr,Decision,Modo,Cota,Valor) :- copy_term(Expr-Decision,E-Vs),
 ((Modo==min->E #=< Cota;E #>= Cota),una_solucion_fd(Vs)->Valor=E,traza_cota(Modo,Cota,viable);traza_cota(Modo,Cota,descartada),fail).
mejor_cota_fd(_,_,_,Lo,Hi,Lo) :- Lo>=Hi,!.
mejor_cota_fd(E,Vs,min,Lo,Hi,Valor) :- Mid is (Lo+Hi)//2,
 (probar_cota_fd(E,Vs,min,Mid,V)->mejor_cota_fd(E,Vs,min,Lo,V,Valor);L is Mid+1,mejor_cota_fd(E,Vs,min,L,Hi,Valor)).
mejor_cota_fd(E,Vs,max,Lo,Hi,Valor) :- Mid is (Lo+Hi+1)//2,
 (probar_cota_fd(E,Vs,max,Mid,V)->mejor_cota_fd(E,Vs,max,V,Hi,Valor);H is Mid-1,mejor_cota_fd(E,Vs,max,Lo,H,Valor)).
optimizar_objetivos_fd([],_).
optimizar_objetivos_fd([Objetivo-Nombre|Os],Vs) :- Objetivo=..[Modo,E],traza_objetivo,fd_inf(E,Lo),fd_sup(E,Hi),nb_setval(traza_objetivo,Nombre),
 format(string(T),'Optimizar ~w(~w): dominio inicial ~w..~w, búsqueda binaria sobre la cota.',[Modo,Nombre,Lo,Hi]),traza_info('optimizar_objetivos_fd/2',T),
 mejor_cota_fd(E,Vs,Modo,Lo,Hi,Valor),E #= Valor,format(string(T2),'Óptimo de ~w fijado en ~w y se agrega como restricción.',[Nombre,Valor]),traza_info('optimizar_objetivos_fd/2',T2),optimizar_objetivos_fd(Os,Vs).
:- dynamic cache_personal_fd/2.
resolver_personal(P,Cs,Modo,Excluidas,sin_limite,MinSatis,Plan) :- !,total_productos(Max),resolver_personal(P,Cs,Modo,Excluidas,Max,MinSatis,Plan).
resolver_personal(P,Cs,Modo,Excluidas,MaxCambios,MinSatis,Plan) :- \+usa_gustos(P),!,resolver_grupal_dp(P,Cs,Modo,Excluidas,MaxCambios,MinSatis,Plan).
resolver_personal(P,Cs,Modo,Excluidas,MaxCambios,MinSatis,Plan) :-
 findall(c(Id,Nombre,Cat,Precio,S,U,G,D,Paso,A),(producto(Id,Nombre,Cat,Precio,S,U,G),clasificacion(Id,D),paso(Id,Paso),(alcoholico(Id)->A=true;A=false)),Catalogo),
 copy_term(P-Cs-Modo-Excluidas-MaxCambios-MinSatis-Catalogo,Key),numbervars(Key,0,_),
 (cache_personal_fd(Key,Resultado)->true;
  (resolver_personal_sin_cache_fd(P,Cs,Modo,Excluidas,MaxCambios,MinSatis,A)->Resultado=si(A);Resultado=no),assertz(cache_personal_fd(Key,Resultado))),Resultado=si(Plan).
resolver_personal_sin_cache_fd(P,Cs,Modo,Excluidas,MaxCambios,MinSatis,Plan) :- format(string(T),'Modelo CLP(FD): plantear variables y restricciones con ~w, criterio ~w',[Cs,Modo]),
 findall(Nombre,(member(G,P.invitados),Nombre=G.nombre),Nombres),maplist(term_string,Cs,Condiciones),
 (memberchk(presupuesto,Cs)->PresupuestoActivo=true;PresupuestoActivo=false),length(Excluidas,NumeroExcluidas),
 (memberchk(max_cambios,Cs)->limite_cambios(P,MaxUsuario),MaxEfectivo is min(MaxCambios,MaxUsuario);MaxEfectivo=MaxCambios),
 Contexto=_{personas:P.personas,presupuesto:P.presupuesto,presupuestoActivo:PresupuestoActivo,invitados:Nombres,criterio:Modo,condiciones:Condiciones,
 maxCambios:MaxEfectivo,minPrimerasOpciones:MinSatis,comprasExcluidas:NumeroExcluidas},
 traza_fase('resolver_personal_fd_/7',T,_{contexto:Contexto},resolver_personal_fd_(P,Cs,Modo,Excluidas,MaxCambios,MinSatis,Plan)).
resolver_personal_fd_(P,Cs,Modo,Excluidas,MaxCambios,MinSatis,Plan) :-
 modelo_personal_fd(P,Cs,Excluidas,MaxCambios,MinSatis,modelo(Ids,Us,Vars,Satis,Cambios,Costo,Decision)),
 traza_solver(Modo),objetivos_fd(Modo,Satis,Cambios,Costo,Objetivos),optimizar_objetivos_fd(Objetivos,Decision),una_solucion_fd(Decision),
 compras_fd(Ids,Us,Items),(usa_gustos(P)->repartir_grupos_fd(P.invitados,Vars,Elecciones),maplist(asignacion,P.invitados,Elecciones,Asig);Asig=[]),cambios_del_plan(P,Items,Cambios,Textos),Precio is Costo/100,
 Plan=plan{costo:Precio,cambios:Cambios,productos:Items,explicaciones:Textos,asignaciones:Asig,preferenciasCumplidas:Satis},traza_candidato(Plan).
compras_fd([],[],[]).
compras_fd([Id|Ids],[U|Us],Items) :- (U=:=0->Items=R;Q is U/4,materializar(Id,Q,I,_),Items=[I|R]),compras_fd(Ids,Us,R).
vector_compra_fd(Ids,A,Us) :- maplist(cantidad_vector_fd(A.productos),Ids,Us).
cantidad_vector_fd(Items,Id,U) :- cantidad_producto(Id,Items,Q),cuartos(Q,U).
tres_personales_fd(0,_,_,_,_,[]) :- !.
tres_personales_fd(N,P,Cs,Modo,Excluidas,Planes) :-
 (resolver_personal(P,Cs,Modo,Excluidas,sin_limite,0,A)->Planes=[A|R],findall(Id,producto(Id,_,_,_,_,_,_),Ids),vector_compra_fd(Ids,A,V),N1 is N-1,tres_personales_fd(N1,P,Cs,Modo,[V|Excluidas],R);Planes=[]).
% Barrido epsilon exacto: para cada límite de cambios, minimizar el costo;
% después exigir más satisfacción que el punto obtenido. Cada punto dominado
% queda descartado sin enumerar todas las compras ni todos los repartos.
frontera_satis_fd(P,Cs,Max,Min,Planes) :-
 (Min=<P.personas,resolver_personal(P,Cs,costo,[],Max,Min,A)->Planes=[A|R],Siguiente is A.preferenciasCumplidas+1,frontera_satis_fd(P,Cs,Max,Siguiente,R);Planes=[]).
comparacion_muestral_fd(P) :- usa_gustos(P),P.personas>=10,!.
comparacion_muestral_fd(_) :- findall(Id,comida_id(_,Id),Foods),length(Foods,N),N>6,!.
comparacion_muestral_fd(P) :- length(P.items,N),N>=6,!.
comparacion_muestral_fd(P) :- usa_gustos(P),maplist(firma_invitado,P.invitados,Fs),sort(Fs,Unicas),length(Unicas,N),N>=7.
recolectar_personal_fd(P,Cs,Planes) :- comparacion_muestral_fd(P),!,modo(P,Modo),tres_personales_fd(3,P,Cs,Modo,[],Top),
 (Top=[]->Planes=[];representantes_fd(P,Cs,Puntos),append(Top,Puntos,Raw),unir_compras_fd(Raw,Planes)).
% Las tres recomendaciones ya están optimizadas exactamente. La exploración
% adicional de extremos no puede bloquear la entrega de esas recomendaciones.
representantes_fd(P,Cs,Puntos) :-
 catch(call_with_time_limit(3,representantes_completos_fd(P,Cs,Puntos)),time_limit_exceeded,
  (nb_setval(wif_comparacion_tiempo,true),Puntos=[])).
representantes_completos_fd(P,Cs,Puntos) :-
 findall(A,(member(M,[costo,cambios,satisfaccion]),resolver_personal(P,Cs,M,[],sin_limite,0,A)),Extremos),
 findall(S,(between(0,4,K),S is round(P.personas*K/4)),Ss),sort(Ss,Cuotas),
 findall(A,(member(S,Cuotas),resolver_personal(P,Cs,costo,[],sin_limite,S,A)),Gustos),
 findall(C,(member(A,Extremos),C=A.cambios),CsEncontrados),min_list(CsEncontrados,Min),max_list(CsEncontrados,Max),findall(C,(between(0,3,K),C is round(Min+(Max-Min)*K/3)),Limites),sort(Limites,Unicos),
 findall(A,(member(C,Unicos),resolver_personal(P,Cs,costo,[],C,0,A)),Cambios),append([Extremos,Gustos,Cambios],Raw),list_to_set(Raw,Puntos).
recolectar_personal_fd(P,Cs,Planes) :- modo(P,Modo),tres_personales_fd(3,P,Cs,Modo,[],Top),
 (Top=[]->Planes=[];frontera_satis_fd(P,Cs,sin_limite,0,Libre),findall(C,(member(A,Libre),C=A.cambios),Cambios),max_list(Cambios,Max),Ultimo is Max-1,
 fronteras_descendentes_fd(P,Cs,Ultimo,Libre,Puntos),append([Top,Libre,Puntos],Raw),unir_compras_fd(Raw,Planes)).
fronteras_descendentes_fd(_,_,C,_,[]) :- C<0,!.
fronteras_descendentes_fd(P,Cs,C,Anterior,Planes) :- frontera_reutilizada_fd(P,Cs,C,0,Anterior,Actual),
 (Actual=[]->Planes=[];Siguiente is C-1,fronteras_descendentes_fd(P,Cs,Siguiente,Actual,Resto),append(Actual,Resto,Planes)).
frontera_reutilizada_fd(P,Cs,C,Min,Anterior,Planes) :-
 (Min=<P.personas,(once((member(Conocido,Anterior),Conocido.preferenciasCumplidas>=Min)),Conocido.cambios=<C -> A=Conocido;resolver_personal(P,Cs,costo,[],C,Min,A)) ->
 Planes=[A|R],S is A.preferenciasCumplidas+1,frontera_reutilizada_fd(P,Cs,C,S,Anterior,R);Planes=[]).
% Cota válida: el costo comprado cubre el costo proporcional de cada porción
% asignada más todo lo no comestible. Refuerza la propagación del presupuesto.


% Agrupar gustos idénticos conserva exactamente todas las compras posibles y
% su satisfacción; evita explorar permutaciones de los mismos invitados.
grupos_personales_fd(Gs,Grupos,Filas,Preferidos) :- maplist(firma_invitado,Gs,Firmas),sort(Firmas,Unicas),maplist(grupo_personal_fd(Firmas),Unicas,Grupos,Filas,Preferidos).
grupo_personal_fd(Firmas,F,grupo(F,Cs),Cs,Ps) :- include(==(F),Firmas,Iguales),length(Iguales,N),findall(Id,comida_id(_,Id),Ids),maplist(celda_grupo_fd(F,N),Ids,Cs,Ps),sum(Cs,#=,N).
celda_grupo_fd(F,N,Id,C,P) :- (memberchk(Id-V,F)->C in 0..N,(V==prefiere->P=C;P=0);C=0,P=0).
suma_columna_fd(Cs,N) :- sum(Cs,#=,N).
cap_grupo_fd(Ids,Caps,_-Id,N) :- nth1(I,Ids,Id),nth1(I,Caps,C),N #=< C.
cota_grupos_fd(Ids,Precios,Asignados,Costo) :- findall(F,(comida_id(_,Id),producto(Id,_,_,Precio,S,_,_),F is floor(Precio*100/S)),Fs),scalar_product(Fs,Asignados,#=,Comida),findall(I,(nth1(I,Ids,Id),producto(Id,_,Cat,_,_,_,_),Cat\==comida),Indices),maplist(cap_indice(Precios),Indices,Otros),sum(Otros,#=,NoComida),Costo #>= Comida+NoComida.
repartir_grupos_fd([],_,[]).
repartir_grupos_fd([G|Gs],Grupos,[K|Ks]) :- firma_invitado(G,F),select(grupo(F,Cs),Grupos,Resto),tomar_porcion_fd(Cs,1,K,Nuevos),repartir_grupos_fd(Gs,[grupo(F,Nuevos)|Resto],Ks).
tomar_porcion_fd([C|Cs],I,I,[N|Cs]) :- C>0,!,N is C-1.
tomar_porcion_fd([0|Cs],I,K,[0|Ns]) :- J is I+1,tomar_porcion_fd(Cs,J,K,Ns).
cota_minima_grupos_fd(Gs,Grupos,Ids,Precios,Costo) :- maplist(firma_invitado,Gs,Firmas),maplist(cota_firma_fd(Firmas),Grupos,Cotas),findall(I,(nth1(I,Ids,Id),producto(Id,_,Cat,_,_,_,_),Cat\==comida),Indices),maplist(cap_indice(Precios),Indices,Otros),append(Cotas,Otros,Partes),sum(Partes,#=<,Costo).
cota_firma_fd(Firmas,grupo(F,Cs),Cota) :- include(==(F),Firmas,Iguales),length(Iguales,N),findall(C,(member(Id-_,F),producto(Id,_,_,Precio,S,_,_),C is floor(Precio*100/S)),Costes),min_list(Costes,Min),findall(C,(member(Id-prefiere,F),producto(Id,_,_,Precio,S,_,_),C is floor(Precio*100/S)),Fav),
 (Fav=[]->Cota is N*Min;min_list(Fav,MinFav),findall(I,(comida_id(I,Id),memberchk(Id-prefiere,F)),Indices),maplist(cap_indice(Cs),Indices,PS),sum(PS,#=,Pref),Cota #= N*Min+(MinFav-Min)*Pref).

asignar_gustos_fd(P,Items,Asignaciones,Satis) :- grupos_personales_fd(P.invitados,Grupos,Filas,Preferidos),transpose(Filas,Columnas),maplist(suma_columna_fd,Columnas,Asignados),findall(Id,comida_id(_,Id),Ids),maplist(capacidad_de_fd(Items),Ids,Caps),maplist(cap_asignado_fd,Asignados,Caps),append(Preferidos,Ps),sum(Ps,#=,Satis),append(Filas,Reparto),Decision=decision([],Reparto),optimizar_objetivos_fd([max(Satis)-'primeras preferencias en el reparto'],Decision),una_solucion_fd(Decision),repartir_grupos_fd(P.invitados,Grupos,Vars),maplist(asignacion,P.invitados,Vars,Asignaciones).
capacidad_de_fd(Items,Id,C) :- capacidad(Id,Items,C).
cap_asignado_fd(N,C) :- N #=< C.

unir_compras_fd(Raw,Planes) :- findall(A,distinct(Compras,(member(A,Raw),Compras=A.productos)),Planes).

% Con hasta seis comidas hay solo 64 patrones de presencia. Este canal
% detecta combinaciones incompatibles antes de repartir entre 20 personas.
% Refuerzos redundantes exponenciales solo para catálogos pequeños.
% El modelo completo de asignación y capacidad sigue activo para cualquier tamaño.
presencias_fd(_,_,_,_,_,_) :- findall(Id,comida_id(_,Id),Fs),length(Fs,N),N>6,!.
presencias_fd(P,Ids,Us,Precios,Satis,Costo) :- findall(Id,comida_id(_,Id),Foods),maplist(presencia_comida_fd(Ids,Us),Foods,Bits),length(Foods,N),Max is (1<<N)-1,
 findall(Row,(between(1,Max,Mask),mapa_bits_fd(N,Mask,Vector),coste_patron_fd(P.invitados,Foods,Vector,Minimo,Potencial),append(Vector,[Minimo,Potencial],Row)),Rows),
 append(Bits,[MinCost,Potencial],Tuple),tuples_in([Tuple],Rows),Satis #=< Potencial,
 findall(I,(nth1(I,Ids,Id),producto(Id,_,Cat,_,_,_,_),Cat\==comida),Indices),maplist(cap_indice(Precios),Indices,Otros),sum(Otros,#=,NoComida),Costo #>= MinCost+NoComida.
presencia_comida_fd(Ids,Us,Id,B) :- nth1(I,Ids,Id),nth1(I,Us,U),B in 0..1,B #<==> (U #> 0).
mapa_bits_fd(N,Mask,Bits) :- findall(B,(between(1,N,I),B is (Mask>>(I-1))/\1),Bits).
coste_patron_fd([],_,_,0,0).
coste_patron_fd([G|Gs],Ids,Bits,Minimo,Potencial) :- findall(C,(nth1(I,Ids,Id),nth1(I,Bits,1),dieta_compatible(G,Id),gusto(G,Id,V),V\==rechaza,producto(Id,_,_,Precio,S,_,_),C is floor(Precio*100/S)),Costes),Costes\=[],min_list(Costes,Min),
 ((nth1(I,Ids,Id),nth1(I,Bits,1),dieta_compatible(G,Id),gusto(G,Id,prefiere))->F=1;F=0),coste_patron_fd(Gs,Ids,Bits,R,RS),Minimo is Min+R,Potencial is F+RS.

una_solucion_fd(decision(Compras,Reparto)) :- Reparto\=[],findall(Id,comida_id(_,Id),Foods),length(Foods,N),N>6,!,once((labeling([ffc,down],Reparto),labeling([ffc,bisect],Compras))).
una_solucion_fd(decision(Compras,Reparto)) :- once((labeling([ffc,bisect],Compras),once(labeling([ffc,down],Reparto)))).
% Con muchos alimentos, refuerzos de capacidad por conjuntos relevantes
% de preferencias y sus uniones por pares. La asignación completa conserva
% todas las restricciones, aunque no enumeremos los 2^N subconjuntos.
hall_reparto_fd(P,Ids,Caps,Satis) :- findall(Id,comida_id(_,Id),Foods),length(Foods,N),N>6,!,
 findall(M,(member(G,P.invitados),member(T,[acepta,prefiere]),mascara_gustos_fd(Foods,G,T,M),M>0),Raw),sort(Raw,Base),
 findall(U,(member(A,Base),member(B,Base),A=<B,U is A \/ B),Uniones),sort(Uniones,Masks),
 maplist(hall_mascara_fd(P,Foods,Ids,Caps,Satis),Masks).
mascara_gustos_fd(Foods,G,Tipo,Mask) :-
 findall(B,(nth1(I,Foods,Id),dieta_compatible(G,Id),gusto(G,Id,V),(Tipo==prefiere->V==prefiere;V\==rechaza),B is 1<<(I-1)),Bits),sum_list(Bits,Mask).
hall_reparto_fd(P,Ids,Caps,Satis) :- findall(Id,comida_id(_,Id),Foods),length(Foods,N),Max is (1<<N)-1,numlist(1,Max,Masks),maplist(hall_mascara_fd(P,Foods,Ids,Caps,Satis),Masks).
hall_mascara_fd(P,Foods,Ids,Caps,Satis,Mask) :- length(Foods,N),mapa_bits_fd(N,Mask,Bits),findall(Id,(nth1(I,Foods,Id),nth1(I,Bits,1)),Dentro),maplist(cap_food_fd(Ids,Caps),Dentro,Cs),
 include(obligado_mascara_fd(Foods,Mask,acepta),P.invitados,Obligados),length(Obligados,NO),sum(Cs,#>=,NO),
 include(obligado_mascara_fd(Foods,Mask,prefiere),P.invitados,Pref),length(Pref,NP),sum(Cs,#>=,NP-P.personas+Satis).
cap_food_fd(Ids,Caps,Id,C) :- nth1(I,Ids,Id),nth1(I,Caps,C).
obligado_mascara_fd(Foods,Mask,Tipo,G) :- findall(I,(nth1(I,Foods,Id),dieta_compatible(G,Id),gusto(G,Id,V),(Tipo==prefiere->V==prefiere;V\==rechaza)),Permitidos),Permitidos\=[],forall(member(I,Permitidos),(Bit is 1<<(I-1),Mask /\ Bit =\= 0)).
cotas_categorias_fd(P,Ids,Precios) :- findall(C,requerida(C,P),Categorias),maplist(cota_categoria_fd(P,Ids,Precios),Categorias).
cota_categoria_fd(P,Ids,Precios,Cat) :- findall(C,(producto(_,_,Cat,Precio,S,_,_),S>0,C is floor(Precio*100/S)),Costes),Costes\=[],min_list(Costes,Min),findall(I,(nth1(I,Ids,Id),producto(Id,_,Cat,_,_,_,_)),Indices),maplist(cap_indice(Precios),Indices,Partes),sum(Partes,#>=,Min*P.personas).

% Cota por unidades de venta completas: no contar fracciones que no se venden.
% Es redundante con capacidad y precio, pero transmite antes el costo al reparto.
cota_compra_redondeada_fd(Ids,Precios,Asignados,Costo) :-
 findall(Id,comida_id(_,Id),Foods),maplist(costo_por_asignados_fd,Foods,Asignados,Minimos),
 findall(I,(nth1(I,Ids,Id),producto(Id,_,Cat,_,_,_,_),Cat\==comida),OtrosIds),
 maplist(cap_indice(Precios),OtrosIds,Otros),append(Minimos,Otros,Partes),sum(Partes,#=<,Costo).
costo_por_asignados_fd(Id,N,C) :- producto(Id,_,_,Precio,S,_,_),paso(Id,Paso),cuartos(Paso,K),
 Den is K*S,Factor is Precio*25*K,C #= ((4*N+Den-1)//Den)*Factor.
% Cota exacta de costo por grupos de gustos desconectados, relajando bloqueos
% y preferencias. Si un grupo tiene demasiadas asignaciones, no se enumera:
% aporta cero a esta cota redundante y lo resuelve el modelo completo.
:- dynamic cache_componentes_fd/2.
opciones_cota_fd(P,G,Ids) :- findall(Id,(producto(Id,_,comida,_,_,_,_),apto(P.sinGluten,Id),dieta_compatible(G,Id),gusto(G,Id,V),V\==rechaza),Ids).
interseca_cota_fd(Ids,Otros) :- member(Id,Ids),memberchk(Id,Otros),!.
componente_cota_fd(Grupo,Ids,Resto,Completo,Pendientes) :-
 partition(interseca_cota_fd(Ids),Resto,Conectados,No),
 (Conectados=[]->Completo=Grupo,Pendientes=No
 ;append(Grupo,Conectados,Mas),append(Conectados,Flat),append(Ids,Flat,Todos),sort(Todos,Union),componente_cota_fd(Mas,Union,No,Completo,Pendientes)).
componentes_cota_fd([],[]).
componentes_cota_fd([Ids|Resto],[Grupo|Gs]) :- componente_cota_fd([Ids],Ids,Resto,Grupo,No),componentes_cota_fd(No,Gs).
complejidad_cota_fd(Ids,A,B) :- length(Ids,N),B is min(4097,A*N).
elegir_cota_fd(Ids,Id) :- member(Id,Ids).
costo_elegidos_cota_fd(Id,Elecciones,C) :- include(==(Id),Elecciones,Iguales),length(Iguales,N),producto(Id,_,_,Precio,S,_,_),paso(Id,Paso),cuartos(Paso,K),Den is K*S,C is ((4*N+Den-1)//Den)*Precio*25*K.
costo_componente_cota_fd(Grupo,Min) :- foldl(complejidad_cota_fd,Grupo,1,Complejidad),
 (Complejidad>4096->Min=0
 ;findall(C,(maplist(elegir_cota_fd,Grupo,Elecciones),sort(Elecciones,Ids),maplist(costo_elegidos_cota_fd_aux(Elecciones),Ids,Costos),sum_list(Costos,C)),Valores),min_list(Valores,Min)).
costo_elegidos_cota_fd_aux(Elecciones,Id,C) :- costo_elegidos_cota_fd(Id,Elecciones,C).
cota_componentes_fd(P,Ids,Precios,Asignados,Costo) :- findall(Id,comida_id(_,Id),Foods),length(Foods,N),
 (N=<6->true
 ;maplist(opciones_cota_fd(P),P.invitados,Opciones),
  findall(Id-Precio-S-Paso,(member(Id,Foods),producto(Id,_,_,Precio,S,_,_),paso(Id,Paso)),Catalogo),Key=Opciones-Catalogo,
  (cache_componentes_fd(Key,Cotas)->true
  ;componentes_cota_fd(Opciones,Grupos),maplist(cota_componente_catalogo_fd,Grupos,Cotas),assertz(cache_componentes_fd(Key,Cotas))),maplist(imponer_cota_componente_fd(Ids,Precios,Asignados),Cotas),findall(M,member(cota(_,M,_),Cotas),Minimos),sum_list(Minimos,Min),
  findall(I,(nth1(I,Ids,Id),producto(Id,_,Cat,_,_,_,_),Cat\==comida),OtrosIds),maplist(cap_indice(Precios),OtrosIds,Otros),sum(Otros,#=,NoComida),Costo #>= Min+NoComida).
cota_componente_catalogo_fd(Grupo,cota(Foods,Min,Rows)) :- append(Grupo,Todos),sort(Todos,Foods),foldl(complejidad_cota_fd,Grupo,1,N),
 (N>4096->Min=0,Rows=[]
 ;findall(Row,(maplist(elegir_cota_fd,Grupo,Elecciones),maplist(cantidad_elegida_cota_fd(Elecciones),Foods,Cantidades),maplist(costo_elegidos_cota_fd_aux(Elecciones),Foods,Costos),sum_list(Costos,C),append(Cantidades,[C],Row)),Raw),sort(Raw,Rows),findall(C,(member(R,Rows),last(R,C)),Cs),min_list(Cs,Min)).
cantidad_elegida_cota_fd(Elecciones,Id,N) :- include(==(Id),Elecciones,Iguales),length(Iguales,N).
imponer_cota_componente_fd(Ids,Precios,Asignados,cota(Foods,Min,Rows)) :-
 findall(I,(member(Id,Foods),nth1(I,Ids,Id)),Indices),maplist(cap_indice(Precios),Indices,Costos),sum(Costos,#=,Coste),Coste #>= Min,
 (Rows=[]->true
 ;findall(K,(member(Id,Foods),comida_id(K,Id)),Ks),maplist(cap_indice(Asignados),Ks,Ns),append(Ns,[Cota],Tuple),tuples_in([Tuple],Rows),Coste #>= Cota).