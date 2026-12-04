package ec.edu.ups.upsglam.servicios;

import java.util.UUID;

import org.springframework.stereotype.Service;

import ec.edu.ups.upsglam.modelos.EstadisticasUsuario;
import ec.edu.ups.upsglam.repositorios.EstadisticasRepositorio;
import reactor.core.publisher.Mono;

@Service
public class EstadisticasServicio {

    private final EstadisticasRepositorio estadisticas;

    public EstadisticasServicio(EstadisticasRepositorio estadisticas) {
        this.estadisticas = estadisticas;
    }

    public Mono<EstadisticasUsuario> deUsuario(UUID usuario) {
        return estadisticas.deUsuario(usuario);
    }
}
