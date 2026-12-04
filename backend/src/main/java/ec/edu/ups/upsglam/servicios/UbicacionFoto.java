package ec.edu.ups.upsglam.servicios;

import java.io.ByteArrayOutputStream;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.charset.StandardCharsets;
import java.util.Arrays;

/**
 * Borra la ubicación de un JPEG antes de guardarlo: la foto original la ve cualquiera que abra la
 * publicación. No se recomprime y la orientación se conserva.
 */
public final class UbicacionFoto {

    private static final int TAG_GPS = 0x8825;
    private static final int[] BYTES_POR_TIPO = {0, 1, 1, 2, 4, 8, 1, 1, 2, 4, 8, 4, 8};

    private UbicacionFoto() {}

    /** Lo que no sea un JPEG legible se devuelve igual. */
    public static byte[] quitar(byte[] foto) {
        if (foto.length < 4 || (foto[0] & 0xFF) != 0xFF || (foto[1] & 0xFF) != 0xD8) {
            return foto;
        }
        byte[] copia = foto.clone();
        ByteArrayOutputStream salida = new ByteArrayOutputStream(copia.length);
        salida.write(copia, 0, 2);
        int i = 2;
        // Segmentos de cabecera; desde 0xDA (inicio de los píxeles) se copia todo tal cual.
        while (i + 4 <= copia.length && (copia[i] & 0xFF) == 0xFF && (copia[i + 1] & 0xFF) != 0xDA) {
            int fin = i + 2 + (((copia[i + 2] & 0xFF) << 8) | (copia[i + 3] & 0xFF));
            if (fin < i + 4 || fin > copia.length) {
                break;
            }
            boolean esApp1 = (copia[i + 1] & 0xFF) == 0xE1;
            if (esApp1 && empiezaCon(copia, i + 4, fin, "Exif\0\0")) {
                borrarGps(ByteBuffer.wrap(copia, i + 10, fin - i - 10).slice());
            }
            if (!(esApp1 && empiezaCon(copia, i + 4, fin, "http://ns.adobe.com/"))) {
                salida.write(copia, i, fin - i);
            }
            i = fin;
        }
        salida.write(copia, i, copia.length - i);
        return salida.toByteArray();
    }

    private static void borrarGps(ByteBuffer tiff) {
        try {
            tiff.order(tiff.get(0) == 'I' ? ByteOrder.LITTLE_ENDIAN : ByteOrder.BIG_ENDIAN);
            int ifd = tiff.getInt(4);
            for (int n = 0; n < Short.toUnsignedInt(tiff.getShort(ifd)); n++) {
                int entrada = ifd + 2 + n * 12;
                if (Short.toUnsignedInt(tiff.getShort(entrada)) == TAG_GPS) {
                    vaciarIfd(tiff, tiff.getInt(entrada + 8));
                }
            }
        } catch (IndexOutOfBoundsException | IllegalArgumentException e) {
            // EXIF mal formado: se borra entero para no dejar pasar la ubicación.
            borrar(tiff, 0, tiff.capacity());
        }
    }

    private static void vaciarIfd(ByteBuffer tiff, int ifd) {
        int entradas = Short.toUnsignedInt(tiff.getShort(ifd));
        for (int n = 0; n < entradas; n++) {
            int entrada = ifd + 2 + n * 12;
            int tipo = Short.toUnsignedInt(tiff.getShort(entrada + 2));
            long largo = (tipo < BYTES_POR_TIPO.length ? BYTES_POR_TIPO[tipo] : 1)
                    * Integer.toUnsignedLong(tiff.getInt(entrada + 4));
            if (largo > 4) {
                borrar(tiff, tiff.getInt(entrada + 8), Math.toIntExact(largo));
            }
        }
        borrar(tiff, ifd, 2 + entradas * 12);
    }

    private static void borrar(ByteBuffer tiff, int desde, int largo) {
        tiff.put(desde, new byte[largo]);
    }

    private static boolean empiezaCon(byte[] b, int desde, int fin, String prefijo) {
        byte[] p = prefijo.getBytes(StandardCharsets.US_ASCII);
        return desde + p.length <= fin && Arrays.equals(b, desde, desde + p.length, p, 0, p.length);
    }
}
