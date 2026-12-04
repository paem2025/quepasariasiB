:- encoding(utf8).
% La mejora conserva dietas, rechazos, bloqueos y límite de cambios. Se busca
% el menor costo de una mejora concreta; nunca se presupone que más dinero ayude.
mejora_objetivo(P,Mejor,Max,Min,preferencias) :- usa_gustos(P),Mejor.preferenciasCumplidas<P.personas,!,Max=sin_limite,Min is Mejor.preferenciasCumplidas+1.
mejora_objetivo(_,Mejor,Max,Min,cambios) :- Mejor.cambios>0,Max is Mejor.cambios-1,Min=Mejor.preferenciasCumplidas.
siguiente_opcion(P,Datos,Extra) :- Datos.alternativas=[Mejor|_],mejora_objetivo(P,Mejor,Max,Min,Tipo),condiciones(P,Cs),delete(Cs,presupuesto,SinPresupuesto),
 resolver_personal(P,SinPresupuesto,costo,[],Max,Min,Plan),Plan.costo>P.presupuesto,Plan.costo=<1000000,!,
 Necesario is ceiling(Plan.costo),Aumento is Necesario-P.presupuesto,
 Extra=Plan.put(_{presupuestoNecesario:Necesario,aumento:Aumento,tipoMejora:Tipo,preferenciasAntes:Mejor.preferenciasCumplidas,cambiosAntes:Mejor.cambios}).
siguiente_opcion(_,_,null).