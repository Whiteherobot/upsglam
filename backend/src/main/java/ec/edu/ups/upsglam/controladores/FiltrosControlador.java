package ec.edu.ups.upsglam.controladores;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import ec.edu.ups.upsglam.modelos.Filtro;
import ec.edu.ups.upsglam.repositorios.FiltroRepositorio;
import reactor.core.publisher.Flux;

@RestController
@RequestMapping("/api/filtros")
public class FiltrosControlador {

    private final FiltroRepositorio filtros;

    public FiltrosControlador(FiltroRepositorio filtros) {
        this.filtros = filtros;
    }

    @GetMapping
    Flux<Filtro> listar() {
        return filtros.todos();
    }
}
