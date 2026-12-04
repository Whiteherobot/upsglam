package ec.edu.ups.upsglam.modelos;

import io.r2dbc.spi.Row;

public record EstadisticasUsuario(long procesadas, long publicadas, double kernelMsTotal, double gpuTotalMsTotal,
                                  String filtroFavorito, long likesRecibidos) {

    public static EstadisticasUsuario desde(Row fila) {
        return new EstadisticasUsuario(fila.get("procesadas", Long.class), fila.get("publicadas", Long.class),
                fila.get("kernel_ms_total", Double.class), fila.get("gpu_total_ms_total", Double.class),
                fila.get("filtro_favorito", String.class), fila.get("likes_recibidos", Long.class));
    }
}
