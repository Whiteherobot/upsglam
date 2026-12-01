package ec.edu.ups.upsglam.errores;

import java.util.Map;
import java.util.concurrent.TimeoutException;
import java.util.stream.Collectors;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.core.io.buffer.DataBufferLimitException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.bind.support.WebExchangeBindException;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.web.server.ServerWebInputException;

/** Un solo lugar donde todo error se convierte en {"error", "mensaje"}. */
@RestControllerAdvice
public class ManejadorErrores {

    private static final Logger log = LoggerFactory.getLogger(ManejadorErrores.class);

    @ExceptionHandler(ErrorApi.class)
    ResponseEntity<Map<String, Object>> errorApi(ErrorApi e) {
        var respuesta = ResponseEntity.status(e.estado());
        if (e.reintentarEn() != null) {
            respuesta.header("Retry-After", e.reintentarEn());
        }
        return respuesta.body(e.cuerpo());
    }

    @ExceptionHandler(WebExchangeBindException.class)
    ResponseEntity<Map<String, Object>> datosInvalidos(WebExchangeBindException e) {
        String detalle = e.getFieldErrors().stream()
                .map(f -> f.getField() + ": " + f.getDefaultMessage())
                .collect(Collectors.joining("; "));
        return error(HttpStatus.UNPROCESSABLE_CONTENT, "datos_invalidos", detalle);
    }

    @ExceptionHandler(ServerWebInputException.class)
    ResponseEntity<Map<String, Object>> peticionInvalida(ServerWebInputException e) {
        if (e.getCause() instanceof DataBufferLimitException) {
            return error(HttpStatus.PAYLOAD_TOO_LARGE, "archivo_muy_grande", "La imagen supera el máximo permitido.");
        }
        return error(HttpStatus.BAD_REQUEST, "peticion_invalida", "La petición no tiene el formato esperado.");
    }

    @ExceptionHandler(DataBufferLimitException.class)
    ResponseEntity<Map<String, Object>> archivoMuyGrande() {
        return error(HttpStatus.PAYLOAD_TOO_LARGE, "archivo_muy_grande", "La imagen supera el máximo permitido.");
    }

    /** Errores HTTP de Spring (415 por Content-Type, 404 de ruta, 405...) conservan su código. */
    @ExceptionHandler(ResponseStatusException.class)
    ResponseEntity<Map<String, Object>> estadoHttp(ResponseStatusException e) {
        return ResponseEntity.status(e.getStatusCode())
                .body(Map.of("error", "peticion_invalida", "mensaje", "La petición no se pudo atender."));
    }

    @ExceptionHandler(TimeoutException.class)
    ResponseEntity<Map<String, Object>> tiempoAgotado() {
        return error(HttpStatus.GATEWAY_TIMEOUT, "tiempo_agotado", "El servicio tardó demasiado; reintenta.");
    }

    @ExceptionHandler(Exception.class)
    ResponseEntity<Map<String, Object>> inesperado(Exception e) {
        log.error("Error no controlado", e);
        return error(HttpStatus.INTERNAL_SERVER_ERROR, "error_interno", "Ocurrió un error inesperado.");
    }

    private ResponseEntity<Map<String, Object>> error(HttpStatus estado, String codigo, String mensaje) {
        return ResponseEntity.status(estado).body(Map.of("error", codigo, "mensaje", mensaje));
    }
}
