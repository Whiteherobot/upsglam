package ec.edu.ups.upsglam.modelos;

import java.time.Instant;
import java.util.UUID;

import ec.edu.ups.upsglam.config.Propiedades;
import io.r2dbc.spi.Row;

/** Una foto procesada en la GPU (una fila del historial). */
public record Procesamiento(UUID id, String filtro, String nivel, String estado, Integer ancho, Integer alto,
                            Instant creado, String urlResultado, MetricasGpu metricasGpu, String error) {

    public static Procesamiento desde(Row fila, Propiedades propiedades) {
        String ruta = fila.get("ruta_resultado", String.class);
        return new Procesamiento(
                fila.get("id", UUID.class), fila.get("filtro", String.class), fila.get("nivel", String.class),
                fila.get("estado", String.class), fila.get("ancho", Integer.class), fila.get("alto", Integer.class),
                fila.get("creado", Instant.class),
                ruta == null ? null : propiedades.urlPublica("resultados", ruta),
                MetricasGpu.desde(fila), fila.get("error", String.class));
    }
}
