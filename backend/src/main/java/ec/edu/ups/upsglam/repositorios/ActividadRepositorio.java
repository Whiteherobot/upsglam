package ec.edu.ups.upsglam.repositorios;

import java.util.UUID;

import org.springframework.r2dbc.core.DatabaseClient;
import org.springframework.stereotype.Repository;

import ec.edu.ups.upsglam.config.Propiedades;
import ec.edu.ups.upsglam.modelos.Actividad;
import reactor.core.publisher.Flux;

@Repository
public class ActividadRepositorio {

    private static final int MAXIMO_AVISOS = 50;

    // Cuatro consultas con las mismas columnas, unidas: actividad de otros en mi cuenta
    // (sin los usuarios que bloqueé) y el resultado de mis propios procesamientos.
    private static final String SELECT = """
            select * from (
              select 'like-' || l.usuario_id || '-' || l.publicacion_id as id, 'like' as tipo, l.creado as fecha,
                     """ + PerfilRepositorio.COLUMNAS + """
                     ,
                     cast(null as text) as texto, p.id as publicacion_id, cast(null as uuid) as procesamiento_id,
                     pr.ruta_resultado
              from likes l
              join publicaciones p on p.id = l.publicacion_id and p.usuario_id = :yo
              join procesamientos pr on pr.id = p.procesamiento_id
              join perfiles u on u.id = l.usuario_id
              where l.usuario_id <> :yo
                and not exists (select 1 from bloqueos b where b.bloqueador_id = :yo and b.bloqueado_id = l.usuario_id)
              union all
              select 'comentario-' || c.id, 'comentario', c.creado,
                     """ + PerfilRepositorio.COLUMNAS + """
                     ,
                     c.texto, p.id, cast(null as uuid), pr.ruta_resultado
              from comentarios c
              join publicaciones p on p.id = c.publicacion_id and p.usuario_id = :yo
              join procesamientos pr on pr.id = p.procesamiento_id
              join perfiles u on u.id = c.usuario_id
              where c.usuario_id <> :yo
                and not exists (select 1 from bloqueos b where b.bloqueador_id = :yo and b.bloqueado_id = c.usuario_id)
              union all
              select 'seguidor-' || s.seguidor_id, 'seguidor', s.creado,
                     """ + PerfilRepositorio.COLUMNAS + """
                     ,
                     cast(null as text), cast(null as uuid), cast(null as uuid), cast(null as text)
              from seguidores s
              join perfiles u on u.id = s.seguidor_id
              where s.seguido_id = :yo
                and not exists (select 1 from bloqueos b where b.bloqueador_id = :yo and b.bloqueado_id = s.seguidor_id)
              union all
              select 'procesamiento-' || pr.id,
                     case when pr.estado = 'completada' then 'procesamiento_listo' else 'procesamiento_fallido' end,
                     pr.creado, cast(null as uuid), cast(null as text), cast(null as text), cast(null as text),
                     cast(null as text), cast(null as text), cast(null as text), cast(null as text),
                     cast(null as bigint), pr.error, cast(null as uuid), pr.id, pr.ruta_resultado
              from procesamientos pr
              where pr.usuario_id = :yo and pr.estado in ('completada', 'fallida')
            ) avisos
            order by fecha desc limit\s""" + MAXIMO_AVISOS;

    private final DatabaseClient bd;
    private final Propiedades propiedades;

    public ActividadRepositorio(DatabaseClient bd, Propiedades propiedades) {
        this.bd = bd;
        this.propiedades = propiedades;
    }

    public Flux<Actividad> deUsuario(UUID yo) {
        return bd.sql(SELECT).bind("yo", yo)
                .map((fila, meta) -> Actividad.desde(fila, propiedades))
                .all();
    }
}
