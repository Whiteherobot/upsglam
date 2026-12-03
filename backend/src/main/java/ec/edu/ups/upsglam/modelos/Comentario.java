package ec.edu.ups.upsglam.modelos;

import java.time.Instant;
import java.util.UUID;

import io.r2dbc.spi.Row;

public record Comentario(UUID id, UUID publicacionId, Perfil autor, String texto, Instant creado) {

    public static Comentario desde(Row fila) {
        return new Comentario(fila.get("id", UUID.class), fila.get("publicacion_id", UUID.class),
                Perfil.desde(fila), fila.get("texto", String.class), fila.get("creado", Instant.class));
    }
}
