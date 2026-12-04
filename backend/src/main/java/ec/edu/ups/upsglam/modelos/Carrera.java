package ec.edu.ups.upsglam.modelos;

import io.r2dbc.spi.Row;

public record Carrera(String clave, String nombre) {

    public static Carrera desde(Row fila) {
        return new Carrera(fila.get("clave", String.class), fila.get("nombre", String.class));
    }
}
