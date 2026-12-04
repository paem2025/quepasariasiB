:- encoding(utf8).
% Registro de la ejecución para la vista "Ver qué pasa por detrás".
% Solo observa: no cambia qué planes se encuentran ni en qué orden.
% Los registros usan variables globales (nb_*) y assertz, que no se deshacen
% al hacer backtracking: así quedan también las ramas que fallaron.
:- dynamic traza_registro/2.
traza_max(600).
traza_contadores([candidatos,validos,cotas_fd,estados_dp]).
traza_consultas_contadores([exitos,fallas,errores]).
traza_reset :- retractall(traza_registro(_,_)),get_time(T),nb_setval(traza_t0,T),nb_setval(traza_nivel,0),nb_setval(traza_total,0),
 nb_setval(traza_objetivo,objetivo),traza_contadores(Ks),forall(member(K,Ks),(atom_concat(traza_c_,K,G),nb_setval(G,0))),
 traza_consultas_contadores(Qs),forall(member(Q,Qs),(atom_concat(traza_q_,Q,G),nb_setval(G,0))).
traza_init :- (nb_current(traza_t0,_)->true;traza_reset).
traza_ms(Ms) :- traza_init,nb_getval(traza_t0,T0),get_time(T),Ms is round((T-T0)*10000)/10.
traza_nivel(D) :- traza_init,nb_getval(traza_nivel,N),N1 is max(0,N+D),nb_setval(traza_nivel,N1).
traza_contar(K) :- traza_init,atom_concat(traza_c_,K,G),(nb_current(G,V)->true;V=0),V1 is V+1,nb_setval(G,V1).
% traza_evento(Tipo,Predicado,Texto,Resultado,Extra): Tipo es inicio, fin, consulta o info.
traza_evento(Tipo,Pred,Texto,Resultado,Extra) :- traza_init,nb_getval(traza_total,N0),N is N0+1,nb_setval(traza_total,N),traza_max(Max),
 (N=<Max->traza_ms(Ms),nb_getval(traza_nivel,Nivel),(string(Texto)->S=Texto;format(string(S),'~w',[Texto])),
  E0=_{n:N,t:Ms,nivel:Nivel,tipo:Tipo,pred:Pred,texto:S,resultado:Resultado},put_dict(Extra,E0,E),assertz(traza_registro(N,E))
 ;true).
traza_info(Pred,Texto) :- traza_evento(info,Pred,Texto,info,_{}).
% Fase determinista: registra inicio, fin, duración y si tuvo éxito o falló.
% Extra conserva el contexto real de la misma llamada también al finalizar.
traza_fase(Pred,Texto,Goal) :- traza_fase(Pred,Texto,_{},Goal).
traza_fase(Pred,Texto,Extra,Goal) :- traza_ms(T0),traza_evento(inicio,Pred,Texto,info,Extra),traza_nivel(1),
 (catch(Goal,E,(traza_nivel(-1),traza_cerrar(Pred,Texto,T0,error,Extra),throw(E)))
  ->traza_nivel(-1),traza_cerrar(Pred,Texto,T0,exito,Extra)
  ;traza_nivel(-1),traza_cerrar(Pred,Texto,T0,falla,Extra),fail).
traza_cerrar(Pred,Texto,T0,R,Extra) :- traza_ms(T1),D is round((T1-T0)*10)/10,
 put_dict(ms,Extra,D,Datos),traza_evento(fin,Pred,Texto,R,Datos).
% Los contadores incluyen todas las consultas, aun si su evento no se conserva.
traza_consulta_contar(R) :- memberchk(R-K,[exito-exitos,falla-fallas,error-errores]),
 atom_concat(traza_q_,K,G),nb_getval(G,N),N1 is N+1,nb_setval(G,N1).
% Consulta de sí/no: una sola línea con el resultado. Conserva las ligaduras de Goal.
traza_prueba(Pred,Texto,Goal) :- traza_ms(T0),
 (catch(Goal,E,(traza_consulta_contar(error),traza_ms(T1),D is round((T1-T0)*10)/10,traza_evento(consulta,Pred,Texto,error,_{ms:D}),throw(E)))->R=exito;R=falla),
 traza_consulta_contar(R),traza_ms(T1),D is round((T1-T0)*10)/10,traza_evento(consulta,Pred,Texto,R,_{ms:D}),R==exito.
traza_resultado(_{eventos:Es,total:N,omitidos:O,duracionMs:Ms,contadores:C,consultas:Consultas}) :- traza_init,findall(E,traza_registro(_,E),Es),nb_getval(traza_total,N),
 traza_max(Max),O is max(0,N-Max),traza_ms(Ms),traza_contadores(Ks),
 findall(K-V,(member(K,Ks),atom_concat(traza_c_,K,G),(nb_current(G,V)->true;V=0)),Pares),dict_pairs(C,_,Pares),
 traza_consultas_contadores(Qs),findall(Q-V,(member(Q,Qs),atom_concat(traza_q_,Q,G),nb_getval(G,V)),QPares),dict_pairs(Consultas,_,QPares).
% Esta conclusión resume la respuesta completa, aunque la lista de eventos se corte.
% hayAcuerdo se refiere a las alternativas encontradas, no a la validez del original.
% null conserva la incertidumbre de cobertura cuando no se entregó un plan parcial.
traza_conclusion(P,Cantidad,Cobertura,EstadoCobertura,EstadoMejora,
 _{hayAcuerdo:HayAcuerdo,alternativas:Cantidad,personas:P.personas,presupuesto:P.presupuesto,
 coberturaEstado:EstadoCobertura,personasCubiertas:Cubiertas,mejoraPresupuestoEstado:EstadoMejora}) :-
 (Cantidad>0->HayAcuerdo=true,Cubiertas=P.personas
 ;HayAcuerdo=false,(Cobertura==null->Cubiertas=null;Cubiertas=Cobertura.personasCubiertas)).

