package ec.edu.ups.upsglam.modelos;

import java.time.Instant;
import java.util.UUID;

import ec.edu.ups.upsglam.config.Propiedades;
import io.r2dbc.spi.Row;

/**
 * Un aviso de la pestaña Actividad. tipo: like, comentario, seguidor, procesamiento_listo o procesamiento_fallido.
 * autor es null en los avisos del sistema (procesamientos); texto es el comentario o el motivo del fallo.
 */
public record Actividad(String id, String tipo, Instant fecha, Perfil autor, String texto, UUID publicacionId,
                        UUID procesamientoId, String urlMiniatura) {

    public static Actividad desde(Row fila, Propiedades propiedades) {
        String ruta = fila.get("ruta_resultado", String.class);
        return new Actividad(fila.get("id", String.class), fila.get("tipo", String.class),
                fila.get("fecha", Instant.class), Perfil.desde(fila), fila.get("texto", String.class),
                fila.get("publicacion_id", UUID.class), fila.get("procesamiento_id", UUID.class),
                ruta == null ? null : propiedades.urlPublica("resultados", ruta));
    }
}
