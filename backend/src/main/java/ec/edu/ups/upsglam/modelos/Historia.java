package ec.edu.ups.upsglam.modelos;

import java.time.Instant;
import java.util.UUID;

import ec.edu.ups.upsglam.config.Propiedades;
import io.r2dbc.spi.Row;

public record Historia(UUID id, UUID procesamientoId, String urlImagen, String filtro, Double kernelMs,
                       Instant creada, Instant expira, boolean vista, long vistas) {

    public static Historia desde(Row fila, Propiedades propiedades) {
        return new Historia(fila.get("id", UUID.class), fila.get("procesamiento_id", UUID.class),
                propiedades.urlPublica("resultados", fila.get("ruta_resultado", String.class)),
                fila.get("filtro", String.class), fila.get("kernel_ms", Double.class),
                fila.get("creada", Instant.class), fila.get("expira", Instant.class),
                fila.get("vista", Boolean.class), fila.get("vistas", Long.class));
    }
}
