package ec.edu.ups.upsglam.servicios;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;

import ec.edu.ups.upsglam.errores.ErrorApi;
import ec.edu.ups.upsglam.modelos.EntradaHistoria;
import ec.edu.ups.upsglam.modelos.GrupoHistorias;
import ec.edu.ups.upsglam.modelos.Historia;
import ec.edu.ups.upsglam.modelos.Perfil;
import ec.edu.ups.upsglam.repositorios.HistoriaRepositorio;
import ec.edu.ups.upsglam.repositorios.ProcesamientoRepositorio;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;

@Service
public class HistoriaServicio {

    private final HistoriaRepositorio historias;
    private final ProcesamientoRepositorio procesamientos;

    public HistoriaServicio(HistoriaRepositorio historias, ProcesamientoRepositorio procesamientos) {
        this.historias = historias;
        this.procesamientos = procesamientos;
    }

    public Mono<Historia> crear(UUID yo, UUID procesamientoId) {
        return procesamientos.porId(procesamientoId, yo)
                .switchIfEmpty(Mono.error(noEncontrada()))
                .flatMap(p -> {
                    if (!"completada".equals(p.estado())) {
                        return Mono.error(new ErrorApi(HttpStatus.UNPROCESSABLE_ENTITY, "no_terminada",
                                "Ese procesamiento no terminó bien; no se puede publicar como historia."));
                    }
                    return historias.crear(yo, procesamientoId);
                })
                .flatMap(id -> historias.porId(id, yo));
    }

    public Flux<GrupoHistorias> vigentes(UUID yo) {
        return historias.vigentes(yo).collectList()
                .flatMapMany(entradas -> Flux.fromIterable(agrupar(yo, entradas)));
    }

    public Mono<Void> marcarVista(UUID yo, UUID id) {
        return historias.duenoDe(id).switchIfEmpty(Mono.error(noEncontrada()))
                .then(historias.marcarVista(yo, id));
    }

    public Mono<Void> eliminar(UUID yo, UUID id) {
        return exigirDueno(id, yo).then(historias.eliminar(yo, id));
    }

    public Flux<Perfil> vistas(UUID yo, UUID id) {
        return exigirDueno(id, yo).thenMany(historias.vistasDe(id));
    }

    static List<GrupoHistorias> agrupar(UUID yo, List<EntradaHistoria> entradas) {
        Comparator<EntradaHistoria> orden = Comparator
                .comparing((EntradaHistoria entrada) -> !entrada.autorId().equals(yo))
                .thenComparing(entrada -> entrada.historia().creada(), Comparator.reverseOrder());
        Map<UUID, List<EntradaHistoria>> porAutor = new LinkedHashMap<>();
        entradas.stream().sorted(orden).forEach(entrada ->
                porAutor.computeIfAbsent(entrada.autorId(), id -> new ArrayList<>()).add(entrada));

        return porAutor.values().stream().map(grupo -> {
            Perfil autor = grupo.getFirst().autor();
            List<Historia> lista = grupo.stream().map(EntradaHistoria::historia).toList();
            return new GrupoHistorias(autor, lista.stream().allMatch(Historia::vista), lista);
        }).toList();
    }

    private Mono<Void> exigirDueno(UUID id, UUID yo) {
        return historias.duenoDe(id)
                .switchIfEmpty(Mono.error(noEncontrada()))
                .flatMap(dueno -> dueno.equals(yo)
                        ? Mono.<Void>empty()
                        : Mono.error(new ErrorApi(HttpStatus.FORBIDDEN, "no_permitido",
                                "Solo el dueño puede consultar las vistas o borrar esta historia.")));
    }

    private ErrorApi noEncontrada() {
        return new ErrorApi(HttpStatus.NOT_FOUND, "no_encontrada", "No existe lo que buscas.");
    }
}
