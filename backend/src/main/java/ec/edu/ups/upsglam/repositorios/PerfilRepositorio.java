package ec.edu.ups.upsglam.repositorios;

import java.util.UUID;

import org.springframework.r2dbc.core.DatabaseClient;
import org.springframework.stereotype.Repository;

import ec.edu.ups.upsglam.modelos.Perfil;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;

@Repository
public class PerfilRepositorio {

    /** Columnas del perfil que usan también el feed y los comentarios (alias "u"). */
    public static final String COLUMNAS = """
            u.id as autor_id, u.usuario, u.nombre, u.bio, u.avatar_url,
            u.carrera, (select c.nombre from carreras c where c.clave = u.carrera) as carrera_nombre, u.sede,
            (select count(*) from publicaciones x where x.usuario_id = u.id) as autor_publicaciones""";

    private static final String COLUMNAS_PERFIL = COLUMNAS + """
            ,
            (select count(*) from seguidores x where x.seguido_id = u.id) as autor_seguidores,
            (select count(*) from seguidores x where x.seguidor_id = u.id) as autor_seguidos,
            false as autor_lo_sigo""";

    private final DatabaseClient bd;

    public PerfilRepositorio(DatabaseClient bd) {
        this.bd = bd;
    }

    /** avatarUrl null = dejar el avatar como está. */
    public Mono<Void> actualizar(UUID id, String usuario, String nombre, String bio, String avatarUrl,
                                 String carrera, String sede) {
        boolean cambiaAvatar = avatarUrl != null && !avatarUrl.isEmpty();
        var consulta = bd.sql("update perfiles set usuario = :usuario, nombre = :nombre, bio = :bio"
                        + (cambiaAvatar ? ", avatar_url = :avatar" : "")
                        + ", carrera = :carrera, sede = :sede where id = :id")
                .bind("usuario", usuario).bind("nombre", nombre).bind("bio", bio)
                .bind("id", id);
        consulta = carrera == null ? consulta.bindNull("carrera", String.class) : consulta.bind("carrera", carrera);
        consulta = sede == null ? consulta.bindNull("sede", String.class) : consulta.bind("sede", sede);
        if (cambiaAvatar) {
            consulta = consulta.bind("avatar", avatarUrl);
        }
        return consulta.fetch().rowsUpdated().then();
    }

    public Mono<Perfil> porId(UUID id) {
        return bd.sql("select " + COLUMNAS_PERFIL + " from perfiles u where u.id = :id")
                .bind("id", id)
                .map((fila, meta) -> Perfil.desdeConSeguimiento(fila))
                .first();
    }

    public Mono<Perfil> porId(UUID id, UUID quienMira) {
        return bd.sql("select " + columnasPara() + " from perfiles u where u.id = :id")
                .bind("id", id).bind("quien_mira", quienMira)
                .map((fila, meta) -> Perfil.desdeConSeguimiento(fila))
                .first();
    }

    public Flux<Perfil> buscar(String consulta, UUID quienMira) {
        String escapada = consulta.replace("!", "!!").replace("%", "!%").replace("_", "!_");
        return bd.sql("select " + columnasPara() + " from perfiles u "
                        + "where u.id <> :quien_mira "
                        + "and (u.usuario ilike :consulta escape '!' or u.nombre ilike :consulta escape '!') "
                        + "and not exists (select 1 from bloqueos b where "
                        + "(b.bloqueador_id = :quien_mira and b.bloqueado_id = u.id) "
                        + "or (b.bloqueador_id = u.id and b.bloqueado_id = :quien_mira)) "
                        + "order by case when u.usuario ilike :prefijo escape '!' then 0 else 1 end, "
                        + "lower(u.usuario), u.id limit 30")
                .bind("quien_mira", quienMira)
                .bind("consulta", "%" + escapada + "%")
                .bind("prefijo", escapada + "%")
                .map((fila, meta) -> Perfil.desdeConSeguimiento(fila))
                .all();
    }

    public Mono<Void> seguir(UUID seguidor, UUID seguido) {
        return bd.sql("insert into seguidores (seguidor_id, seguido_id) values (:seguidor, :seguido) "
                        + "on conflict do nothing")
                .bind("seguidor", seguidor).bind("seguido", seguido)
                .fetch().rowsUpdated().then();
    }

    public Mono<Void> dejarDeSeguir(UUID seguidor, UUID seguido) {
        return bd.sql("delete from seguidores where seguidor_id = :seguidor and seguido_id = :seguido")
                .bind("seguidor", seguidor).bind("seguido", seguido)
                .fetch().rowsUpdated().then();
    }

    public Flux<Perfil> seguidores(UUID id, UUID quienMira) {
        return relacion(id, quienMira, true);
    }

    public Flux<Perfil> seguidos(UUID id, UUID quienMira) {
        return relacion(id, quienMira, false);
    }

    private Flux<Perfil> relacion(UUID id, UUID quienMira, boolean esSeguidor) {
        String columna = esSeguidor ? "s.seguidor_id" : "s.seguido_id";
        String condicion = esSeguidor ? "s.seguido_id" : "s.seguidor_id";
        return bd.sql("select " + columnasPara() + " from seguidores s "
                        + "join perfiles u on u.id = " + columna + " where " + condicion
                        + " = :id order by s.creado desc")
                .bind("id", id).bind("quien_mira", quienMira)
                .map((fila, meta) -> Perfil.desdeConSeguimiento(fila))
                .all();
    }

    private String columnasPara() {
        return COLUMNAS_PERFIL.replace("false as autor_lo_sigo",
                "exists (select 1 from seguidores x where x.seguidor_id = :quien_mira "
                        + "and x.seguido_id = u.id) as autor_lo_sigo");
    }
}
