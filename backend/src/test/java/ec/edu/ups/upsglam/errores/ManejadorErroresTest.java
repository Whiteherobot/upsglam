package ec.edu.ups.upsglam.errores;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.util.Map;

import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;

class ManejadorErroresTest {

    private final ManejadorErrores manejador = new ManejadorErrores();

    @Test
    void reenviaElErrorDelGpuConSuCodigoYElReintento() {
        var error = new ErrorApi(HttpStatus.SERVICE_UNAVAILABLE,
                Map.of("error", "cola_llena", "mensaje", "La GPU está ocupada"), "2");

        var respuesta = manejador.errorApi(error);

        assertEquals(503, respuesta.getStatusCode().value());
        assertEquals("2", respuesta.getHeaders().getFirst("Retry-After"));
        assertEquals("cola_llena", respuesta.getBody().get("error"));
    }

    @Test
    void unErrorPropioLlevaCodigoYMensaje() {
        var respuesta = manejador.errorApi(new ErrorApi(HttpStatus.FORBIDDEN, "no_permitido", "Solo el dueño"));

        assertEquals(403, respuesta.getStatusCode().value());
        assertEquals("Solo el dueño", respuesta.getBody().get("mensaje"));
    }

    @Test
    void elTiempoAgotadoDevuelve504() {
        assertEquals(504, manejador.tiempoAgotado().getStatusCode().value());
    }
}
