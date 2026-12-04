package ec.edu.ups.upsglam.modelos;

import java.util.UUID;

import io.r2dbc.spi.Row;

/** bloqueado: si yo bloqueé a este usuario. Solo se llena al ver un perfil y en mi lista de bloqueados. */
public record Perfil(UUID id, String usuario, String nombre, String bio, String avatarUrl, long publicaciones,
                     String carrera, String carreraNombre, String sede, boolean bloqueado) {

    /** Las consultas traen el perfil con estas columnas (ver PerfilRepositorio.COLUMNAS). Null si no hay perfil. */
    public static Perfil desde(Row fila) {
        UUID id = fila.get("autor_id", UUID.class);
        if (id == null) {
            return null;
        }
        return new Perfil(id, fila.get("usuario", String.class),
                fila.get("nombre", String.class), fila.get("bio", String.class),
                fila.get("avatar_url", String.class), fila.get("autor_publicaciones", Long.class),
                fila.get("carrera", String.class), fila.get("carrera_nombre", String.class),
                fila.get("sede", String.class), false);
    }

    public Perfil conBloqueado(boolean bloqueado) {
        return new Perfil(id, usuario, nombre, bio, avatarUrl, publicaciones,
                carrera, carreraNombre, sede, bloqueado);
    }
}
