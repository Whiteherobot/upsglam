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

/** La base de datos se simula: solo se revisa que el SQL armado separe las columnas del perfil del "from". */
class HistoriaRepositorioTest {

    private final DatabaseClient bd = mock(DatabaseClient.class, RETURNS_DEEP_STUBS);
    private final HistoriaRepositorio historias = new HistoriaRepositorio(bd, null);

    @Test
    void lasHistoriasVigentesSeparanLasColumnasDelFrom() {
        historias.vigentes(UUID.randomUUID());

        assertSeparaFrom("from historias h");
    }

    @Test
    void lasVistasSeparanLasColumnasDelFrom() {
        historias.vistasDe(UUID.randomUUID());

        assertSeparaFrom("from historias_vistas hv");
    }

    private void assertSeparaFrom(String clausula) {
        ArgumentCaptor<String> sql = ArgumentCaptor.forClass(String.class);
        verify(bd).sql(sql.capture());
        assertTrue(Pattern.compile("autor_publicaciones\\s+" + clausula).matcher(sql.getValue()).find(),
                sql.getValue());
    }
}
