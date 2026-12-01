package ec.edu.ups.upsglam.controladores;

import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.oauth2.jwt.Jwt;

import ec.edu.ups.upsglam.errores.ErrorApi;

/** El id del usuario es el "sub" del JWT de Supabase Auth. */
final class Sesion {

    private Sesion() {}

    static UUID usuarioId(Jwt jwt) {
        if (jwt.getSubject() == null) {
            throw new ErrorApi(HttpStatus.UNAUTHORIZED, "sesion_expirada", "El token no identifica a un usuario.");
        }
        return UUID.fromString(jwt.getSubject());
    }
}
