package ec.edu.ups.upsglam.repositorios;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

import org.springframework.r2dbc.core.DatabaseClient;
import org.springframework.stereotype.Repository;

import ec.edu.ups.upsglam.config.Propiedades;
import ec.edu.ups.upsglam.modelos.Historia;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;
import reactor.util.function.Tuple2;
import reactor.util.function.Tuple3;
import reactor.util.function.Tuples;

@Repository
public class DestacadaRepositorio {

    // Misma consulta de historias, con la destacada a la que pertenece cada una.
    private static final String SELECT_ITEMS = HistoriaRepositorio.SELECT
            .replaceFirst("select h\\.id,", "select dh.destacada_id, dh.orden, h.id,") + """
            join destacadas_historias dh on dh.historia_id = h.id
            join destacadas d on d.id = dh.destacada_id
            """;

    private final DatabaseClient bd;
    private final Propiedades propiedades;

    public DestacadaRepositorio(DatabaseClient bd, Propiedades propiedades) {
        this.bd = bd;
        this.propiedades = propiedades;
    }

    /** (id, título, creada) de las destacadas del usuario, si no hay bloqueo entre ambos. */
    public Flux<Tuple3<UUID, String, Instant>> de(UUID usuario, UUID yo) {
        return bd.sql("""
                        select d.id, d.titulo, d.creada from destacadas d
                        where d.usuario_id = :usuario
                          and not exists (
                              select 1 from bloqueos b
                              where (b.bloqueador_id = :yo and b.bloqueado_id = :usuario)
                                 or (b.bloqueador_id = :usuario and b.bloqueado_id = :yo))
                        order by d.creada
                        """)
                .bind("usuario", usuario).bind("yo", yo)
                .map((fila, meta) -> Tuples.of(fila.get("id", UUID.class), fila.get("titulo", String.class),
                        fila.get("creada", Instant.class)))
                .all();
    }

    /** (destacada, historia) de todas las destacadas del usuario, en orden. */
    public Flux<Tuple2<UUID, Historia>> historiasDe(UUID usuario, UUID yo) {
        return bd.sql(SELECT_ITEMS + "where d.usuario_id = :usuario order by dh.orden, h.creada")
                .bind("usuario", usuario).bind("yo", yo)
                .map((fila, meta) -> Tuples.of(fila.get("destacada_id", UUID.class),
                        Historia.desde(fila, propiedades)))
                .all();
    }

    /** Todas mis historias, también las vencidas: de aquí se eligen las destacadas. */
    public Flux<Historia> archivo(UUID yo) {
        return bd.sql(HistoriaRepositorio.SELECT + "where h.usuario_id = :yo order by h.creada desc")
                .bind("yo", yo)
                .map((fila, meta) -> Historia.desde(fila, propiedades))
                .all();
    }

    public Mono<UUID> crear(UUID yo, String titulo) {
        return bd.sql("insert into destacadas (usuario_id, titulo) values (:yo, :titulo) returning id")
                .bind("yo", yo).bind("titulo", titulo)
                .map((fila, meta) -> fila.get("id", UUID.class))
                .one();
    }

    /** Solo agrega historias propias; devuelve cuántas quedaron. */
    public Mono<Long> agregar(UUID yo, UUID destacada, List<UUID> historias) {
        return bd.sql("""
                        insert into destacadas_historias (destacada_id, historia_id, orden)
                        select :destacada, h.id, row_number() over (order by h.creada)
                        from historias h
                        where h.id = any(:historias) and h.usuario_id = :yo
                        on conflict do nothing
                        """)
                .bind("destacada", destacada).bind("historias", historias.toArray(UUID[]::new))
                .bind("yo", yo)
                .fetch().rowsUpdated();
    }

    public Mono<Long> eliminar(UUID yo, UUID id) {
        return bd.sql("delete from destacadas where id = :id and usuario_id = :yo")
                .bind("id", id).bind("yo", yo)
                .fetch().rowsUpdated();
    }
}
