package ec.edu.ups.upsglam.controladores;

import org.springframework.http.MediaType;
import org.springframework.http.codec.multipart.FilePart;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.RestController;

import ec.edu.ups.upsglam.modelos.Actividad;
import ec.edu.ups.upsglam.modelos.Perfil;
import ec.edu.ups.upsglam.repositorios.ActividadRepositorio;
import ec.edu.ups.upsglam.servicios.PerfilServicio;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;

/** Todo lo de "mi cuenta": perfil, actividad, bloqueos y borrar cuenta. */
@RestController
@RequestMapping("/api/me")
public class CuentaControlador {

    private static final int MAX_AVATAR_BYTES = 2 * 1024 * 1024; // igual que el límite del bucket avatares

    private final PerfilServicio perfiles;
    private final ActividadRepositorio actividad;

    public CuentaControlador(PerfilServicio perfiles, ActividadRepositorio actividad) {
        this.perfiles = perfiles;
        this.actividad = actividad;
    }

    @GetMapping("/actividad")
    Flux<Actividad> actividad(@AuthenticationPrincipal Jwt jwt) {
        return actividad.deUsuario(Sesion.usuarioId(jwt));
    }

    @PatchMapping(path = "/perfil", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    Mono<Perfil> editarPerfil(@AuthenticationPrincipal Jwt jwt,
                              @RequestPart(name = "nombre", required = false) String nombre,
                              @RequestPart(name = "usuario", required = false) String usuario,
                              @RequestPart(name = "bio", required = false) String bio,
                              @RequestPart(name = "avatar", required = false) FilePart avatar) {
        var yo = Sesion.usuarioId(jwt);
        Mono<byte[]> bytes = avatar == null ? Mono.just(new byte[0]) : Archivos.bytes(avatar, MAX_AVATAR_BYTES);
        return bytes.flatMap(foto -> perfiles.editar(yo, nombre, usuario, bio, foto.length == 0 ? null : foto));
    }
}
