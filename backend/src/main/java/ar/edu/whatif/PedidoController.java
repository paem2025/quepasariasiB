package ar.edu.whatif;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;
import java.nio.file.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.locks.ReentrantLock;
@RestController
@RequestMapping("/api")
public class PedidoController {
 public record Item(String producto,double cantidad,boolean fijo) {}
 public record Invitado(String nombre,Map<String,String> gustos,String dieta) {}
 public record Pedido(int personas,int presupuesto,boolean sinGluten,boolean permitirQuitar,List<Item> items,List<Invitado> invitados,String versionCatalogo,String criterio,Integer maxCambios) {}
 private final ObjectMapper mapper;
 private final CatalogoService catalogos;
 private final ReentrantLock busqueda=new ReentrantLock();
 public PedidoController(ObjectMapper mapper,CatalogoService catalogos){this.mapper=mapper;this.catalogos=catalogos;}
 @GetMapping("/salud") public Object salud(){return Map.of("estado","ok");}
 @GetMapping("/catalogo") public org.springframework.http.ResponseEntity<?> catalogo(){var lista=catalogos.leer();return org.springframework.http.ResponseEntity.ok().header("X-Catalogo-Version",catalogos.version(lista)).body(lista);}
 public record CatalogoEdicion(List<CatalogoService.Producto> productos,String version) {}
 @PutMapping("/catalogo") public org.springframework.http.ResponseEntity<?> guardar(@RequestBody CatalogoEdicion e){var lista=catalogos.guardar(e.productos(),e.version());return org.springframework.http.ResponseEntity.ok().header("X-Catalogo-Version",catalogos.version(lista)).body(lista);}
 @PostMapping("/pedidos/evaluar") public JsonNode evaluar(@RequestBody Pedido p){
  if(p.personas()<1||p.personas()>20||p.presupuesto()<1||p.presupuesto()>1000000||p.items()==null||p.items().isEmpty())
   throw new ResponseStatusException(HttpStatus.BAD_REQUEST,"Ingresá 1 a 20 personas, presupuesto entre 1 y 1000000 y al menos un producto.");
  if(p.criterio()!=null&&!Set.of("satisfaccion","cambios","costo").contains(p.criterio()))throw new ResponseStatusException(HttpStatus.BAD_REQUEST,"Criterio de comparación inválido.");
  if(p.maxCambios()!=null&&(p.maxCambios()<0))throw new ResponseStatusException(HttpStatus.BAD_REQUEST,"El máximo de cambios no puede ser negativo.");
  var catalogo=catalogos.leer();
  if(p.versionCatalogo()!=null&&!p.versionCatalogo().equals(catalogos.version(catalogo)))throw new ResponseStatusException(HttpStatus.CONFLICT,"Los productos o precios cambiaron. Recargá la página y volvé a cargar la juntada.");
  Set<String> ids=new HashSet<>();Set<String> comidas=new HashSet<>();for(var producto:catalogo){ids.add(producto.id());if(producto.categoria().equals("comida"))comidas.add(producto.id());}
  Set<String> vistos=new HashSet<>();
  for(Item i:p.items())if(i==null||i.producto()==null||!ids.contains(i.producto())||!Double.isFinite(i.cantidad())||i.cantidad()<=0||i.cantidad()>30||!vistos.add(i.producto()))
   throw new ResponseStatusException(HttpStatus.BAD_REQUEST,"Productos válidos, sin repetir, con cantidades mayores que cero y hasta 30.");
  for(Item i:p.items()){
   var producto=catalogo.stream().filter(c->c.id().equals(i.producto())).findFirst().orElseThrow();
   double unidades=i.cantidad()/producto.paso();
   if(unidades!=Math.rint(unidades))throw new ResponseStatusException(HttpStatus.BAD_REQUEST,"La cantidad debe respetar el incremento de compra del producto.");
  }
  if(p.invitados()!=null&&!p.invitados().isEmpty()){
   if(p.invitados().size()!=p.personas())throw new ResponseStatusException(HttpStatus.BAD_REQUEST,"Debe haber un perfil por invitado.");
   Set<String> gustos=Set.of("prefiere","acepta","rechaza");
   for(Invitado g:p.invitados()){
    if(g==null||(g.dieta()!=null&&!Set.of("sin_restriccion","vegetariano","vegano").contains(g.dieta()))||g.nombre()==null||g.nombre().isBlank()||g.nombre().length()>60||g.gustos()==null||!g.gustos().keySet().equals(comidas)||g.gustos().values().stream().anyMatch(v->v==null||!gustos.contains(v))||g.gustos().values().stream().allMatch("rechaza"::equals))throw new ResponseStatusException(HttpStatus.BAD_REQUEST,"Cargá un nombre y una preferencia válida para cada comida; aceptá al menos una.");
   }
  }
  var entrada=mapper.valueToTree(p);((com.fasterxml.jackson.databind.node.ObjectNode)entrada).set("catalogo",mapper.valueToTree(catalogo));
  return ejecutar("evaluar",entrada);
 }
 private JsonNode ejecutar(String modo,Object pedido){
  if(!busqueda.tryLock())throw new ResponseStatusException(HttpStatus.TOO_MANY_REQUESTS,"El motor está resolviendo otra consulta. Esperá a que termine y volvé a intentar.");
  Process process=null;Path input=null;Path output=null;Path error=null;
  String operacion="preparar los archivos de consulta";
  try{
   String executable=System.getenv().getOrDefault("PROLOG_EXECUTABLE","swipl");
   String script=System.getenv().getOrDefault("PROLOG_SCRIPT","../prolog/principal.pl");
   input=Files.createTempFile("whatif-",".input.json");
   // Redirigir un archivo evita que una entrada grande bloquee el hilo antes del timeout si el motor no lee stdin.
   if(pedido!=null)mapper.writeValue(input.toFile(),pedido);
   output=Files.createTempFile("whatif-",".json");error=Files.createTempFile("whatif-",".log");
   operacion="iniciar SWI-Prolog";
   process=new ProcessBuilder(executable,"-q","-s",Path.of(script).toAbsolutePath().toString(),"--",modo)
    .redirectInput(input.toFile()).redirectOutput(output.toFile()).redirectError(error.toFile()).start();
   operacion="leer la respuesta del motor";
   if(!process.waitFor(50,TimeUnit.SECONDS))throw new ResponseStatusException(HttpStatus.GATEWAY_TIMEOUT,"La búsqueda superó el tiempo disponible. Probá con menos productos.");
   if(process.exitValue()!=0){
    // stderr puede usar la codificación del sistema: un byte inválido no debe ocultar el fallo o timeout original.
    String detalle=new String(Files.readAllBytes(error),StandardCharsets.UTF_8);
    if(detalle.contains("Time limit"))throw new ResponseStatusException(HttpStatus.GATEWAY_TIMEOUT,"La búsqueda superó el tiempo disponible. Probá con menos productos.");
    System.getLogger(PedidoController.class.getName()).log(System.Logger.Level.ERROR,"El motor lógico terminó con código "+process.exitValue()+": "+detalle.substring(Math.max(0,detalle.length()-4000)));
    throw new ResponseStatusException(HttpStatus.BAD_GATEWAY,"El motor lógico no pudo evaluar el pedido.");
   }
   JsonNode resultado;
   try{resultado=mapper.readerFor(JsonNode.class).with(com.fasterxml.jackson.databind.DeserializationFeature.FAIL_ON_TRAILING_TOKENS).readValue(Files.readString(output,StandardCharsets.UTF_8));}
   catch(com.fasterxml.jackson.core.JsonProcessingException|java.nio.charset.CharacterCodingException e){throw new ResponseStatusException(HttpStatus.BAD_GATEWAY,"El motor lógico devolvió una respuesta inválida.",e);}
   if(!respuestaValida(resultado))
    throw new ResponseStatusException(HttpStatus.BAD_GATEWAY,"El motor lógico devolvió una respuesta incompleta.");
   return resultado;
  }catch(java.io.IOException e){
   System.getLogger(PedidoController.class.getName()).log(System.Logger.Level.ERROR,"No se pudo "+operacion+".",e);
   String mensaje=operacion.equals("iniciar SWI-Prolog")?"Revisá SWI-Prolog y PROLOG_EXECUTABLE.":"No se pudieron preparar o leer los archivos temporales de la consulta. Volvé a intentar.";
   throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE,mensaje,e);
  }
  catch(InterruptedException e){Thread.currentThread().interrupt();throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE,"Consulta interrumpida.",e);}
  finally{
   try{
    if(process!=null&&process.isAlive()){
     process.destroyForcibly();
     try{process.waitFor(2,TimeUnit.SECONDS);}catch(InterruptedException e){Thread.currentThread().interrupt();}
    }
    if(process!=null){
     try{process.getInputStream().close();}catch(java.io.IOException ignored){}
     try{process.getErrorStream().close();}catch(java.io.IOException ignored){}
     try{process.getOutputStream().close();}catch(java.io.IOException ignored){}
    }
    for(Path p:Arrays.asList(input,output,error))if(p!=null)eliminarTemporal(p);
   }finally{busqueda.unlock();}
  }
 }
 private boolean numeroNoNegativo(JsonNode valor){return valor.isNumber()&&Double.isFinite(valor.doubleValue())&&valor.doubleValue()>=0;}
 private boolean compraValida(JsonNode compra){
  if(!compra.isObject()||!numeroNoNegativo(compra.path("costo"))||!compra.path("productos").isArray())return false;
  for(JsonNode producto:compra.path("productos")){
   if(!producto.isObject()||!producto.path("producto").isTextual()||!producto.path("nombre").isTextual()||!producto.path("unidad").isTextual()
      ||!producto.path("categoria").isTextual()||!Set.of("comida","bebida","postre","extra").contains(producto.path("categoria").asText())
      ||!numeroNoNegativo(producto.path("cantidad"))||producto.path("cantidad").doubleValue()<=0||!numeroNoNegativo(producto.path("subtotal")))return false;
  }
  if(compra.has("asignaciones")){
   if(!compra.path("asignaciones").isArray())return false;
   for(JsonNode asignacion:compra.path("asignaciones"))if(!asignacion.isObject()||!asignacion.path("nombre").isTextual()||!asignacion.path("comida").isTextual())return false;
  }
  return true;
 }
 private boolean respuestaValida(JsonNode resultado){
  if(resultado==null||!compraValida(resultado)||!resultado.path("posible").isBoolean()||!resultado.path("alternativas").isArray())return false;
  for(String lista:List.of("alternativas","pareto"))if(resultado.has(lista)){
   if(!resultado.path(lista).isArray())return false;
   for(JsonNode compra:resultado.path(lista))if(!compraValida(compra))return false;
  }
  for(String opcion:List.of("ampliacion","siguienteOpcion","coberturaParcial"))if(resultado.hasNonNull(opcion)&&!compraValida(resultado.path(opcion)))return false;
  return true;
 }
 private void eliminarTemporal(Path archivo){
  // En Windows, los handles del proceso pueden tardar brevemente en liberarse.
  for(int intento=0;intento<10;intento++){
   try{Files.deleteIfExists(archivo);return;}
   catch(java.io.IOException e){
    if(intento==9){archivo.toFile().deleteOnExit();System.getLogger(PedidoController.class.getName()).log(System.Logger.Level.WARNING,"No se pudo eliminar un archivo temporal del motor.",e);return;}
    try{Thread.sleep(50);}catch(InterruptedException interrupted){Thread.currentThread().interrupt();archivo.toFile().deleteOnExit();return;}
   }
  }
 }
}
