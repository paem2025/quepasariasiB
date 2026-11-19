:- encoding(utf8).
% Escenario separado, misma vaquita y restricciones, menos asistentes.
subgrupo_cobertura(0,Resto,[],Resto) :- !.
subgrupo_cobertura(N,[G|Gs],[G|Si],No) :- N>0,M is N-1,subgrupo_cobertura(M,Gs,Si,No).
subgrupo_cobertura(N,[G|Gs],Si,[G|No]) :- N>0,subgrupo_cobertura(N,Gs,Si,No).
nombre_cobertura(G,G.nombre).
grupo_cobertura(P,N,Q,Fuera) :-
 (usa_gustos(P)->subgrupo_cobertura(N,P.invitados,Si,No),maplist(nombre_cobertura,No,Fuera),Q=P.put(_{personas:N,invitados:Si})
 ; Fuera=[],Q=P.put(personas,N)).
buscar_cobertura(P,A) :-
 Max is P.personas-1,between(1,Max,I),N is P.personas-I,
 grupo_cobertura(P,N,Q,Fuera),condiciones(Q,Cs),
 once(plan_admisible(Q,Cs,Plan)),!,
 Sin is P.personas-N,
 A=Plan.put(_{personasCubiertas:N,personasSinCubrir:Sin,sinCubrir:Fuera,maximoComprobado:true}).
cobertura_parcial(_,D,null,no_necesaria) :- D.alternativas\=[],!.
cobertura_parcial(P,_,A,Estado) :-
 catch(call_with_time_limit(4,
 (buscar_cobertura(P,A)->Estado=completa;A=null,Estado=sin_cobertura)),
 time_limit_exceeded,(A=null,Estado=limite_tiempo)).
