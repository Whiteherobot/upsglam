package ec.edu.ups.upsglam.servicios;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

class TipoImagenTest {

    @Test
    void reconoceUnJpeg() {
        byte[] jpeg = {(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, (byte) 0xE0, 0, 16};
        assertEquals(MediaType.IMAGE_JPEG, TipoImagen.detectar(jpeg));
    }

    @Test
    void reconoceUnPng() {
        byte[] png = {(byte) 0x89, 'P', 'N', 'G', 0x0D, 0x0A};
        assertEquals(MediaType.IMAGE_PNG, TipoImagen.detectar(png));
    }

    @Test
    void reconoceUnWebp() {
        byte[] webp = {'R', 'I', 'F', 'F', 0, 0, 0, 0, 'W', 'E', 'B', 'P'};
        assertEquals("image/webp", TipoImagen.detectar(webp).toString());
    }

    @Test
    void unTextoNoEsUnaImagen() {
        assertNull(TipoImagen.detectar("hola, esto no es una imagen".getBytes()));
    }

    @Test
    void unArchivoVacioNoEsUnaImagen() {
        assertNull(TipoImagen.detectar(new byte[0]));
    }
}
