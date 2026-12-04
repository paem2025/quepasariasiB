:- encoding(utf8).
:- ensure_loaded(pruebas_mejoras).
:- use_module(library(http/json)).
:- begin_tests(traza).
test(eventos_son_planes_validos) :-
 plunit_mejoras:base(15000,P),evaluar(P,R),T=R.traza,
 assertion(T.modo==reproduccion),assertion(T.presupuesto=:=15000),
 condiciones(P,Cs),forall((member(E,T.pasos),memberchk(E.tipo,[candidato,comparacion])),
  (A=E.plan,assertion(A.costo=<P.presupuesto),assertion(cubre(P,A.productos)),
   assertion(asignar_gustos(P,A.productos,_,_)),assertion(maplist(respeta_fijo(P,A.productos),Cs)),length(A.asignaciones,3))),
 member(C,T.pasos),C.tipo==conclusion,R.alternativas=[Mejor|_],assertion(C.plan==Mejor),
 with_output_to(string(Json),json_write_dict(current_output,T)),string_length(Json,L),assertion(L<100000).
test(combinaciones_sin_repetir_y_conclusion_al_final) :-
 plunit_mejoras:base(15000,P),evaluar(P,R),
 assertion(R.traza.version=:=2),
 forall(member(E,R.traza.pasos),assertion(E.tipo\==cota)),
 findall(F,(member(E,R.traza.pasos),memberchk(E.tipo,[candidato,conclusion]),traza_firma(E.plan,F)),Fs),
 sort(Fs,Unicas),length(Fs,N),length(Unicas,N),
 last(R.traza.pasos,Final),assertion(Final.tipo==conclusion),R.alternativas=[Mejor|_],assertion(Final.plan==Mejor).

test(costos_de_las_compras_son_recalculables) :-
 plunit_mejoras:base(15000,P),evaluar(P,R),
 forall((member(E,R.traza.pasos),get_dict(plan,E,A)),
  (findall(S,(member(I,A.productos),producto(I.producto,_,_,Precio,_,_,_),S is Precio*I.cantidad),Importes),
   sum_list(Importes,Total),assertion(abs(Total-A.costo)<0.001))).
test(sin_acuerdo_no_inventa_plan_final) :-
 plunit_mejoras:base(1,P),evaluar(P,R),member(C,R.traza.pasos),C.tipo==conclusion,
 assertion(C.estado==sin_acuerdo),assertion(\+get_dict(plan,C,_)).
test(presupuesto_alternativo_se_etiqueta) :-
 plunit_mejoras:base(10000,P),evaluar(P,R),member(E,R.traza.pasos),E.tipo==ampliacion,
 assertion(E.estado==otro_presupuesto),assertion(E.plan.costo>P.presupuesto),
 member(K,R.traza.pasos),K.tipo==cobertura,assertion(K.plan.personasCubiertas=:=2).
test(reinicia_por_consulta) :-
 plunit_mejoras:base(15000,P),evaluar(P,_),plunit_mejoras:base(1,Q),evaluar(Q,R),
 forall(member(E,R.traza.pasos),assertion(E.tipo\==candidato)),assertion(R.traza.presupuesto=:=1).
test(grupo_sin_perfiles) :-
 plunit_mejoras:base(70000,B),P=B.put(invitados,[]),evaluar(P,R),
 assertion(R.traza.invitados==[]),member(E,R.traza.pasos),E.tipo==conclusion,assertion(E.estado==viable).
test(veinte_registro_acotado) :-
 plunit_mejoras:base(90000,B),B.invitados=[G|_],length(Gs,20),maplist(=(G),Gs),
 P=B.put(_{personas:20,invitados:Gs,items:[_{producto:asado,cantidad:10,fijo:false},_{producto:agua,cantidad:5,fijo:false}]}),
 evaluar(P,R),length(R.traza.pasos,N),assertion(N=<27),length(R.traza.invitados,20).
% La retención de eventos y las estadísticas globales tienen alcances distintos.
test(tecnica_limite_y_consultas_incluyen_omitidas) :-
 traza_reset,traza_prueba('visible/0','Consulta conservada',true),
 forall(between(1,599,_),traza_info('relleno/0','Evento conservado')),
 traza_prueba('omitida/0','Consulta omitida exitosa',true),
 assertion(\+traza_prueba('omitida/0','Consulta omitida sin solución',fail)),
 catch(traza_prueba('omitida/0','Consulta omitida con excepción',throw(error_de_prueba)),Error,true),
 assertion(Error==error_de_prueba),traza_resultado(T),
 length(T.eventos,600),assertion(T.total=:=603),assertion(T.omitidos=:=3),
 assertion(T.consultas.exitos=:=2),assertion(T.consultas.fallas=:=1),assertion(T.consultas.errores=:=1),
 findall(E,(member(E,T.eventos),E.tipo==consulta),Visibles),length(Visibles,1),
 traza_reset,traza_resultado(Limpia),assertion(Limpia.total=:=0),
 assertion(Limpia.consultas.exitos=:=0),assertion(Limpia.consultas.fallas=:=0),assertion(Limpia.consultas.errores=:=0).

