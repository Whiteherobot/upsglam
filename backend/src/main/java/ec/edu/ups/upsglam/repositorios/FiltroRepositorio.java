package ec.edu.ups.upsglam.repositorios;

import java.util.Arrays;

import org.springframework.r2dbc.core.DatabaseClient;
import org.springframework.stereotype.Repository;

import ec.edu.ups.upsglam.modelos.Filtro;
import reactor.core.publisher.Flux;

@Repository
public class FiltroRepositorio {

    private final DatabaseClient bd;

    public FiltroRepositorio(DatabaseClient bd) {
        this.bd = bd;
    }

    public Flux<Filtro> todos() {
        return bd.sql("select clave, nombre, descripcion, niveles from filtros order by nombre")
                .map((fila, meta) -> new Filtro(fila.get("clave", String.class), fila.get("nombre", String.class),
                        fila.get("descripcion", String.class),
                        Arrays.asList(fila.get("niveles", String[].class))))
                .all();
    }
}
