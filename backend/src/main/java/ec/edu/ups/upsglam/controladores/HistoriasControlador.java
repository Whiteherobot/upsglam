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

import ec.edu.ups.upsglam.modelos.GrupoHistorias;
import ec.edu.ups.upsglam.modelos.Historia;
import ec.edu.ups.upsglam.modelos.Perfil;
import ec.edu.ups.upsglam.servicios.HistoriaServicio;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;

@RestController
@RequestMapping("/api/historias")
public class HistoriasControlador {

    record NuevaHistoria(@NotNull UUID procesamientoId) {}

    private final HistoriaServicio servicio;

    public HistoriasControlador(HistoriaServicio servicio) {
        this.servicio = servicio;
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    Mono<Historia> crear(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody NuevaHistoria datos) {
        return servicio.crear(Sesion.usuarioId(jwt), datos.procesamientoId());
    }

    @GetMapping
    Flux<GrupoHistorias> vigentes(@AuthenticationPrincipal Jwt jwt) {
        return servicio.vigentes(Sesion.usuarioId(jwt));
    }

    @PostMapping("/{id}/vista")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    Mono<Void> marcarVista(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        return servicio.marcarVista(Sesion.usuarioId(jwt), id);
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    Mono<Void> eliminar(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        return servicio.eliminar(Sesion.usuarioId(jwt), id);
    }

    @GetMapping("/{id}/vistas")
    Flux<Perfil> vistas(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        return servicio.vistas(Sesion.usuarioId(jwt), id);
    }
}
