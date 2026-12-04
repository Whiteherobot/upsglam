package ec.edu.ups.upsglam.servicios;

import java.time.Instant;
import java.util.Set;
import java.util.UUID;
import java.util.regex.Pattern;

import org.springframework.dao.DuplicateKeyException;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;

import ec.edu.ups.upsglam.config.Propiedades;
import ec.edu.ups.upsglam.errores.ErrorApi;
import ec.edu.ups.upsglam.modelos.Perfil;
import ec.edu.ups.upsglam.repositorios.CarreraRepositorio;
import ec.edu.ups.upsglam.repositorios.PerfilRepositorio;
import reactor.core.publisher.Mono;

@Service
public class PerfilServicio {

    private static final Pattern USUARIO_VALIDO = Pattern.compile("^[a-z0-9_.]{3,30}$"); // igual que el check de la tabla
    private static final int MAX_NOMBRE = 60;
    private static final int MAX_BIO = 200;
    private static final Set<String> SEDES = Set.of("cuenca", "quito", "guayaquil");

    private final PerfilRepositorio perfiles;
    private final CarreraRepositorio carreras;
    private final StorageServicio storage;
    private final Propiedades propiedades;

    public PerfilServicio(PerfilRepositorio perfiles, CarreraRepositorio carreras,
                         StorageServicio storage, Propiedades propiedades) {
        this.perfiles = perfiles;
        this.carreras = carreras;
        this.storage = storage;
        this.propiedades = propiedades;
    }

    public Mono<Perfil> ver(UUID id) {
        return perfiles.porId(id).switchIfEmpty(Mono.error(noEncontrado()));
    }

    /** Lo que no se manda se queda como estaba. El avatar es opcional (null = no cambiarlo). */
    public Mono<Perfil> editar(UUID yo, String nombre, String usuario, String bio, byte[] avatar,
                               String carrera, String sede) {
        return ver(yo).flatMap(actual -> {
            String nuevoNombre = nombre != null ? nombre.trim() : actual.nombre();
            String nuevoUsuario = usuario != null ? usuario.trim() : actual.usuario();
            String nuevaBio = bio != null ? bio.trim() : actual.bio();
            validar(nuevoNombre, nuevoUsuario, nuevaBio);

            MediaType tipo = avatar == null ? null : TipoImagen.detectar(avatar);
            if (avatar != null && tipo == null) {
                return Mono.error(new ErrorApi(HttpStatus.UNSUPPORTED_MEDIA_TYPE, "formato_no_soportado",
                        "El avatar debe ser JPEG, PNG o WEBP."));
            }
            String nuevaCarrera = carrera == null ? actual.carrera() : carrera.trim();
            String nuevaSede = sede == null ? actual.sede() : sede.trim();
            if (nuevaSede != null && !SEDES.contains(nuevaSede)) {
                return Mono.error(new ErrorApi(HttpStatus.UNPROCESSABLE_CONTENT, "sede_no_valida",
                        "Selecciona una sede válida."));
            }
            Mono<Boolean> carreraValida = carrera == null
                    ? Mono.just(true)
                    : carreras.existe(nuevaCarrera);
            return carreraValida.flatMap(valida -> {
                if (!valida) {
                    return Mono.error(new ErrorApi(HttpStatus.UNPROCESSABLE_CONTENT, "carrera_no_valida",
                            "Selecciona una carrera válida."));
                }
                return subirAvatar(yo, avatar, tipo)
                        .flatMap(urlAvatar -> perfiles.actualizar(yo, nuevoUsuario, nuevoNombre, nuevaBio, urlAvatar,
                                nuevaCarrera, nuevaSede))
                        .onErrorMap(DuplicateKeyException.class, e -> new ErrorApi(HttpStatus.CONFLICT,
                                "usuario_en_uso", "Ese nombre de usuario ya está ocupado."))
                        .then(ver(yo));
            });
        });
    }

    /** El avatar siempre va a la misma ruta; el ?v= obliga a las apps a volver a descargarlo. */
    private Mono<String> subirAvatar(UUID yo, byte[] avatar, MediaType tipo) {
        if (avatar == null) {
            return Mono.just("");
        }
        String ruta = yo + "/avatar";
        return storage.subir("avatares", ruta, UbicacionFoto.quitar(avatar), tipo, true)
                .thenReturn(propiedades.urlPublica("avatares", ruta) + "?v=" + Instant.now().getEpochSecond());
    }

    private void validar(String nombre, String usuario, String bio) {
        if (nombre.isBlank() || nombre.length() > MAX_NOMBRE) {
            throw invalido("nombre: debe tener entre 1 y " + MAX_NOMBRE + " caracteres");
        }
        if (!USUARIO_VALIDO.matcher(usuario).matches()) {
            throw invalido("usuario: solo minúsculas, números, _ y . (de 3 a 30 caracteres)");
        }
        if (bio.length() > MAX_BIO) {
            throw invalido("bio: máximo " + MAX_BIO + " caracteres");
        }
    }

    private ErrorApi invalido(String detalle) {
        return new ErrorApi(HttpStatus.UNPROCESSABLE_CONTENT, "datos_invalidos", detalle);
    }

    private ErrorApi noEncontrado() {
        return new ErrorApi(HttpStatus.NOT_FOUND, "no_encontrada", "No existe ese perfil.");
    }
}
