package ec.edu.ups.upsglam.servicios;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.security.test.web.reactive.server.SecurityMockServerConfigurers.springSecurity;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.ApplicationContext;
import org.springframework.http.MediaType;
import org.springframework.test.web.reactive.server.WebTestClient;

import ec.edu.ups.upsglam.modelos.EntradaHistoria;
import ec.edu.ups.upsglam.modelos.Historia;
import ec.edu.ups.upsglam.modelos.Perfil;

@SpringBootTest(properties = {"SUPABASE_URL=http://localhost:1", "SUPABASE_CLAVE_SERVICIO=prueba"})
class HistoriasTest {

    @Autowired
    private ApplicationContext contexto;

    @Test
    void crearHistoriaSinTokenDevuelve401() {
        WebTestClient.bindToApplicationContext(contexto).apply(springSecurity()).configureClient().build()
                .post().uri("/api/historias").contentType(MediaType.APPLICATION_JSON)
                .bodyValue("{\"procesamiento_id\":\"" + UUID.randomUUID() + "\"}").exchange()
                .expectStatus().isUnauthorized();
    }

    @Test
    void agrupaAutoresConMisHistoriasPrimeroYOrdenaPorRecencia() {
        UUID yo = UUID.randomUUID();
        Perfil mio = perfil(yo, "mio");
        Perfil primero = perfil(UUID.randomUUID(), "primero");
        Perfil segundo = perfil(UUID.randomUUID(), "segundo");
        Instant ahora = Instant.now();
        List<EntradaHistoria> entradas = List.of(
                entrada(primero, ahora.minusSeconds(30), "a"),
                entrada(mio, ahora.minusSeconds(60), "m"),
                entrada(primero, ahora.minusSeconds(10), "b"),
                entrada(segundo, ahora.minusSeconds(5), "c"));

        var grupos = HistoriaServicio.agrupar(yo, entradas);

        assertEquals(List.of("mio", "segundo", "primero"),
                grupos.stream().map(g -> g.autor().usuario()).toList());
        assertEquals(List.of("b", "a"),
                grupos.get(2).historias().stream().map(Historia::filtro).toList());
    }

    private static Perfil perfil(UUID id, String usuario) {
        return new Perfil(id, usuario, usuario, "", null, 0, null, null, null, false, 0, 0, false);
    }

    private static EntradaHistoria entrada(Perfil autor, Instant creada, String filtro) {
        return new EntradaHistoria(autor.id(), autor, new Historia(UUID.randomUUID(), UUID.randomUUID(),
                "https://example.test/foto.jpg", filtro, 0.4, creada, creada.plusSeconds(86400), false, 0));
    }
}
