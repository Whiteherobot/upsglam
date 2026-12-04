package ec.edu.ups.upsglam.controladores;

import java.time.Instant;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import ec.edu.ups.upsglam.errores.ErrorApi;
import ec.edu.ups.upsglam.modelos.Comentario;
import ec.edu.ups.upsglam.modelos.Publicacion;
import ec.edu.ups.upsglam.servicios.PublicacionServicio;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;

@RestController
@RequestMapping("/api")
public class PublicacionesControlador {

    record NuevaPublicacion(@NotNull UUID procesamientoId, @Size(max = 500) String descripcion) {}

    record CambioDescripcion(@NotNull @Size(max = 500) String descripcion) {}

    record NuevoComentario(@NotBlank @Size(max = 300) String texto) {}

    private final PublicacionServicio servicio;

    public PublicacionesControlador(PublicacionServicio servicio) {
        this.servicio = servicio;
    }

    @PostMapping("/publicaciones")
    @ResponseStatus(HttpStatus.CREATED)
    Mono<Publicacion> publicar(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody NuevaPublicacion datos) {
        String descripcion = datos.descripcion() == null ? "" : datos.descripcion();
        return servicio.publicar(Sesion.usuarioId(jwt), datos.procesamientoId(), descripcion);
    }

    @GetMapping("/feed")
    Flux<Publicacion> feed(@AuthenticationPrincipal Jwt jwt, @RequestParam(required = false) Instant antes,
                           @RequestParam(defaultValue = "todos") String alcance) {
        if (!java.util.Set.of("todos", "sede", "carrera").contains(alcance)) {
            return Flux.error(new ErrorApi(HttpStatus.UNPROCESSABLE_CONTENT, "alcance_no_valido",
                    "El alcance debe ser todos, sede o carrera."));
        }
        return servicio.feed(Sesion.usuarioId(jwt), antes, alcance);
    }

    @GetMapping("/publicaciones/{id}")
    Mono<Publicacion> ver(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        return servicio.ver(Sesion.usuarioId(jwt), id);
    }

    @PatchMapping("/publicaciones/{id}")
    Mono<Publicacion> editar(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
                             @Valid @RequestBody CambioDescripcion datos) {
        return servicio.editar(Sesion.usuarioId(jwt), id, datos.descripcion());
    }

    @DeleteMapping("/publicaciones/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    Mono<Void> eliminar(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        return servicio.eliminar(Sesion.usuarioId(jwt), id);
    }

    @PostMapping("/publicaciones/{id}/like")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    Mono<Void> darLike(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        return servicio.darLike(Sesion.usuarioId(jwt), id);
    }

    @DeleteMapping("/publicaciones/{id}/like")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    Mono<Void> quitarLike(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        return servicio.quitarLike(Sesion.usuarioId(jwt), id);
    }

    @GetMapping("/publicaciones/{id}/comentarios")
    Flux<Comentario> comentarios(@PathVariable UUID id) {
        return servicio.comentarios(id);
    }

    @PostMapping("/publicaciones/{id}/comentarios")
    @ResponseStatus(HttpStatus.CREATED)
    Mono<Comentario> comentar(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
                              @Valid @RequestBody NuevoComentario datos) {
        return servicio.comentar(Sesion.usuarioId(jwt), id, datos.texto());
    }
}
