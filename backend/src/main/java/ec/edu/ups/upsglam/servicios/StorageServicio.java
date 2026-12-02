package ec.edu.ups.upsglam.servicios;

import java.time.Duration;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;
import org.springframework.web.reactive.function.client.WebClient;

import ec.edu.ups.upsglam.config.Propiedades;
import ec.edu.ups.upsglam.errores.ErrorApi;
import reactor.core.publisher.Mono;
import tools.jackson.databind.JsonNode;

/** Subir, firmar y borrar fotos en Supabase Storage (buckets originales, resultados y avatares). */
@Service
public class StorageServicio {

    private static final Logger log = LoggerFactory.getLogger(StorageServicio.class);
    private static final int SEGUNDOS_URL_FIRMADA = 3600;

    private final WebClient storage;
    private final String urlBase;

    public StorageServicio(@Qualifier("storage") WebClient storage, Propiedades propiedades) {
        this.storage = storage;
        this.urlBase = propiedades.supabase().url() + "/storage/v1";
    }

    public Mono<Void> subir(String bucket, String ruta, byte[] datos, MediaType tipo) {
        return subir(bucket, ruta, datos, tipo, false);
    }

    /** Con reemplazar = true, una foto nueva pisa la que ya está en esa ruta (el avatar). */
    public Mono<Void> subir(String bucket, String ruta, byte[] datos, MediaType tipo, boolean reemplazar) {
        return storage.post().uri("/object/" + bucket + "/" + ruta)
                .header("x-upsert", String.valueOf(reemplazar))
                .contentType(tipo)
                .bodyValue(datos)
                .retrieve().toBodilessEntity()
                .timeout(Duration.ofSeconds(15))
                .onErrorMap(e -> new ErrorApi(HttpStatus.BAD_GATEWAY, "almacenamiento_no_disponible",
                        "No se pudo guardar la imagen; reintenta."))
                .then();
    }

    /**
     * URLs temporales para ver fotos de un bucket privado, de ruta a URL. Si no se puede firmar, el
     * historial igual se muestra, solo que sin la foto original.
     */
    public Mono<Map<String, String>> firmar(String bucket, List<String> rutas) {
        if (rutas.isEmpty()) {
            return Mono.just(Map.of());
        }
        return storage.post().uri("/object/sign/" + bucket)
                .bodyValue(Map.of("expiresIn", SEGUNDOS_URL_FIRMADA, "paths", rutas))
                .retrieve().bodyToMono(JsonNode.class)
                .timeout(Duration.ofSeconds(15))
                .map(respuesta -> {
                    Map<String, String> urls = new HashMap<>();
                    for (JsonNode firma : respuesta) {
                        String relativa = firma.path("signedURL").asText("");
                        if (!relativa.isEmpty()) {
                            urls.put(firma.path("path").asText(), urlBase + relativa);
                        }
                    }
                    return urls;
                })
                .onErrorResume(e -> {
                    log.warn("No se pudieron firmar las URLs de {}", bucket, e);
                    return Mono.just(Map.of());
                });
    }
}
