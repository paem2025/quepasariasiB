:- encoding(utf8).
% Registro de la ejecución para la vista "Ver qué pasa por detrás".
% Solo observa: no cambia qué planes se encuentran ni en qué orden.
% Los registros usan variables globales (nb_*) y assertz, que no se deshacen
% al hacer backtracking: así quedan también las ramas que fallaron.
:- dynamic traza_registro/2.
traza_max(600).
traza_contadores([candidatos,validos,cotas_fd,estados_dp]).
traza_reset :- retractall(traza_registro(_,_)),get_time(T),nb_setval(traza_t0,T),nb_setval(traza_nivel,0),nb_setval(traza_total,0),
 nb_setval(traza_objetivo,objetivo),traza_contadores(Ks),forall(member(K,Ks),(atom_concat(traza_c_,K,G),nb_setval(G,0))).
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
traza_fase(Pred,Texto,Goal) :- traza_ms(T0),traza_evento(inicio,Pred,Texto,info,_{}),traza_nivel(1),
 (catch(Goal,E,(traza_nivel(-1),traza_cerrar(Pred,Texto,T0,error),throw(E)))
  ->traza_nivel(-1),traza_cerrar(Pred,Texto,T0,exito)
  ;traza_nivel(-1),traza_cerrar(Pred,Texto,T0,falla),fail).
traza_cerrar(Pred,Texto,T0,R) :- traza_ms(T1),D is round((T1-T0)*10)/10,traza_evento(fin,Pred,Texto,R,_{ms:D}).
% Consulta de sí/no: una sola línea con el resultado. Conserva las ligaduras de Goal.
traza_prueba(Pred,Texto,Goal) :- traza_ms(T0),
 (catch(Goal,E,(traza_ms(T1),D is round((T1-T0)*10)/10,traza_evento(consulta,Pred,Texto,error,_{ms:D}),throw(E)))->R=exito;R=falla),
 traza_ms(T1),D is round((T1-T0)*10)/10,traza_evento(consulta,Pred,Texto,R,_{ms:D}),R==exito.
traza_resultado(_{eventos:Es,total:N,omitidos:O,duracionMs:Ms,contadores:C}) :- traza_init,findall(E,traza_registro(_,E),Es),nb_getval(traza_total,N),
 traza_max(Max),O is max(0,N-Max),traza_ms(Ms),traza_contadores(Ks),
 findall(K-V,(member(K,Ks),atom_concat(traza_c_,K,G),(nb_current(G,V)->true;V=0)),Pares),dict_pairs(C,_,Pares).
