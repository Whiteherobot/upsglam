package ec.edu.ups.upsglam;

import static org.springframework.security.test.web.reactive.server.SecurityMockServerConfigurers.mockJwt;
import static org.springframework.security.test.web.reactive.server.SecurityMockServerConfigurers.springSecurity;

import java.util.UUID;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.ApplicationContext;
import org.springframework.http.MediaType;
import org.springframework.test.web.reactive.server.WebTestClient;

/** No necesitan GPU ni base de datos: las rechaza la seguridad o la validación antes de llegar a ellas. */
@SpringBootTest(properties = {"SUPABASE_URL=http://localhost:1", "SUPABASE_CLAVE_SERVICIO=prueba"})
class SeguridadYValidacionTest {

    @Autowired
    private ApplicationContext contexto;
    private WebTestClient cliente;

    @BeforeEach
    void preparar() {
        cliente = WebTestClient.bindToApplicationContext(contexto).apply(springSecurity()).configureClient().build();
    }

    @Test
    void sinTokenDevuelve401ConElFormatoDeError() {
        cliente.get().uri("/api/feed").exchange()
                .expectStatus().isUnauthorized()
                .expectBody().jsonPath("$.error").isEqualTo("sesion_expirada");
    }

    @Test
    void estadisticasDeMiCuentaSinTokenDevuelve401() {
        cliente.get().uri("/api/me/estadisticas").exchange()
                .expectStatus().isUnauthorized()
                .expectBody().jsonPath("$.error").isEqualTo("sesion_expirada");
    }

    @Test
    void buscarPerfilesSinTokenDevuelve401() {
        cliente.get().uri("/api/perfiles/buscar?q=andres").exchange()
                .expectStatus().isUnauthorized()
                .expectBody().jsonPath("$.error").isEqualTo("sesion_expirada");
    }

    @Test
    void tokenInvalidoDevuelve401() {
        cliente.get().uri("/api/feed").header("Authorization", "Bearer abc.def.ghi").exchange()
                .expectStatus().isUnauthorized();
    }

    @Test
    void comentarioVacioDevuelve422() {
        cliente.mutateWith(mockJwt().jwt(j -> j.subject(UUID.randomUUID().toString())))
                .post().uri("/api/publicaciones/{id}/comentarios", UUID.randomUUID())
                .contentType(MediaType.APPLICATION_JSON).bodyValue("{\"texto\":\"\"}")
                .exchange()
                .expectStatus().isEqualTo(422)
                .expectBody().jsonPath("$.error").isEqualTo("datos_invalidos");
    }

    @Test
    void alcanceInvalidoDevuelve422() {
        cliente.mutateWith(mockJwt().jwt(j -> j.subject(UUID.randomUUID().toString())))
                .get().uri("/api/feed?alcance=campus")
                .exchange()
                .expectStatus().isEqualTo(422)
                .expectBody().jsonPath("$.error").isEqualTo("alcance_no_valido");
    }

    @Test
    void idQueNoEsUuidDevuelve400() {
        cliente.mutateWith(mockJwt().jwt(j -> j.subject(UUID.randomUUID().toString())))
                .post().uri("/api/publicaciones/no-es-uuid/like")
                .exchange()
                .expectStatus().isBadRequest()
                .expectBody().jsonPath("$.error").isEqualTo("peticion_invalida");
    }
}