test(tecnica_contextos_distinguen_subgrupos_reales) :-
 plunit_mejoras:base(1,B),B.invitados=[G|_],
 P=B.put(invitados,[G.put(nombre,paul),G.put(nombre,tiziano),G.put(nombre,juan)]),
 findall(Q,grupo_cobertura(P,2,Q,_),Subgrupos),traza_reset,
 forall(member(Q,Subgrupos),
  assertion(\+resolver_personal_sin_cache_fd(Q,[presupuesto,fijo(asado)],ninguno,[],40,0,_))),
 traza_resultado(T),
 findall(C,(member(E,T.eventos),E.tipo==inicio,C=E.contexto),Inicios),
 findall(C,(member(E,T.eventos),E.tipo==fin,C=E.contexto),Finales),
 assertion(Inicios =@= Finales),
 findall(Ns,(member(C,Inicios),Ns=C.invitados),Nombres),
 assertion(Nombres==[[paul,tiziano],[paul,juan],[tiziano,juan]]),
 forall(member(C,Inicios),(assertion(C.personas=:=2),assertion(C.presupuesto=:=1),
  assertion(C.presupuestoActivo==true),assertion(C.criterio==ninguno),assertion(C.comprasExcluidas=:=0),
  assertion(C.condiciones==["presupuesto","fijo(asado)"]))),
 forall(member(E,T.eventos),assertion(E.pred=='resolver_personal_fd_/7')),
 with_output_to(string(Json),json_write_dict(current_output,T)),string_length(Json,L),assertion(L>0).

test(tecnica_contexto_presupuesto_liberado) :-
 plunit_mejoras:base(1,P),traza_reset,
 resolver_personal_sin_cache_fd(P,[],ninguno,[],40,0,_),traza_resultado(T),
 once((member(E,T.eventos),E.tipo==inicio)),
 assertion(E.contexto.presupuesto=:=1),assertion(E.contexto.presupuestoActivo==false).

test(tecnica_conclusion_distingue_original_y_alternativas) :-
 plunit_mejoras:base(15000,P),evaluar(P,R),C=R.trazaTecnica.conclusion,
 assertion(R.posible==false),assertion(C.hayAcuerdo==true),
 length(R.alternativas,N),assertion(C.alternativas=:=N),assertion(C.personasCubiertas=:=3),
 assertion(C.personas=:=3),assertion(C.presupuesto=:=15000),
 assertion(C.coberturaEstado==no_necesaria),assertion(C.mejoraPresupuestoEstado==R.mejoraPresupuestoEstado).

test(tecnica_conclusion_con_cobertura_parcial) :-
 plunit_mejoras:base(10000,P),evaluar(P,R),C=R.trazaTecnica.conclusion,
 assertion(C.hayAcuerdo==false),assertion(C.alternativas=:=0),
 assertion(C.coberturaEstado==completa),assertion(C.personasCubiertas=:=2),
 assertion(C.personasCubiertas=:=R.coberturaParcial.personasCubiertas).

test(tecnica_conclusion_conserva_limite_tiempo) :-
 plunit_mejoras:base(1,P),
 traza_conclusion(P,0,null,limite_tiempo,limite_tiempo,C),
 assertion(C.hayAcuerdo==false),assertion(C.alternativas=:=0),
 assertion(C.coberturaEstado==limite_tiempo),assertion(C.personasCubiertas==null),
 assertion(C.mejoraPresupuestoEstado==limite_tiempo).

test(tecnica_fase_conserva_error_y_contexto) :-
 traza_reset,Contexto=_{personas:2,invitados:[paul,juan]},
 catch(traza_fase('consulta/0','Prueba interrumpida',_{contexto:Contexto},throw(time_limit_exceeded)),Error,true),
 assertion(Error==time_limit_exceeded),traza_resultado(T),
 T.eventos=[Inicio,Fin],assertion(Inicio.tipo==inicio),assertion(Fin.tipo==fin),
 assertion(Fin.resultado==error),assertion(Inicio.contexto =@= Fin.contexto),
 assertion(Fin.nivel=:=0).
test(tecnica_fallo_por_excluir_compra_ya_encontrada) :-
 plunit_mejoras:base(20000,B),P=B.put(maxCambios,0),condiciones(P,Cs),traza_reset,
 resolver_personal_sin_cache_fd(P,Cs,ninguno,[],40,0,Plan),
 assertion(Plan.cambios=:=0),assertion(Plan.costo=<P.presupuesto),
 findall(Id,producto(Id,_,_,_,_,_,_),Ids),vector_compra_fd(Ids,Plan,Vector),
 traza_reset,
 assertion(\+resolver_personal_sin_cache_fd(P,Cs,ninguno,[Vector],40,0,_)),
 traza_resultado(T),T.eventos=[Inicio,Fin],
 assertion(Inicio.tipo==inicio),assertion(Fin.tipo==fin),assertion(Fin.resultado==falla),
 assertion(Inicio.contexto.comprasExcluidas=:=1),assertion(Fin.contexto.comprasExcluidas=:=1),
 assertion(Fin.contexto.maxCambios=:=0),assertion(Fin.contexto.minPrimerasOpciones=:=0).
:- end_tests(traza).
