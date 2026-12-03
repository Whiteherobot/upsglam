package ec.edu.ups.upsglam.controladores;

import java.util.Map;

import org.springframework.http.HttpStatus;
import org.springframework.r2dbc.core.DatabaseClient;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import ec.edu.ups.upsglam.errores.ErrorApi;
import ec.edu.ups.upsglam.servicios.GpuServicio;
import reactor.core.publisher.Mono;

@RestController
@RequestMapping("/api/salud")
public class SaludControlador {

    private final GpuServicio gpu;
    private final DatabaseClient bd;

    public SaludControlador(GpuServicio gpu, DatabaseClient bd) {
        this.gpu = gpu;
        this.bd = bd;
    }

    /** Sin sesión. 200 si responden el GPU y la base de datos; si no, 503 con el motivo. */
    @GetMapping
    Mono<Map<String, Object>> salud() {
        Mono<String> baseDeDatos = bd.sql("select 1").fetch().first()
                .map(fila -> "ok")
                .onErrorMap(e -> new ErrorApi(HttpStatus.SERVICE_UNAVAILABLE, "base_de_datos_no_disponible",
                        "No se puede conectar con la base de datos."));
        return gpu.salud().zipWith(baseDeDatos, (g, bdEstado) -> Map.of(
                "estado", "ok", "gpu", g.path("gpu"), "cola", g.path("cola"), "base_de_datos", bdEstado));
    }
}
