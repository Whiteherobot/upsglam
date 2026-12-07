package ec.edu.ups.upsglam.repositorios;

import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.RETURNS_DEEP_STUBS;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;

import java.util.UUID;
import java.util.regex.Pattern;

import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.r2dbc.core.DatabaseClient;

class PerfilRepositorioTest {

    private final DatabaseClient bd = mock(DatabaseClient.class, RETURNS_DEEP_STUBS);
    private final PerfilRepositorio perfiles = new PerfilRepositorio(bd);

    @Test
    void buscarPriorizaCoincidenciasPorUsuarioYExcluyeBloqueos() {
        perfiles.buscar("michi", UUID.randomUUID());

        ArgumentCaptor<String> sql = ArgumentCaptor.forClass(String.class);
        verify(bd).sql(sql.capture());
        String consulta = sql.getValue();
        assertTrue(consulta.contains("u.usuario ilike :consulta escape '!'"));
        assertTrue(consulta.contains("u.nombre ilike :consulta escape '!'"));
        assertTrue(consulta.contains("u.usuario ilike :prefijo escape '!'"));
        assertTrue(consulta.contains("b.bloqueador_id = u.id and b.bloqueado_id = :quien_mira"));
        assertTrue(Pattern.compile("order by case when.*lower\\(u\\.usuario\\).*limit 30")
                .matcher(consulta).find());
        assertTrue(consulta.contains("autor_lo_sigo"));
    }
}
