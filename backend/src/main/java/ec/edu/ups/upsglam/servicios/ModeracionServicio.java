package ec.edu.ups.upsglam.servicios;

import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;

import ec.edu.ups.upsglam.errores.ErrorApi;
import ec.edu.ups.upsglam.modelos.Perfil;
import ec.edu.ups.upsglam.repositorios.ModeracionRepositorio;
import ec.edu.ups.upsglam.repositorios.PerfilRepositorio;
import ec.edu.ups.upsglam.repositorios.PublicacionRepositorio;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;

@Service
public class ModeracionServicio {

    private final ModeracionRepositorio moderacion;
    private final PerfilRepositorio perfiles;
    private final PublicacionRepositorio publicaciones;

    public ModeracionServicio(ModeracionRepositorio moderacion, PerfilRepositorio perfiles,
                              PublicacionRepositorio publicaciones) {
        this.moderacion = moderacion;
        this.perfiles = perfiles;
        this.publicaciones = publicaciones;
    }

    public Mono<Void> bloquear(UUID yo, UUID otro) {
        if (yo.equals(otro)) {
            return Mono.error(invalido("No puedes bloquearte a ti mismo."));
        }
        return existeUsuario(otro).then(moderacion.bloquear(yo, otro));
    }

    public Mono<Void> desbloquear(UUID yo, UUID otro) {
        return moderacion.desbloquear(yo, otro);
    }

    public Flux<Perfil> bloqueados(UUID yo) {
        return moderacion.bloqueados(yo).map(perfil -> perfil.conBloqueado(true));
    }

    /** ¿Yo bloqueé a este usuario? La app lo usa para mostrar "Bloqueaste a esta cuenta". */
    public Mono<Boolean> yoLoBloquee(UUID yo, UUID otro) {
        return moderacion.existeBloqueo(yo, otro);
    }

    /** Se reporta una publicación o un usuario (uno solo), nunca lo propio. */
    public Mono<Void> reportar(UUID yo, UUID publicacionId, UUID usuarioId, String motivo) {
        if ((publicacionId == null) == (usuarioId == null)) {
            return Mono.error(invalido("Indica publicacion_id o usuario_id, solo uno de los dos."));
        }
        if (usuarioId != null) {
            if (usuarioId.equals(yo)) {
                return Mono.error(invalido("No puedes reportarte a ti mismo."));
            }
            return existeUsuario(usuarioId).then(moderacion.reportarUsuario(yo, usuarioId, motivo));
        }
        return publicaciones.duenoDe(publicacionId)
                .switchIfEmpty(Mono.error(noEncontrado()))
                .flatMap(dueno -> dueno.equals(yo)
                        ? Mono.<Void>error(invalido("No puedes reportar tu propia publicación."))
                        : moderacion.reportarPublicacion(yo, publicacionId, motivo));
    }

    private Mono<Perfil> existeUsuario(UUID id) {
        return perfiles.porId(id).switchIfEmpty(Mono.error(noEncontrado()));
    }

    private ErrorApi invalido(String detalle) {
        return new ErrorApi(HttpStatus.UNPROCESSABLE_CONTENT, "datos_invalidos", detalle);
    }

    private ErrorApi noEncontrado() {
        return new ErrorApi(HttpStatus.NOT_FOUND, "no_encontrada", "No existe lo que buscas.");
    }
}
