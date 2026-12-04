package ec.edu.ups.upsglam.repositorios;

import org.springframework.r2dbc.core.DatabaseClient;
import org.springframework.stereotype.Repository;

import ec.edu.ups.upsglam.modelos.Carrera;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;

@Repository
public class CarreraRepositorio {

    private final DatabaseClient bd;

    public CarreraRepositorio(DatabaseClient bd) {
        this.bd = bd;
    }

    public Flux<Carrera> todas() {
        return bd.sql("select clave, nombre from carreras order by nombre")
                .map((fila, meta) -> Carrera.desde(fila))
                .all();
    }

    public Mono<Boolean> existe(String clave) {
        return bd.sql("select exists(select 1 from carreras where clave = :clave) as existe")
                .bind("clave", clave)
                .map((fila, meta) -> fila.get("existe", Boolean.class))
                .one();
    }
}
