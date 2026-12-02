package ec.edu.ups.upsglam.modelos;

import java.util.UUID;

import io.r2dbc.spi.Row;

public record Perfil(UUID id, String usuario, String nombre, String bio, String avatarUrl, long publicaciones) {

    /** Las consultas traen el perfil con estas columnas (ver PerfilRepositorio.COLUMNAS). Null si no hay perfil. */
    public static Perfil desde(Row fila) {
        UUID id = fila.get("autor_id", UUID.class);
        if (id == null) {
            return null;
        }
        return new Perfil(id, fila.get("usuario", String.class),
                fila.get("nombre", String.class), fila.get("bio", String.class),
                fila.get("avatar_url", String.class), fila.get("autor_publicaciones", Long.class));
    }
}
