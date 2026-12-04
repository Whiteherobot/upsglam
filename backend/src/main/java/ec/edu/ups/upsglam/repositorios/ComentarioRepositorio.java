package ec.edu.ups.upsglam.repositorios;

import java.util.UUID;

import org.springframework.r2dbc.core.DatabaseClient;
import org.springframework.stereotype.Repository;

import ec.edu.ups.upsglam.modelos.Comentario;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;

@Repository
public class ComentarioRepositorio {

    private static final String SELECT = """
            select c.id, c.publicacion_id, c.texto, c.creado, """ + PerfilRepositorio.COLUMNAS + """

            from comentarios c join perfiles u on u.id = c.usuario_id
            """;

    private final DatabaseClient bd;

    public ComentarioRepositorio(DatabaseClient bd) {
        this.bd = bd;
    }

    public Flux<Comentario> deLaPublicacion(UUID publicacionId) {
        return bd.sql(SELECT + "where c.publicacion_id = :id order by c.creado")
                .bind("id", publicacionId)
                .map((fila, meta) -> Comentario.desde(fila))
                .all();
    }

    public Mono<Comentario> crear(UUID yo, UUID publicacionId, String texto) {
        return bd.sql("""
                        insert into comentarios (publicacion_id, usuario_id, texto)
                        values (:publicacion, :yo, :texto) returning id""")
                .bind("publicacion", publicacionId).bind("yo", yo).bind("texto", texto)
                .map((fila, meta) -> fila.get("id", UUID.class))
                .one()
                .flatMap(id -> bd.sql(SELECT + "where c.id = :id").bind("id", id)
                        .map((fila, meta) -> Comentario.desde(fila))
                        .one());
    }
}
