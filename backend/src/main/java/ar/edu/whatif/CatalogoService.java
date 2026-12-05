package ar.edu.whatif;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Service;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import java.nio.file.*;
import java.util.*;
@Service
public class CatalogoService {
 public record Producto(String id,String nombre,String categoria,int precio,int porciones,String unidad,boolean sinGluten,boolean alcohol,String dieta,double paso) {}
 private final ObjectMapper mapper;
 private final Path archivo=Path.of(System.getenv().getOrDefault("CATALOGO_PATH","../datos/catalogo.json")).toAbsolutePath();
 public CatalogoService(ObjectMapper mapper){this.mapper=mapper;}
 public synchronized List<Producto> leer(){
  try{
   Producto[] leidos=mapper.readValue(Files.readAllBytes(archivo),Producto[].class);
   List<Producto> productos=leidos==null?null:Arrays.asList(leidos);
   validar(productos);
   return List.copyOf(productos);
  }catch(java.io.IOException e){throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE,"No se pudo leer datos/catalogo.json.",e);}
  catch(ResponseStatusException e){throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE,"El catálogo guardado tiene datos inválidos. Revisá datos/catalogo.json.",e);}
 }
 public String version(List<Producto> productos){try{return HexFormat.of().formatHex(java.security.MessageDigest.getInstance("SHA-256").digest(mapper.writeValueAsBytes(productos)));}catch(Exception e){throw new IllegalStateException(e);}}
 public synchronized List<Producto> guardar(List<Producto> lista,String version){
  List<Producto> actual=leer();
  if(version==null||!version.equals(version(actual)))throw new ResponseStatusException(HttpStatus.CONFLICT,"El catálogo cambió. Recargá antes de guardar.");
  validar(lista);
  Path temporal=null;
  try{Files.createDirectories(archivo.getParent());temporal=Files.createTempFile(archivo.getParent(),"catalogo-",".tmp");mapper.writerWithDefaultPrettyPrinter().writeValue(temporal.toFile(),lista);try{Files.move(temporal,archivo,StandardCopyOption.REPLACE_EXISTING,StandardCopyOption.ATOMIC_MOVE);}catch(AtomicMoveNotSupportedException e){Files.move(temporal,archivo,StandardCopyOption.REPLACE_EXISTING);}return List.copyOf(lista);}
  catch(java.io.IOException e){throw new ResponseStatusException(HttpStatus.INTERNAL_SERVER_ERROR,"No se pudo guardar el catálogo.",e);}finally{if(temporal!=null)try{Files.deleteIfExists(temporal);}catch(java.io.IOException ignored){}}
 }
 private void validar(List<Producto> lista){
  if(lista==null||lista.isEmpty())error("El catálogo debe tener productos.");
  Set<String> ids=new HashSet<>();int comidas=0;
  for(Producto p:lista){
   if(p==null||p.id()==null||!p.id().matches("[a-z][a-z0-9_]{0,39}")||!ids.add(p.id())||p.nombre()==null||p.nombre().isBlank()||p.nombre().length()>60||p.unidad()==null||p.unidad().isBlank()||p.unidad().length()>80||p.categoria()==null||!Set.of("comida","bebida","postre","extra").contains(p.categoria())||p.precio()<1||p.precio()>1000000||p.porciones()<0||p.porciones()>30)error("Revisá nombres, categorías, precios y porciones. No repitas identificadores.");
   if(!p.categoria().equals("extra")&&p.porciones()<1)error("Comidas, bebidas y postres deben rendir al menos una porción.");
   if(p.categoria().equals("extra")&&p.porciones()!=0)error("Los extras llevan cero porciones.");
   if(p.alcohol()&&!p.categoria().equals("bebida"))error("Solo una bebida puede contener alcohol.");
   if(!Double.isFinite(p.paso())||!Set.of(0.25,0.5,1.0).contains(p.paso()))error("El incremento de compra debe ser 0.25, 0.5 o 1.");
   if(p.dieta()==null||!Set.of("con_carne","vegetariano","vegano","sin_clasificar").contains(p.dieta()))error("Indicá si el producto es vegetariano, vegano, con carne o sin clasificar.");
   if(p.categoria().equals("comida"))comidas++;
  }
  if(comidas<1||lista.stream().noneMatch(p->p.categoria().equals("bebida")))error("Mantené al menos una comida y una bebida.");
 }
 private void error(String mensaje){throw new ResponseStatusException(HttpStatus.BAD_REQUEST,mensaje);}
}