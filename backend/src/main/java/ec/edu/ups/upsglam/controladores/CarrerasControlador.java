package ec.edu.ups.upsglam.controladores;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import ec.edu.ups.upsglam.modelos.Carrera;
import ec.edu.ups.upsglam.repositorios.CarreraRepositorio;
import reactor.core.publisher.Flux;

@RestController
@RequestMapping("/api/carreras")
public class CarrerasControlador {

    private final CarreraRepositorio carreras;

    public CarrerasControlador(CarreraRepositorio carreras) {
        this.carreras = carreras;
    }

    @GetMapping
    Flux<Carrera> listar() {
        return carreras.todas();
    }
}
