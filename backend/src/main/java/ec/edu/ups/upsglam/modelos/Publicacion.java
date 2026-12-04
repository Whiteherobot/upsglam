package ec.edu.ups.upsglam.modelos;

import java.time.Instant;
import java.util.UUID;

import ec.edu.ups.upsglam.config.Propiedades;
import io.r2dbc.spi.Row;

public record Publicacion(UUID id, Perfil autor, UUID procesamientoId, String urlImagen, String filtro,
                          String descripcion, Instant creada, long likes, long comentarios, boolean meGusta) {

    public static Publicacion desde(Row fila, Propiedades propiedades) {
        return new Publicacion(fila.get("id", UUID.class), Perfil.desde(fila),
                fila.get("procesamiento_id", UUID.class),
                propiedades.urlPublica("resultados", fila.get("ruta_resultado", String.class)),
                fila.get("filtro", String.class), fila.get("descripcion", String.class),
                fila.get("creada", Instant.class), fila.get("likes", Long.class),
                fila.get("comentarios", Long.class), fila.get("me_gusta", Boolean.class));
    }
}
