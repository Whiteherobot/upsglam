package ec.edu.ups.upsglam.repositorios;

import java.util.UUID;

import org.springframework.r2dbc.core.DatabaseClient;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

import ec.edu.ups.upsglam.config.Propiedades;
import ec.edu.ups.upsglam.modelos.Procesamiento;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;
import tools.jackson.databind.JsonNode;

@Repository
public class ProcesamientoRepositorio {

    private static final String SELECT = """
            select p.id, p.filtro, p.nivel, p.estado, p.ancho, p.alto, p.creado, p.ruta_resultado, p.ruta_original,
                   p.error, pu.id as publicacion_id,
                   m.bloque_x, m.bloque_y, m.grid_x, m.grid_y, m.hilos_por_bloque, m.hilos_totales,
                   m.pixeles, m.h2d_ms, m.kernel_ms, m.d2h_ms, m.gpu_total_ms, m.servicio_ms
            from procesamientos p
            left join metricas m on m.procesamiento_id = p.id
            left join publicaciones pu on pu.procesamiento_id = p.id
            """;

    private final DatabaseClient bd;
    private final Propiedades propiedades;

    public ProcesamientoRepositorio(DatabaseClient bd, Propiedades propiedades) {
        this.bd = bd;
        this.propiedades = propiedades;
    }

    /** Solo devuelve el procesamiento si es del usuario. */
    public Mono<Procesamiento> porId(UUID id, UUID usuario) {
        return bd.sql(SELECT + "where p.id = :id and p.usuario_id = :usuario")
                .bind("id", id).bind("usuario", usuario)
                .map((fila, meta) -> Procesamiento.desde(fila, propiedades))
                .first();
    }

    public Flux<Procesamiento> historial(UUID usuario) {
        return bd.sql(SELECT + "where p.usuario_id = :usuario order by p.creado desc limit 100")
                .bind("usuario", usuario)
                .map((fila, meta) -> Procesamiento.desde(fila, propiedades))
                .all();
    }

    /** Guarda el procesamiento y sus métricas juntos: o entran las dos filas o ninguna. */
    @Transactional
    public Mono<Void> guardarCompletada(UUID id, UUID usuario, String filtro, String nivel, JsonNode vista,
                                        String ruta) {
        JsonNode m = vista.path("metricas_gpu");
        return bd.sql("""
                        insert into procesamientos (id, usuario_id, filtro, nivel, estado, ancho, alto,
                                                    ruta_original, ruta_resultado)
                        values (:id, :usuario, :filtro, :nivel, 'completada', :ancho, :alto, :ruta, :ruta)""")
                .bind("id", id).bind("usuario", usuario).bind("filtro", filtro).bind("nivel", nivel)
                .bind("ancho", vista.path("ancho").asInt()).bind("alto", vista.path("alto").asInt())
                .bind("ruta", ruta)
                .fetch().rowsUpdated()
                .then(bd.sql("""
                                insert into metricas (procesamiento_id, bloque_x, bloque_y, grid_x, grid_y,
                                    hilos_por_bloque, hilos_totales, pixeles, h2d_ms, kernel_ms, d2h_ms,
                                    gpu_total_ms, servicio_ms)
                                values (:id, :bx, :by, :gx, :gy, :hpb, :ht, :px, :h2d, :kernel, :d2h, :total,
                                        :servicio)""")
                        .bind("id", id)
                        .bind("bx", m.path("bloque").path(0).asInt()).bind("by", m.path("bloque").path(1).asInt())
                        .bind("gx", m.path("grid").path(0).asInt()).bind("gy", m.path("grid").path(1).asInt())
                        .bind("hpb", m.path("hilos_por_bloque").asInt()).bind("ht", m.path("hilos_totales").asInt())
                        .bind("px", m.path("pixeles").asInt())
                        .bind("h2d", m.path("h2d_ms").asDouble()).bind("kernel", m.path("kernel_ms").asDouble())
                        .bind("d2h", m.path("d2h_ms").asDouble()).bind("total", m.path("gpu_total_ms").asDouble())
                        .bind("servicio", vista.path("tiempos_ms").path("servicio").asDouble())
                        .fetch().rowsUpdated())
                .then();
    }

    /** Un procesamiento que falló en la GPU queda en el historial, sin métricas (null en la API). */
    public Mono<Void> guardarFallida(UUID id, UUID usuario, String filtro, String nivel, JsonNode vista,
                                     String motivo) {
        return bd.sql("""
                        insert into procesamientos (id, usuario_id, filtro, nivel, estado, ancho, alto, error)
                        values (:id, :usuario, :filtro, :nivel, 'fallida', :ancho, :alto, :error)""")
                .bind("id", id).bind("usuario", usuario).bind("filtro", filtro).bind("nivel", nivel)
                .bind("ancho", vista.path("ancho").asInt()).bind("alto", vista.path("alto").asInt())
                .bind("error", motivo)
                .fetch().rowsUpdated()
                .then();
    }
}
