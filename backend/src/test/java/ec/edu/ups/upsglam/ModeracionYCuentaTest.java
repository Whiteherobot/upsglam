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

/** Reglas que se rechazan antes de tocar la base de datos o Storage, así que no hace falta ninguno. */
@SpringBootTest(properties = {"SUPABASE_URL=http://localhost:1", "SUPABASE_CLAVE_SERVICIO=prueba"})
class ModeracionYCuentaTest {

    private final UUID yo = UUID.randomUUID();

    @Autowired
    private ApplicationContext contexto;
    private WebTestClient cliente;

    @BeforeEach
    void preparar() {
        cliente = WebTestClient.bindToApplicationContext(contexto).apply(springSecurity())
                .configureClient().build()
                .mutateWith(mockJwt().jwt(j -> j.subject(yo.toString())));
    }

    private WebTestClient.ResponseSpec reportar(String json) {
        return cliente.post().uri("/api/reportes").contentType(MediaType.APPLICATION_JSON).bodyValue(json).exchange();
    }

    @Test
    void reportarSinDestinoDevuelve422() {
        reportar("{\"motivo\":\"spam\"}").expectStatus().isEqualTo(422)
                .expectBody().jsonPath("$.error").isEqualTo("datos_invalidos");
    }

    @Test
    void reportarUnaPublicacionYUnUsuarioAlMismoTiempoDevuelve422() {
        reportar("{\"publicacion_id\":\"" + UUID.randomUUID() + "\",\"usuario_id\":\"" + UUID.randomUUID()
                + "\",\"motivo\":\"spam\"}").expectStatus().isEqualTo(422);
    }

    @Test
    void reportarseAUnoMismoDevuelve422() {
        reportar("{\"usuario_id\":\"" + yo + "\",\"motivo\":\"spam\"}").expectStatus().isEqualTo(422);
    }

    @Test
    void reportarSinMotivoDevuelve422() {
        reportar("{\"usuario_id\":\"" + UUID.randomUUID() + "\",\"motivo\":\"\"}").expectStatus().isEqualTo(422);
    }

    @Test
    void bloquearseAUnoMismoDevuelve422() {
        cliente.post().uri("/api/bloqueos/{id}", yo).exchange()
                .expectStatus().isEqualTo(422)
                .expectBody().jsonPath("$.error").isEqualTo("datos_invalidos");
    }

    @Test
    void seguirseAUnoMismoDevuelve400() {
        cliente.post().uri("/api/perfiles/{id}/seguir", yo).exchange()
                .expectStatus().isBadRequest()
                .expectBody().jsonPath("$.error").isEqualTo("datos_invalidos");
    }

    @Test
    void buscarPerfilesConConsultaVaciaDevuelveListaVacia() {
        cliente.mutateWith(mockJwt().jwt(j -> j.subject(yo.toString())))
                .get().uri("/api/perfiles/buscar?q=%20%20")
                .exchange()
                .expectStatus().isOk()
                .expectBody().json("[]");
    }

    @Test
    void lasRutasDeMiCuentaPidenSesion() {
        var sinSesion = WebTestClient.bindToApplicationContext(contexto).apply(springSecurity())
                .configureClient().build();
        sinSesion.delete().uri("/api/me").exchange().expectStatus().isUnauthorized();
        sinSesion.get().uri("/api/me/actividad").exchange().expectStatus().isUnauthorized();
        sinSesion.get().uri("/api/me/bloqueos").exchange().expectStatus().isUnauthorized();
        UUID perfil = UUID.randomUUID();
        sinSesion.post().uri("/api/perfiles/{id}/seguir", perfil).exchange().expectStatus().isUnauthorized();
        sinSesion.delete().uri("/api/perfiles/{id}/seguir", perfil).exchange().expectStatus().isUnauthorized();
        sinSesion.get().uri("/api/perfiles/{id}/seguidores", perfil).exchange().expectStatus().isUnauthorized();
        sinSesion.get().uri("/api/perfiles/{id}/seguidos", perfil).exchange().expectStatus().isUnauthorized();
    }
}
