:- encoding(utf8).
:- ensure_loaded(reglas).
:- use_module(library(solution_sequences)).
problema(P,Items,_,Mensaje) :- requerida(Cat,P),porciones(Cat,Items,S),S<P.personas,Faltan is P.personas-S,format(string(Mensaje),'Faltan ~d porciones de ~w según el modelo del catálogo.',[Faltan,Cat]).
problema(P,_,Costo,Mensaje) :- Costo>P.presupuesto,Falta is Costo-P.presupuesto,format(string(Mensaje),'El plan supera la vaquita en $~2f.',[Falta]).
problema(P,_,_,Mensaje) :- P.sinGluten==true,member(L,P.items),\+apto(true,L.producto),producto(L.producto,Nombre,_,_,_,_,_),format(string(Mensaje),'~w no cumple la condición sin gluten del catálogo.',[Nombre]).
problema(P,Items,_, 'La comida del plan original no permite asignar una porción aceptada a cada invitado.') :- usa_gustos(P),\+asignar_gustos(P,Items,_,_).
problema(P,Items,_,Mensaje) :- usa_gustos(P),member(G,P.invitados),dieta_invitado(G,D),D\==sin_restriccion,\+ (member(I,Items),I.categoria==comida,dieta_compatible(G,I.producto),gusto(G,I.producto,V),V\==rechaza),format(string(Mensaje),'~w: el plan original no tiene una comida aceptada compatible con su condición ~w.',[G.nombre,D]).
:- ensure_loaded(negociacion).
criterio(P,T) :- modo(P,M),
 (M==cambios->T='Se minimiza la cantidad de productos modificados; después se priorizan primeras preferencias y menor costo.'
 ;M==costo->T='Se minimiza el costo; después se priorizan primeras preferencias y menos productos modificados.'
 ;T='Se priorizan primeras preferencias; después menos productos modificados y menor costo.').
:- ensure_loaded(mejoras).
:- ensure_loaded(cobertura).

evaluar(P,R) :- traza_iniciar,traza_reset,retractall(cache_personal_fd(_,_)),
 traza_fase('pedido_valido/1','Validar el pedido recibido desde Java',pedido_valido(P)),
 traza_fase('original/3','Calcular costo y porciones del acuerdo original',original(P.items,Items,Costo)),
 traza_fase('problema/4','Buscar problemas del acuerdo original (findall sobre problema/4)',(findall(M,problema(P,Items,Costo,M),Problemas),length(Problemas,NP),
  format(string(TP),'El acuerdo original tiene ~d problema(s).',[NP]),traza_info('problema/4',TP))),
 (Problemas=[]->Posible=true;Posible=false),
 traza_fase('negociar/3','Negociar: explorar planes, ordenar y explicar',negociar(P,_,Datos)),length(Datos.alternativas,Cantidad),criterio(P,Criterio),
 catch(call_with_time_limit(3,(traza_fase('siguiente_opcion/3','Buscar qué mejora se obtiene con un poco más de plata',siguiente_opcion(P,Datos,Siguiente)),EstadoMejora=completa)),time_limit_exceeded,(Siguiente=null,EstadoMejora=limite_tiempo,traza_info('siguiente_opcion/3','Se cortó a los 3 segundos (call_with_time_limit/2).'))),
 traza_fase('cobertura_parcial/4','Si no alcanza, calcular la mejor cobertura parcial',cobertura_parcial(P,Datos,Cobertura,EstadoCobertura)),
 (Siguiente==null->ExtraTraza=Datos.ampliacion;ExtraTraza=Siguiente),
 traza_resultado(P,Items,Costo,Problemas,Datos,Cobertura,ExtraTraza,Traza),
 traza_resultado(TecnicaBase),traza_conclusion(P,Cantidad,Cobertura,EstadoCobertura,EstadoMejora,Conclusion),
 TrazaTecnica=TecnicaBase.put(conclusion,Conclusion),
 R=Datos.put(_{coberturaParcial:Cobertura,coberturaEstado:EstadoCobertura,siguienteOpcion:Siguiente,mejoraPresupuestoEstado:EstadoMejora,posible:Posible,costo:Costo,productos:Items,problemas:Problemas,cantidadMostrada:Cantidad,criterio:Criterio,traza:Traza,trazaTecnica:TrazaTecnica}).
