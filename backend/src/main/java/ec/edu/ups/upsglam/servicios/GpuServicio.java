package ec.edu.ups.upsglam.servicios;

import java.time.Duration;
import java.util.Map;
import java.util.concurrent.TimeoutException;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.core.codec.DecodingException;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.client.MultipartBodyBuilder;
import org.springframework.stereotype.Service;
import org.springframework.web.reactive.function.BodyInserters;
import org.springframework.web.reactive.function.client.WebClient;
import org.springframework.web.reactive.function.client.WebClientRequestException;
import org.springframework.web.reactive.function.client.WebClientResponseException;

import ec.edu.ups.upsglam.config.Propiedades;
import ec.edu.ups.upsglam.errores.ErrorApi;
import reactor.core.publisher.Mono;
import tools.jackson.databind.JsonNode;

/** Llamadas al servicio GPU (FastAPI + PyCUDA). Todo es reactivo: ningún hilo se queda esperando. */
@Service
public class GpuServicio {

    /** Lo que devuelve el servicio GPU: el estado con métricas y, si terminó bien, la foto procesada. */
    public record Resultado(JsonNode vista, byte[] jpeg) {}

    private static final Logger log = LoggerFactory.getLogger(GpuServicio.class);

    private final WebClient gpu;
    private final Duration espera;

    public GpuServicio(@Qualifier("gpu") WebClient gpu, Propiedades propiedades) {
        this.gpu = gpu;
        this.espera = Duration.ofSeconds(propiedades.gpu().esperaSegundos());
    }

    public Mono<JsonNode> salud() {
        return gpu.get().uri("/api/v1/salud")
                .retrieve().bodyToMono(JsonNode.class)
                .timeout(Duration.ofSeconds(5))
                .onErrorMap(this::traducir);
    }

    /** Envía la foto y espera el resultado. Si el GPU se pasa de la espera máxima, se devuelve 504. */
    public Mono<Resultado> procesar(byte[] imagen, String filtro, String nivel) {
        MultipartBodyBuilder formulario = new MultipartBodyBuilder();
        formulario.part("imagen", nombrarArchivo(imagen));
        formulario.part("filtro", filtro);
        formulario.part("nivel", nivel);

        return gpu.post().uri("/api/v1/solicitudes?esperar=true")
                .body(BodyInserters.fromMultipartData(formulario.build()))
                .exchangeToMono(respuesta -> {
                    int estado = respuesta.statusCode().value();
                    // 200 terminó bien; 500 el GPU falló y trae el motivo en el mismo formato.
                    if (estado == 200 || estado == 500) {
                        return respuesta.bodyToMono(JsonNode.class)
                                .switchIfEmpty(Mono.error(new ErrorApi(HttpStatus.BAD_GATEWAY, "gpu_fallo",
                                        "El servicio GPU respondió sin contenido.")));
                    }
                    if (estado == 202) {
                        return Mono.error(new TimeoutException("el GPU sigue procesando"));
                    }
                    return respuesta.createException().flatMap(Mono::error);
                })
                .timeout(espera)
                .flatMap(this::traerResultado)
                .onErrorMap(this::traducir);
    }

    /**
     * Las 6 vistas previas del carrusel de filtros. El servicio GPU las genera (POST /api/v1/vistas-previas,
     * multipart "imagen") y devuelve [{"filtro": "ups", "imagen_base64": "..."}]; aquí solo se reenvían.
     */
    public Mono<JsonNode> vistasPrevias(byte[] imagen) {
        MultipartBodyBuilder formulario = new MultipartBodyBuilder();
        formulario.part("imagen", nombrarArchivo(imagen));
        return gpu.post().uri("/api/v1/vistas-previas")
                .body(BodyInserters.fromMultipartData(formulario.build()))
                .retrieve().bodyToMono(JsonNode.class)
                .timeout(espera)
                .onErrorMap(this::traducir);
    }

    private ByteArrayResource nombrarArchivo(byte[] imagen) {
        return new ByteArrayResource(imagen) {
            @Override
            public String getFilename() {
                return "foto";
            }
        };
    }

    private Mono<Resultado> traerResultado(JsonNode vista) {
        if (!"completada".equals(vista.path("estado").asText())) {
            return Mono.just(new Resultado(vista, null));
        }
        String ruta = vista.path("url_resultado").asText();
        if (ruta.isBlank()) {
            return Mono.error(new ErrorApi(HttpStatus.BAD_GATEWAY, "gpu_fallo",
                    "El servicio GPU no indicó dónde está el resultado."));
        }
        return gpu.get().uri(ruta)
                .retrieve().bodyToMono(byte[].class)
                .timeout(Duration.ofSeconds(15))
                .map(jpeg -> new Resultado(vista, jpeg));
    }

    /** Convierte cualquier fallo de la llamada al GPU en un ErrorApi con el código HTTP correcto. */
    @SuppressWarnings("unchecked")
    private Throwable traducir(Throwable e) {
        if (e instanceof ErrorApi) {
            return e;
        }
        log.warn("Fallo en la llamada al servicio GPU", e);
        if (e instanceof WebClientResponseException r) {
            Map<String, Object> cuerpo = r.getResponseBodyAs(Map.class);
            if (cuerpo == null || !cuerpo.containsKey("error")) {
                return new ErrorApi(HttpStatus.BAD_GATEWAY, "gpu_fallo", "El servicio GPU respondió con un error.");
            }
            return new ErrorApi(r.getStatusCode(), cuerpo, r.getHeaders().getFirst("Retry-After"));
        }
        if (e instanceof DecodingException) {
            return new ErrorApi(HttpStatus.BAD_GATEWAY, "gpu_fallo", "El servicio GPU respondió algo inesperado.");
        }
        if (e instanceof TimeoutException) {
            return new ErrorApi(HttpStatus.GATEWAY_TIMEOUT, "tiempo_agotado",
                    "El servicio GPU tardó demasiado; reintenta.");
        }
        if (e instanceof WebClientRequestException) {
            return new ErrorApi(HttpStatus.SERVICE_UNAVAILABLE, "gpu_no_disponible",
                    "No se puede conectar con el servicio GPU.");
        }
        return e;
    }
}
