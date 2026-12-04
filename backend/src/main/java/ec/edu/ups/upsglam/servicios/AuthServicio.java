package ec.edu.ups.upsglam.servicios;

import java.time.Duration;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.reactive.function.client.WebClient;
import org.springframework.web.reactive.function.client.WebClientResponseException;

import ec.edu.ups.upsglam.errores.ErrorApi;
import reactor.core.publisher.Mono;

/** API de administración de Supabase Auth (solo el backend, con la clave secreta). */
@Service
public class AuthServicio {

    private final WebClient auth;

    public AuthServicio(@Qualifier("auth") WebClient auth) {
        this.auth = auth;
    }

    /** Borra el usuario de Auth; si ya no existía, se da por hecho. */
    public Mono<Void> borrarUsuario(UUID id) {
        return auth.delete().uri("/admin/users/" + id)
                .retrieve().toBodilessEntity()
                .timeout(Duration.ofSeconds(15))
                .onErrorResume(WebClientResponseException.NotFound.class, e -> Mono.empty())
                .onErrorMap(e -> !(e instanceof ErrorApi), e -> new ErrorApi(HttpStatus.BAD_GATEWAY,
                        "auth_no_disponible", "No se pudo borrar la cuenta; reintenta."))
                .then();
    }
}
