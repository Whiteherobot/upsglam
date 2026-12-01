package ec.edu.ups.upsglam.controladores;

import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import ec.edu.ups.upsglam.errores.ErrorApi;
import ec.edu.ups.upsglam.modelos.Perfil;
import ec.edu.ups.upsglam.repositorios.PerfilRepositorio;
import reactor.core.publisher.Mono;

@RestController
@RequestMapping("/api/perfiles")
public class PerfilesControlador {

    private final PerfilRepositorio perfiles;

    public PerfilesControlador(PerfilRepositorio perfiles) {
        this.perfiles = perfiles;
    }

    @GetMapping("/{id}")
    Mono<Perfil> ver(@PathVariable UUID id) {
        return perfiles.porId(id)
                .switchIfEmpty(Mono.error(new ErrorApi(HttpStatus.NOT_FOUND, "no_encontrada",
                        "No existe ese perfil.")));
    }
}
