package ec.edu.ups.upsglam.repositorios;

import java.time.Instant;
import java.util.UUID;

import org.springframework.r2dbc.core.DatabaseClient;
import org.springframework.stereotype.Repository;

import ec.edu.ups.upsglam.config.Propiedades;
import ec.edu.ups.upsglam.modelos.Publicacion;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;

@Repository
public class PublicacionRepositorio {

    private static final int TAMANO_PAGINA = 20;

    // Trae todo lo que la app muestra en una tarjeta: autor, foto, conteos y si yo di like.
    private static final String SELECT = """
            select p.id, p.procesamiento_id, p.descripcion, p.creada, pr.filtro, pr.ruta_resultado,
                   pr.ruta_original, m.kernel_ms, m.gpu_total_ms,
                   """ + PerfilRepositorio.COLUMNAS + """
                   ,
                   (select count(*) from likes l where l.publicacion_id = p.id) as likes,
                   (select count(*) from comentarios c where c.publicacion_id = p.id) as comentarios,
                   exists (select 1 from likes l where l.publicacion_id = p.id and l.usuario_id = :yo) as me_gusta
            from publicaciones p
            join procesamientos pr on pr.id = p.procesamiento_id
            left join metricas m on m.procesamiento_id = p.procesamiento_id
            join perfiles u on u.id = p.usuario_id
            """;

    private final DatabaseClient bd;
    private final Propiedades propiedades;

    public PublicacionRepositorio(DatabaseClient bd, Propiedades propiedades) {
        this.bd = bd;
        this.propiedades = propiedades;
    }

    /** Feed cronológico, de lo más nuevo a lo más viejo, sin publicaciones de usuarios que bloqueé. */
    public Flux<Publicacion> feed(UUID yo, Instant antes, String alcance) {
        return bd.sql(SELECT + """
                        where p.creada < :antes
                          and not exists (select 1 from bloqueos b
                                          where b.bloqueador_id = :yo and b.bloqueado_id = p.usuario_id)
                          and (
                            :alcance = 'todos'
                            or (:alcance = 'sede' and (
                              not exists (select 1 from perfiles mi where mi.id = :yo and mi.sede is not null)
                              or exists (select 1 from perfiles mi where mi.id = :yo and mi.sede = u.sede)
                            ))
                            or (:alcance = 'carrera' and (
                              not exists (select 1 from perfiles mi where mi.id = :yo and mi.carrera is not null)
                              or exists (select 1 from perfiles mi where mi.id = :yo and mi.carrera = u.carrera)
                            ))
                          )
                        order by p.creada desc limit\s""" + TAMANO_PAGINA)
                .bind("yo", yo).bind("antes", antes).bind("alcance", alcance)
                .map((fila, meta) -> Publicacion.desde(fila, propiedades))
                .all();
    }

    /** La grilla de un perfil: sus publicaciones, de la más nueva a la más vieja. */
    public Flux<Publicacion> deUsuario(UUID yo, UUID usuarioId, Instant antes) {
        return bd.sql(SELECT + """
                        where p.usuario_id = :usuario and p.creada < :antes
                        order by p.creada desc limit\s""" + TAMANO_PAGINA)
                .bind("yo", yo).bind("usuario", usuarioId).bind("antes", antes)
                .map((fila, meta) -> Publicacion.desde(fila, propiedades))
                .all();
    }

    public Mono<Publicacion> porId(UUID id, UUID yo) {
        return bd.sql(SELECT + "where p.id = :id")
                .bind("id", id).bind("yo", yo)
                .map((fila, meta) -> Publicacion.desde(fila, propiedades))
                .first();
    }

    public Mono<UUID> duenoDe(UUID id) {
        return bd.sql("select usuario_id from publicaciones where id = :id")
                .bind("id", id)
                .map((fila, meta) -> fila.get("usuario_id", UUID.class))
                .first();
    }

    public Mono<UUID> crear(UUID yo, UUID procesamientoId, String descripcion) {
        return bd.sql("""
                        insert into publicaciones (usuario_id, procesamiento_id, descripcion)
                        values (:yo, :procesamiento, :descripcion) returning id""")
                .bind("yo", yo).bind("procesamiento", procesamientoId).bind("descripcion", descripcion)
                .map((fila, meta) -> fila.get("id", UUID.class))
                .one();
    }

    public Mono<Void> cambiarDescripcion(UUID id, UUID yo, String descripcion) {
        return bd.sql("update publicaciones set descripcion = :descripcion where id = :id and usuario_id = :yo")
                .bind("descripcion", descripcion).bind("id", id).bind("yo", yo)
                .fetch().rowsUpdated().then();
    }

    /** Los comentarios y likes se borran en cascada; el procesamiento (historial) queda. */
    public Mono<Void> eliminar(UUID id, UUID yo) {
        return bd.sql("delete from publicaciones where id = :id and usuario_id = :yo")
                .bind("id", id).bind("yo", yo)
                .fetch().rowsUpdated().then();
    }

    public Mono<Void> darLike(UUID yo, UUID id) {
        return bd.sql("insert into likes (usuario_id, publicacion_id) values (:yo, :id) on conflict do nothing")
                .bind("yo", yo).bind("id", id)
                .fetch().rowsUpdated().then();
    }

    public Mono<Void> quitarLike(UUID yo, UUID id) {
        return bd.sql("delete from likes where usuario_id = :yo and publicacion_id = :id")
                .bind("yo", yo).bind("id", id)
                .fetch().rowsUpdated().then();
    }
}
