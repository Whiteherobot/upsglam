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

    /** avatarUrl null = dejar el avatar como está. */
    public Mono<Void> actualizar(UUID id, String usuario, String nombre, String bio, String avatarUrl) {
        boolean cambiaAvatar = avatarUrl != null && !avatarUrl.isEmpty();
        var consulta = bd.sql("update perfiles set usuario = :usuario, nombre = :nombre, bio = :bio"
                        + (cambiaAvatar ? ", avatar_url = :avatar" : "") + " where id = :id")
                .bind("usuario", usuario).bind("nombre", nombre).bind("bio", bio).bind("id", id);
        if (cambiaAvatar) {
            consulta = consulta.bind("avatar", avatarUrl);
        }
        return consulta.fetch().rowsUpdated().then();
    }

    public Mono<Perfil> porId(UUID id) {
        return bd.sql("select " + COLUMNAS + " from perfiles u where u.id = :id")
                .bind("id", id)
                .map((fila, meta) -> Perfil.desde(fila))
                .first();
    }
}
