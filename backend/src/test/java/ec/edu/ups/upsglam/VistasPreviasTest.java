package ec.edu.ups.upsglam;

import static org.springframework.security.test.web.reactive.server.SecurityMockServerConfigurers.mockJwt;
import static org.springframework.security.test.web.reactive.server.SecurityMockServerConfigurers.springSecurity;

import java.io.IOException;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.UUID;
import java.util.concurrent.atomic.AtomicInteger;

import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.ApplicationContext;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.http.MediaType;
import org.springframework.http.client.MultipartBodyBuilder;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.reactive.server.WebTestClient;
import org.springframework.web.reactive.function.BodyInserters;

import com.sun.net.httpserver.HttpServer;

/** El servicio GPU se simula con un servidor HTTP mínimo del JDK: el backend solo reenvía las vistas previas. */
@SpringBootTest(properties = {"SUPABASE_URL=http://localhost:1", "SUPABASE_CLAVE_SERVICIO=prueba"})
class VistasPreviasTest {

    private static final String DOS_VISTAS = "[{\"filtro\":\"media\",\"imagen_base64\":\"AAAA\"},"
            + "{\"filtro\":\"ups\",\"imagen_base64\":\"BBBB\"}]";
    private static final AtomicInteger estadoDelGpu = new AtomicInteger(200);
    private static HttpServer gpuFalso;

    @BeforeAll
    static void levantarGpuFalso() throws IOException {
        gpuFalso = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        gpuFalso.createContext("/api/v1/vistas-previas", intercambio -> {
            int estado = estadoDelGpu.get();
            byte[] cuerpo = (estado == 200 ? DOS_VISTAS : "{\"detail\":\"Not Found\"}").getBytes(StandardCharsets.UTF_8);
            intercambio.getResponseHeaders().add("Content-Type", "application/json");
            intercambio.sendResponseHeaders(estado, cuerpo.length);
            intercambio.getResponseBody().write(cuerpo);
            intercambio.close();
        });
        gpuFalso.start();
    }

    @AfterAll
    static void apagarGpuFalso() {
        gpuFalso.stop(0);
    }

    @DynamicPropertySource
    static void apuntarAlGpuFalso(DynamicPropertyRegistry registro) {
        registro.add("upsglam.gpu.url", () -> "http://127.0.0.1:" + gpuFalso.getAddress().getPort());
    }

    @Autowired
    private ApplicationContext contexto;
    private WebTestClient cliente;

    @BeforeEach
    void preparar() {
        estadoDelGpu.set(200);
        cliente = WebTestClient.bindToApplicationContext(contexto).apply(springSecurity()).configureClient().build()
                .mutateWith(mockJwt().jwt(j -> j.subject(UUID.randomUUID().toString())));
    }

    private WebTestClient.ResponseSpec pedirVistasPrevias() {
        MultipartBodyBuilder formulario = new MultipartBodyBuilder();
        formulario.part("imagen", new ByteArrayResource(new byte[] {1, 2, 3}) {
            @Override
            public String getFilename() {
                return "foto.jpg";
            }
        }).contentType(MediaType.IMAGE_JPEG);
        return cliente.post().uri("/api/vistas-previas")
                .body(BodyInserters.fromMultipartData(formulario.build())).exchange();
    }

    @Test
    void reenviaLasVistasPreviasDelGpu() {
        pedirVistasPrevias().expectStatus().isOk()
                .expectBody()
                .jsonPath("$.length()").isEqualTo(2)
                .jsonPath("$[0].filtro").isEqualTo("media")
                .jsonPath("$[1].imagen_base64").isEqualTo("BBBB");
    }

    @Test
    void siElGpuNoTieneElEndpointResponde502() {
        estadoDelGpu.set(404);
        pedirVistasPrevias().expectStatus().isEqualTo(502)
                .expectBody().jsonPath("$.error").isEqualTo("gpu_fallo");
    }

    @Test
    void sinSesionDevuelve401() {
        WebTestClient.bindToApplicationContext(contexto).apply(springSecurity()).configureClient().build()
                .post().uri("/api/vistas-previas").exchange().expectStatus().isUnauthorized();
    }
}
