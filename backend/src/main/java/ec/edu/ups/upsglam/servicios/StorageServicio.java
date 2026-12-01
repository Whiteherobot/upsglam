package ec.edu.ups.upsglam.servicios;

import java.time.Duration;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;
import org.springframework.web.reactive.function.client.WebClient;

import ec.edu.ups.upsglam.errores.ErrorApi;
import reactor.core.publisher.Mono;

/** Sube las fotos a Supabase Storage (buckets originales y resultados). */
@Service
public class StorageServicio {

    private final WebClient storage;

    public StorageServicio(@Qualifier("storage") WebClient storage) {
        this.storage = storage;
    }

    public Mono<Void> subir(String bucket, String ruta, byte[] datos, MediaType tipo) {
        return storage.post().uri("/object/" + bucket + "/" + ruta)
                .contentType(tipo)
                .bodyValue(datos)
                .retrieve().toBodilessEntity()
                .timeout(Duration.ofSeconds(15))
                .onErrorMap(e -> new ErrorApi(HttpStatus.BAD_GATEWAY, "almacenamiento_no_disponible",
                        "No se pudo guardar la imagen; reintenta."))
                .then();
    }
}
