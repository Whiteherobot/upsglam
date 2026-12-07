package ec.edu.ups.upsglam.repositorios;

import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.RETURNS_DEEP_STUBS;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;

import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.r2dbc.core.DatabaseClient;

import ec.edu.ups.upsglam.config.Propiedades;

class ActividadRepositorioTest {

    private final DatabaseClient bd = mock(DatabaseClient.class, RETURNS_DEEP_STUBS);
    private final ActividadRepositorio actividad = new ActividadRepositorio(bd, mock(Propiedades.class));

    @Test
    void incluyeAvisosDeSeguidoresYExcluyeUsuariosBloqueados() {
        actividad.deUsuario(UUID.randomUUID());

        ArgumentCaptor<String> sql = ArgumentCaptor.forClass(String.class);
        verify(bd).sql(sql.capture());
        String consulta = sql.getValue();
        assertTrue(consulta.contains("'seguidor-' || s.seguidor_id, 'seguidor', s.creado"));
        assertTrue(consulta.contains("join perfiles u on u.id = s.seguidor_id"));
        assertTrue(consulta.contains("where s.seguido_id = :yo"));
        assertTrue(consulta.contains("b.bloqueador_id = :yo and b.bloqueado_id = s.seguidor_id"));
        assertTrue(consulta.contains("cast(null as uuid), cast(null as uuid), cast(null as text)"));
    }
}
