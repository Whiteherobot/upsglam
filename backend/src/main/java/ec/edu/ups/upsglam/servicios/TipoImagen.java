package ec.edu.ups.upsglam.servicios;

import org.springframework.http.MediaType;

/** Reconoce JPEG, PNG y WEBP por sus primeros bytes: el cliente no siempre manda el tipo bien. */
public final class TipoImagen {

    private TipoImagen() {}

    /** Devuelve null si no es una imagen de las permitidas. */
    public static MediaType detectar(byte[] b) {
        if (b.length >= 3 && (b[0] & 0xFF) == 0xFF && (b[1] & 0xFF) == 0xD8 && (b[2] & 0xFF) == 0xFF) {
            return MediaType.IMAGE_JPEG;
        }
        if (b.length >= 4 && (b[0] & 0xFF) == 0x89 && b[1] == 'P' && b[2] == 'N' && b[3] == 'G') {
            return MediaType.IMAGE_PNG;
        }
        if (b.length >= 12 && b[0] == 'R' && b[1] == 'I' && b[2] == 'F' && b[3] == 'F'
                && b[8] == 'W' && b[9] == 'E' && b[10] == 'B' && b[11] == 'P') {
            return MediaType.parseMediaType("image/webp");
        }
        return null;
    }
}
