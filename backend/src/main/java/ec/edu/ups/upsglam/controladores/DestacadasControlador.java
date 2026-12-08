package ec.edu.ups.upsglam.controladores;

import java.util.List;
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
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import ec.edu.ups.upsglam.modelos.Destacada;
import ec.edu.ups.upsglam.modelos.Historia;
import ec.edu.ups.upsglam.servicios.DestacadaServicio;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;

@RestController
@RequestMapping("/api/destacadas")
public class DestacadasControlador {

    record NuevaDestacada(@NotNull String titulo, @NotEmpty List<UUID> historiaIds) {}

    private final DestacadaServicio servicio;

    public DestacadasControlador(DestacadaServicio servicio) {
        this.servicio = servicio;
    }

    @GetMapping
    Flux<Destacada> de(@AuthenticationPrincipal Jwt jwt, @RequestParam UUID usuario) {
        return servicio.de(usuario, Sesion.usuarioId(jwt));
    }

    @GetMapping("/archivo")
    Flux<Historia> archivo(@AuthenticationPrincipal Jwt jwt) {
        return servicio.archivo(Sesion.usuarioId(jwt));
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    Mono<Destacada> crear(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody NuevaDestacada datos) {
        return servicio.crear(Sesion.usuarioId(jwt), datos.titulo(), datos.historiaIds());
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    Mono<Void> eliminar(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        return servicio.eliminar(Sesion.usuarioId(jwt), id);
    }
}
