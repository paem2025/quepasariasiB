:- encoding(utf8).
:- use_module(library(http/json)).
:- ensure_loaded(escenarios).
:- initialization(main,main).
main :- set_stream(user_input,encoding(utf8)),set_stream(user_output,encoding(utf8)),set_stream(user_error,encoding(utf8)),current_prolog_flag(argv,[Modo]),ejecutar(Modo,R),json_write_dict(current_output,R),nl.
ejecutar(catalogo,R) :- catalogo(R).
ejecutar(evaluar,R) :- json_read_dict(current_input,P,[value_string_as(atom)]),(get_dict(catalogo,P,C)->cargar_catalogo(C);true),pedido_valido(P),call_with_time_limit(45,evaluar(P,R)).