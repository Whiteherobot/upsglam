package ec.edu.ups.upsglam.modelos;

import java.time.Instant;
import java.util.UUID;

import com.fasterxml.jackson.annotation.JsonIgnore;

import ec.edu.ups.upsglam.config.Propiedades;
import io.r2dbc.spi.Row;

public record Publicacion(UUID id, Perfil autor, UUID procesamientoId, String urlImagen, String filtro,
                          String descripcion, Instant creada, long likes, long comentarios, boolean meGusta,
                          Double kernelMs, Double gpuTotalMs, String urlOriginal,
                          @JsonIgnore String rutaOriginal) {

    public static Publicacion desde(Row fila, Propiedades propiedades) {
        return new Publicacion(fila.get("id", UUID.class), Perfil.desde(fila),
                fila.get("procesamiento_id", UUID.class),
                propiedades.urlPublica("resultados", fila.get("ruta_resultado", String.class)),
                fila.get("filtro", String.class), fila.get("descripcion", String.class),
                fila.get("creada", Instant.class), fila.get("likes", Long.class),
                fila.get("comentarios", Long.class), fila.get("me_gusta", Boolean.class),
                fila.get("kernel_ms", Double.class), fila.get("gpu_total_ms", Double.class), null,
                fila.get("ruta_original", String.class));
    }

    public Publicacion conUrlOriginal(String url) {
        return new Publicacion(id, autor, procesamientoId, urlImagen, filtro, descripcion, creada, likes,
                comentarios, meGusta, kernelMs, gpuTotalMs, url, rutaOriginal);
    }
}
