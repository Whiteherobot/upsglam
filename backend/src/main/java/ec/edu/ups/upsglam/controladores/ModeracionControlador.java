package ec.edu.ups.upsglam.controladores;

import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import ec.edu.ups.upsglam.modelos.Perfil;
import ec.edu.ups.upsglam.servicios.ModeracionServicio;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;

@RestController
@RequestMapping("/api")
public class ModeracionControlador {

    record NuevoReporte(UUID publicacionId, UUID usuarioId, @NotBlank @Size(max = 300) String motivo) {}

    private final ModeracionServicio servicio;

    public ModeracionControlador(ModeracionServicio servicio) {
        this.servicio = servicio;
    }

    @PostMapping("/reportes")
    @ResponseStatus(HttpStatus.CREATED)
    Mono<Void> reportar(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody NuevoReporte datos) {
        return servicio.reportar(Sesion.usuarioId(jwt), datos.publicacionId(), datos.usuarioId(), datos.motivo());
    }

    @PostMapping("/bloqueos/{usuario}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    Mono<Void> bloquear(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID usuario) {
        return servicio.bloquear(Sesion.usuarioId(jwt), usuario);
    }

    @DeleteMapping("/bloqueos/{usuario}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    Mono<Void> desbloquear(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID usuario) {
        return servicio.desbloquear(Sesion.usuarioId(jwt), usuario);
    }

    @GetMapping("/me/bloqueos")
    Flux<Perfil> bloqueados(@AuthenticationPrincipal Jwt jwt) {
        return servicio.bloqueados(Sesion.usuarioId(jwt));
    }
}
