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
:- end_tests(traza).
