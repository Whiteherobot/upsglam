package ec.edu.ups.upsglam.repositorios;

import java.util.UUID;

import org.springframework.r2dbc.core.DatabaseClient;
import org.springframework.stereotype.Repository;

import ec.edu.ups.upsglam.modelos.Perfil;
import reactor.core.publisher.Mono;

@Repository
public class PerfilRepositorio {

    /** Columnas del perfil que usan también el feed y los comentarios (alias "u"). */
    public static final String COLUMNAS = """
            u.id as autor_id, u.usuario, u.nombre, u.bio, u.avatar_url,
            (select count(*) from publicaciones x where x.usuario_id = u.id) as autor_publicaciones""";

    private final DatabaseClient bd;

    public PerfilRepositorio(DatabaseClient bd) {
        this.bd = bd;
    }

    public Mono<Perfil> porId(UUID id) {
        return bd.sql("select " + COLUMNAS + " from perfiles u where u.id = :id")
                .bind("id", id)
                .map((fila, meta) -> Perfil.desde(fila))
                .first();
    }
}
