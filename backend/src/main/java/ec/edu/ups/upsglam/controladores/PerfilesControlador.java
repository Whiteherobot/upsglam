package ec.edu.ups.upsglam.controladores;

import java.time.Instant;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import ec.edu.ups.upsglam.errores.ErrorApi;
import ec.edu.ups.upsglam.modelos.Perfil;
import ec.edu.ups.upsglam.modelos.Publicacion;
import ec.edu.ups.upsglam.repositorios.PerfilRepositorio;
import ec.edu.ups.upsglam.servicios.ModeracionServicio;
import ec.edu.ups.upsglam.servicios.PublicacionServicio;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;

@RestController
@RequestMapping("/api/perfiles")
public class PerfilesControlador {

    private final PerfilRepositorio perfiles;
    private final PublicacionServicio publicaciones;
    private final ModeracionServicio moderacion;

    public PerfilesControlador(PerfilRepositorio perfiles, PublicacionServicio publicaciones,
                               ModeracionServicio moderacion) {
        this.perfiles = perfiles;
        this.publicaciones = publicaciones;
        this.moderacion = moderacion;
    }

    @GetMapping("/buscar")
    Flux<Perfil> buscar(@AuthenticationPrincipal Jwt jwt, @RequestParam(required = false) String q) {
        String consulta = q == null ? "" : q.trim();
        if (consulta.isEmpty()) {
            return Flux.empty();
        }
        return perfiles.buscar(consulta, Sesion.usuarioId(jwt));
    }

    @GetMapping("/{id}")
    Mono<Perfil> ver(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        UUID yo = Sesion.usuarioId(jwt);
        return perfiles.porId(id, yo)
                .switchIfEmpty(Mono.error(noExiste()))
                .flatMap(perfil -> moderacion.yoLoBloquee(yo, id).map(perfil::conBloqueado));
    }

    @PostMapping("/{id}/seguir")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    Mono<Void> seguir(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        UUID yo = Sesion.usuarioId(jwt);
        if (yo.equals(id)) {
            return Mono.error(new ErrorApi(HttpStatus.BAD_REQUEST, "datos_invalidos",
                    "No puedes seguirte a ti mismo."));
        }
        return existente(id).then(perfiles.seguir(yo, id));
    }

    @DeleteMapping("/{id}/seguir")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    Mono<Void> dejarDeSeguir(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        return perfiles.dejarDeSeguir(Sesion.usuarioId(jwt), id);
    }

    @GetMapping("/{id}/seguidores")
    Flux<Perfil> seguidores(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        UUID yo = Sesion.usuarioId(jwt);
        return existente(id).thenMany(perfiles.seguidores(id, yo));
    }

    @GetMapping("/{id}/seguidos")
    Flux<Perfil> seguidos(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        UUID yo = Sesion.usuarioId(jwt);
        return existente(id).thenMany(perfiles.seguidos(id, yo));
    }

    /** La grilla del perfil, de 20 en 20 con ?antes=<fecha ISO>. */
    @GetMapping("/{id}/publicaciones")
    Flux<Publicacion> publicaciones(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
                                    @RequestParam(required = false) Instant antes) {
        return existente(id).thenMany(publicaciones.deUsuario(Sesion.usuarioId(jwt), id, antes));
    }

    private Mono<Perfil> existente(UUID id) {
        return perfiles.porId(id)
                .switchIfEmpty(Mono.error(noExiste()));
    }

    private ErrorApi noExiste() {
        return new ErrorApi(HttpStatus.NOT_FOUND, "no_encontrada", "No existe ese perfil.");
    }
}
