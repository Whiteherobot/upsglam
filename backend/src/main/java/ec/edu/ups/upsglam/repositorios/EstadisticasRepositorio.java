package ec.edu.ups.upsglam.repositorios;

import java.util.UUID;

import org.springframework.r2dbc.core.DatabaseClient;
import org.springframework.stereotype.Repository;

import ec.edu.ups.upsglam.modelos.EstadisticasUsuario;
import reactor.core.publisher.Mono;

@Repository
public class EstadisticasRepositorio {

    private final DatabaseClient bd;

    public EstadisticasRepositorio(DatabaseClient bd) {
        this.bd = bd;
    }

    public Mono<EstadisticasUsuario> deUsuario(UUID usuario) {
        return bd.sql("""
                        select
                          (select count(*) from procesamientos p
                           where p.usuario_id = :usuario and p.estado = 'completada') as procesadas,
                          (select count(*) from publicaciones pu
                           where pu.usuario_id = :usuario) as publicadas,
                          coalesce((select sum(m.kernel_ms) from metricas m
                                    join procesamientos p on p.id = m.procesamiento_id
                                    where p.usuario_id = :usuario), 0) as kernel_ms_total,
                          coalesce((select sum(m.gpu_total_ms) from metricas m
                                    join procesamientos p on p.id = m.procesamiento_id
                                    where p.usuario_id = :usuario), 0) as gpu_total_ms_total,
                          (select p.filtro from procesamientos p
                           where p.usuario_id = :usuario
                           group by p.filtro order by count(*) desc, p.filtro limit 1) as filtro_favorito,
                          (select count(*) from likes l
                           join publicaciones pu on pu.id = l.publicacion_id
                           where pu.usuario_id = :usuario) as likes_recibidos
                        """)
                .bind("usuario", usuario)
                .map((fila, meta) -> EstadisticasUsuario.desde(fila))
                .one();
    }
}
