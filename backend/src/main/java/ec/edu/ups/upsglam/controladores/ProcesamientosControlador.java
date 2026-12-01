package ec.edu.ups.upsglam.controladores;

import java.util.UUID;

import org.springframework.core.io.buffer.DataBufferUtils;
import org.springframework.http.MediaType;
import org.springframework.http.codec.multipart.FilePart;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.RestController;

import ec.edu.ups.upsglam.modelos.Procesamiento;
import ec.edu.ups.upsglam.servicios.ProcesamientoServicio;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;

@RestController
@RequestMapping("/api")
public class ProcesamientosControlador {

    private static final int MAX_BYTES = 15 * 1024 * 1024; // igual que MAX_MB del servicio GPU

    private final ProcesamientoServicio servicio;

    public ProcesamientosControlador(ProcesamientoServicio servicio) {
        this.servicio = servicio;
    }

    @PostMapping(path = "/procesamientos", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    Mono<Procesamiento> procesar(@AuthenticationPrincipal Jwt jwt, @RequestPart("imagen") FilePart imagen,
                                 @RequestPart("filtro") String filtro,
                                 @RequestPart(name = "nivel", required = false) String nivel) {
        UUID usuario = Sesion.usuarioId(jwt);
        MediaType tipo = imagen.headers().getContentType();
        MediaType tipoImagen = tipo != null && "image".equals(tipo.getType()) ? tipo : MediaType.APPLICATION_OCTET_STREAM;
        return DataBufferUtils.join(imagen.content(), MAX_BYTES)
                .map(buffer -> {
                    byte[] bytes = new byte[buffer.readableByteCount()];
                    buffer.read(bytes);
                    DataBufferUtils.release(buffer);
                    return bytes;
                })
                .flatMap(bytes -> servicio.procesar(usuario, bytes, tipoImagen, filtro,
                        nivel == null || nivel.isBlank() ? "medio" : nivel));
    }

    @GetMapping("/procesamientos/{id}")
    Mono<Procesamiento> detalle(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        return servicio.detalle(id, Sesion.usuarioId(jwt));
    }

    @GetMapping("/me/historial")
    Flux<Procesamiento> historial(@AuthenticationPrincipal Jwt jwt) {
        return servicio.historial(Sesion.usuarioId(jwt));
    }
}
