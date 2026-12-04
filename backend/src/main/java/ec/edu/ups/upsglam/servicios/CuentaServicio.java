package ec.edu.ups.upsglam.servicios;

import java.util.UUID;

import org.springframework.stereotype.Service;

import reactor.core.publisher.Mono;

@Service
public class CuentaServicio {

    private final StorageServicio storage;
    private final AuthServicio auth;

    public CuentaServicio(StorageServicio storage, AuthServicio auth) {
        this.storage = storage;
        this.auth = auth;
    }

    /**
     * Borra las fotos del usuario y luego su usuario de Auth. Perfil, procesamientos, publicaciones,
     * historias, vistas, comentarios y likes se borran solos en cascada. Si Storage falla no se toca
     * el usuario: se puede reintentar.
     */
    public Mono<Void> eliminar(UUID yo) {
        return Mono.when(
                        storage.borrarCarpeta("originales", yo),
                        storage.borrarCarpeta("resultados", yo),
                        storage.borrarCarpeta("avatares", yo))
                .then(auth.borrarUsuario(yo));
    }
}
