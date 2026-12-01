package ec.edu.ups.upsglam.modelos;

import java.util.List;

import io.r2dbc.spi.Row;

/** Métricas del servicio GPU por procesamiento. Mismos nombres que el JSON del servicio GPU. */
public record MetricasGpu(List<Integer> bloque, List<Integer> grid, int hilosPorBloque, int hilosTotales,
                          int pixeles, Double h2dMs, Double kernelMs, Double d2hMs, Double gpuTotalMs,
                          Double servicioMs) {

    /** Devuelve null si el procesamiento no tiene métricas (falló antes del kernel). */
    public static MetricasGpu desde(Row fila) {
        Integer bloqueX = fila.get("bloque_x", Integer.class);
        if (bloqueX == null) {
            return null;
        }
        return new MetricasGpu(
                List.of(bloqueX, fila.get("bloque_y", Integer.class), 1),
                List.of(fila.get("grid_x", Integer.class), fila.get("grid_y", Integer.class), 1),
                fila.get("hilos_por_bloque", Integer.class), fila.get("hilos_totales", Integer.class),
                fila.get("pixeles", Integer.class), fila.get("h2d_ms", Double.class),
                fila.get("kernel_ms", Double.class), fila.get("d2h_ms", Double.class),
                fila.get("gpu_total_ms", Double.class), fila.get("servicio_ms", Double.class));
    }
}
