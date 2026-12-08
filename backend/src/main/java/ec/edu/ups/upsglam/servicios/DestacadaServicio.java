package ec.edu.ups.upsglam.servicios;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;

import ec.edu.ups.upsglam.errores.ErrorApi;
import ec.edu.ups.upsglam.modelos.Destacada;
import ec.edu.ups.upsglam.modelos.Historia;
import ec.edu.ups.upsglam.repositorios.DestacadaRepositorio;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;

@Service
public class DestacadaServicio {

    private final DestacadaRepositorio destacadas;
    public DestacadaServicio(DestacadaRepositorio destacadas) {
        this.destacadas = destacadas;
    }

    public Flux<Destacada> de(UUID usuario, UUID yo) {
        return destacadas.historiasDe(usuario, yo).collectList().flatMapMany(items -> {
            Map<UUID, List<Historia>> porDestacada = new LinkedHashMap<>();
            items.forEach(t -> porDestacada.computeIfAbsent(t.getT1(), id -> new ArrayList<>()).add(t.getT2()));
            return destacadas.de(usuario, yo)
                    .map(d -> new Destacada(d.getT1(), d.getT2(), d.getT3(),
                            porDestacada.getOrDefault(d.getT1(), List.of())))
                    .filter(d -> !d.historias().isEmpty());
        });
    }

    public Flux<Historia> archivo(UUID yo) {
        return destacadas.archivo(yo);
    }

    public Mono<Destacada> crear(UUID yo, String titulo, List<UUID> historias) {
        String limpio = titulo == null ? "" : titulo.strip();
        if (limpio.isEmpty() || limpio.length() > 30) {
            return Mono.error(new ErrorApi(HttpStatus.UNPROCESSABLE_ENTITY, "titulo_invalido",
                    "El título debe tener entre 1 y 30 caracteres."));
        }
        if (historias == null || historias.isEmpty()) {
            return Mono.error(new ErrorApi(HttpStatus.UNPROCESSABLE_ENTITY, "sin_historias",
                    "Elige al menos una historia."));
        }
        return destacadas.crear(yo, limpio)
                // Si ninguna historia era propia, no queda una destacada vacía.
                .flatMap(id -> destacadas.agregar(yo, id, historias).flatMap(n -> n == 0
                        ? destacadas.eliminar(yo, id).then(Mono.<UUID>error(new ErrorApi(
                                HttpStatus.UNPROCESSABLE_ENTITY, "sin_historias", "Esas historias no son tuyas.")))
                        : Mono.just(id)))
                .flatMap(id -> de(yo, yo).filter(d -> d.id().equals(id)).next());
    }

    public Mono<Void> eliminar(UUID yo, UUID id) {
        return destacadas.eliminar(yo, id).flatMap(n -> n == 0
                ? Mono.<Void>error(new ErrorApi(HttpStatus.NOT_FOUND, "no_encontrada", "No existe lo que buscas."))
                : Mono.<Void>empty());
    }
}
