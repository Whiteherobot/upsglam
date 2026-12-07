package ec.edu.ups.upsglam.repositorios;

import java.util.UUID;

import org.springframework.r2dbc.core.DatabaseClient;
import org.springframework.stereotype.Repository;

import ec.edu.ups.upsglam.modelos.Perfil;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;

/** Reportes y bloqueos. */
@Repository
public class ModeracionRepositorio {

    private final DatabaseClient bd;

    public ModeracionRepositorio(DatabaseClient bd) {
        this.bd = bd;
    }

    public Mono<Void> bloquear(UUID yo, UUID otro) {
        return bd.sql("insert into bloqueos (bloqueador_id, bloqueado_id) values (:yo, :otro) on conflict do nothing")
                .bind("yo", yo).bind("otro", otro)
                .fetch().rowsUpdated().then()
                .then(bd.sql("delete from seguidores where "
                                + "(seguidor_id = :yo and seguido_id = :otro) "
                                + "or (seguidor_id = :otro and seguido_id = :yo)")
                        .bind("yo", yo).bind("otro", otro).fetch().rowsUpdated().then());
    }

    /** ¿bloqueador tiene bloqueado a bloqueado? */
    public Mono<Boolean> existeBloqueo(UUID bloqueador, UUID bloqueado) {
        return bd.sql("select exists (select 1 from bloqueos where bloqueador_id = :a and bloqueado_id = :b) as hay")
                .bind("a", bloqueador).bind("b", bloqueado)
                .map((fila, meta) -> fila.get("hay", Boolean.class))
                .one();
    }

    public Mono<Void> desbloquear(UUID yo, UUID otro) {
        return bd.sql("delete from bloqueos where bloqueador_id = :yo and bloqueado_id = :otro")
                .bind("yo", yo).bind("otro", otro)
                .fetch().rowsUpdated().then();
    }

    public Flux<Perfil> bloqueados(UUID yo) {
        return bd.sql("select " + PerfilRepositorio.COLUMNAS + """

                        from bloqueos b join perfiles u on u.id = b.bloqueado_id
                        where b.bloqueador_id = :yo order by b.creado desc""")
                .bind("yo", yo)
                .map((fila, meta) -> Perfil.desde(fila))
                .all();
    }

    public Mono<Void> reportarPublicacion(UUID yo, UUID publicacionId, String motivo) {
        return bd.sql("insert into reportes (usuario_id, publicacion_id, motivo) values (:yo, :destino, :motivo)")
                .bind("yo", yo).bind("destino", publicacionId).bind("motivo", motivo)
                .fetch().rowsUpdated().then();
    }

    public Mono<Void> reportarUsuario(UUID yo, UUID usuarioId, String motivo) {
        return bd.sql("insert into reportes (usuario_id, usuario_reportado_id, motivo) values (:yo, :destino, :motivo)")
                .bind("yo", yo).bind("destino", usuarioId).bind("motivo", motivo)
                .fetch().rowsUpdated().then();
    }
}
