package ar.edu.whatif;

import java.util.Map;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.server.ResponseStatusException;

@RestControllerAdvice
public class ApiErrors {
 @ExceptionHandler(ResponseStatusException.class)
 public ResponseEntity<?> status(ResponseStatusException error) {
  String message=error.getReason()==null?"No se pudo completar la solicitud.":error.getReason();
  return ResponseEntity.status(error.getStatusCode()).body(Map.of("status",error.getStatusCode().value(),"message",message));
 }

 @ExceptionHandler(HttpMessageNotReadableException.class)
 public ResponseEntity<?> json(HttpMessageNotReadableException error) {
  return ResponseEntity.badRequest().body(Map.of("status",400,"message",
   "Revisá el formato de los datos. Personas, presupuesto, precios, porciones y máximo de cambios deben ser números enteros; las cantidades pueden ser fraccionarias."));
 }
}