:- encoding(utf8).
% Registro acotado de eventos observados, sin volver a ejecutar la búsqueda.
% Las mutaciones del registro no participan de las restricciones ni del ranking.
traza_iniciar :- nb_setval(wif_traza,[]),nb_setval(wif_traza_n,0),nb_setval(wif_traza_probes,0),nb_setval(wif_traza_omitidos,0),nb_setval(wif_traza_activa,false).
traza_activa :- nb_current(wif_traza_activa,true).
traza_guardar(E) :- nb_getval(wif_traza,L),nb_setval(wif_traza,[E|L]).
traza_emitir(E) :- (traza_activa -> nb_getval(wif_traza_n,N),(N<20->traza_guardar(E),M is N+1,nb_setval(wif_traza_n,M);traza_omitir);true).
traza_omitir :- nb_getval(wif_traza_omitidos,N),M is N+1,nb_setval(wif_traza_omitidos,M).
traza_metrica(satisfaccion,[preferencias,cambios,costo]).
traza_metrica(cambios,[cambios,preferencias,costo]).
traza_metrica(costo,[costo,preferencias,cambios]).
traza_metrica(ninguno,[]).
traza_solver(Modo) :- (traza_activa->traza_metrica(Modo,Ms),nb_setval(wif_traza_metricas,Ms);true).
traza_objetivo :- (traza_activa,nb_getval(wif_traza_metricas,[M|Ms])->nb_setval(wif_traza_metrica,M),nb_setval(wif_traza_metricas,Ms);true).
traza_cota(Modo,Cota,Estado) :-
 (traza_activa,nb_current(wif_traza_metrica,M)->
  nb_getval(wif_traza_probes,N),(N<8->
   (M==costo->Valor is Cota/100;Valor=Cota),
   traza_emitir(_{tipo:cota,metrica:M,direccion:Modo,valor:Valor,estado:Estado}),
   N1 is N+1,nb_setval(wif_traza_probes,N1)
  ;traza_omitir)
 ;true).
traza_candidato(Plan) :- traza_emitir(_{tipo:candidato,estado:viable,plan:Plan}).
traza_recolectar(P,Cs,Todos,F,TotalF,Completa) :-
 (nb_current(wif_traza,_) -> true ; traza_iniciar),
 setup_call_cleanup(nb_setval(wif_traza_activa,true),
  recolectar_informe_fd(P,Cs,Todos,F,TotalF,Completa),nb_setval(wif_traza_activa,false)).
traza_invitado(P,G,_{nombre:G.nombre,dieta:D,opciones:Opciones}) :-
 dieta_invitado(G,D),findall(_{producto:Id,comida:Nombre,preferencia:V},
  (producto(Id,Nombre,comida,_,_,_,_),apto(P.sinGluten,Id),dieta_compatible(G,Id),gusto(G,Id,V),V\==rechaza),Opciones).
% Una compra se identifica por productos y cantidades, independientemente
% del objetivo con el que el motor volvió a encontrarla.
traza_firma(A,F) :- findall(Id-Q,(member(I,A.productos),Id=I.producto,Q=I.cantidad),Pares),sort(Pares,F).
traza_compras_unicas([],_,[]).
traza_compras_unicas([A|As],Vistas,R) :- traza_firma(A,F),
 (memberchk(F,Vistas)->traza_compras_unicas(As,Vistas,R)
 ;R=[A|Rs],traza_compras_unicas(As,[F|Vistas],Rs)).
traza_evento_compra(A,_{tipo:candidato,estado:viable,plan:A}).
traza_resultado(P,Items,Costo,Problemas,Datos,Cobertura,Extra,T) :-
 nb_getval(wif_traza,Rev),reverse(Rev,Eventos),nb_getval(wif_traza_omitidos,Omitidos),
 (usa_gustos(P)->maplist(traza_invitado(P),P.invitados,Invitados);Invitados=[]),
 Inicial=_{tipo:original,estado:referencia,plan:_{costo:Costo,productos:Items,asignaciones:[]},problemas:Problemas},
 (Datos.alternativas=[Mejor|_]->
   Final=_{tipo:conclusion,estado:viable,plan:Mejor},traza_firma(Mejor,FMejor),Vistas=[FMejor]
 ;Final=_{tipo:conclusion,estado:sin_acuerdo,diagnostico:Datos.diagnostico},Vistas=[]),
 findall(A,(member(E,Eventos),E.tipo==candidato,A=E.plan),Registradas),
 % Priorizar las alternativas de la respuesta; todos los planes proceden del motor.
 append(Datos.alternativas,Registradas,Compras),traza_compras_unicas(Compras,Vistas,Unicas),
 primeros(5,Unicas,Seleccion),maplist(traza_evento_compra,Seleccion,Combinaciones),
 (Cobertura==null->Parcial=[];Parcial=[_{tipo:cobertura,estado:parcial,plan:Cobertura}]),
 (Extra==null->Ampliacion=[];Ampliacion=[_{tipo:ampliacion,estado:otro_presupuesto,plan:Extra}]),
 append([[Inicial],Combinaciones,Parcial,Ampliacion,[Final]],Pasos),
 T=_{version:2,modo:reproduccion,seleccion:true,omitidos:Omitidos,personas:P.personas,presupuesto:P.presupuesto,
 criterio:Datos.criterioSeleccion,invitados:Invitados,condiciones:Datos.condiciones,pasos:Pasos}.