package ec.edu.ups.upsglam.servicios;

import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;

import ec.edu.ups.upsglam.errores.ErrorApi;
import ec.edu.ups.upsglam.modelos.Procesamiento;
import ec.edu.ups.upsglam.repositorios.ProcesamientoRepositorio;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;
import tools.jackson.databind.JsonNode;

@Service
public class ProcesamientoServicio {

    private static final Logger log = LoggerFactory.getLogger(ProcesamientoServicio.class);

    private final GpuServicio gpu;
    private final StorageServicio storage;
    private final ProcesamientoRepositorio repositorio;

    public ProcesamientoServicio(GpuServicio gpu, StorageServicio storage, ProcesamientoRepositorio repositorio) {
        this.gpu = gpu;
        this.storage = storage;
        this.repositorio = repositorio;
    }

    /**
     * Recorrido de una foto: GPU -> Storage (original y resultado a la vez) -> historial en Postgres.
     * Los rechazos del GPU (413, 415, 422, 503) se reenvían sin guardar nada.
     */
    public Mono<Procesamiento> procesar(UUID usuario, byte[] imagen, MediaType tipo, String filtro, String nivel) {
        UUID id = UUID.randomUUID();
        String ruta = usuario + "/" + id;

        return gpu.procesar(imagen, filtro, nivel).flatMap(resultado -> {
            if (resultado.jpeg() == null) {
                log.warn("El GPU falló al procesar: {}", resultado.vista().path("error").asText());
                String motivo = "El servicio GPU falló al procesar la imagen.";
                return repositorio.guardarFallida(id, usuario, filtro, nivel, resultado.vista(), motivo)
                        .then(Mono.error(new ErrorApi(HttpStatus.BAD_GATEWAY, "gpu_fallo", motivo)));
            }
            return Mono.when(
                            storage.subir("originales", ruta, UbicacionFoto.quitar(imagen), tipo),
                            storage.subir("resultados", ruta, resultado.jpeg(), MediaType.IMAGE_JPEG))
                    .then(repositorio.guardarCompletada(id, usuario, filtro, nivel, resultado.vista(), ruta))
                    .then(detalle(id, usuario));
        });
    }

    /** Las vistas previas del carrusel: no se guardan, solo se piden al GPU y se devuelven. */
    public Mono<JsonNode> vistasPrevias(byte[] imagen) {
        return gpu.vistasPrevias(imagen);
    }

    public Mono<Procesamiento> detalle(UUID id, UUID usuario) {
        return repositorio.porId(id, usuario)
                .switchIfEmpty(Mono.error(new ErrorApi(HttpStatus.NOT_FOUND, "no_encontrada",
                        "No existe ese procesamiento.")))
                .flatMap(p -> conUrlsOriginales(List.of(p)).map(lista -> lista.get(0)));
    }

    public Flux<Procesamiento> historial(UUID usuario) {
        return repositorio.historial(usuario).collectList()
                .flatMap(this::conUrlsOriginales)
                .flatMapMany(Flux::fromIterable);
    }

    /** Una sola llamada a Storage firma todas las fotos originales de la lista. */
    private Mono<List<Procesamiento>> conUrlsOriginales(List<Procesamiento> procesamientos) {
        List<String> rutas = procesamientos.stream().map(Procesamiento::rutaOriginal)
                .filter(ruta -> ruta != null).toList();
        return storage.firmar("originales", rutas).map((Map<String, String> urls) -> procesamientos.stream()
                .map(p -> p.rutaOriginal() == null ? p : p.conUrlOriginal(urls.get(p.rutaOriginal())))
                .toList());
    }
}
