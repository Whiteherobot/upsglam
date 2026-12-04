package ec.edu.ups.upsglam.repositorios;

import java.util.UUID;

import org.springframework.r2dbc.core.DatabaseClient;
import org.springframework.stereotype.Repository;

import ec.edu.ups.upsglam.config.Propiedades;
import ec.edu.ups.upsglam.modelos.EntradaHistoria;
import ec.edu.ups.upsglam.modelos.Historia;
import ec.edu.ups.upsglam.modelos.Perfil;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;

@Repository
public class HistoriaRepositorio {

    // Trae la historia con su foto, si ya la vi, cuántas vistas tiene y el autor.
    // La línea en blanco tras las columnas del perfil separa la última del "from".
    private static final String SELECT = """
            select h.id, h.usuario_id as historia_usuario_id, h.procesamiento_id,
                   p.ruta_resultado, p.filtro, m.kernel_ms, h.creada, h.expira,
                   (h.usuario_id = :yo or exists (
                       select 1 from historias_vistas hv
                       where hv.historia_id = h.id and hv.usuario_id = :yo)) as vista,
                   (select count(*) from historias_vistas hv where hv.historia_id = h.id) as vistas,
                   """ + PerfilRepositorio.COLUMNAS + """

            from historias h
            join procesamientos p on p.id = h.procesamiento_id
            left join metricas m on m.procesamiento_id = p.id
            join perfiles u on u.id = h.usuario_id
            """;

    private final DatabaseClient bd;
    private final Propiedades propiedades;

    public HistoriaRepositorio(DatabaseClient bd, Propiedades propiedades) {
        this.bd = bd;
        this.propiedades = propiedades;
    }

    public Flux<EntradaHistoria> vigentes(UUID yo) {
        return bd.sql(SELECT + """
                        where h.expira > now()
                          and not exists (
                              select 1 from bloqueos b
                              where (b.bloqueador_id = :yo and b.bloqueado_id = h.usuario_id)
                                 or (b.bloqueador_id = h.usuario_id and b.bloqueado_id = :yo))
                        order by (h.usuario_id = :yo) desc, h.creada desc
                        """)
                .bind("yo", yo)
                .map((fila, meta) -> new EntradaHistoria(fila.get("historia_usuario_id", UUID.class),
                        Perfil.desde(fila), Historia.desde(fila, propiedades)))
                .all();
    }

    public Mono<Historia> porId(UUID id, UUID yo) {
        return bd.sql(SELECT + "where h.id = :id")
                .bind("id", id).bind("yo", yo)
                .map((fila, meta) -> Historia.desde(fila, propiedades))
                .first();
    }

    public Mono<UUID> duenoDe(UUID id) {
        return bd.sql("select usuario_id from historias where id = :id")
                .bind("id", id)
                .map((fila, meta) -> fila.get("usuario_id", UUID.class))
                .first();
    }

    public Mono<UUID> crear(UUID yo, UUID procesamientoId) {
        return bd.sql("""
                        insert into historias (usuario_id, procesamiento_id)
                        values (:yo, :procesamiento) returning id
                        """)
                .bind("yo", yo).bind("procesamiento", procesamientoId)
                .map((fila, meta) -> fila.get("id", UUID.class))
                .one();
    }

    public Mono<Void> marcarVista(UUID yo, UUID id) {
        return bd.sql("""
                        insert into historias_vistas (historia_id, usuario_id)
                        values (:id, :yo) on conflict do nothing
                        """)
                .bind("id", id).bind("yo", yo)
                .fetch().rowsUpdated().then();
    }

    public Mono<Void> eliminar(UUID yo, UUID id) {
        return bd.sql("delete from historias where id = :id and usuario_id = :yo")
                .bind("id", id).bind("yo", yo)
                .fetch().rowsUpdated().then();
    }

    public Flux<Perfil> vistasDe(UUID id) {
        return bd.sql("select " + PerfilRepositorio.COLUMNAS + """

                        from historias_vistas hv
                        join perfiles u on u.id = hv.usuario_id
                        where hv.historia_id = :id
                        order by hv.vista
                        """)
                .bind("id", id)
                .map((fila, meta) -> Perfil.desde(fila))
                .all();
    }
}
