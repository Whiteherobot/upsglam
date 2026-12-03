package ec.edu.ups.upsglam.controladores;

import org.springframework.core.io.buffer.DataBufferUtils;
import org.springframework.http.codec.multipart.FilePart;

import reactor.core.publisher.Mono;

/** Lee un archivo subido en memoria, con un máximo de bytes (si lo pasa, el manejador responde 413). */
final class Archivos {

    private Archivos() {}

    static Mono<byte[]> bytes(FilePart archivo, int maxBytes) {
        return DataBufferUtils.join(archivo.content(), maxBytes).map(buffer -> {
            byte[] bytes = new byte[buffer.readableByteCount()];
            buffer.read(bytes);
            DataBufferUtils.release(buffer);
            return bytes;
        });
    }
}
