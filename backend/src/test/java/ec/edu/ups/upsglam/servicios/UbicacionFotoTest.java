package ec.edu.ups.upsglam.servicios;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.io.ByteArrayOutputStream;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.charset.StandardCharsets;

import org.junit.jupiter.api.Test;

/** Se arma a mano un JPEG con orientación y ubicación GPS: no hace falta ninguna foto real. */
class UbicacionFotoTest {

    private static final String LATITUD = "LATITUD-SECRETA-123456!!";

    @Test
    void borraLaUbicacionYConservaElRestoDeLaFoto() {
        byte[] foto = jpegConGps(ByteOrder.LITTLE_ENDIAN);

        byte[] limpia = UbicacionFoto.quitar(foto);

        assertFalse(texto(limpia).contains(LATITUD));
        assertTrue(limpia.length == foto.length);
        assertTrue(texto(limpia).endsWith("PIXELES"));
        assertTrue(ByteBuffer.wrap(limpia, 12 + 10, 2).order(ByteOrder.LITTLE_ENDIAN).getShort() == 0x0112);
    }

    @Test
    void tambienEnFotosBigEndian() {
        assertFalse(texto(UbicacionFoto.quitar(jpegConGps(ByteOrder.BIG_ENDIAN))).contains(LATITUD));
    }

    @Test
    void quitaElBloqueXmpQuePuedeRepetirLaUbicacion() {
        byte[] foto = jpeg(segmento("http://ns.adobe.com/xap/1.0/\0" + LATITUD));

        assertFalse(texto(UbicacionFoto.quitar(foto)).contains(LATITUD));
    }

    @Test
    void noTocaLoQueNoEsJpegNiFallaConDatosRotos() {
        byte[] png = {(byte) 0x89, 'P', 'N', 'G', 1, 2, 3};
        byte[] roto = {(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, (byte) 0xE1, 0x7F, 0x7F, 'E'};

        assertArrayEquals(png, UbicacionFoto.quitar(png));
        assertArrayEquals(roto, UbicacionFoto.quitar(roto));
    }

    private static byte[] jpegConGps(ByteOrder orden) {
        ByteBuffer t = ByteBuffer.allocate(8 + 30 + 18 + 24).order(orden);
        t.put((orden == ByteOrder.LITTLE_ENDIAN ? "II" : "MM").getBytes(StandardCharsets.US_ASCII));
        t.putShort((short) 42).putInt(8);
        t.putShort((short) 2);
        t.putShort((short) 0x0112).putShort((short) 3).putInt(1).putShort((short) 6).putShort((short) 0);
        t.putShort((short) 0x8825).putShort((short) 4).putInt(1).putInt(38);
        t.putInt(0);
        t.putShort((short) 1);
        t.putShort((short) 2).putShort((short) 5).putInt(3).putInt(56);
        t.putInt(0);
        t.put(LATITUD.getBytes(StandardCharsets.US_ASCII));
        return jpeg(segmento("Exif\0\0" + new String(t.array(), StandardCharsets.ISO_8859_1)));
    }

    private static byte[] segmento(String contenido) {
        byte[] datos = contenido.getBytes(StandardCharsets.ISO_8859_1);
        return ByteBuffer.allocate(4 + datos.length)
                .put((byte) 0xFF).put((byte) 0xE1).putShort((short) (datos.length + 2)).put(datos).array();
    }

    private static byte[] jpeg(byte[] segmento) {
        ByteArrayOutputStream salida = new ByteArrayOutputStream();
        salida.write(0xFF);
        salida.write(0xD8);
        salida.writeBytes(segmento);
        salida.writeBytes(new byte[] {(byte) 0xFF, (byte) 0xDA, 0, 2});
        salida.writeBytes("PIXELES".getBytes(StandardCharsets.US_ASCII));
        return salida.toByteArray();
    }

    private static String texto(byte[] bytes) {
        return new String(bytes, StandardCharsets.ISO_8859_1);
    }
}
