package ec.edu.ups.upsglam.servicios;

import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.springframework.dao.DuplicateKeyException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;

import ec.edu.ups.upsglam.errores.ErrorApi;
import ec.edu.ups.upsglam.modelos.Comentario;
import ec.edu.ups.upsglam.modelos.Publicacion;
import ec.edu.ups.upsglam.repositorios.ComentarioRepositorio;
import ec.edu.ups.upsglam.repositorios.ModeracionRepositorio;
import ec.edu.ups.upsglam.repositorios.ProcesamientoRepositorio;
import ec.edu.ups.upsglam.repositorios.PublicacionRepositorio;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Mono;

@Service
public class PublicacionServicio {

    private final PublicacionRepositorio publicaciones;
    private final ProcesamientoRepositorio procesamientos;
    private final ComentarioRepositorio comentarios;
    private final ModeracionRepositorio moderacion;
    private final StorageServicio storage;

    public PublicacionServicio(PublicacionRepositorio publicaciones, ProcesamientoRepositorio procesamientos,
                               ComentarioRepositorio comentarios, ModeracionRepositorio moderacion,
                               StorageServicio storage) {
        this.publicaciones = publicaciones;
        this.procesamientos = procesamientos;
        this.comentarios = comentarios;
        this.moderacion = moderacion;
        this.storage = storage;
    }

    /** Publica un procesamiento propio y ya terminado; no se vuelve a subir ninguna imagen. */
    public Mono<Publicacion> publicar(UUID yo, UUID procesamientoId, String descripcion) {
        return procesamientos.porId(procesamientoId, yo)
                .switchIfEmpty(Mono.error(noEncontrada()))
                .flatMap(p -> {
                    if (!"completada".equals(p.estado())) {
                        return Mono.error(new ErrorApi(HttpStatus.CONFLICT, "no_terminada",
                                "Ese procesamiento no terminó bien; no se puede publicar."));
                    }
                    return publicaciones.crear(yo, procesamientoId, descripcion);
                })
                .onErrorMap(DuplicateKeyException.class, e -> new ErrorApi(HttpStatus.CONFLICT, "ya_publicada",
                        "Ese procesamiento ya está publicado."))
                .flatMap(id -> publicaciones.porId(id, yo))
                .flatMap(this::conUrlOriginal);
    }

    // Sin "antes" se traen las más nuevas. No se usa Instant.now(): el reloj de este servidor puede ir
    // atrasado respecto al de la base de datos y ocultaría las publicaciones recién creadas.
    private static final Instant SIN_LIMITE = Instant.parse("9999-12-31T23:59:59Z");

    public Flux<Publicacion> feed(UUID yo, Instant antes, String alcance) {
        return publicaciones.feed(yo, antes != null ? antes : SIN_LIMITE, alcance)
                .collectList().flatMap(this::conUrlsOriginales).flatMapMany(Flux::fromIterable);
    }

    public Mono<Publicacion> ver(UUID yo, UUID id) {
        return publicaciones.porId(id, yo).switchIfEmpty(Mono.error(noEncontrada()))
                .flatMap(this::conUrlOriginal);
    }

    public Flux<Publicacion> deUsuario(UUID yo, UUID usuarioId, Instant antes) {
        return publicaciones.deUsuario(yo, usuarioId, antes != null ? antes : SIN_LIMITE)
                .collectList().flatMap(this::conUrlsOriginales).flatMapMany(Flux::fromIterable);
    }

    public Mono<Publicacion> editar(UUID yo, UUID id, String descripcion) {
        return exigirDueno(id, yo)
                .then(publicaciones.cambiarDescripcion(id, yo, descripcion))
                .then(publicaciones.porId(id, yo))
                .flatMap(this::conUrlOriginal);
    }

    public Mono<Void> eliminar(UUID yo, UUID id) {
        return exigirDueno(id, yo).then(publicaciones.eliminar(id, yo));
    }

    public Mono<Void> darLike(UUID yo, UUID id) {
        return exigirPuedeInteractuar(id, yo).then(publicaciones.darLike(yo, id));
    }

    public Mono<Void> quitarLike(UUID yo, UUID id) {
        return exigirExiste(id).then(publicaciones.quitarLike(yo, id));
    }

    public Flux<Comentario> comentarios(UUID id) {
        return exigirExiste(id).thenMany(comentarios.deLaPublicacion(id));
    }

    public Mono<Comentario> comentar(UUID yo, UUID id, String texto) {
        return exigirPuedeInteractuar(id, yo).then(comentarios.crear(yo, id, texto));
    }

    /** 404 si no existe; 403 si el dueño me bloqueó (no puedo dar like ni comentar sus publicaciones). */
    private Mono<Void> exigirPuedeInteractuar(UUID id, UUID yo) {
        return publicaciones.duenoDe(id)
                .switchIfEmpty(Mono.error(noEncontrada()))
                .flatMap(dueno -> moderacion.existeBloqueo(dueno, yo))
                .flatMap(bloqueado -> bloqueado
                        ? Mono.<Void>error(new ErrorApi(HttpStatus.FORBIDDEN, "no_permitido",
                                "No puedes interactuar con las publicaciones de este usuario."))
                        : Mono.<Void>empty());
    }

    private Mono<Void> exigirExiste(UUID id) {
        return publicaciones.duenoDe(id).switchIfEmpty(Mono.error(noEncontrada())).then();
    }

    private Mono<Publicacion> conUrlOriginal(Publicacion publicacion) {
        return conUrlsOriginales(List.of(publicacion)).map(lista -> lista.get(0));
    }

    /** Firma de una vez todas las fotos originales visibles en una lista. */
    private Mono<List<Publicacion>> conUrlsOriginales(List<Publicacion> publicaciones) {
        List<String> rutas = publicaciones.stream().map(Publicacion::rutaOriginal)
                .filter(ruta -> ruta != null).toList();
        return storage.firmar("originales", rutas).map((Map<String, String> urls) -> publicaciones.stream()
                .map(p -> p.rutaOriginal() == null ? p : p.conUrlOriginal(urls.get(p.rutaOriginal())))
                .toList());
    }

    /** 404 si no existe y 403 si existe pero es de otra persona: solo el dueño edita o borra. */
    private Mono<Void> exigirDueno(UUID id, UUID yo) {
        return publicaciones.duenoDe(id)
                .switchIfEmpty(Mono.error(noEncontrada()))
                .flatMap(dueno -> dueno.equals(yo)
                        ? Mono.<Void>empty()
                        : Mono.error(new ErrorApi(HttpStatus.FORBIDDEN, "no_permitido",
                                "Solo el dueño puede modificar esta publicación.")));
    }

    private ErrorApi noEncontrada() {
        return new ErrorApi(HttpStatus.NOT_FOUND, "no_encontrada", "No existe lo que buscas.");
    }
}
