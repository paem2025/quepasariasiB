:- encoding(utf8).
:- dynamic producto/7, alcoholico/1, tipo_dieta/2, paso_compra/2.
% Datos iniciales para pruebas independientes; la API usa datos/catalogo.json.
producto(asado,'Asado',comida,12000,2,kg,true).
producto(pollo,'Pollo',comida,6000,2,kg,true).
producto(choripan,'Chorizos',comida,10000,4,kg,false).
producto(cerveza,'Cerveza',bebida,2400,2,'botella de 1 L',false).
producto(gaseosa,'Gaseosa',bebida,3000,4,'botella de 2 L',true).
producto(agua,'Agua',bebida,1600,4,'botella de 2 L',true).
producto(helado,'Helado',postre,8000,4,kg,false).
producto(fruta,'Fruta',postre,3000,4,kg,true).
producto(carbon,'Carbón',extra,4000,0,'bolsa de 3 kg',true).
producto(hielo,'Hielo',extra,2000,0,'bolsa de 2 kg',true).
producto(pan,'Pan',extra,2500,0,kg,false).
producto(ensalada,'Ensalada',extra,3500,0,bandeja,true).
producto(provoleta,'Provoleta',comida,7000,2,'pack de 2',true).
producto(hamburguesa_vegetal,'Hamburguesas vegetales',comida,5000,2,'pack de 4',false).
alcoholico(cerveza).
tipo_dieta(asado,con_carne).
tipo_dieta(pollo,con_carne).
tipo_dieta(choripan,con_carne).
tipo_dieta(provoleta,vegetariano).
tipo_dieta(hamburguesa_vegetal,vegano).
paso_compra(asado,0.25).
paso_compra(pollo,0.25).
paso_compra(choripan,0.25).
paso_compra(helado,0.25).
paso_compra(fruta,0.25).
paso_compra(pan,0.25).
paso(Id,Paso) :- (paso_compra(Id,S)->Paso=S;Paso=1).
clasificacion(Id,D) :- (tipo_dieta(Id,Dato)->D=Dato;D=sin_clasificar).
catalogo(Lista) :- findall(_{id:Id,nombre:Nombre,categoria:Cat,precio:Precio,porciones:S,unidad:U,sinGluten:G,alcohol:A,dieta:D,paso:Paso},(producto(Id,Nombre,Cat,Precio,S,U,G),clasificacion(Id,D),paso(Id,Paso),(alcoholico(Id)->A=true;A=false)),Lista).
cargar_catalogo(Lista) :- retractall(producto(_,_,_,_,_,_,_)),retractall(alcoholico(_)),retractall(tipo_dieta(_,_)),retractall(paso_compra(_,_)),maplist(cargar_producto,Lista).
cargar_producto(P) :- assertz(producto(P.id,P.nombre,P.categoria,P.precio,P.porciones,P.unidad,P.sinGluten)),(get_dict(paso,P,Paso)->assertz(paso_compra(P.id,Paso));true),(get_dict(dieta,P,D)->assertz(tipo_dieta(P.id,D));true),(P.alcohol==true->assertz(alcoholico(P.id));true).
total_productos(N) :- aggregate_all(count,producto(_,_,_,_,_,_,_),N).
