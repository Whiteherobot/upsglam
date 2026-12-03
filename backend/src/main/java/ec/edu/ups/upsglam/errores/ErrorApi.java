package ec.edu.ups.upsglam.errores;

import java.util.LinkedHashMap;
import java.util.Map;

import org.springframework.http.HttpStatusCode;

/** Error con el mismo formato del servicio GPU: {"error": "<codigo>", "mensaje": "..."}. */
public class ErrorApi extends RuntimeException {

    private final HttpStatusCode estado;
    private final Map<String, Object> cuerpo;
    private final String reintentarEn;

    public ErrorApi(HttpStatusCode estado, String codigo, String mensaje) {
        super(mensaje);
        this.estado = estado;
        this.cuerpo = new LinkedHashMap<>();
        cuerpo.put("error", codigo);
        cuerpo.put("mensaje", mensaje);
        this.reintentarEn = null;
    }

    /** Reenvía tal cual el error del servicio GPU (413, 415, 422, 503...). */
    public ErrorApi(HttpStatusCode estado, Map<String, Object> cuerpo, String reintentarEn) {
        super(String.valueOf(cuerpo.get("mensaje")));
        this.estado = estado;
        this.cuerpo = cuerpo;
        this.reintentarEn = reintentarEn;
    }

    public HttpStatusCode estado() { return estado; }

    public Map<String, Object> cuerpo() { return cuerpo; }

    public String reintentarEn() { return reintentarEn; }
}
